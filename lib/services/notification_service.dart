
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
  FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const int _testNotificationId = 900001;

  static const AndroidNotificationChannel _channel =
  AndroidNotificationChannel(
    'flowtime_medication_reminders',
    'Pengingat Obat FlowTime',
    description: 'Notifikasi untuk jadwal obat dan vitamin.',
    importance: Importance.max,
  );

  Future<void> initialize() async {
    if (_initialized || kIsWeb) return;

    tz_data.initializeTimeZones();

    try {
      final timezoneInfo = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timezoneInfo.identifier));
    } catch (error) {
      debugPrint('Gagal membaca zona waktu perangkat: $error');
      tz.setLocalLocation(tz.getLocation('UTC'));
    }

    const initializationSettings = InitializationSettings(
      android: AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(),
    );

    await _plugin.initialize(settings: initializationSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(_channel);

    _initialized = true;
  }

  Future<bool> requestNotificationPermission() async {
    if (kIsWeb) return false;

    await initialize();

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    if (androidPlugin != null) {
      return await androidPlugin.requestNotificationsPermission() ?? false;
    }

    final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();

    if (iosPlugin != null) {
      return await iosPlugin.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      ) ??
          false;
    }

    return false;
  }

  Future<bool> requestExactAlarmPermission() async {
    if (kIsWeb) return false;

    await initialize();

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    return await androidPlugin?.requestExactAlarmsPermission() ?? false;
  }

  NotificationDetails get _notificationDetails => NotificationDetails(
    android: AndroidNotificationDetails(
      _channel.id,
      _channel.name,
      channelDescription: _channel.description,
      importance: Importance.max,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    ),
    iOS: const DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    ),
  );

  void _validateTime(int hour, int minute) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw ArgumentError('Jam atau menit pengingat tidak valid.');
    }
  }

  // ID stabil untuk setiap pengingat dan hari.
  int _notificationId(String reminderId, int dayIndex) {
    int hash = 0x811C9DC5;

    for (final int codeUnit in '$reminderId:$dayIndex'.codeUnits) {
      hash = ((hash ^ codeUnit) * 0x01000193) & 0x7fffffff;
    }

    if (hash == _testNotificationId) {
      hash = 900002;
    }

    return hash;
  }

  Future<void> scheduleDaily({
    required int id,
    required String medicationName,
    required int hour,
    required int minute,
  }) async {
    if (kIsWeb) return;

    await initialize();
    _validateTime(hour, minute);

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

    tz.TZDateTime scheduledDate = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      hour,
      minute,
    );

    if (!scheduledDate.isAfter(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }

    await _plugin.zonedSchedule(
      id: id,
      title: 'Waktunya minum obat',
      body: 'Jangan lupa minum $medicationName sesuai petunjuk.',
      scheduledDate: scheduledDate,
      notificationDetails: _notificationDetails,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  /// Menjadwalkan pengingat sesuai hari yang dipilih.
  ///
  /// days[0] = Senin
  /// days[1] = Selasa
  /// days[2] = Rabu
  /// days[3] = Kamis
  /// days[4] = Jumat
  /// days[5] = Sabtu
  /// days[6] = Minggu
  Future<void> scheduleReminder({
    required String reminderId,
    required String medicationName,
    required int hour,
    required int minute,
    required List<bool> days,
  }) async {
    if (kIsWeb) return;

    await initialize();
    _validateTime(hour, minute);

    if (days.length != 7) {
      throw ArgumentError('Pilihan hari harus terdiri dari 7 nilai.');
    }

    if (!days.any((bool selected) => selected)) {
      throw ArgumentError('Pilih minimal satu hari pengingat.');
    }

    // Hapus jadwal sebelumnya jika pengingat diperbarui.
    await cancelReminder(reminderId);

    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);

    for (int dayIndex = 0; dayIndex < 7; dayIndex++) {
      if (!days[dayIndex]) continue;

      // DateTime.weekday: Senin = 1 sampai Minggu = 7.
      final targetWeekday = dayIndex + 1;

      final int daysUntilTarget =
      ((targetWeekday - now.weekday + 7) % 7).toInt();

      final tz.TZDateTime baseDate = tz.TZDateTime(
        tz.local,
        now.year,
        now.month,
        now.day,
        hour,
        minute,
      );

      tz.TZDateTime scheduledDate = baseDate.add(
        Duration(days: daysUntilTarget),
      );

      // Jika jadwal hari ini sudah lewat, ulangi minggu depan.
      if (!scheduledDate.isAfter(now)) {
        scheduledDate = scheduledDate.add(const Duration(days: 7));
      }

      await _plugin.zonedSchedule(
        id: _notificationId(reminderId, dayIndex),
        title: 'Waktunya minum obat',
        body: 'Jangan lupa minum $medicationName sesuai petunjuk.',
        scheduledDate: scheduledDate,
        notificationDetails: _notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      );
    }
  }

  /// Membatalkan semua jadwal untuk satu pengingat.
  Future<void> cancelReminder(String reminderId) async {
    if (kIsWeb) return;

    await initialize();

    for (int dayIndex = 0; dayIndex < 7; dayIndex++) {
      await _plugin.cancel(
        id: _notificationId(reminderId, dayIndex),
      );
    }
  }

  Future<void> showTestNotification() async {
    if (kIsWeb) return;

    await initialize();

    await _plugin.show(
      id: _testNotificationId,
      title: 'FlowTime',
      body: 'Notifikasi uji coba berhasil dipanggil.',
      notificationDetails: _notificationDetails,
    );
  }

  Future<void> cancel(int id) async {
    if (kIsWeb) return;

    await initialize();
    await _plugin.cancel(id: id);
  }

  Future<void> cancelAll() async {
    if (kIsWeb) return;

    await initialize();
    await _plugin.cancelAll();
  }
}
