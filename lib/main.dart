import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'nav.dart';
import 'screens/calendar_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/spends_screen.dart';
import 'screens/today_screen.dart';
import 'services/notifications.dart';
import 'services/store.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final store = AppStore();
  await store.load();
  try {
    await NotificationService.init();
  } catch (e) {
    debugPrint('Tiftim: notifications unavailable: $e');
  }
  runApp(TiftimApp(store: store));
}

class TiftimApp extends StatefulWidget {
  const TiftimApp({super.key, required this.store});
  final AppStore store;

  @override
  State<TiftimApp> createState() => _TiftimAppState();
}

class _TiftimAppState extends State<TiftimApp> with WidgetsBindingObserver {
  AppStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (store.notificationsEnabled) _setUpNotifications();
  }

  Future<void> _setUpNotifications() async {
    NotificationService.onResponse = _handleNotification;
    try {
      await NotificationService.requestPermissions();
      await store.refresh();
      final launch = await NotificationService.launchResponse();
      if (launch != null) _handleNotification(launch);
    } catch (e) {
      debugPrint('Tiftim: notification setup failed: $e');
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Pick up meals ticked from a notification while we were away, roll the
    // reminder window forward, and repaint "today" if the date changed.
    if (state == AppLifecycleState.resumed) store.refresh();
  }

  /// A reminder (or its "Took it" button) was tapped while the app is alive.
  Future<void> _handleNotification(NotificationResponse r) async {
    final target = NotificationService.parsePayload(r.payload);
    if (target == null) return;
    Nav.tab.value = 0;
    final already = store.isTaken(target.day, target.meal);
    if (!already) {
      await store.setTaken(target.day, target.meal, true);
      HapticFeedback.mediumImpact();
    }
    final isToday = dayKey(target.day) == dayKey(DateTime.now());
    final when = isToday ? 'today' : DateFormat('EEE d MMM').format(target.day);
    Nav.showSnack(
      already
          ? '${target.meal.emoji}  ${target.meal.label} was already logged for $when'
          : '${target.meal.emoji}  ${target.meal.label} logged for $when',
      actionLabel: already ? null : 'Undo',
      onAction: () => store.setTaken(target.day, target.meal, false),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      store: store,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) => MaterialApp(
          title: 'Tiftim',
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: Nav.messenger,
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: store.settings.themeMode,
          home: const HomeShell(),
        ),
      ),
    );
  }
}

class HomeShell extends StatelessWidget {
  const HomeShell({super.key});

  static const _pages = [
    TodayScreen(),
    CalendarScreen(),
    SpendsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: Nav.tab,
      builder: (context, index, _) => Scaffold(
        body: SafeArea(
          bottom: false,
          child: IndexedStack(index: index, children: _pages),
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: index,
          onDestinationSelected: (i) {
            HapticFeedback.selectionClick();
            Nav.tab.value = i;
          },
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.restaurant_outlined),
              selectedIcon: Icon(Icons.restaurant_rounded),
              label: 'Today',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Calendar',
            ),
            NavigationDestination(
              icon: Icon(Icons.account_balance_wallet_outlined),
              selectedIcon: Icon(Icons.account_balance_wallet_rounded),
              label: 'Spends',
            ),
            NavigationDestination(
              icon: Icon(Icons.tune_outlined),
              selectedIcon: Icon(Icons.tune_rounded),
              label: 'Settings',
            ),
          ],
        ),
      ),
    );
  }
}
