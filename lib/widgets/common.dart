import 'package:material_ui/material_ui.dart';

import '../models.dart';

/// Large screen title used at the top of every tab.
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({
    super.key,
    required this.title,
    this.subtitle,
    this.trailing,
  });
  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: t.textTheme.labelLarge?.copyWith(
                      color: t.colorScheme.onSurfaceVariant,
                      letterSpacing: 0.2,
                    ),
                  ),
                Text(title, style: t.textTheme.headlineMedium),
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Small uppercase-ish section title.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.trailing});
  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 20, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: t.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: t.colorScheme.onSurfaceVariant,
                letterSpacing: 0.3,
              ),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Rounded white card with a hairline border.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: s.surfaceContainerLowest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: s.outlineVariant.withValues(alpha: 0.35)),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
  }
}

/// Emoji in a tinted rounded square.
class MealBadge extends StatelessWidget {
  const MealBadge(this.meal, {super.key, this.size = 48, this.onColor = false});
  final Meal meal;
  final double size;

  /// True when drawn on top of the meal's own gradient.
  final bool onColor;

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: onColor
            ? Colors.white.withValues(alpha: 0.22)
            : meal
                  .color(b)
                  .withValues(alpha: b == Brightness.dark ? 0.22 : 0.13),
        borderRadius: BorderRadius.circular(size * 0.32),
      ),
      alignment: Alignment.center,
      child: Text(meal.emoji, style: TextStyle(fontSize: size * 0.5)),
    );
  }
}

/// Coloured dot + label, used as a legend entry.
class LegendDot extends StatelessWidget {
  const LegendDot(this.meal, {super.key, this.trailing});
  final Meal meal;
  final String? trailing;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: meal.color(t.brightness),
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          trailing == null ? meal.label : '${meal.label} $trailing',
          style: t.textTheme.labelMedium?.copyWith(
            color: t.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
