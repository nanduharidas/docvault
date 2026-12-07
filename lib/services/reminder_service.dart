import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/document_item.dart';

/// Schedules and cancels offline expiry reminders using local notifications and timezone.
class ReminderService {
  ReminderService._();

  static final ReminderService instance = ReminderService._();

  static const String _channelId = 'docvault_expiry_reminders';
  static const String _channelName = 'Document Expiry Reminders';
  static const String _channelDescription =
      'Offline alerts before your saved documents expire.';

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    tz_data.initializeTimeZones();

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const initSettings = InitializationSettings(android: androidSettings);

    await _plugin.initialize(settings: initSettings);

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin != null) {
      await androidPlugin.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
    }

    _initialized = true;
  }

  Future<void> requestPermissions() async {
    await init();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidPlugin == null) return;

    try {
      await androidPlugin.requestNotificationsPermission();
    } catch (_) {
      // Ignore if OS rejects or already handled.
    }

    try {
      await androidPlugin.requestExactAlarmsPermission();
    } catch (_) {
      // Fallback to inexact scheduling remains available if denied.
    }
  }

  Future<void> scheduleReminder(DocumentItem item) async {
    final id = item.id;
    if (id == null) return;

    await init();
    await cancelReminder(id);

    final expiry = item.expiryDate;
    if (expiry == null) return;

    final now = tz.TZDateTime.now(tz.local);
    final expiryEndOfDay = tz.TZDateTime(
      tz.local,
      expiry.year,
      expiry.month,
      expiry.day,
      23,
      59,
    );
    if (expiryEndOfDay.isBefore(now)) {
      return;
    }

    final reminderDay = DateTime(expiry.year, expiry.month, expiry.day)
        .subtract(Duration(days: item.reminderDays));
    var scheduledAt = tz.TZDateTime(
      tz.local,
      reminderDay.year,
      reminderDay.month,
      reminderDay.day,
      9,
      0,
    );

    // If the 15/30-day window has already started, remind soon rather than dropping the alert.
    if (!scheduledAt.isAfter(now)) {
      scheduledAt = now.add(const Duration(minutes: 1));
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName,
        channelDescription: _channelDescription,
        importance: Importance.high,
        priority: Priority.high,
      ),
    );

    final body = item.refNumber != null && item.refNumber!.isNotEmpty
        ? '${item.docType} (${item.refNumber}) expires in ${item.reminderDays} days or less.'
        : '${item.docType} is approaching its expiry date.';

    try {
      await _plugin.zonedSchedule(
        id: id,
        title: '${item.title} expiring soon',
        body: body,
        scheduledDate: scheduledAt,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      );
    } catch (_) {
      await _plugin.zonedSchedule(
        id: id,
        title: '${item.title} expiring soon',
        body: body,
        scheduledDate: scheduledAt,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }

  Future<void> cancelReminder(int documentId) async {
    await init();
    await _plugin.cancel(id: documentId);
  }

  Future<void> cancelAllReminders() async {
    await init();
    await _plugin.cancelAll();
  }
}
