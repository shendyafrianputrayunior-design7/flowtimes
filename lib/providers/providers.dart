import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/notification_service.dart';
import '../database/app_database.dart';
import '../models/models.dart';
import '../repositories/care_repository.dart';
import '../repositories/seed_service.dart';
import '../services/auth_service.dart';
import '../sync/outbox_service.dart';
import '../sync/sync_engine.dart';
import '../services/access_grant_service.dart';

import '../services/local_document_storage_service.dart';

// ── Infrastructure ───────────────────────────────────────────────────────────

final sharedPrefsProvider = FutureProvider<SharedPreferences>(
  (_) => SharedPreferences.getInstance(),
);

final databaseProvider = Provider<AppDatabase>((ref) {
  final db = AppDatabase();
  ref.onDispose(db.close);
  return db;
});

final authServiceProvider = Provider<AuthService>((_) => AuthService());
final accessGrantServiceProvider = Provider<AccessGrantService>(
  (ref) => AccessGrantService(),
);

final outboxServiceProvider = Provider<OutboxService>((ref) {
  return OutboxService(ref.watch(databaseProvider));
});

final syncEngineProvider = Provider<SyncEngine>((ref) {
  final engine = SyncEngine(
    db: ref.watch(databaseProvider),
    outbox: ref.watch(outboxServiceProvider),
  );
  ref.onDispose(engine.dispose);
  return engine;
});

final seedServiceProvider = Provider<SeedService>((ref) {
  return SeedService(
    ref.watch(databaseProvider),
    ref.watch(outboxServiceProvider),
  );
});

final careRepositoryProvider = Provider<CareRepository>((ref) {
  final engine = ref.watch(syncEngineProvider);
  return CareRepository(
    ref.watch(databaseProvider),
    ref.watch(outboxServiceProvider),
    onDirty: engine.requestSync,
  );
});

// ── Auth ──────────────────────────────────────────────────────────────────────

final authStateProvider = StreamProvider<User?>((ref) {
  return ref.watch(authServiceProvider).authStateChanges;
});

final currentUserIdProvider = Provider<String?>((ref) {
  return ref.watch(authStateProvider).asData?.value?.uid;
});

class AuthNotifier extends Notifier<bool> {
  @override
  bool build() {
    final asyncUser = ref.watch(authStateProvider);
    return asyncUser.asData?.value != null;
  }

  Future<void> login(String email, String password) async {
    await ref
        .read(authServiceProvider)
        .signIn(email: email.trim(), password: password);
  }

  Future<void> signUp(String email, String password) async {
    await ref
        .read(authServiceProvider)
        .signUp(email: email.trim(), password: password);
  }

  Future<void> register({
    required String email,
    required String password,
    required String fullName,
    required String phone,
  }) async {
    final trimmedName = fullName.trim();

    final cred = await ref
        .read(authServiceProvider)
        .signUp(
          email: email.trim(),
          password: password,
          displayName: trimmedName,
        );

    await ref
        .read(careRepositoryProvider)
        .upsertProfile(
          cred.user!.uid,
          name: trimmedName.isEmpty ? email.split('@').first : trimmedName,
          phone: phone.trim(),
          email: email.trim(),
        );
  }

  Future<void> sendPasswordReset(String email) async {
    await ref.read(authServiceProvider).sendPasswordResetEmail(email);
  }

  Future<void> signInWithGoogle() async {
    await ref.read(authServiceProvider).signInWithGoogle();
  }

  Future<void> signInWithApple() async {
    await ref.read(authServiceProvider).signInWithApple();
  }

  Future<void> logout() async {
    ref.read(syncEngineProvider).stop();
    await ref.read(authServiceProvider).signOut();
  }
}

final authProvider = NotifierProvider<AuthNotifier, bool>(AuthNotifier.new);

// Starts background Firestore sync when a Firebase user is present.
// UI reads Drift only; SyncEngine push/pull updates Drift off the main path.

final sessionBootstrapProvider = FutureProvider<void>((ref) async {
  final uid = ref.watch(currentUserIdProvider);

  if (uid == null) {
    ref.read(syncEngineProvider).stop();
    return;
  }

  final user = ref.read(authServiceProvider).currentUser;

  await ref
      .read(careRepositoryProvider)
      .ensureProfile(uid, displayName: user?.displayName, email: user?.email);

  await ref.read(seedServiceProvider).seedIfNeeded(uid);
  ref.read(syncEngineProvider).start(uid);
});

final syncPhaseProvider = StreamProvider<SyncPhase>((ref) {
  return ref.watch(syncEngineProvider).phase;
});

// ── Onboarding ───────────────────────────────────────────────────────────────

class OnboardingNotifier extends Notifier<bool> {
  @override
  bool build() {
    Future.microtask(load);
    return false;
  }

  Future<void> complete() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('onboarding_done', true);
    state = true;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool('onboarding_done') ?? false;
  }
}

final onboardingProvider = NotifierProvider<OnboardingNotifier, bool>(
  OnboardingNotifier.new,
);

final onboardingPages = [
  const OnboardingPage(
    icon: Icons.health_and_safety,
    title: 'Your health, unified',
    subtitle: 'All your records, medications, and visits in one secure place.',
  ),
  const OnboardingPage(
    icon: Icons.share,
    title: 'Share with your care team',
    subtitle:
        'Instantly share your full history with any doctor — encrypted end-to-end.',
  ),
  const OnboardingPage(
    icon: Icons.notifications_active,
    title: 'Never miss a dose',
    subtitle:
        'Smart reminders keep you on track with your medication schedule.',
  ),
  const OnboardingPage(
    icon: Icons.people,
    title: 'Involve your caregivers',
    subtitle: 'Give family members controlled access to support your care.',
  ),
];

// ── Helpers for Drift-backed notifiers ───────────────────────────────────────

void _listenList<T>(
  Ref ref,
  Stream<List<T>> Function(String uid) streamFn,
  void Function(List<T>) setState,
) {
  final uid = ref.watch(currentUserIdProvider);

  if (uid == null) return;

  ref.watch(sessionBootstrapProvider);

  final sub = streamFn(uid).listen(setState);
  ref.onDispose(sub.cancel);
}

// ── User Profile ─────────────────────────────────────────────────────────────

UserProfile _emptyProfile([String name = 'User']) {
  final parts = name
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();

  final initials = parts.isEmpty
      ? 'U'
      : parts.length == 1
      ? parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase()
      : '${parts.first[0]}${parts.last[0]}'.toUpperCase();

  return UserProfile(
    name: name,
    initials: initials,
    phone: '—',
    age: 0,
    bloodType: '—',
    height: '—',
    patientId: '—',
    hba1c: '—',
    bpAvg: '—',
    weight: '—',
    allergies: const [],
    emergencyContact: const EmergencyContact(
      name: '—',
      relation: '—',
      phone: '—',
    ),
  );
}

class UserProfileNotifier extends Notifier<UserProfile> {
  @override
  UserProfile build() {
    final uid = ref.watch(currentUserIdProvider);

    if (uid == null) return _emptyProfile();

    ref.watch(sessionBootstrapProvider);

    final sub = ref.read(careRepositoryProvider).watchProfile(uid).listen((
      profile,
    ) {
      if (profile != null) state = profile;
    });

    ref.onDispose(sub.cancel);

    final user = ref.read(authServiceProvider).currentUser;

    final hint = user?.displayName?.trim().isNotEmpty == true
        ? user!.displayName!.trim()
        : (user?.email?.split('@').first ?? 'User');

    return _emptyProfile(hint);
  }
}

final userProfileProvider = NotifierProvider<UserProfileNotifier, UserProfile>(
  UserProfileNotifier.new,
);

class UserProfileEditorNotifier extends Notifier<void> {
  @override
  void build() {}

  Future<void> save(
    UserProfile profile, {
    required String name,
    required String phone,
    required int age,
    required String bloodType,
    required String height,
    required String hba1c,
    required String bpAvg,
    required String weight,
    required List<String> allergies,
    required String emergencyName,
    required String emergencyRelation,
    required String emergencyPhone,
  }) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null || uid.trim().isEmpty) return;

    final authUser = ref.read(authServiceProvider).currentUser;
    final currentEmail = authUser?.email?.trim() ?? '';

    await ref
        .read(careRepositoryProvider)
        .upsertProfile(
          uid,
          name: name.trim(),
          phone: phone.trim(),
          email: currentEmail,
          age: age,
          bloodType: bloodType,
          height: height,
          hba1c: hba1c,
          bpAvg: bpAvg,
          weight: weight,
          allergies: allergies,
          emergencyContact: EmergencyContact(
            name: emergencyName,
            relation: emergencyRelation,
            phone: emergencyPhone,
          ),
        );

    if (authUser != null &&
        name.trim().isNotEmpty &&
        authUser.displayName != name.trim()) {
      await ref.read(authServiceProvider).updateDisplayName(name.trim());
    }
  }
}

final userProfileEditorProvider =
    NotifierProvider<UserProfileEditorNotifier, void>(
      UserProfileEditorNotifier.new,
    );

// ── Medications ───────────────────────────────────────────────────────────────

class MedicationsNotifier extends Notifier<List<Medication>> {
  @override
  List<Medication> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchMedications(uid),
      (value) => state = value,
    );

    return const [];
  }

  Future<void> add(Medication med) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).addMedication(uid, med);
  }

  Future<void> requestRefill(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).requestRefill(uid, id);
  }
}

final medicationsProvider =
    NotifierProvider<MedicationsNotifier, List<Medication>>(
      MedicationsNotifier.new,
    );

// ── Appointments ──────────────────────────────────────────────────────────────

class AppointmentsNotifier extends Notifier<List<Appointment>> {
  @override
  List<Appointment> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchAppointments(uid),
      (appointments) => state = appointments,
    );

    return const [];
  }

  Future<void> add(Appointment appointment) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).addAppointment(uid, appointment);
  }

  Future<void> update(Appointment appointment) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).updateAppointment(uid, appointment);
  }

  Future<void> remove(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).removeAppointment(uid, id);
  }
}

final appointmentsProvider =
    NotifierProvider<AppointmentsNotifier, List<Appointment>>(
      AppointmentsNotifier.new,
    );

// ── Reminders ────────────────────────────────────────────────────────────────

class RemindersNotifier extends Notifier<List<Reminder>> {
  @override
  List<Reminder> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchReminders(uid),
      (reminders) {
        state = reminders;
        _syncNotifications(reminders);
      },
    );

    return const [];
  }

  Future<void> _syncNotifications(List<Reminder> reminders) async {
    final notificationService = NotificationService.instance;

    try {
      await notificationService.initialize();

      for (final reminder in reminders) {
        if (reminder.enabled && reminder.days.any((day) => day)) {
          await notificationService.scheduleReminder(
            reminderId: reminder.id,
            medicationName: reminder.medicationName,
            hour: reminder.time.hour,
            minute: reminder.time.minute,
            days: reminder.days,
          );
        } else {
          await notificationService.cancelReminder(reminder.id);
        }
      }
    } catch (error, stackTrace) {
      debugPrint('Gagal menyinkronkan notifikasi: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> toggle(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).toggleReminder(uid, id);
  }

  Future<void> add(Reminder reminder) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).addReminder(uid, reminder);

    try {
      if (reminder.enabled && reminder.days.any((day) => day)) {
        await NotificationService.instance.scheduleReminder(
          reminderId: reminder.id,
          medicationName: reminder.medicationName,
          hour: reminder.time.hour,
          minute: reminder.time.minute,
          days: reminder.days,
        );
      } else {
        await NotificationService.instance.cancelReminder(reminder.id);
      }
    } catch (error, stackTrace) {
      debugPrint('Gagal menjadwalkan notifikasi: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> remove(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).removeReminder(uid, id);

    try {
      await NotificationService.instance.cancelReminder(id);
    } catch (error, stackTrace) {
      debugPrint('Gagal membatalkan notifikasi: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  Future<void> updateTime(String id, TimeOfDay time) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).updateReminderTime(uid, id, time);
  }
}

final remindersProvider = NotifierProvider<RemindersNotifier, List<Reminder>>(
  RemindersNotifier.new,
);

// ── Journal ──────────────────────────────────────────────────────────────────

class JournalNotifier extends Notifier<List<JournalEntry>> {
  @override
  List<JournalEntry> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchJournal(uid),
      (value) => state = value,
    );

    return const [];
  }

  Future<void> add(JournalEntry entry) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).addJournal(uid, entry);
  }

  Future<void> update(JournalEntry entry) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).updateJournal(uid, entry);
  }

  Future<void> remove(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).removeJournal(uid, id);
  }
}

final journalProvider = NotifierProvider<JournalNotifier, List<JournalEntry>>(
  JournalNotifier.new,
);

class JournalTabNotifier extends Notifier<String> {
  @override
  String build() => 'All';

  void set(String tab) => state = tab;
}

final journalTabProvider = NotifierProvider<JournalTabNotifier, String>(
  JournalTabNotifier.new,
);

// ── Daily Activities ─────────────────────────────────────────────────────────

class DailyActivitiesNotifier extends Notifier<List<DailyActivity>> {
  @override
  List<DailyActivity> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchDailyActivities(uid),
      (activities) => state = activities,
    );

    return const [];
  }

  Future<void> add(DailyActivity activity) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).addDailyActivity(uid, activity);
  }

  Future<void> update(DailyActivity activity) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).updateDailyActivity(uid, activity);
  }

  Future<void> toggle(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).toggleDailyActivity(uid, id);
  }

  Future<void> remove(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).removeDailyActivity(uid, id);
  }
}

final dailyActivitiesProvider =
    NotifierProvider<DailyActivitiesNotifier, List<DailyActivity>>(
      DailyActivitiesNotifier.new,
    );

// ── Records / Documents ───────────────────────────────────────────────────────

// ── Records / Documents ──────────────────────────────────────────────────────

class DocumentsNotifier extends Notifier<List<MedicalDocument>> {
  @override
  List<MedicalDocument> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchDocuments(uid),
      (documents) => state = documents,
    );

    return const [];
  }

  // Memilih file dan menyimpannya ke penyimpanan lokal perangkat.
  Future<LocalDocumentResult?> pickLocalDocument() async {
    final storage = LocalDocumentStorageService();

    try {
      return await storage.pickAndSaveDocument();
    } catch (error, stackTrace) {
      debugPrint('Gagal memilih dokumen: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // Memilih file, menyimpan file secara lokal,
  // kemudian menyimpan metadata ke database melalui repository.
  Future<MedicalDocument?> pickAndAddLocalDocument() async {
    final result = await pickLocalDocument();

    if (result == null) {
      return null;
    }

    final document = MedicalDocument(
      id: result.id,
      icon: result.mimeType == 'application/pdf'
          ? Icons.picture_as_pdf
          : Icons.image,
      name: result.name,
      source: 'Penyimpanan lokal',
      localPath: result.path,
      mimeType: result.mimeType,
      sizeBytes: result.sizeBytes,
      createdAt: DateTime.now(),
    );

    try {
      await addDocument(document);
      return document;
    } catch (error, stackTrace) {
      // Jika metadata gagal disimpan, hapus salinan file
      // agar tidak meninggalkan file tanpa data dokumen.
      try {
        await deleteLocalDocument(result.path);
      } catch (deleteError) {
        debugPrint('Gagal membersihkan file lokal: $deleteError');
      }

      debugPrint('Gagal menambahkan dokumen: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  // Memeriksa apakah file lokal masih tersedia.
  Future<bool> localFileExists(String path) async {
    final storage = LocalDocumentStorageService();
    return storage.fileExists(path);
  }

  // Menghapus file dari penyimpanan lokal.
  Future<void> deleteLocalDocument(String path) async {
    final storage = LocalDocumentStorageService();
    await storage.deleteDocument(path);
  }

  // Menambahkan metadata dokumen ke database.
  Future<void> addDocument(MedicalDocument doc) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null || uid.trim().isEmpty) {
      throw StateError('Sesi pengguna tidak ditemukan. Silakan login kembali.');
    }

    await ref.read(careRepositoryProvider).addDocument(uid, doc);
  }

  // Kompatibilitas dengan pemanggilan OCR yang sudah ada.
  Future<void> addOcrDocument(MedicalDocument doc) async {
    await addDocument(doc);
  }

  // Memperbarui hasil OCR dokumen.
  Future<void> updateOcr(String id, String ocrText) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null || uid.trim().isEmpty) {
      throw StateError('Sesi pengguna tidak ditemukan. Silakan login kembali.');
    }

    await ref.read(careRepositoryProvider).updateDocumentOcr(uid, id, ocrText);
  }

  // Memperbarui metadata file yang telah diunggah ke Cloudinary.
  Future<void> updateRemoteMetadata({
    required String id,
    required String storagePath,
    required String downloadUrl,
    required String mimeType,
    required int sizeBytes,
  }) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null || uid.trim().isEmpty) {
      throw StateError('Sesi pengguna tidak ditemukan. Silakan login kembali.');
    }

    await ref
        .read(careRepositoryProvider)
        .updateDocumentRemote(
          uid,
          id,
          storagePath: storagePath,
          downloadUrl: downloadUrl,
          mimeType: mimeType,
          sizeBytes: sizeBytes,
        );
  }
}

final documentsProvider =
    NotifierProvider<DocumentsNotifier, List<MedicalDocument>>(
      DocumentsNotifier.new,
    );

// ── Record Share Tokens ──────────────────────────────────────────────────────

class ShareTokensNotifier extends Notifier<List<RecordShareToken>> {
  @override
  List<RecordShareToken> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchShareTokens(uid),
      (tokens) => state = tokens,
    );

    return const [];
  }

  // Pemilik data membuat Share Token.
  Future<RecordShareToken> generate(String doctorName) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null || uid.trim().isEmpty) {
      throw StateError('Sesi pengguna tidak ditemukan. Silakan login kembali.');
    }

    final normalizedName = doctorName.trim();

    if (normalizedName.isEmpty) {
      throw ArgumentError('Nama dokter wajib diisi.');
    }

    return ref
        .read(careRepositoryProvider)
        .generateShareToken(uid, normalizedName);
  }

  // Pemilik data mencabut Share Token yang belum digunakan.
  Future<void> revoke(String token) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null) return;

    await ref.read(careRepositoryProvider).revokeShareToken(uid, token);
  }

  // Penerima menukarkan Share Token.
  Future<Map<String, dynamic>> redeem(String token) async {
    if (token.trim().isEmpty) {
      throw ArgumentError('Share Token wajib diisi.');
    }

    return ref.read(accessGrantServiceProvider).redeemShareToken(token);
  }

  // Pemilik data mencabut izin penerima.
  Future<void> revokeRecipientGrant(String recipientUid) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null || uid.trim().isEmpty) {
      throw StateError('Sesi pengguna tidak ditemukan.');
    }

    if (recipientUid.trim().isEmpty) {
      throw ArgumentError('Recipient UID wajib diisi.');
    }

    await ref.read(accessGrantServiceProvider).revokeAccessGrant(recipientUid);
  }
}

final shareTokensProvider =
    NotifierProvider<ShareTokensNotifier, List<RecordShareToken>>(
      ShareTokensNotifier.new,
    );

// ── Emergency Access ─────────────────────────────────────────────────────────

class EmergencyAccessNotifier extends Notifier<EmergencyAccessCode?> {
  @override
  EmergencyAccessCode? build() {
    final uid = ref.watch(currentUserIdProvider);

    if (uid == null) return null;

    ref.watch(sessionBootstrapProvider);

    final sub = ref
        .read(careRepositoryProvider)
        .watchEmergency(uid)
        .listen((value) => state = value);

    ref.onDispose(sub.cancel);

    return null;
  }

  // Pemilik data membuat Emergency Code.
  Future<EmergencyAccessCode?> generate(String scope) async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null || uid.trim().isEmpty) {
      throw StateError('Sesi pengguna tidak ditemukan.');
    }

    return ref.read(careRepositoryProvider).generateEmergency(uid, scope);
  }

  // Pemilik data mencabut Emergency Code yang belum digunakan.
  Future<void> revoke() async {
    final uid = ref.read(currentUserIdProvider);

    if (uid == null) return;

    await ref.read(careRepositoryProvider).revokeEmergency(uid);
  }

  // Penerima menukarkan Emergency Code.
  Future<Map<String, dynamic>> redeem(String code) async {
    if (!RegExp(r'^\d{6}$').hasMatch(code.trim())) {
      throw ArgumentError('Emergency Code harus terdiri dari 6 angka.');
    }

    return ref.read(accessGrantServiceProvider).redeemEmergencyAccess(code);
  }
}

final emergencyAccessProvider =
    NotifierProvider<EmergencyAccessNotifier, EmergencyAccessCode?>(
      EmergencyAccessNotifier.new,
    );

// ── OCR Import ───────────────────────────────────────────────────────────────

class OcrNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void setResult(String text) => state = text;

  void clear() => state = null;

  Future<String> processImage(String imagePath) async {
    await Future.delayed(const Duration(seconds: 2));

    const fakeResult =
        'HbA1c: 6.8%\n'
        'Fasting Glucose: 119 mg/dL\n'
        'LDL Cholesterol: 102 mg/dL\n'
        'HDL Cholesterol: 48 mg/dL\n'
        'Triglycerides: 145 mg/dL\n'
        'Date: 29 May 2026';

    state = fakeResult;
    return fakeResult;
  }
}

final ocrProvider = NotifierProvider<OcrNotifier, String?>(OcrNotifier.new);

// ── Caregivers ───────────────────────────────────────────────────────────────

class CaregiversNotifier extends Notifier<List<Caregiver>> {
  @override
  List<Caregiver> build() {
    _listenList(
      ref,
      (uid) => ref.read(careRepositoryProvider).watchCaregivers(uid),
      (value) => state = value,
    );

    return const [];
  }

  Future<void> add(Caregiver caregiver) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).addCaregiver(uid, caregiver);
  }

  Future<void> remove(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).removeCaregiver(uid, id);
  }

  Future<void> updateRole(String id, CaregiverRole role) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref.read(careRepositoryProvider).updateCaregiverRole(uid, id, role);
  }

  Future<void> toggleNotifications(String id) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref
        .read(careRepositoryProvider)
        .toggleCaregiverNotifications(uid, id);
  }

  Future<void> updateStatus(String id, String status) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref
        .read(careRepositoryProvider)
        .updateCaregiverStatus(uid, id, status);
  }
}

final caregiversProvider =
    NotifierProvider<CaregiversNotifier, List<Caregiver>>(
      CaregiversNotifier.new,
    );

// ── Metrics ──────────────────────────────────────────────────────────────────

class MetricsNotifier extends Notifier<Map<String, MetricSeries>> {
  @override
  Map<String, MetricSeries> build() {
    final uid = ref.watch(currentUserIdProvider);

    if (uid == null) return {};

    ref.watch(sessionBootstrapProvider);

    final sub = ref
        .read(careRepositoryProvider)
        .watchMetrics(uid)
        .listen((value) => state = value);

    ref.onDispose(sub.cancel);

    return {};
  }

  Future<void> addPoint({
    required String seriesKey,
    required String label,
    required String unit,
    required double value,
    DateTime? date,
  }) async {
    final uid = ref.read(currentUserIdProvider);
    if (uid == null) return;

    await ref
        .read(careRepositoryProvider)
        .addMetricPoint(
          uid,
          seriesKey: seriesKey,
          label: label,
          unit: unit,
          value: value,
          date: date ?? DateTime.now(),
        );
  }
}

final metricsProvider =
    NotifierProvider<MetricsNotifier, Map<String, MetricSeries>>(
      MetricsNotifier.new,
    );

// ── Toast ─────────────────────────────────────────────────────────────────────

class ToastNotifier extends Notifier<String?> {
  @override
  String? build() => null;

  void show(String msg) {
    state = msg;

    Future.delayed(const Duration(milliseconds: 2400), () {
      if (state == msg) state = null;
    });
  }

  // Toast + greppable [Care+][TODO] log for unfinished features.
  void showUnfinished(String feature, {String? detail, String? userMessage}) {
    final note = detail == null ? feature : '$feature — $detail';

    debugPrint('[Care+][TODO] $note');

    show(userMessage ?? '$feature is not available yet');
  }
}

final toastProvider = NotifierProvider<ToastNotifier, String?>(
  ToastNotifier.new,
);
// ── Navigation ────────────────────────────────────────────────────────────────

class ScreenNotifier extends Notifier<String> {
  @override
  String build() => 'home';

  void go(String screen) => state = screen;
}

final screenProvider = NotifierProvider<ScreenNotifier, String>(
  ScreenNotifier.new,
);

// ── Accessibility Settings ───────────────────────────────────────────────────

class AccessibilitySettings {
  final String textSize;
  final bool highContrast;

  const AccessibilitySettings({
    this.textSize = 'Normal',
    this.highContrast = false,
  });

  double get textScaleFactor {
    switch (textSize) {
      case 'Small':
        return 0.90;
      case 'Large':
        return 1.20;
      case 'Normal':
      default:
        return 1.0;
    }
  }

  AccessibilitySettings copyWith({String? textSize, bool? highContrast}) {
    return AccessibilitySettings(
      textSize: textSize ?? this.textSize,
      highContrast: highContrast ?? this.highContrast,
    );
  }
}

class AccessibilityNotifier extends AsyncNotifier<AccessibilitySettings> {
  static const String _textSizeKey = 'accessibility_text_size';
  static const String _highContrastKey = 'accessibility_high_contrast';

  @override
  Future<AccessibilitySettings> build() async {
    final prefs = await SharedPreferences.getInstance();

    final savedTextSize = prefs.getString(_textSizeKey) ?? 'Normal';

    // Validasi agar nilai yang tersimpan tetap sesuai pilihan.
    final validTextSize = ['Small', 'Normal', 'Large'].contains(savedTextSize)
        ? savedTextSize
        : 'Normal';

    return AccessibilitySettings(
      textSize: validTextSize,
      highContrast: prefs.getBool(_highContrastKey) ?? false,
    );
  }

  Future<void> setTextSize(String value) async {
    if (!['Small', 'Normal', 'Large'].contains(value)) {
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_textSizeKey, value);

    final current = state.value ?? const AccessibilitySettings();

    state = AsyncData(current.copyWith(textSize: value));
  }

  Future<void> setHighContrast(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_highContrastKey, value);

    final current = state.value ?? const AccessibilitySettings();

    state = AsyncData(current.copyWith(highContrast: value));
  }
}

final accessibilityProvider =
    AsyncNotifierProvider<AccessibilityNotifier, AccessibilitySettings>(
      AccessibilityNotifier.new,
    );
