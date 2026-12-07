import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:drift/drift.dart' hide Query;

import '../database/app_database.dart';
import 'outbox_service.dart';
import 'sync_constants.dart';

enum SyncPhase { idle, syncing, offline, error }

class SyncEngine {
  SyncEngine({
    required AppDatabase db,
    required OutboxService outbox,
    FirebaseFirestore? firestore,
    Connectivity? connectivity,
  }) : _db = db,
       _outbox = outbox,
       _providedFs = firestore,
       _connectivity = connectivity ?? Connectivity();

  final AppDatabase _db;
  final OutboxService _outbox;
  final FirebaseFirestore? _providedFs;
  final Connectivity _connectivity;

  FirebaseFirestore? _cachedFs;

  FirebaseFirestore get _fs =>
      _providedFs ?? (_cachedFs ??= FirebaseFirestore.instance);

  String? _userId;

  Timer? _debounce;
  Timer? _retryTimer;

  bool _running = false;
  bool _syncRequested = false;
  bool _disposed = false;

  int _retryAttempt = 0;

  static const Duration _initialRetryDelay = Duration(seconds: 2);

  static const Duration _maxRetryDelay = Duration(minutes: 5);

  static const Duration _syncDebounce = Duration(milliseconds: 700);

  static const Duration _pullOverlap = Duration(seconds: 2);

  static const int _pushChunkSize = 400;
  static const int _pullPageSize = 500;

  static const Set<String> _allowedOperations = {
    SyncOps.create,
    SyncOps.update,
    SyncOps.delete,
  };

  StreamSubscription<List<ConnectivityResult>>? _connSub;

  final StreamController<SyncPhase> _phaseController =
      StreamController<SyncPhase>.broadcast();

  Stream<SyncPhase> get phase => _phaseController.stream;

  SyncPhase _phase = SyncPhase.idle;

  SyncPhase get currentPhase => _phase;

  // ============================================================
  // START / STOP
  // ============================================================

  void start(String userId) {
    if (_disposed) {
      throw StateError('SyncEngine sudah di-dispose.');
    }

    final normalizedUserId = userId.trim();

    if (normalizedUserId.isEmpty) {
      throw ArgumentError('User ID tidak boleh kosong.');
    }

    final accountChanged = _userId != normalizedUserId;

    if (accountChanged) {
      _debounce?.cancel();
      _debounce = null;

      _resetRetry();
      _syncRequested = false;
    }

    _userId = normalizedUserId;

    _connSub?.cancel();

    _connSub = _connectivity.onConnectivityChanged.listen(
      (results) {
        if (_userId == null || _disposed) return;

        final isConnected = results.any(
          (result) => result != ConnectivityResult.none,
        );

        if (isConnected) {
          _resetRetry();
          requestSync();
        } else {
          _setPhase(SyncPhase.offline);
        }
      },
      onError: (_) {
        if (_userId == null || _disposed) return;

        _setPhase(SyncPhase.error);
        _scheduleRetry();
      },
    );

    requestSync();
  }

  void stop() {
    _debounce?.cancel();
    _debounce = null;

    _resetRetry();

    _connSub?.cancel();
    _connSub = null;

    _userId = null;
    _syncRequested = false;

    if (!_running) {
      _setPhase(SyncPhase.idle);
    }
  }

  // ============================================================
  // REQUEST SYNC
  // ============================================================

  void requestSync() {
    if (_userId == null || _disposed) return;

    _debounce?.cancel();

    _debounce = Timer(_syncDebounce, () {
      if (!_disposed) {
        unawaited(syncNow());
      }
    });
  }

  // ============================================================
  // AUTOMATIC RETRY
  // ============================================================

  void _scheduleRetry() {
    if (_userId == null || _disposed) return;

    if (_retryTimer?.isActive ?? false) return;

    final exponent = _retryAttempt.clamp(0, 8).toInt();
    final multiplier = 1 << exponent;

    final delayMilliseconds = (_initialRetryDelay.inMilliseconds * multiplier)
        .clamp(_initialRetryDelay.inMilliseconds, _maxRetryDelay.inMilliseconds)
        .toInt();

    _retryAttempt++;

    _retryTimer = Timer(Duration(milliseconds: delayMilliseconds), () {
      _retryTimer = null;

      if (_userId != null && !_disposed) {
        requestSync();
      }
    });
  }

  void _resetRetry() {
    _retryTimer?.cancel();
    _retryTimer = null;
    _retryAttempt = 0;
  }

  // ============================================================
  // SYNC CONTROLLER
  // ============================================================

  Future<void> syncNow() async {
    if (_userId == null || _disposed) return;

    if (_running) {
      _syncRequested = true;
      return;
    }

    _running = true;

    try {
      do {
        _syncRequested = false;

        final uid = _userId;

        if (uid == null || _disposed) break;

        final results = await _connectivity.checkConnectivity();

        if (_userId != uid) {
          _syncRequested = true;
          continue;
        }

        final isOffline = results.every(
          (result) => result == ConnectivityResult.none,
        );

        if (isOffline) {
          _setPhase(SyncPhase.offline);
          break;
        }

        _setPhase(SyncPhase.syncing);

        // PUSH: LOCAL DATABASE -> FIRESTORE
        final pushHadFailure = await _push(uid);

        if (_userId != uid) {
          _syncRequested = true;
          continue;
        }

        // PULL: FIRESTORE -> LOCAL DATABASE
        await _pull(uid);

        if (_userId != uid) {
          _syncRequested = true;
          continue;
        }

        if (pushHadFailure) {
          _scheduleRetry();
          _syncRequested = false;
          break;
        }

        _resetRetry();
      } while (_syncRequested && _userId != null && !_disposed);

      if (_userId == null || _disposed) {
        _setPhase(SyncPhase.idle);
      } else if (_phase == SyncPhase.syncing) {
        _setPhase(SyncPhase.idle);
      }
    } catch (e) {
      if (!_disposed) {
        _setPhase(SyncPhase.error);
        _scheduleRetry();
      }
    } finally {
      _running = false;

      if (_syncRequested && _userId != null && !_disposed) {
        requestSync();
      }
    }
  }

  // ============================================================
  // VALIDATE OUTBOX PAYLOAD
  // ============================================================

  Map<String, dynamic> _validatePayload(SyncOutboxRow item) {
    if (!_allowedOperations.contains(item.operation)) {
      throw FormatException('Operasi Outbox tidak valid: ${item.operation}');
    }

    final decoded = jsonDecode(item.payloadJson);

    if (decoded is! Map) {
      throw const FormatException('Payload Outbox bukan objek JSON.');
    }

    final payload = Map<String, dynamic>.from(decoded);

    final payloadId = payload['id'];

    if (payloadId != null && payloadId.toString() != item.entityId) {
      throw FormatException(
        'ID payload tidak cocok dengan ID Outbox: ${item.entityId}',
      );
    }

    payload['id'] = item.entityId;

    if (item.operation == SyncOps.delete) {
      if (payload['deletedAt'] == null) {
        throw const FormatException('Operasi delete harus memiliki deletedAt.');
      }

      if (payload['updatedAt'] == null) {
        throw const FormatException('Operasi delete harus memiliki updatedAt.');
      }

      if (_parseDateTime(payload['deletedAt']) == null) {
        throw const FormatException('Format deletedAt tidak valid.');
      }

      if (_parseDateTime(payload['updatedAt']) == null) {
        throw const FormatException('Format updatedAt tidak valid.');
      }
    }

    return payload;
  }

  // ============================================================
  // PUSH: LOCAL DATABASE -> FIRESTORE
  // ============================================================

  Future<bool> _push(String uid) async {
    final pending = await _outbox.pending(uid);

    if (pending.isEmpty) return false;

    var hadFailure = false;

    for (var i = 0; i < pending.length; i += _pushChunkSize) {
      if (_userId != uid || _disposed) break;

      final slice = pending.skip(i).take(_pushChunkSize).toList();

      for (final item in slice) {
        if (_userId != uid || _disposed) break;

        try {
          // 1. Validasi payload
          final payload = _validatePayload(item);

          // 2. Tentukan dokumen Firestore
          final ref = _docRef(uid, item.entityType, item.entityId);

          // 3. Kirim hanya satu dokumen
          // Operasi delete tetap menggunakan soft delete.
          await ref.set(payload, SetOptions(merge: true));

          // 4. Hapus Outbox setelah Firestore berhasil menerima data
          await _outbox.remove(item.id);

          // 5. Tandai data lokal sebagai synced
          await _markLocalSynced(uid, item.entityType, item.entityId);
        } catch (e) {
          hadFailure = true;

          // Simpan informasi kegagalan agar bisa dicoba kembali.
          await _outbox.markAttempt(item.id, e.toString());

          // Jangan hentikan seluruh proses.
          // Dokumen berikutnya tetap dicoba.
          continue;
        }
      }
    }

    // Perbarui waktu push hanya jika semua dokumen berhasil.
    if (!hadFailure && _userId == uid && !_disposed) {
      await _setMeta(uid, SyncMetaKeys.lastPushAt, DateTime.now().toUtc());
    }

    return hadFailure;
  }

  // ============================================================
  // PULL: FIRESTORE -> LOCAL DATABASE
  // ============================================================

  Future<void> _pull(String uid) async {
    for (final type in EntityTypes.all) {
      if (_userId != uid || _disposed) return;

      final checkpointKey = SyncMetaKeys.lastPulledAtFor(type);

      final lastPulled = await _getMeta(uid, checkpointKey);

      final since = lastPulled != null ? DateTime.tryParse(lastPulled) : null;

      final querySince = since?.subtract(_pullOverlap);

      var newest = since;
      var hasPendingConflict = false;

      Query<Map<String, dynamic>> query = _collection(
        uid,
        type,
      ).orderBy('updatedAt');

      if (querySince != null) {
        query = query.where(
          'updatedAt',
          isGreaterThan: querySince.toIso8601String(),
        );
      }

      DocumentSnapshot<Map<String, dynamic>>? lastDocument;

      while (true) {
        if (_userId != uid || _disposed) return;

        var pageQuery = query.limit(_pullPageSize);

        if (lastDocument != null) {
          pageQuery = pageQuery.startAfterDocument(lastDocument);
        }

        final snapshot = await pageQuery.get();

        if (_userId != uid || _disposed) return;

        if (snapshot.docs.isEmpty) break;

        for (final doc in snapshot.docs) {
          if (_userId != uid || _disposed) return;

          final data = Map<String, dynamic>.from(doc.data());

          data['id'] ??= doc.id;

          final updatedAt = _parseDateTime(data['updatedAt']);

          if (updatedAt != null &&
              (newest == null || updatedAt.isAfter(newest))) {
            newest = updatedAt;
          }

          final applied = await _applyRemoteSafely(uid, type, doc.id, data);

          if (!applied) {
            hasPendingConflict = true;
          }
        }

        lastDocument = snapshot.docs.last;

        if (snapshot.docs.length < _pullPageSize) {
          break;
        }
      }

      if (_userId != uid || _disposed) return;

      // Jangan majukan checkpoint jika ada konflik lokal.
      if (hasPendingConflict) continue;

      if (newest != null && (since == null || newest.isAfter(since))) {
        await _setMeta(uid, checkpointKey, newest);
      }
    }
  }

  // ============================================================
  // DATE PARSER
  // ============================================================

  DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) {
      return value.toUtc();
    }

    if (value is Timestamp) {
      return value.toDate().toUtc();
    }

    if (value is String) {
      return DateTime.tryParse(value)?.toUtc();
    }

    return null;
  }

  // ============================================================
  // APPLY REMOTE SAFELY
  // ============================================================

  Future<bool> _applyRemoteSafely(
    String uid,
    String type,
    String documentId,
    Map<String, dynamic> data,
  ) async {
    final id = data['id'] as String? ?? documentId;

    if (id.isEmpty) return true;

    if (_userId != uid || _disposed) return false;

    return _db.transaction(() async {
      final pending =
          await (_db.select(_db.syncOutbox)..where(
                (t) =>
                    t.userId.equals(uid) &
                    t.entityType.equals(type) &
                    t.entityId.equals(id),
              ))
              .getSingleOrNull();

      if (pending != null) return false;

      data['id'] = id;

      await _applyRemote(uid, type, data);

      return true;
    });
  }

  // ============================================================
  // APPLY REMOTE DATA
  // ============================================================

  Future<void> _applyRemote(
    String uid,
    String type,
    Map<String, dynamic> data,
  ) async {
    final id = data['id'] as String?;

    if (id == null || id.isEmpty) return;

    final updatedAt =
        _parseDateTime(data['updatedAt']) ?? DateTime.now().toUtc();

    final deletedAt = _parseDateTime(data['deletedAt']);

    switch (type) {
      case EntityTypes.medications:
        await _db
            .into(_db.medications)
            .insertOnConflictUpdate(
              MedicationsCompanion.insert(
                id: id,
                userId: uid,
                name: data['name'] as String? ?? '',
                dose: data['dose'] as String? ?? '',
                condition: data['condition'] as String? ?? '',
                refills: (data['refills'] as num?)?.toInt() ?? 0,
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.reminders:
        await _db
            .into(_db.reminders)
            .insertOnConflictUpdate(
              RemindersCompanion.insert(
                id: id,
                userId: uid,
                medicationName: data['medicationName'] as String? ?? '',
                hour: (data['hour'] as num?)?.toInt() ?? 0,
                minute: (data['minute'] as num?)?.toInt() ?? 0,
                days: data['days'] as String? ?? '[]',
                enabled: Value(data['enabled'] as bool? ?? true),
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.journalEntries:
        await _db
            .into(_db.journalEntries)
            .insertOnConflictUpdate(
              JournalEntriesCompanion.insert(
                id: id,
                userId: uid,
                type: data['type'] as String? ?? '',
                date: data['date'] as String? ?? '',
                facility: data['facility'] as String? ?? '',
                title: data['title'] as String? ?? '',
                person: data['person'] as String? ?? '',
                note: data['note'] as String? ?? '',
                tags: data['tags'] as String? ?? '[]',
                iconCodePoint: (data['iconCodePoint'] as num?)?.toInt() ?? 0,
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.documents:
        await _db
            .into(_db.documents)
            .insertOnConflictUpdate(
              DocumentsCompanion.insert(
                id: id,
                userId: uid,
                iconCodePoint: (data['iconCodePoint'] as num?)?.toInt() ?? 0,
                name: data['name'] as String? ?? '',
                source: data['source'] as String? ?? '',
                ocrText: Value(data['ocrText'] as String?),
                storagePath: Value(data['storagePath'] as String?),
                downloadUrl: Value(data['downloadUrl'] as String?),
                mimeType: Value(data['mimeType'] as String?),
                sizeBytes: Value((data['sizeBytes'] as num?)?.toInt()),
                createdAt: Value(_parseDateTime(data['createdAt'])),
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.caregivers:
        await _db
            .into(_db.caregivers)
            .insertOnConflictUpdate(
              CaregiversCompanion.insert(
                id: id,
                userId: uid,
                name: data['name'] as String? ?? '',
                relation: data['relation'] as String? ?? '',
                phone: data['phone'] as String? ?? '',
                role: data['role'] as String? ?? 'viewOnly',
                notificationsEnabled: Value(
                  data['notificationsEnabled'] as bool? ?? true,
                ),
                status: Value(data['status'] as String? ?? 'pending'),
                invitedAt: Value(_parseDateTime(data['invitedAt'])),
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.profile:
        await _db
            .into(_db.userProfiles)
            .insertOnConflictUpdate(
              UserProfilesCompanion.insert(
                id: id,
                userId: uid,
                name: data['name'] as String? ?? '',
                initials: data['initials'] as String? ?? '',
                phone: Value(data['phone'] as String? ?? '—'),
                age: (data['age'] as num?)?.toInt() ?? 0,
                bloodType: data['bloodType'] as String? ?? '',
                height: data['height'] as String? ?? '',
                patientId: data['patientId'] as String? ?? '',
                hba1c: data['hba1c'] as String? ?? '',
                bpAvg: data['bpAvg'] as String? ?? '',
                weight: data['weight'] as String? ?? '',
                allergies: data['allergies'] as String? ?? '[]',
                emergencyName: data['emergencyName'] as String? ?? '',
                emergencyRelation: data['emergencyRelation'] as String? ?? '',
                emergencyPhone: data['emergencyPhone'] as String? ?? '',
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.metricPoints:
        await _db
            .into(_db.metricPoints)
            .insertOnConflictUpdate(
              MetricPointsCompanion.insert(
                id: id,
                userId: uid,
                seriesKey: data['seriesKey'] as String? ?? '',
                label: data['label'] as String? ?? '',
                unit: data['unit'] as String? ?? '',
                date: _parseDateTime(data['date']) ?? updatedAt,
                value: (data['value'] as num?)?.toDouble() ?? 0,
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.shareTokens:
        await _db
            .into(_db.shareTokens)
            .insertOnConflictUpdate(
              ShareTokensCompanion.insert(
                id: id,
                userId: uid,
                token: data['token'] as String? ?? '',
                doctorName: data['doctorName'] as String? ?? '',
                expiresAt: _parseDateTime(data['expiresAt']) ?? updatedAt,
                redeemed: Value(data['redeemed'] as bool? ?? false),
                redeemedAt: Value(_parseDateTime(data['redeemedAt'])),
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.emergencyAccess:
        await _db
            .into(_db.emergencyAccessCodes)
            .insertOnConflictUpdate(
              EmergencyAccessCodesCompanion.insert(
                id: id,
                userId: uid,
                code: data['code'] as String? ?? '',
                expiresAt: _parseDateTime(data['expiresAt']) ?? updatedAt,
                scope: data['scope'] as String? ?? 'summary',
                redeemed: Value(data['redeemed'] as bool? ?? false),
                redeemedAt: Value(_parseDateTime(data['redeemedAt'])),
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.appointments:
        await _db
            .into(_db.appointments)
            .insertOnConflictUpdate(
              AppointmentsCompanion.insert(
                id: id,
                userId: uid,
                title: data['title'] as String? ?? '',
                facility: data['facility'] as String? ?? '',
                doctor: data['doctor'] as String? ?? '',
                date: _parseDateTime(data['date']) ?? updatedAt,
                note: data['note'] as String? ?? '',
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      case EntityTypes.dailyActivities:
        await _db
            .into(_db.dailyActivities)
            .insertOnConflictUpdate(
              DailyActivitiesCompanion.insert(
                id: id,
                userId: uid,
                title: data['title'] as String? ?? '',
                category: data['category'] as String? ?? '',
                date: _parseDateTime(data['date']) ?? updatedAt,
                hour: (data['hour'] as num?)?.toInt() ?? 0,
                minute: (data['minute'] as num?)?.toInt() ?? 0,
                note: data['note'] as String? ?? '',
                isCompleted: Value(data['isCompleted'] as bool? ?? false),
                updatedAt: updatedAt,
                syncStatus: const Value(SyncStatuses.synced),
                deletedAt: Value(deletedAt),
              ),
            );

      default:
        break;
    }
  }

  // ============================================================
  // MARK LOCAL DATA AS SYNCED
  // ============================================================

  Future<void> _markLocalSynced(
    String uid,
    String type,
    String entityId,
  ) async {
    await _db.transaction(() async {
      final pending =
          await (_db.select(_db.syncOutbox)..where(
                (t) =>
                    t.userId.equals(uid) &
                    t.entityType.equals(type) &
                    t.entityId.equals(entityId),
              ))
              .getSingleOrNull();

      if (pending != null) return;

      switch (type) {
        case EntityTypes.medications:
          await (_db.update(
            _db.medications,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const MedicationsCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.reminders:
          await (_db.update(
            _db.reminders,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const RemindersCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.journalEntries:
          await (_db.update(
            _db.journalEntries,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const JournalEntriesCompanion(
              syncStatus: Value(SyncStatuses.synced),
            ),
          );

        case EntityTypes.documents:
          await (_db.update(
            _db.documents,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const DocumentsCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.caregivers:
          await (_db.update(
            _db.caregivers,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const CaregiversCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.profile:
          await (_db.update(
            _db.userProfiles,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const UserProfilesCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.metricPoints:
          await (_db.update(
            _db.metricPoints,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const MetricPointsCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.shareTokens:
          await (_db.update(
            _db.shareTokens,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const ShareTokensCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.emergencyAccess:
          await (_db.update(
            _db.emergencyAccessCodes,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const EmergencyAccessCodesCompanion(
              syncStatus: Value(SyncStatuses.synced),
            ),
          );

        case EntityTypes.appointments:
          await (_db.update(
            _db.appointments,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const AppointmentsCompanion(syncStatus: Value(SyncStatuses.synced)),
          );

        case EntityTypes.dailyActivities:
          await (_db.update(
            _db.dailyActivities,
          )..where((t) => t.id.equals(entityId) & t.userId.equals(uid))).write(
            const DailyActivitiesCompanion(
              syncStatus: Value(SyncStatuses.synced),
            ),
          );

        case EntityTypes.users:
          // Registry pengguna hanya disimpan di Firestore.
          break;

        default:
          break;
      }
    });
  }

  // ============================================================
  // FIRESTORE REFERENCES
  // ============================================================

  CollectionReference<Map<String, dynamic>> _collection(
    String uid,
    String type,
  ) {
    if (type == EntityTypes.users) {
      return _fs.collection(EntityTypes.users);
    }

    return _fs.collection('users').doc(uid).collection(type);
  }

  DocumentReference<Map<String, dynamic>> _docRef(
    String uid,
    String type,
    String id,
  ) {
    if (type == EntityTypes.users) {
      return _fs.collection(EntityTypes.users).doc(id);
    }

    return _collection(uid, type).doc(id);
  }

  // ============================================================
  // SYNC METADATA
  // ============================================================

  Future<String?> _getMeta(String uid, String key) async {
    final row =
        await (_db.select(_db.syncMeta)
              ..where((t) => t.userId.equals(uid) & t.key.equals(key)))
            .getSingleOrNull();

    return row?.value;
  }

  Future<void> _setMeta(String uid, String key, DateTime value) async {
    await _db
        .into(_db.syncMeta)
        .insertOnConflictUpdate(
          SyncMetaCompanion.insert(
            key: key,
            userId: uid,
            value: value.toUtc().toIso8601String(),
          ),
        );
  }

  // ============================================================
  // SYNC STATUS
  // ============================================================

  void _setPhase(SyncPhase phase) {
    _phase = phase;

    if (!_phaseController.isClosed) {
      _phaseController.add(phase);
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  Future<void> dispose() async {
    if (_disposed) return;

    stop();

    _disposed = true;

    await _phaseController.close();
  }
}
