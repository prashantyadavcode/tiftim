import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models.dart';
import '../nav.dart';
import '../services/notifications.dart';
import '../services/store.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = AppScope.of(context);
    final t = Theme.of(context);
    final settings = store.settings;

    return ListView(
      padding: const EdgeInsets.only(bottom: 40),
      children: [
        const ScreenHeader(title: 'Settings', subtitle: 'Make Tiftim yours'),

        // ---- Prices
        const SectionTitle('Price per meal'),
        SoftCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final m in Meal.values)
                ListTile(
                  leading: MealBadge(m, size: 40),
                  title: Text(m.label, style: t.textTheme.titleSmall),
                  subtitle: const Text('Tap to change'),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: t.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      rupees(settings.prices[m]!),
                      style: t.textTheme.titleSmall?.copyWith(
                        color: t.colorScheme.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  onTap: () => _editPrice(context, store, m),
                ),
            ],
          ),
        ),

        // ---- Reminders
        const SectionTitle('Reminders'),
        SoftCard(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            children: [
              for (final m in Meal.values) _ReminderRow(meal: m, store: store),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 10, 28, 0),
          child: Text(
            'Each reminder has a “✅ Took it” button so you can log the meal straight '
            'from the notification. Turn a meal off if you don’t want reminders for it. '
            'Meals you’ve already ticked won’t remind you again that day.',
            style: t.textTheme.bodySmall?.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SoftCard(
          padding: EdgeInsets.zero,
          onTap: () => _sendTest(context, store),
          child: ListTile(
            leading: Icon(
              Icons.notifications_active_rounded,
              color: t.colorScheme.primary,
            ),
            title: const Text('Send a test reminder'),
            subtitle: const Text(
              'Arrives in ~5 seconds — try the “Took it” button',
            ),
            trailing: const Icon(Icons.chevron_right_rounded),
          ),
        ),

        // ---- Appearance
        const SectionTitle('Appearance'),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(
                value: ThemeMode.system,
                icon: Icon(Icons.brightness_auto_rounded),
                label: Text('System'),
              ),
              ButtonSegment(
                value: ThemeMode.light,
                icon: Icon(Icons.light_mode_rounded),
                label: Text('Light'),
              ),
              ButtonSegment(
                value: ThemeMode.dark,
                icon: Icon(Icons.dark_mode_rounded),
                label: Text('Dark'),
              ),
            ],
            selected: {settings.themeMode},
            showSelectedIcon: false,
            onSelectionChanged: (v) => store.setThemeMode(v.first),
          ),
        ),

        // ---- Data
        const SectionTitle('Data'),
        SoftCard(
          padding: EdgeInsets.zero,
          onTap: () => _confirmClear(context, store),
          child: ListTile(
            leading: Icon(
              Icons.delete_sweep_rounded,
              color: t.colorScheme.error,
            ),
            title: Text(
              'Clear meal history',
              style: TextStyle(color: t.colorScheme.error),
            ),
            subtitle: const Text(
              'Removes every logged meal. Settings are kept.',
            ),
          ),
        ),
        const SizedBox(height: 28),
        Center(
          child: Text(
            'Tiftim 1.0 · Everything stays on this device',
            style: t.textTheme.labelSmall?.copyWith(
              color: t.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _editPrice(
    BuildContext context,
    AppStore store,
    Meal meal,
  ) async {
    final result = await showDialog<(int, bool)>(
      context: context,
      builder: (_) =>
          _PriceDialog(meal: meal, initial: store.settings.prices[meal]!),
    );
    if (result == null) return;
    await store.setPrice(meal, result.$1, applyToMonth: result.$2);
    Nav.showSnack('${meal.label} price set to ${rupees(result.$1)}');
  }

  Future<void> _sendTest(BuildContext context, AppStore store) async {
    final meal = await showDialog<Meal>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Test which reminder?'),
        children: [
          for (final m in Meal.values)
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, m),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
              child: Row(
                children: [
                  Text(m.emoji, style: const TextStyle(fontSize: 22)),
                  const SizedBox(width: 12),
                  Text(m.label, style: Theme.of(context).textTheme.titleMedium),
                ],
              ),
            ),
        ],
      ),
    );
    if (meal == null) return;
    try {
      await NotificationService.requestPermissions();
      await NotificationService.sendTest(meal, store.settings.prices[meal]!);
      Nav.showSnack(
        'Test reminder on its way — lock your phone or go home to see it',
      );
    } catch (e) {
      Nav.showSnack('Couldn’t schedule a notification: $e');
    }
  }

  Future<void> _confirmClear(BuildContext context, AppStore store) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.warning_amber_rounded),
        title: const Text('Clear all meal history?'),
        content: const Text(
          'This permanently removes every meal you have logged, for every month. '
          'This can’t be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
              foregroundColor: Theme.of(context).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear history'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await store.clearHistory();
      Nav.showSnack('Meal history cleared');
    }
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({required this.meal, required this.store});
  final Meal meal;
  final AppStore store;

  Future<void> _pickTime(BuildContext context) async {
    final r = store.settings.reminders[meal]!;
    final picked = await showTimePicker(
      context: context,
      initialTime: r.time,
      helpText: '${meal.label.toUpperCase()} REMINDER',
    );
    if (picked != null) {
      HapticFeedback.selectionClick();
      await store.setReminder(meal, time: picked, enabled: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    final r = store.settings.reminders[meal]!;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          MealBadge(meal, size: 40),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(meal.label, style: t.textTheme.titleSmall),
                Text(
                  r.enabled ? 'Every day' : 'No reminders',
                  style: t.textTheme.bodySmall?.copyWith(
                    color: t.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          AnimatedOpacity(
            duration: const Duration(milliseconds: 200),
            opacity: r.enabled ? 1 : 0.4,
            child: ActionChip(
              avatar: const Icon(Icons.schedule_rounded, size: 18),
              label: Text(formatTime(context, r.time)),
              onPressed: () => _pickTime(context),
              shape: const StadiumBorder(),
            ),
          ),
          const SizedBox(width: 8),
          Switch(
            value: r.enabled,
            onChanged: (v) {
              HapticFeedback.selectionClick();
              store.setReminder(meal, enabled: v);
            },
          ),
        ],
      ),
    );
  }
}

class _PriceDialog extends StatefulWidget {
  const _PriceDialog({required this.meal, required this.initial});
  final Meal meal;
  final int initial;

  @override
  State<_PriceDialog> createState() => _PriceDialogState();
}

class _PriceDialogState extends State<_PriceDialog> {
  late final _controller = TextEditingController(text: '${widget.initial}');
  bool _applyToMonth = false;

  int? get _value {
    final v = int.tryParse(_controller.text.trim());
    return (v != null && v >= 0 && v <= 100000) ? v : null;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context);
    return AlertDialog(
      title: Row(
        children: [
          MealBadge(widget.meal, size: 40),
          const SizedBox(width: 12),
          Text('${widget.meal.label} price'),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            style: t.textTheme.headlineSmall,
            decoration: InputDecoration(
              prefixText: '₹ ',
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              errorText: _value == null ? 'Enter an amount' : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final p in const [50, 80, 100, 120, 150, 200])
                ChoiceChip(
                  label: Text('₹$p'),
                  selected: _value == p,
                  onSelected: (_) => setState(() => _controller.text = '$p'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          CheckboxListTile(
            value: _applyToMonth,
            onChanged: (v) => setState(() => _applyToMonth = v ?? false),
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            title: const Text('Also re-price this month’s entries'),
            subtitle: const Text(
              'Earlier months keep the price they were logged at',
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _value == null
              ? null
              : () => Navigator.pop(context, (_value!, _applyToMonth)),
          child: const Text('Save'),
        ),
      ],
    );
  }
}
