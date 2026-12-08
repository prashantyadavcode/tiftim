import 'dart:io' show Platform;
import 'dart:ui' show Color, DartPluginRegistrant;

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../models.dart';
import 'repository.dart';

/// What a reminder notification refers to.
class ReminderTarget {
  final DateTime day;
  final Meal meal;
  const ReminderTarget(this.day, this.meal);
}

/// Called (in a background isolate) when the user presses "Took it" on a
/// reminder while the app is not in the foreground.
@pragma('vm:entry-point')
Future<void> onBackgroundNotificationResponse(
  NotificationResponse response,
) async {
  DartPluginRegistrant.ensureInitialized();
  if (response.actionId != NotificationService.actionTake) return;
  final target = NotificationService.parsePayload(response.payload);
  if (target == null) return;
  final repo = Repository();
  await repo.markTaken(target.day, target.meal);
  // Extend the rolling reminder window so it keeps going even if the app is
  // only ever used through notifications.
  try {
    await NotificationService.init();
    await NotificationService.reschedule(
      await repo.loadSettings(),
      await repo.loadLog(),
    );
  } catch (e) {
    debugPrint('Tiftim: background reschedule failed: $e');
  }
}

class NotificationService {
  static const actionTake = 'took_it';
  static const _categoryId = 'meal_reminder';
  static const _channelId = 'meal_reminders';
  static const _channelName = 'Meal reminders';

  /// How many days ahead reminders are scheduled. 3 meals × 14 days stays
  /// well under iOS' 64 pending notification limit.
  static const daysAhead = 14;

  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  static bool _initialized = false;
  static bool _exactAllowed = true;

  /// Main-isolate callback for taps / actions while the app is running.
  static void Function(NotificationResponse)? onResponse;

  static Future<void> init() async {
    if (_initialized) return;
    tzdata.initializeTimeZones();
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(info.identifier));
    } catch (_) {
      // Fall back to UTC offset matching if the zone name is unknown.
      final offset = DateTime.now().timeZoneOffset;
      final match = tz.timeZoneDatabase.locations.values.firstWhere(
        (l) => l.currentTimeZone.offset == offset,
        orElse: () => tz.UTC,
      );
      tz.setLocalLocation(match);
    }

    final darwin = DarwinInitializationSettings(
      requestAlertPermission: false,
      requestBadgePermission: false,
      requestSoundPermission: false,
      notificationCategories: [
        DarwinNotificationCategory(
          _categoryId,
          actions: [DarwinNotificationAction.plain(actionTake, '✅ Took it')],
          options: {DarwinNotificationCategoryOption.hiddenPreviewShowTitle},
        ),
      ],
    );

    await _plugin.initialize(
      settings: InitializationSettings(
        android: const AndroidInitializationSettings('ic_stat_tiftim'),
        iOS: darwin,
      ),
      onDidReceiveNotificationResponse: (r) => onResponse?.call(r),
      onDidReceiveBackgroundNotificationResponse:
          onBackgroundNotificationResponse,
    );
    _initialized = true;
  }

  /// Asks for notification permission (shows the system prompt the first time).
  static Future<bool> requestPermissions() async {
    if (Platform.isIOS) {
      final ios = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await ios?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    }
    if (Platform.isAndroid) {
      final android = _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      final granted = await android?.requestNotificationsPermission() ?? true;
      _exactAllowed = await android?.canScheduleExactNotifications() ?? false;
      return granted;
    }
    return false;
  }

  /// If the app was cold-started by tapping a notification, returns it.
  static Future<NotificationResponse?> launchResponse() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details?.didNotificationLaunchApp ?? false) {
      return details!.notificationResponse;
    }
    return null;
  }

  static String payloadFor(DateTime day, Meal meal) =>
      '${dayKey(day)}|${meal.name}';

  static ReminderTarget? parsePayload(String? payload) {
    if (payload == null) return null;
    final parts = payload.split('|');
    if (parts.length != 2) return null;
    try {
      final meal = Meal.values.firstWhere((m) => m.name == parts[1]);
      return ReminderTarget(parseDayKey(parts[0]), meal);
    } catch (_) {
      return null;
    }
  }

  static int _idFor(DateTime day, Meal meal) {
    final days = DateTime.utc(
      day.year,
      day.month,
      day.day,
    ).difference(DateTime.utc(2024)).inDays;
    return 1000 + days * 3 + meal.index;
  }

  static NotificationDetails _details() => const NotificationDetails(
    android: AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: 'Reminders to log breakfast, lunch and dinner',
      importance: Importance.high,
      priority: Priority.high,
      category: AndroidNotificationCategory.reminder,
      color: Color(0xFFF26B3A),
      actions: [
        AndroidNotificationAction(
          actionTake,
          '✅ Took it',
          cancelNotification: true,
        ),
      ],
    ),
    iOS: DarwinNotificationDetails(
      categoryIdentifier: _categoryId,
      interruptionLevel: InterruptionLevel.active,
    ),
  );

  static String _title(Meal m) => switch (m) {
    Meal.breakfast => '🍳 Breakfast time',
    Meal.lunch => '🍛 Lunch time',
    Meal.dinner => '🍲 Dinner time',
  };

  /// Clears all pending reminders and schedules one notification per enabled
  /// meal for each of the next [daysAhead] days — skipping meals that are
  /// already logged, so you never get nagged for something you've ticked.
  static Future<void> reschedule(AppSettings settings, MealLog log) async {
    if (!_initialized) return;
    await _plugin.cancelAllPendingNotifications();
    final now = tz.TZDateTime.now(tz.local);
    final mode = _exactAllowed
        ? AndroidScheduleMode.exactAllowWhileIdle
        : AndroidScheduleMode.inexactAllowWhileIdle;

    for (var i = 0; i < daysAhead; i++) {
      final day = DateTime(now.year, now.month, now.day + i);
      for (final meal in Meal.values) {
        final r = settings.reminders[meal]!;
        if (!r.enabled) continue;
        if (log[dayKey(day)]?.containsKey(meal) ?? false) continue;
        final at = tz.TZDateTime(
          tz.local,
          day.year,
          day.month,
          day.day,
          r.time.hour,
          r.time.minute,
        );
        if (!at.isAfter(now)) continue;
        try {
          await _plugin.zonedSchedule(
            id: _idFor(day, meal),
            title: _title(meal),
            body:
                'Had your ${meal.label.toLowerCase()}? Tap “Took it” to log it '
                '(₹${settings.prices[meal]}).',
            scheduledDate: at,
            notificationDetails: _details(),
            androidScheduleMode: mode,
            payload: payloadFor(day, meal),
          );
        } catch (e) {
          debugPrint('Tiftim: failed to schedule $meal on $day: $e');
        }
      }
    }
  }

  /// Removes an already-delivered reminder from the tray (e.g. after the meal
  /// was ticked inside the app).
  static Future<void> dismissDelivered(DateTime day, Meal meal) async {
    if (!_initialized) return;
    try {
      await _plugin.cancel(id: _idFor(day, meal));
    } catch (_) {}
  }

  /// Fires a sample reminder a few seconds from now so you can try the
  /// "Took it" button.
  static Future<void> sendTest(Meal meal, int price) async {
    if (!_initialized) return;
    final today = DateTime.now();
    await _plugin.zonedSchedule(
      id: 10 + meal.index,
      title: '${_title(meal)} (test)',
      body:
          'This is a test reminder. “Took it” will log today’s '
          '${meal.label.toLowerCase()} (₹$price) — you can remove it in the app.',
      scheduledDate: tz.TZDateTime.now(tz.local)
          .add(const Duration(seconds: 5)),
      notificationDetails: _details(),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      payload: payloadFor(today, meal),
    );
  }

  static Future<int> pendingCount() async {
    if (!_initialized) return 0;
    return (await _plugin.pendingNotificationRequests()).length;
  }
}
