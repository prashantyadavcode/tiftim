import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../nav.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  String _greeting(DateTime now) {
    if (now.hour < 12) return 'Good morning';
    if (now.hour < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final now = DateTime.now();
    final today = dateOnly(now);
    final taken = Meal.values.where((m) => store.isTaken(today, m)).length;

    return CustomScrollView(
      slivers: [
        SliverToBoxAdapter(
          child: ScreenHeader(
            subtitle: DateFormat('EEEE, d MMMM').format(now),
            title: '${_greeting(now)} 👋',
          ),
        ),
        SliverToBoxAdapter(
          child: _HeroCard(store: store, today: today),
        ),
        SliverToBoxAdapter(
          child: SectionTitle(
            "Today's meals",
            trailing: Text(
              '$taken of 3 done',
              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                color: Theme.of(context).colorScheme.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          sliver: SliverList.separated(
            itemCount: Meal.values.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, i) =>
                MealCard(meal: Meal.values[i], day: today),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(32, 18, 32, 32),
            child: Text(
              'Tap a card to tick a meal. Tapped by mistake? Tap it again to remove.',
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Gradient summary: month spend so far + today's progress.
class _HeroCard extends StatelessWidget {
  const _HeroCard({required this.store, required this.today});
  final AppStore store;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final month = store.monthSummary(today.year, today.month);
    final daysInMonth = DateTime(today.year, today.month + 1, 0).day;
    final todayCost = store
        .dayLog(today)
        .values
        .fold<int>(0, (a, e) => a + e.price);
    const white = Colors.white;
    final white70 = Colors.white.withValues(alpha: 0.78);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: Brand.hero(context),
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: Brand.hero(context).last.withValues(alpha: 0.30),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          children: [
            // Decorative "plates".
            Positioned(
              right: -40,
              top: -50,
              child: _Ring(size: 170, color: white.withValues(alpha: 0.10)),
            ),
            Positioned(
              right: 40,
              bottom: -70,
              child: _Ring(size: 130, color: white.withValues(alpha: 0.07)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${DateFormat('MMMM').format(today)} so far',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: t.textTheme.titleSmall?.copyWith(
                            color: white70,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: white.withValues(alpha: 0.18),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'Day ${today.day} of $daysInMonth',
                          style: t.textTheme.labelSmall?.copyWith(
                            color: white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TweenAnimationBuilder<double>(
                    tween: Tween(end: month.totalCost.toDouble()),
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Text(
                      rupees(v.round()),
                      style: t.textTheme.displaySmall?.copyWith(
                        color: white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -1,
                      ),
                    ),
                  ),
                  Text(
                    '${month.totalMeals} meal${month.totalMeals == 1 ? '' : 's'} this month',
                    style: t.textTheme.bodyMedium?.copyWith(color: white70),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      for (final m in Meal.values) ...[
                        Expanded(
                          child: _TodayPill(
                            meal: m,
                            taken: store.isTaken(today, m),
                          ),
                        ),
                        if (m != Meal.dinner) const SizedBox(width: 8),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    todayCost == 0
                        ? 'Nothing logged today yet'
                        : 'Today: ${rupees(todayCost)}',
                    style: t.textTheme.labelMedium?.copyWith(color: white70),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Ring extends StatelessWidget {
  const _Ring({required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      border: Border.all(color: color, width: 22),
    ),
  );
}

class _TodayPill extends StatelessWidget {
  const _TodayPill({required this.meal, required this.taken});
  final Meal meal;
  final bool taken;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: taken ? Colors.white : Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: taken ? 1 : 0.35),
        ),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              taken ? Icons.check_circle_rounded : Icons.circle_outlined,
              size: 16,
              color: taken ? meal.gradient.last : Colors.white,
            ),
            const SizedBox(width: 6),
            Text(
              meal.label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: taken ? meal.gradient.last : Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// The big tappable card for one meal on one day.
class MealCard extends StatefulWidget {
  const MealCard({super.key, required this.meal, required this.day});
  final Meal meal;
  final DateTime day;

  @override
  State<MealCard> createState() => _MealCardState();
}

class _MealCardState extends State<MealCard> {
  bool _pressed = false;

  Future<void> _toggle(AppStore store) async {
    final meal = widget.meal;
    final previous = store.entry(widget.day, meal);
    final nowTaken = await store.toggle(widget.day, meal);
    HapticFeedback.mediumImpact();
    if (nowTaken) {
      Nav.showSnack(
        '${meal.emoji}  ${meal.label} logged · ${rupees(store.entry(widget.day, meal)!.price)}',
        actionLabel: 'Undo',
        onAction: () => store.setTaken(widget.day, meal, false),
      );
    } else {
      Nav.showSnack(
        '${meal.label} removed',
        actionLabel: 'Undo',
        onAction: () =>
            store.setTaken(widget.day, meal, true, restore: previous),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final meal = widget.meal;
    final entry = store.entry(widget.day, meal);
    final taken = entry != null;
    final reminder = store.settings.reminders[meal]!;
    final price = entry?.price ?? store.settings.prices[meal]!;
    final fg = taken ? Colors.white : t.colorScheme.onSurface;
    final fgMuted = taken
        ? Colors.white.withValues(alpha: 0.85)
        : t.colorScheme.onSurfaceVariant;

    final subtitle = taken
        ? 'Logged at ${formatTime(context, TimeOfDay.fromDateTime(entry.at))}'
        : reminder.enabled
        ? 'Reminder at ${formatTime(context, reminder.time)}'
        : 'No reminder';

    return Semantics(
      button: true,
      toggled: taken,
      label: '${meal.label}, ${taken ? 'taken' : 'not taken'}',
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) => setState(() => _pressed = false),
        onTap: () => _toggle(store),
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1,
          duration: const Duration(milliseconds: 120),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 320),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: taken
                  ? LinearGradient(
                      colors: meal.gradient,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: taken ? null : t.colorScheme.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: taken
                    ? Colors.transparent
                    : t.colorScheme.outlineVariant.withValues(alpha: 0.4),
              ),
              boxShadow: taken
                  ? [
                      BoxShadow(
                        color: meal.gradient.last.withValues(alpha: 0.35),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ]
                  : null,
            ),
            child: Row(
              children: [
                MealBadge(meal, size: 56, onColor: taken),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        meal.label,
                        style: t.textTheme.titleLarge?.copyWith(color: fg),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            taken
                                ? Icons.schedule_rounded
                                : reminder.enabled
                                ? Icons.notifications_active_outlined
                                : Icons.notifications_off_outlined,
                            size: 14,
                            color: fgMuted,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              subtitle,
                              overflow: TextOverflow.ellipsis,
                              style: t.textTheme.bodySmall?.copyWith(
                                color: fgMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _CheckCircle(meal: meal, taken: taken),
                    const SizedBox(height: 6),
                    Text(
                      rupees(price),
                      style: t.textTheme.labelMedium?.copyWith(
                        color: fgMuted,
                        fontWeight: FontWeight.w700,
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

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({required this.meal, required this.taken});
  final Meal meal;
  final bool taken;

  @override
  Widget build(BuildContext context) {
    final c = meal.color(Theme.of(context).brightness);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutBack,
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: taken ? Colors.white : Colors.transparent,
        border: Border.all(color: taken ? Colors.white : c, width: 2),
      ),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 220),
        transitionBuilder: (child, a) =>
            ScaleTransition(scale: a, child: child),
        child: taken
            ? Icon(
                Icons.check_rounded,
                key: const ValueKey(1),
                color: meal.gradient.last,
                size: 24,
              )
            : Icon(
                Icons.add_rounded,
                key: const ValueKey(0),
                color: c,
                size: 22,
              ),
      ),
    );
  }
}
