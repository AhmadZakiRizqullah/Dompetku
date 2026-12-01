import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const int _dailyReminderId = 1001;
  static const String _dailyChannelId = 'daily_reminder_channel';

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  String get localTimeZoneLabel {
    final now = DateTime.now();
    if (now.timeZoneOffset.inMinutes % 60 == 0) {
      switch (now.timeZoneOffset.inHours) {
        case 7:
          return 'WIB';
        case 8:
          return 'WITA';
        case 9:
          return 'WIT';
      }
    }
    return now.timeZoneName;
  }

  String _resolveLocalTimeZoneName() {
    final now = DateTime.now();
    if (tz.timeZoneDatabase.locations.containsKey(now.timeZoneName)) {
      return now.timeZoneName;
    }

    const indonesiaZones = <int, String>{
      7: 'Asia/Jakarta',
      8: 'Asia/Makassar',
      9: 'Asia/Jayapura',
    };
    final offset = now.timeZoneOffset;
    if (offset.inMinutes % 60 == 0) {
      final zone = indonesiaZones[offset.inHours];
      if (zone != null) return zone;
    }

    for (final entry in tz.timeZoneDatabase.locations.entries) {
      if (entry.value.currentTimeZone.offset == offset) {
        return entry.key;
      }
    }
    return 'Asia/Jakarta';
  }

  Future<void> init() async {
    if (_isInitialized) return;

    tz.initializeTimeZones();
    final timeZoneName = _resolveLocalTimeZoneName();
    try {
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (e) {
      debugPrint('Failed to set local timezone ($timeZoneName): $e');
    }

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const initSettings = InitializationSettings(
      android: androidSettings,
    );

    await _notificationsPlugin.initialize(
      settings: initSettings,
    );

    _isInitialized = true;
  }

  Future<bool> requestPermission() async {
    await init();
    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;

    final granted = await android.requestNotificationsPermission();
    return granted ?? (await android.areNotificationsEnabled()) ?? false;
  }

  Future<bool> requestExactAlarmPermissionIfNeeded() async {
    await init();
    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (android == null) return true;

    final canExact = await android.canScheduleExactNotifications() ?? false;
    if (canExact) return true;

    return await android.requestExactAlarmsPermission() ?? false;
  }

  tz.TZDateTime _nextInstanceOfTime(int hour, int minute) {
    final now = tz.TZDateTime.now(tz.local);
    var scheduledDate =
        tz.TZDateTime(tz.local, now.year, now.month, now.day, hour, minute);
    if (scheduledDate.isBefore(now)) {
      scheduledDate = scheduledDate.add(const Duration(days: 1));
    }
    return scheduledDate;
  }

  Future<void> scheduleDailyReminder({
    required int hour,
    required int minute,
  }) async {
    await init();
    await _notificationsPlugin.cancel(id: _dailyReminderId);

    const androidDetails = AndroidNotificationDetails(
      _dailyChannelId,
      'Pengingat Harian',
      channelDescription:
          'Pengingat harian untuk mencatat transaksi keuangan di Dompetku',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const notificationDetails = NotificationDetails(android: androidDetails);

    final android = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    final canExact = await android?.canScheduleExactNotifications() ?? false;
    final preferredMode = canExact
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;
    final scheduledDate = _nextInstanceOfTime(hour, minute);

    Future<void> scheduleWithMode(AndroidScheduleMode mode) =>
        _notificationsPlugin.zonedSchedule(
          id: _dailyReminderId,
          title: 'Yuk, Catat Keuanganmu! 📝',
          body:
              'Sudah mencatat pengeluaran dan pemasukan hari ini di Dompetku?',
          scheduledDate: scheduledDate,
          notificationDetails: notificationDetails,
          androidScheduleMode: mode,
          matchDateTimeComponents: DateTimeComponents.time,
        );

    try {
      await scheduleWithMode(preferredMode);
    } on PlatformException catch (e) {
      // Fall back to inexact mode if exact alarm permission is revoked mid-call.
      if (e.code == 'exact_alarms_not_permitted' &&
          preferredMode == AndroidScheduleMode.exactAllowWhileIdle) {
        await scheduleWithMode(AndroidScheduleMode.inexactAllowWhileIdle);
      } else {
        rethrow;
      }
    }
  }

  Future<void> cancelDailyReminder() async {
    await _notificationsPlugin.cancel(id: _dailyReminderId);
  }

  Future<void> showTestNotification() async {
    await init();
    const androidDetails = AndroidNotificationDetails(
      'test_channel',
      'Notifikasi Pengujian',
      channelDescription: 'Pengujian notifikasi Dompetku',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );

    await _notificationsPlugin.show(
      id: 9999,
      title: 'Pengingat Dompetku Aktif! ✨',
      body: 'Notifikasi pengingat harian berhasil diatur. Catat terus keuanganmu ya!',
      notificationDetails: const NotificationDetails(android: androidDetails),
    );
  }
}
