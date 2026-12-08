import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../nav.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  void _shift(int delta) {
    final m = Nav.calendarMonth.value;
    final next = DateTime(m.year, m.month + delta);
    final now = DateTime.now();
    if (next.isAfter(DateTime(now.year, now.month))) return;
    HapticFeedback.selectionClick();
    Nav.calendarMonth.value = next;
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    return ValueListenableBuilder<DateTime>(
      valueListenable: Nav.calendarMonth,
      builder: (context, month, _) {
        final now = DateTime.now();
        final isCurrent = month.year == now.year && month.month == now.month;
        final summary = store.monthSummary(month.year, month.month);
        final t = Theme.of(context);

        return GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragEnd: (d) {
            final v = d.primaryVelocity ?? 0;
            if (v > 250) _shift(-1);
            if (v < -250) _shift(1);
          },
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              ScreenHeader(
                title: 'Calendar',
                subtitle: 'Your meal history',
                trailing: isCurrent
                    ? null
                    : TextButton.icon(
                        onPressed: () => Nav.calendarMonth.value = DateTime(
                          now.year,
                          now.month,
                        ),
                        icon: const Icon(Icons.today_rounded, size: 18),
                        label: const Text('This month'),
                      ),
              ),
              SoftCard(
                padding: const EdgeInsets.fromLTRB(8, 10, 8, 14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          onPressed: () => _shift(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                          tooltip: 'Previous month',
                        ),
                        Expanded(
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            child: Text(
                              monthName(month.year, month.month),
                              key: ValueKey(month),
                              textAlign: TextAlign.center,
                              style: t.textTheme.titleLarge,
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: isCurrent ? null : () => _shift(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                          tooltip: 'Next month',
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Row(
                        children: [
                          _MiniStat(
                            label: 'Meals',
                            value: '${summary.totalMeals}',
                          ),
                          _MiniStat(
                            label: isCurrent ? 'Spent so far' : 'Spent',
                            value: rupees(summary.totalCost),
                            highlight: true,
                          ),
                          _MiniStat(
                            label: 'Days',
                            value: '${summary.daysWithMeals}',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: _MonthGrid(month: month, store: store),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 16,
                      runSpacing: 6,
                      alignment: WrapAlignment.center,
                      children: [
                        for (final m in Meal.values)
                          LegendDot(m, trailing: '· ${summary.counts[m]}'),
                      ],
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 14, 32, 0),
                child: Text(
                  'Tap any day to add or remove meals. Swipe to change month.',
                  textAlign: TextAlign.center,
                  style: t.textTheme.bodySmall?.copyWith(
                    color: t.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    this.highlight = false,
  });
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: highlight
              ? t.colorScheme.primaryContainer
              : t.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            FittedBox(
              child: Text(
                value,
                style: t.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: highlight ? t.colorScheme.onPrimaryContainer : null,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: t.textTheme.labelSmall?.copyWith(
                color: highlight
                    ? t.colorScheme.onPrimaryContainer.withValues(alpha: 0.8)
                    : t.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MonthGrid extends StatelessWidget {
  const _MonthGrid({required this.month, required this.store});
  final DateTime month;
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final first = DateTime(month.year, month.month, 1);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final leading = first.weekday - 1; // Monday-first
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();
    final today = dateOnly(DateTime.now());
    final weekdayNames = List.generate(
      7,
      (i) => DateFormat('EEEEE')
          .format(DateTime(2024, 1, 1 + i)), // 2024-01-01 is Monday
    );

    return Column(
      children: [
        Row(
          children: [
            for (final w in weekdayNames)
              Expanded(
                child: Center(
                  child: Text(
                    w,
                    style: t.textTheme.labelSmall?.copyWith(
                      color: t.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var c = 0; c < 7; c++)
                Expanded(
                  child: Builder(
                    builder: (context) {
                      final dayNum = r * 7 + c - leading + 1;
                      if (dayNum < 1 || dayNum > daysInMonth) {
                        return const AspectRatio(
                          aspectRatio: 0.82,
                          child: SizedBox(),
                        );
                      }
                      final day = DateTime(month.year, month.month, dayNum);
                      return _DayCell(
                        day: day,
                        isToday: day == today,
                        isFuture: day.isAfter(today),
                        store: store,
                      );
                    },
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.isToday,
    required this.isFuture,
    required this.store,
  });
  final DateTime day;
  final bool isToday;
  final bool isFuture;
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final log = store.dayLog(day);
    final full = log.length == Meal.values.length;

    return AspectRatio(
      aspectRatio: 0.82,
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Material(
          color: full
              ? (t.brightness == Brightness.dark ? s.primaryContainer : s.primaryContainer.withValues(alpha: 0.9))
              : log.isNotEmpty
              ? s.surfaceContainerLow
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: isToday
                ? BorderSide(color: s.primary, width: 2)
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: isFuture ? null : () => showDaySheet(context, day),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '${day.day}',
                  style: t.textTheme.bodyMedium?.copyWith(
                    fontWeight: isToday ? FontWeight.w800 : FontWeight.w600,
                    color: isFuture
                        ? s.onSurface.withValues(alpha: 0.3)
                        : isToday
                        ? s.primary
                        : s.onSurface,
                  ),
                ),
                const SizedBox(height: 4),
                // Fixed-position dots: B · L · D. Position + colour both encode
                // the meal, so it never relies on colour alone.
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (final m in Meal.values)
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: log.containsKey(m)
                              ? m.color(t.brightness)
                              : isFuture
                              ? Colors.transparent
                              : s.outlineVariant.withValues(alpha: 0.45),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Bottom sheet to view/edit the meals for a single day.
Future<void> showDaySheet(BuildContext context, DateTime day) {
  HapticFeedback.selectionClick();
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    builder: (_) => _DaySheet(day: day),
  );
}

class _DaySheet extends StatelessWidget {
  const _DaySheet({required this.day});
  final DateTime day;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final log = store.dayLog(day);
    final total = log.values.fold<int>(0, (a, e) => a + e.price);
    final isToday = day == dateOnly(DateTime.now());

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isToday ? 'Today' : DateFormat('EEEE').format(day),
              style: t.textTheme.labelLarge?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
            Text(
              DateFormat('d MMMM yyyy').format(day),
              style: t.textTheme.headlineSmall,
            ),
            const SizedBox(height: 16),
            for (final m in Meal.values) ...[
              _DayMealRow(day: day, meal: m, entry: log[m], store: store),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
              decoration: BoxDecoration(
                color: t.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Text('Day total', style: t.textTheme.titleSmall),
                  const Spacer(),
                  Text(rupees(total), style: t.textTheme.titleLarge),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DayMealRow extends StatelessWidget {
  const _DayMealRow({
    required this.day,
    required this.meal,
    required this.entry,
    required this.store,
  });
  final DateTime day;
  final Meal meal;
  final MealEntry? entry;
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final taken = entry != null;
    final c = meal.color(t.brightness);
    return Material(
      color: taken
          ? c.withValues(alpha: 0.12)
          : t.colorScheme.surfaceContainerLow,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          HapticFeedback.lightImpact();
          store.toggle(day, meal);
        },
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            children: [
              MealBadge(meal, size: 44),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(meal.label, style: t.textTheme.titleMedium),
                    Text(
                      taken
                          ? '${rupees(entry!.price)} · logged ${DateFormat('d MMM, h:mm a').format(entry!.at)}'
                          : 'Not taken',
                      style: t.textTheme.bodySmall?.copyWith(
                        color: t.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                transitionBuilder: (child, a) =>
                    ScaleTransition(scale: a, child: child),
                child: Icon(
                  taken
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  key: ValueKey(taken),
                  color: taken ? c : t.colorScheme.outline,
                  size: 30,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
