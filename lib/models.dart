import 'package:material_ui/material_ui.dart';

/// The three meals Tiftim tracks. Order matters: it is the fixed display
/// order everywhere (cards, calendar dots, legends, breakdowns).
enum Meal { breakfast, lunch, dinner }

extension MealInfo on Meal {
  String get label => switch (this) {
    Meal.breakfast => 'Breakfast',
    Meal.lunch => 'Lunch',
    Meal.dinner => 'Dinner',
  };

  String get short => switch (this) {
    Meal.breakfast => 'B',
    Meal.lunch => 'L',
    Meal.dinner => 'D',
  };

  String get emoji => switch (this) {
    Meal.breakfast => '🍳',
    Meal.lunch => '🍛',
    Meal.dinner => '🍲',
  };

  IconData get icon => switch (this) {
    Meal.breakfast => Icons.wb_twilight_rounded,
    Meal.lunch => Icons.wb_sunny_rounded,
    Meal.dinner => Icons.nights_stay_rounded,
  };

  TimeOfDay get defaultReminder => switch (this) {
    Meal.breakfast => const TimeOfDay(hour: 8, minute: 30),
    Meal.lunch => const TimeOfDay(hour: 13, minute: 30),
    Meal.dinner => const TimeOfDay(hour: 20, minute: 30),
  };

  /// Identity colour (validated as a categorical set for light & dark).
  Color color(Brightness b) => switch (this) {
    Meal.breakfast =>
      b == Brightness.light ? const Color(0xFFF47230) : const Color(0xFFE76624),
    Meal.lunch =>
      b == Brightness.light ? const Color(0xFF00B894) : const Color(0xFF00A888),
    Meal.dinner =>
      b == Brightness.light ? const Color(0xFF6A4CE2) : const Color(0xFF9887EF),
  };

  /// Rich gradient used for the "taken" state of a meal card.
  List<Color> get gradient => switch (this) {
    Meal.breakfast => const [Color(0xFFFF9A4D), Color(0xFFE2541C)],
    Meal.lunch => const [Color(0xFF1FC9A0), Color(0xFF00876C)],
    Meal.dinner => const [Color(0xFF8C77FF), Color(0xFF4E33C9)],
  };
}

/// A single logged meal: what was paid and when it was ticked.
class MealEntry {
  final int price;
  final DateTime at;
  const MealEntry({required this.price, required this.at});

  Map<String, dynamic> toJson() => {'p': price, 't': at.toIso8601String()};

  factory MealEntry.fromJson(Map<String, dynamic> j) => MealEntry(
    price: (j['p'] as num).toInt(),
    at: DateTime.tryParse(j['t'] as String? ?? '') ?? DateTime.now(),
  );
}

class ReminderSetting {
  final bool enabled;
  final TimeOfDay time;
  const ReminderSetting({required this.enabled, required this.time});

  ReminderSetting copyWith({bool? enabled, TimeOfDay? time}) => ReminderSetting(
    enabled: enabled ?? this.enabled,
    time: time ?? this.time,
  );

  Map<String, dynamic> toJson() => {
    'on': enabled,
    'h': time.hour,
    'm': time.minute,
  };

  factory ReminderSetting.fromJson(Map<String, dynamic> j, Meal meal) =>
      ReminderSetting(
        enabled: j['on'] as bool? ?? true,
        time: TimeOfDay(
          hour: (j['h'] as num?)?.toInt() ?? meal.defaultReminder.hour,
          minute: (j['m'] as num?)?.toInt() ?? meal.defaultReminder.minute,
        ),
      );
}

class AppSettings {
  static const int defaultPrice = 100;

  final Map<Meal, int> prices;
  final Map<Meal, ReminderSetting> reminders;
  final ThemeMode themeMode;

  const AppSettings({
    required this.prices,
    required this.reminders,
    required this.themeMode,
  });

  factory AppSettings.defaults() => AppSettings(
    prices: {for (final m in Meal.values) m: defaultPrice},
    reminders: {
      for (final m in Meal.values)
        m: ReminderSetting(enabled: true, time: m.defaultReminder),
    },
    themeMode: ThemeMode.system,
  );

  AppSettings copyWith({
    Map<Meal, int>? prices,
    Map<Meal, ReminderSetting>? reminders,
    ThemeMode? themeMode,
  }) => AppSettings(
    prices: prices ?? this.prices,
    reminders: reminders ?? this.reminders,
    themeMode: themeMode ?? this.themeMode,
  );

  Map<String, dynamic> toJson() => {
    'prices': {for (final e in prices.entries) e.key.name: e.value},
    'reminders': {
      for (final e in reminders.entries) e.key.name: e.value.toJson(),
    },
    'theme': themeMode.name,
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) {
    final d = AppSettings.defaults();
    final p = (j['prices'] as Map?)?.cast<String, dynamic>() ?? {};
    final r = (j['reminders'] as Map?)?.cast<String, dynamic>() ?? {};
    return AppSettings(
      prices: {
        for (final m in Meal.values)
          m: (p[m.name] as num?)?.toInt() ?? d.prices[m]!,
      },
      reminders: {
        for (final m in Meal.values)
          m: r[m.name] is Map
              ? ReminderSetting.fromJson(
                  (r[m.name] as Map).cast<String, dynamic>(),
                  m,
                )
              : d.reminders[m]!,
      },
      themeMode: ThemeMode.values.firstWhere(
        (t) => t.name == j['theme'],
        orElse: () => ThemeMode.system,
      ),
    );
  }
}

/// Aggregate numbers for one calendar month.
class MonthSummary {
  final int year;
  final int month;
  final Map<Meal, int> counts;
  final Map<Meal, int> costs;
  final int daysWithMeals;

  const MonthSummary({
    required this.year,
    required this.month,
    required this.counts,
    required this.costs,
    required this.daysWithMeals,
  });

  int get totalMeals => counts.values.fold(0, (a, b) => a + b);
  int get totalCost => costs.values.fold(0, (a, b) => a + b);
  DateTime get firstDay => DateTime(year, month);
}

/// `yyyy-MM-dd` key for a calendar day (local time).
String dayKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDayKey(String k) {
  final parts = k.split('-').map(int.parse).toList();
  return DateTime(parts[0], parts[1], parts[2]);
}

DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);
