import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../nav.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SpendsScreen extends StatefulWidget {
  const SpendsScreen({super.key});

  @override
  State<SpendsScreen> createState() => _SpendsScreenState();
}

class _SpendsScreenState extends State<SpendsScreen> {
  /// Index into the chart's months (oldest → newest). Null = newest.
  int? _selected;

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final now = DateTime.now();
    final months = store.allMonths(now: now); // newest first
    final current = months.first;
    final previous = store.monthSummary(
      DateTime(now.year, now.month - 1).year,
      DateTime(now.year, now.month - 1).month,
    );
    final daysInMonth = DateTime(now.year, now.month + 1, 0).day;
    final avgPerDay = current.totalCost / now.day;
    final projected = (avgPerDay * daysInMonth).round();

    // Chart: always the last 6 calendar months, zero-filled.
    final chart = [
      for (var i = 5; i >= 0; i--)
        store.monthSummary(
          DateTime(now.year, now.month - i).year,
          DateTime(now.year, now.month - i).month,
        ),
    ];
    final sel = (_selected ?? chart.length - 1).clamp(0, chart.length - 1);

    return ListView(
      padding: const EdgeInsets.only(bottom: 32),
      children: [
        const ScreenHeader(title: 'Spends', subtitle: 'What your meals cost'),

        // ---- This month hero
        SoftCard(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: Brand.hero(context)),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.account_balance_wallet_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'This month',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.textTheme.titleMedium,
                    ),
                  ),
                  Text(
                    'till ${DateFormat('d MMM').format(now)}',
                    style: t.textTheme.labelMedium?.copyWith(
                      color: t.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                rupees(current.totalCost),
                style: t.textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
              ),
              Text(
                '${current.totalMeals} meals across ${current.daysWithMeals} days',
                style: t.textTheme.bodyMedium?.copyWith(
                  color: t.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _Stat(label: 'Avg / day', value: rupees(avgPerDay.round())),
                  _Stat(label: 'Projected', value: rupees(projected)),
                  _Stat(label: 'Last month', value: rupees(previous.totalCost)),
                ],
              ),
              if (current.totalMeals > 0) ...[
                const SizedBox(height: 20),
                _BreakdownBar(summary: current),
                const SizedBox(height: 14),
                for (final m in Meal.values)
                  _BreakdownRow(meal: m, summary: current),
              ],
            ],
          ),
        ),

        // ---- Monthly chart
        const SectionTitle('Monthly spend'),
        SoftCard(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Last 6 months', style: t.textTheme.titleMedium),
              Text(
                '${monthName(chart[sel].year, chart[sel].month)} · '
                '${chart[sel].totalMeals} meals · ${rupees(chart[sel].totalCost)}',
                style: t.textTheme.bodySmall?.copyWith(
                  color: t.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                height: 190,
                child: _MonthBars(
                  months: chart,
                  selected: sel,
                  onSelect: (i) {
                    HapticFeedback.selectionClick();
                    setState(() => _selected = i);
                  },
                ),
              ),
            ],
          ),
        ),

        // ---- History (also the table view of the chart)
        const SectionTitle('All months'),
        for (final m in months) ...[
          _MonthTile(summary: m, isCurrent: m == current),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: t.colorScheme.surfaceContainerLow,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            FittedBox(
              child: Text(
                value,
                style: t.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.labelSmall?.copyWith(
                color: t.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 100% stacked bar of cost per meal, with 2px gaps between segments.
class _BreakdownBar extends StatelessWidget {
  const _BreakdownBar({required this.summary});
  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    final parts = [
      for (final m in Meal.values)
        if (summary.costs[m]! > 0) m,
    ];
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: SizedBox(
        height: 12,
        child: Row(
          children: [
            for (var i = 0; i < parts.length; i++) ...[
              if (i > 0) const SizedBox(width: 2),
              Expanded(
                flex: summary.costs[parts[i]]!,
                child: Container(color: parts[i].color(b)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.meal, required this.summary});
  final Meal meal;
  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final count = summary.counts[meal]!;
    final cost = summary.costs[meal]!;
    final pct = summary.totalCost == 0
        ? 0
        : (cost * 100 / summary.totalCost).round();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: meal.color(t.brightness),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: '${meal.emoji}  ${meal.label}  ',
                children: [
                  TextSpan(
                    text: '× $count',
                    style: t.textTheme.bodySmall?.copyWith(
                      color: t.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: t.textTheme.bodyMedium,
            ),
          ),
          Text(
            '$pct%',
            style: t.textTheme.bodySmall?.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            width: 72,
            child: Text(
              rupees(cost),
              textAlign: TextAlign.right,
              style: t.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Single-series bar chart. Selected bar is full-strength with its value
/// labelled; the rest are a lighter step of the same hue.
class _MonthBars extends StatelessWidget {
  const _MonthBars({
    required this.months,
    required this.selected,
    required this.onSelect,
  });
  final List<MonthSummary> months;
  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final s = t.colorScheme;
    final maxCost = months.fold<int>(
      0,
      (a, m) => m.totalCost > a ? m.totalCost : a,
    );
    const labelH = 22.0, valueH = 22.0;

    return LayoutBuilder(
      builder: (context, c) {
        final plotH = c.maxHeight - labelH - valueH;
        return Stack(
          children: [
            // Baseline
            Positioned(
              left: 0,
              right: 0,
              bottom: labelH,
              child: Container(height: 1, color: s.outlineVariant),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (var i = 0; i < months.length; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onSelect(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SizedBox(
                            height: valueH,
                            child: i == selected
                                ? FittedBox(
                                    child: Text(
                                      rupees(months[i].totalCost),
                                      style: t.textTheme.labelMedium?.copyWith(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  )
                                : null,
                          ),
                          TweenAnimationBuilder<double>(
                            tween: Tween(
                              end: maxCost == 0
                                  ? 0
                                  : months[i].totalCost / maxCost * plotH,
                            ),
                            duration: const Duration(milliseconds: 450),
                            curve: Curves.easeOutCubic,
                            builder: (context, h, _) => Container(
                              height: months[i].totalCost == 0
                                  ? 0
                                  : h.clamp(3, plotH),
                              margin: const EdgeInsets.symmetric(horizontal: 9),
                              decoration: BoxDecoration(
                                color: i == selected
                                    ? s.primary
                                    : s.primary.withValues(alpha: 0.28),
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(4),
                                ),
                              ),
                            ),
                          ),
                          SizedBox(
                            height: labelH,
                            child: Center(
                              child: Text(
                                monthShort(months[i].year, months[i].month),
                                style: t.textTheme.labelSmall?.copyWith(
                                  color: i == selected
                                      ? s.onSurface
                                      : s.onSurfaceVariant,
                                  fontWeight: i == selected
                                      ? FontWeight.w800
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _MonthTile extends StatelessWidget {
  const _MonthTile({required this.summary, required this.isCurrent});
  final MonthSummary summary;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return SoftCard(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      onTap: () {
        Nav.calendarMonth.value = summary.firstDay;
        Nav.tab.value = 1;
      },
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: isCurrent
                  ? t.colorScheme.primaryContainer
                  : t.colorScheme.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
            ),
            alignment: Alignment.center,
            child: Text(
              monthShort(summary.year, summary.month).toUpperCase(),
              style: t.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: isCurrent
                    ? t.colorScheme.onPrimaryContainer
                    : t.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isCurrent
                      ? '${monthName(summary.year, summary.month)} · so far'
                      : monthName(summary.year, summary.month),
                  style: t.textTheme.titleSmall,
                ),
                const SizedBox(height: 2),
                Text(
                  '${summary.totalMeals} meals · '
                  '${Meal.values.map((m) => '${m.short} ${summary.counts[m]}').join('  ')}',
                  style: t.textTheme.bodySmall?.copyWith(
                    color: t.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          Text(rupees(summary.totalCost), style: t.textTheme.titleMedium),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: t.colorScheme.outline,
            size: 20,
          ),
        ],
      ),
    );
  }
}
