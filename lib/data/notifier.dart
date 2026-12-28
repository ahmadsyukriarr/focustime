import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import 'package:vibration/vibration.dart';

/// Alerts on the phone. Android shows a scheduled alert at the right time even
/// when the app is closed or the screen is locked.
abstract class Notifier {
  Future<bool> askPermission();
  Future<void> schedule(
    int id,
    DateTime at,
    String title,
    String body, {
    required bool vibrate,
  });

  /// A silent notification that counts down while a flight is in the air.
  Future<void> showCountdown(
    int id,
    DateTime endsAt,
    String title,
    String body,
  );
  Future<void> cancel(int id);
  Future<void> cancelAll();
  Future<void> buzz();
}

/// Fixed ids, so that a new alert replaces the old one of the same kind.
class AlertIds {
  static const landing = 1;
  static const countdown = 2;
  static const layoverEnd = 3;
  static const nudge = 40; // 40 to 46, one for each of the next 7 days
  static int due(String taskId) =>
      1000 + taskId.codeUnits.fold(7, (h, c) => (h * 31 + c) & 0xFFFFFF);
}

class LocalNotifier implements Notifier {
  final _plugin = FlutterLocalNotificationsPlugin();

  Future<void> init() async {
    tzdata.initializeTimeZones();
    try {
      final zone = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(zone.identifier));
    } catch (_) {
      tz.setLocalLocation(tz.getLocation('Asia/Kuala_Lumpur'));
    }
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
      ),
    );
  }

  AndroidFlutterLocalNotificationsPlugin? get _android => _plugin
      .resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin
      >();

  @override
  Future<bool> askPermission() async =>
      await _android?.requestNotificationsPermission() ?? false;

  // An Android channel fixes its vibration when it is first created, so there
  // is one channel with vibration and one without.
  NotificationDetails _alert(bool vibrate) => NotificationDetails(
    android: AndroidNotificationDetails(
      vibrate ? 'alerts' : 'alerts_still',
      vibrate ? 'Alerts' : 'Alerts without vibration',
      importance: Importance.max,
      priority: Priority.high,
      category: AndroidNotificationCategory.alarm,
      visibility: NotificationVisibility.public,
      enableVibration: vibrate,
      vibrationPattern: vibrate ? Int64List.fromList([0, 400, 200, 400]) : null,
    ),
  );

  @override
  Future<void> schedule(
    int id,
    DateTime at,
    String title,
    String body, {
    required bool vibrate,
  }) async {
    if (!at.isAfter(DateTime.now())) return;
    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(at, tz.local),
      notificationDetails: _alert(vibrate),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
    );
  }

  @override
  Future<void> showCountdown(
    int id,
    DateTime endsAt,
    String title,
    String body,
  ) async {
    final left = endsAt.difference(DateTime.now()).inMilliseconds;
    if (left <= 0) return;
    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'countdown',
          'Countdown',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          onlyAlertOnce: true,
          usesChronometer: true,
          chronometerCountDown: true,
          when: endsAt.millisecondsSinceEpoch,
          timeoutAfter: left, // disappears by itself on landing
          visibility: NotificationVisibility.public,
        ),
      ),
    );
  }

  @override
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  @override
  Future<void> cancelAll() => _plugin.cancelAll();

  @override
  Future<void> buzz() async {
    if (await Vibration.hasVibrator()) {
      await Vibration.vibrate(pattern: [0, 400, 200, 400]);
    }
  }
}
