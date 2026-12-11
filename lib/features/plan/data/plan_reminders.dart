import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import 'plan_models.dart';

/// One weekly reminder: on [weekday] (0 = Monday) at [time].
class ReminderSlot {
  const ReminderSlot({required this.id, required this.weekday, required this.time, required this.body});

  final int id;
  final int weekday;
  final ReminderTime time;
  final String body;

  @override
  bool operator ==(Object other) =>
      other is ReminderSlot && other.id == id && other.weekday == weekday && other.time == time && other.body == body;

  @override
  int get hashCode => Object.hash(id, weekday, time, body);

  @override
  String toString() => '${weekdayShort[weekday]} $time "$body"';
}

abstract final class PlanReminderRules {
  static const title = 'Qualia';

  /// Notification ids 700–706, one per weekday.
  static const firstId = 700;

  /// A reminder on each plan day at the chosen time; none when off.
  static List<ReminderSlot> slots(Plan plan) => [
        if (plan.remindersOn)
          for (final d in plan.days)
            if (d.active && d.activities.isNotEmpty)
              ReminderSlot(
                id: firstId + d.weekday,
                weekday: d.weekday,
                time: plan.reminder,
                body: 'Your ${d.minutes} minutes of calm is ready',
              ),
      ];

  /// The next [weekday] at [time] strictly after [now] (local wall clock).
  static DateTime next(DateTime now, int weekday, ReminderTime time) {
    var d = DateTime(now.year, now.month, now.day, time.hour, time.minute);
    var i = 0;
    while (weekdayOf(d) != weekday || !d.isAfter(now)) {
      i++;
      d = DateTime(now.year, now.month, now.day + i, time.hour, time.minute);
    }
    return d;
  }
}

/// Schedules the plan's local notifications. Faked in tests.
abstract interface class PlanReminders {
  /// Asks to show notifications (only when the user turns reminders on).
  Future<bool> requestPermission();

  /// Replaces every plan reminder with [slots].
  Future<void> schedule(List<ReminderSlot> slots);

  /// Fires when the user taps a reminder (the app opens My plan).
  Stream<void> get opened;

  /// True once if the app was launched by tapping a reminder.
  bool takeLaunchedFromReminder();
}

/// Default when nothing is set up (widget tests): does nothing.
class NoPlanReminders implements PlanReminders {
  const NoPlanReminders();

  @override
  Future<bool> requestPermission() async => false;
  @override
  Future<void> schedule(List<ReminderSlot> slots) async {}
  @override
  Stream<void> get opened => const Stream.empty();
  @override
  bool takeLaunchedFromReminder() => false;
}

/// flutter_local_notifications: weekly, inexact (battery friendly) reminders
/// in the phone's time zone.
class LocalPlanReminders implements PlanReminders {
  LocalPlanReminders._(this._plugin);

  final FlutterLocalNotificationsPlugin _plugin;
  final _opened = StreamController<void>.broadcast();
  bool _launched = false;

  static const _payload = 'plan';
  static const _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'plan_reminders',
      'Plan reminders',
      channelDescription: 'A gentle nudge on your plan days',
    ),
    iOS: DarwinNotificationDetails(),
  );

  /// Sets up time zones and the plugin. Never asks for permission here.
  static Future<PlanReminders> start() async {
    try {
      tzdata.initializeTimeZones();
      try {
        final zone = await FlutterTimezone.getLocalTimezone();
        tz.setLocalLocation(tz.getLocation(zone.identifier));
      } catch (_) {
        // Unknown zone: stay on UTC rather than fail.
      }
      final plugin = FlutterLocalNotificationsPlugin();
      final r = LocalPlanReminders._(plugin);
      await plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestSoundPermission: false,
            requestBadgePermission: false,
          ),
        ),
        onDidReceiveNotificationResponse: (resp) {
          if (resp.payload == _payload) r._opened.add(null);
        },
      );
      final launch = await plugin.getNotificationAppLaunchDetails();
      r._launched = launch?.didNotificationLaunchApp == true &&
          launch?.notificationResponse?.payload == _payload;
      return r;
    } catch (e) {
      debugPrint('Plan reminders unavailable: $e');
      return const NoPlanReminders();
    }
  }

  @override
  Future<bool> requestPermission() async {
    final android =
        _plugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
    if (android != null) return await android.requestNotificationsPermission() ?? false;
    final ios = _plugin.resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>();
    if (ios != null) return await ios.requestPermissions(alert: true, sound: true) ?? false;
    return false;
  }

  @override
  Future<void> schedule(List<ReminderSlot> slots) async {
    for (var w = 0; w < 7; w++) {
      await _plugin.cancel(id: PlanReminderRules.firstId + w);
    }
    final now = tz.TZDateTime.now(tz.local);
    for (final s in slots) {
      final at = PlanReminderRules.next(now, s.weekday, s.time);
      await _plugin.zonedSchedule(
        id: s.id,
        title: PlanReminderRules.title,
        body: s.body,
        scheduledDate: tz.TZDateTime(tz.local, at.year, at.month, at.day, at.hour, at.minute),
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: _payload,
      );
    }
  }

  @override
  Stream<void> get opened => _opened.stream;

  @override
  bool takeLaunchedFromReminder() {
    final l = _launched;
    _launched = false;
    return l;
  }
}

/// Overridden in main() with [LocalPlanReminders.start].
final planRemindersProvider = Provider<PlanReminders>((ref) => const NoPlanReminders());
