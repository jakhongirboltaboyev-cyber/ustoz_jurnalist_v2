import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// Calendar-based times in the device's actual IANA timezone, not fixed UTC offsets.
List<({int id, tz.TZDateTime date})> practiceSchedule(
  DateTime start,
  List<int> minutes,
  DateTime now,
  tz.Location location,
) {
  if (minutes.length != 2 ||
      minutes[0] < 0 ||
      minutes[0] >= 720 ||
      minutes[1] < 720 ||
      minutes[1] >= 1440) {
    throw ArgumentError('AM/PM times');
  }
  final localStart = tz.TZDateTime.from(start, location);
  final result = <({int id, tz.TZDateTime date})>[];
  for (var day = 0; day < 30; day++) {
    for (var slot = 0; slot < 2; slot++) {
      final t = minutes[slot];
      final date = tz.TZDateTime(
        location,
        localStart.year,
        localStart.month,
        localStart.day + day,
        t ~/ 60,
        t % 60,
      );
      if (date.isAfter(now)) {
        result.add((id: 42000 + day * 2 + slot, date: date));
      }
    }
  }
  return result;
}

abstract interface class PracticeReminders {
  bool get available;
  Future<bool> request();
  Future<void> schedule(DateTime start, List<int> minutes, DateTime now);
  Future<void> cancel();
}

class DevicePracticeReminders implements PracticeReminders {
  final plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  @override
  bool get available =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);
  Future<void> _init() async {
    if (_ready) return;
    await plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_stat_notiqlik'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
    tzdata.initializeTimeZones();
    _ready = true;
  }

  @override
  Future<bool> request() async {
    if (!available) return false;
    await _init();
    if (defaultTargetPlatform == TargetPlatform.android) {
      return await plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.requestNotificationsPermission() ??
          false;
    }
    return await plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: false, sound: true) ??
        false;
  }

  @override
  Future<void> cancel() async {
    if (!available) return;
    await _init();
    for (var i = 0; i < 60; i++) {
      await plugin.cancel(id: 42000 + i);
    }
  }

  @override
  Future<void> schedule(DateTime start, List<int> minutes, DateTime now) async {
    if (!available) return;
    if (minutes.length != 2 ||
        minutes[0] >= 720 ||
        minutes[1] < 720 ||
        minutes.any((x) => x < 0 || x >= 1440)) {
      throw ArgumentError('AM/PM times');
    }
    await _init();
    final zone = await FlutterTimezone.getLocalTimezone();
    tz.setLocalLocation(tz.getLocation(zone.identifier));
    await cancel();
    // At most 60 one-shot reminders, below iOS's pending notification limit.
    for (final item in practiceSchedule(start, minutes, now, tz.local)) {
      await plugin.zonedSchedule(
        id: item.id,
        scheduledDate: item.date,
        title: 'Yana bir qadam.',
        body: 'Notiqlik mashqi uchun qulay vaqtingizmi?',
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'notiqlik_practice',
            'Notiqlik mashqlari',
            channelDescription: 'Ixtiyoriy ertalab va kechqurun eslatmalar',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
          iOS: DarwinNotificationDetails(),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      );
    }
  }
}

class NoPracticeReminders implements PracticeReminders {
  @override
  bool get available => false;
  @override
  Future<bool> request() async => false;
  @override
  Future<void> cancel() async {}
  @override
  Future<void> schedule(
    DateTime start,
    List<int> minutes,
    DateTime now,
  ) async {}
}
