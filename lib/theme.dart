import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'services/store.dart';

class Brand {
  static const seed = Color(0xFFF26B3A);
  static const heroGradient = [Color(0xFFFF8A4C), Color(0xFFE6455E)];
  static const heroGradientDark = [Color(0xFFC85A2E), Color(0xFF9E2F48)];

  static List<Color> hero(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
      ? heroGradientDark
      : heroGradient;
}

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: Brand.seed,
        brightness: brightness,
      ).copyWith(
        surface: dark ? const Color(0xFF16131A) : const Color(0xFFFFF8F4),
        surfaceContainerLowest: dark ? const Color(0xFF1C1820) : Colors.white,
        surfaceContainerLow: dark
            ? const Color(0xFF221E27)
            : const Color(0xFFFFF1EA),
        surfaceContainer: dark
            ? const Color(0xFF29242F)
            : const Color(0xFFFCEBE2),
      );

  final base = ThemeData(
    colorScheme: scheme,
    useMaterial3: true,
    brightness: brightness,
  );
  final text = base.textTheme.apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );

  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: text.copyWith(
      headlineLarge: text.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.8,
      ),
      headlineMedium: text.headlineMedium?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      headlineSmall: text.headlineSmall?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
      ),
      titleLarge: text.titleLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.2,
      ),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w700),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      indicatorColor: scheme.primaryContainer,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected)
              ? FontWeight.w700
              : FontWeight.w500,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      color: scheme.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: scheme.surfaceContainerLowest,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    switchTheme: SwitchThemeData(
      thumbIcon: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected)
            ? const Icon(Icons.notifications_active_rounded, size: 14)
            : const Icon(Icons.notifications_off_rounded, size: 14),
      ),
    ),
  );
}

// ------------------------------------------------------------------ helpers

final _rupees = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
String rupees(int amount) => _rupees.format(amount);

String formatTime(BuildContext context, TimeOfDay t) =>
    MaterialLocalizations.of(context).formatTimeOfDay(t);

String monthName(int year, int month) =>
    DateFormat('MMMM yyyy').format(DateTime(year, month));
String monthShort(int year, int month) =>
    DateFormat('MMM').format(DateTime(year, month));

/// Gives every widget below access to the [AppStore] and rebuilds dependents
/// when it changes.
class AppScope extends InheritedNotifier<AppStore> {
  const AppScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);

  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  static AppStore read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
