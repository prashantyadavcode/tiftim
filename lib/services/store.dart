import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode, TimeOfDay;

import '../models.dart';
import 'notifications.dart';
import 'repository.dart';

/// Single source of truth for the UI. Holds the meal log + settings, persists
/// every change, and keeps the scheduled reminders in sync.
class AppStore extends ChangeNotifier {
  AppStore({Repository? repository, this.notificationsEnabled = true})
    : _repo = repository ?? Repository();

  final Repository _repo;

  /// Off in tests (no platform plugins available).
  final bool notificationsEnabled;

  MealLog _log = {};
  AppSettings _settings = AppSettings.defaults();
  bool _loaded = false;

  bool get loaded => _loaded;
  AppSettings get settings => _settings;
  MealLog get log => _log;

  Future<void> load() async {
    _log = await _repo.loadLog();
    _settings = await _repo.loadSettings();
    _loaded = true;
    notifyListeners();
  }

  /// Re-reads storage (picks up meals ticked from a notification while the
  /// app was in the background) and refreshes the reminder schedule.
  Future<void> refresh() async {
    await load();
    await _syncReminders();
  }

  // ---------------------------------------------------------------- queries

  Map<Meal, MealEntry> dayLog(DateTime day) => _log[dayKey(day)] ?? const {};

  bool isTaken(DateTime day, Meal meal) => dayLog(day).containsKey(meal);

  MealEntry? entry(DateTime day, Meal meal) => dayLog(day)[meal];

  MonthSummary monthSummary(int year, int month) =>
      summarize(_log, year, month);

  /// Every month from the first logged meal up to the current month, newest
  /// first. Always contains at least the current month.
  List<MonthSummary> allMonths({DateTime? now}) {
    final today = now ?? DateTime.now();
    var start = DateTime(today.year, today.month);
    for (final k in _log.keys) {
      final d = parseDayKey(k);
      final m = DateTime(d.year, d.month);
      if (m.isBefore(start)) start = m;
    }
    final out = <MonthSummary>[];
    var cursor = DateTime(today.year, today.month);
    while (!cursor.isBefore(start)) {
      out.add(monthSummary(cursor.year, cursor.month));
      cursor = DateTime(cursor.year, cursor.month - 1);
    }
    return out;
  }

  static MonthSummary summarize(MealLog log, int year, int month) {
    final counts = {for (final m in Meal.values) m: 0};
    final costs = {for (final m in Meal.values) m: 0};
    var days = 0;
    final prefix =
        '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-';
    for (final day in log.entries) {
      if (!day.key.startsWith(prefix) || day.value.isEmpty) continue;
      days++;
      for (final e in day.value.entries) {
        counts[e.key] = counts[e.key]! + 1;
        costs[e.key] = costs[e.key]! + e.value.price;
      }
    }
    return MonthSummary(
      year: year,
      month: month,
      counts: counts,
      costs: costs,
      daysWithMeals: days,
    );
  }

  // -------------------------------------------------------------- mutations

  /// Ticks or unticks a meal. Returns the new state (true = taken).
  Future<bool> toggle(DateTime day, Meal meal) async {
    final taken = !isTaken(day, meal);
    await setTaken(day, meal, taken);
    return taken;
  }

  Future<void> setTaken(
    DateTime day,
    Meal meal,
    bool taken, {
    MealEntry? restore,
  }) async {
    final key = dayKey(day);
    if (taken) {
      final dayMap = _log.putIfAbsent(key, () => {});
      if (dayMap.containsKey(meal)) return;
      dayMap[meal] =
          restore ??
          MealEntry(price: _settings.prices[meal]!, at: DateTime.now());
    } else {
      final dayMap = _log[key];
      if (dayMap == null || dayMap.remove(meal) == null) return;
      if (dayMap.isEmpty) _log.remove(key);
    }
    notifyListeners();
    await _repo.saveLog(_log);
    if (taken && notificationsEnabled) {
      await NotificationService.dismissDelivered(day, meal);
    }
    await _syncReminders();
  }

  /// Sets a meal's price. With [applyToMonth], entries already logged in the
  /// current month are re-priced too; older months always keep their price.
  Future<void> setPrice(
    Meal meal,
    int price, {
    bool applyToMonth = false,
  }) async {
    _settings = _settings.copyWith(prices: {..._settings.prices, meal: price});
    if (applyToMonth) {
      final now = DateTime.now();
      final prefix = dayKey(DateTime(now.year, now.month, 1)).substring(0, 8);
      for (final day in _log.entries) {
        if (!day.key.startsWith(prefix)) continue;
        final e = day.value[meal];
        if (e != null) day.value[meal] = MealEntry(price: price, at: e.at);
      }
      await _repo.saveLog(_log);
    }
    notifyListeners();
    await _repo.saveSettings(_settings);
    await _syncReminders(); // reminder text includes the price
  }

  Future<void> setReminder(Meal meal, {bool? enabled, TimeOfDay? time}) async {
    final current = _settings.reminders[meal]!;
    _settings = _settings.copyWith(
      reminders: {
        ..._settings.reminders,
        meal: current.copyWith(enabled: enabled, time: time),
      },
    );
    notifyListeners();
    await _repo.saveSettings(_settings);
    await _syncReminders();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _settings = _settings.copyWith(themeMode: mode);
    notifyListeners();
    await _repo.saveSettings(_settings);
  }

  Future<void> clearHistory() async {
    _log = {};
    notifyListeners();
    await _repo.saveLog(_log);
    await _syncReminders();
  }

  Future<void> _syncReminders() async {
    if (!notificationsEnabled) return;
    await NotificationService.reschedule(_settings, _log);
  }
}
