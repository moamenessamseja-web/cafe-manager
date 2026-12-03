import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../domain/notifications.dart';

/// Real Android notifications. Inexact "allow while idle" alarms: no special permission, may fire a few minutes late.
class PluginNotificationBackend implements NotificationBackend {
  PluginNotificationBackend._();

  static const _channelId = 'cafe_manager_weekly';
  static const _channelName = 'Weekly report - التقرير الأسبوعي';

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();

  static Future<PluginNotificationBackend> create() async {
    tzdata.initializeTimeZones();
    final backend = PluginNotificationBackend._();
    await backend._plugin.initialize(
      const InitializationSettings(android: AndroidInitializationSettings('@mipmap/ic_launcher')),
    );
    await backend._android?.createNotificationChannel(
      const AndroidNotificationChannel(
        _channelId,
        _channelName,
        description: 'تذكير أسبوعي بتقرير الكافيه',
        importance: Importance.high,
      ),
    );
    return backend;
  }

  AndroidFlutterLocalNotificationsPlugin? get _android =>
      _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();

  static const NotificationDetails _details = NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      importance: Importance.high,
      priority: Priority.high,
    ),
  );

  @override
  Future<bool> permissionGranted() async => await _android?.areNotificationsEnabled() ?? true;

  @override
  Future<bool> requestPermission() async => await _android?.requestNotificationsPermission() ?? true;

  @override
  Future<void> scheduleWeekly({
    required int id,
    required String title,
    required String body,
    required int weekday,
    required int hour,
    required int minute,
  }) {
    final cairo = tz.getLocation('Africa/Cairo');
    final now = tz.TZDateTime.now(cairo);
    var t = tz.TZDateTime(cairo, now.year, now.month, now.day, hour, minute);
    while (t.weekday != weekday || !t.isAfter(now)) {
      t = tz.TZDateTime(cairo, t.year, t.month, t.day + 1, hour, minute);
    }
    return _plugin.zonedSchedule(
      id,
      title,
      body,
      t,
      _details,
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id);
}
