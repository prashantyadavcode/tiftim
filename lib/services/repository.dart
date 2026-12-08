import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models.dart';

/// Meal log: `dayKey -> (meal -> entry)`.
typedef MealLog = Map<String, Map<Meal, MealEntry>>;

/// Thin persistence layer on top of [SharedPreferencesAsync].
///
/// The async (non-caching) API is used on purpose: the notification
/// "Took it" action can write from a background isolate while the UI isolate
/// is alive, and a cached instance would hide those writes.
class Repository {
  static const _logKey = 'tiftim.log.v1';
  static const _settingsKey = 'tiftim.settings.v1';

  Repository([this._injected]);
  final SharedPreferencesAsync? _injected;
  late final SharedPreferencesAsync _prefs =
      _injected ?? SharedPreferencesAsync();

  Future<MealLog> loadLog() async {
    final raw = await _prefs.getString(_logKey);
    if (raw == null || raw.isEmpty) return {};
    return decodeLog(raw);
  }

  Future<void> saveLog(MealLog log) =>
      _prefs.setString(_logKey, encodeLog(log));

  Future<AppSettings> loadSettings() async {
    final raw = await _prefs.getString(_settingsKey);
    if (raw == null || raw.isEmpty) return AppSettings.defaults();
    try {
      return AppSettings.fromJson(
        (jsonDecode(raw) as Map).cast<String, dynamic>(),
      );
    } catch (_) {
      return AppSettings.defaults();
    }
  }

  Future<void> saveSettings(AppSettings s) =>
      _prefs.setString(_settingsKey, jsonEncode(s.toJson()));

  /// Marks [meal] as taken on [day] using the current price, unless it is
  /// already logged. Used by the background notification action.
  Future<bool> markTaken(DateTime day, Meal meal) async {
    final log = await loadLog();
    final key = dayKey(day);
    final dayLog = log.putIfAbsent(key, () => {});
    if (dayLog.containsKey(meal)) return false;
    final settings = await loadSettings();
    dayLog[meal] = MealEntry(price: settings.prices[meal]!, at: DateTime.now());
    await saveLog(log);
    return true;
  }

  static String encodeLog(MealLog log) => jsonEncode({
    for (final day in log.entries)
      if (day.value.isNotEmpty)
        day.key: {
          for (final m in day.value.entries) m.key.name: m.value.toJson(),
        },
  });

  static MealLog decodeLog(String raw) {
    try {
      final data = (jsonDecode(raw) as Map).cast<String, dynamic>();
      final MealLog log = {};
      for (final day in data.entries) {
        final meals = (day.value as Map).cast<String, dynamic>();
        final parsed = <Meal, MealEntry>{};
        for (final m in Meal.values) {
          final e = meals[m.name];
          if (e is Map) {
            parsed[m] = MealEntry.fromJson(e.cast<String, dynamic>());
          }
        }
        if (parsed.isNotEmpty) log[day.key] = parsed;
      }
      return log;
    } catch (_) {
      return {};
    }
  }
}
