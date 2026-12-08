import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tiftim/main.dart';
import 'package:tiftim/models.dart';
import 'package:tiftim/nav.dart';
import 'package:tiftim/services/repository.dart';
import 'package:tiftim/services/store.dart';

/// In-memory repository so tests don't touch platform storage.
class FakeRepository extends Repository {
  MealLog log = {};
  AppSettings settings = AppSettings.defaults();

  @override
  Future<MealLog> loadLog() async =>
      Repository.decodeLog(Repository.encodeLog(log));
  @override
  Future<void> saveLog(MealLog l) async =>
      log = Repository.decodeLog(Repository.encodeLog(l));
  @override
  Future<AppSettings> loadSettings() async => settings;
  @override
  Future<void> saveSettings(AppSettings s) async => settings = s;
}

Future<AppStore> makeStore([FakeRepository? repo]) async {
  final store = AppStore(
    repository: repo ?? FakeRepository(),
    notificationsEnabled: false,
  );
  await store.load();
  return store;
}

void main() {
  group('AppStore', () {
    test('defaults to ₹100 per meal with reminders on', () async {
      final store = await makeStore();
      for (final m in Meal.values) {
        expect(store.settings.prices[m], 100);
        expect(store.settings.reminders[m]!.enabled, isTrue);
      }
    });

    test('toggle ticks and unticks a meal', () async {
      final store = await makeStore();
      final day = DateTime(2026, 12, 7);
      expect(await store.toggle(day, Meal.lunch), isTrue);
      expect(store.isTaken(day, Meal.lunch), isTrue);
      expect(await store.toggle(day, Meal.lunch), isFalse);
      expect(store.isTaken(day, Meal.lunch), isFalse);
      expect(store.log, isEmpty);
    });

    test('month summary sums counts and costs per meal', () async {
      final store = await makeStore();
      await store.setTaken(DateTime(2026, 12, 1), Meal.breakfast, true);
      await store.setTaken(DateTime(2026, 12, 1), Meal.dinner, true);
      await store.setPrice(Meal.lunch, 150);
      await store.setTaken(DateTime(2026, 12, 2), Meal.lunch, true);
      await store.setTaken(
        DateTime(2026, 11, 30),
        Meal.lunch,
        true,
      ); // other month

      final dec = store.monthSummary(2026, 12);
      expect(dec.totalMeals, 3);
      expect(dec.totalCost, 100 + 100 + 150);
      expect(dec.counts[Meal.lunch], 1);
      expect(dec.daysWithMeals, 2);
      expect(store.monthSummary(2026, 11).totalCost, 150);
    });

    test(
      'changing price keeps old entries unless re-pricing the month',
      () async {
        final store = await makeStore();
        final now = DateTime.now();
        final thisMonth = DateTime(now.year, now.month, 1);
        final lastMonth = DateTime(now.year, now.month - 1, 1);
        await store.setTaken(thisMonth, Meal.dinner, true);
        await store.setTaken(lastMonth, Meal.dinner, true);

        await store.setPrice(Meal.dinner, 120);
        expect(store.entry(thisMonth, Meal.dinner)!.price, 100);

        await store.setPrice(Meal.dinner, 130, applyToMonth: true);
        expect(store.entry(thisMonth, Meal.dinner)!.price, 130);
        expect(store.entry(lastMonth, Meal.dinner)!.price, 100);
      },
    );

    test('allMonths spans first logged month to now, newest first', () async {
      final store = await makeStore();
      await store.setTaken(DateTime(2026, 9, 15), Meal.lunch, true);
      final months = store.allMonths(now: DateTime(2026, 12, 7));
      expect(months.map((m) => m.month).toList(), [12, 11, 10, 9]);
      expect(months.last.totalCost, 100);
    });

    test('data survives a reload from storage', () async {
      final repo = FakeRepository();
      final a = await makeStore(repo);
      await a.setTaken(DateTime(2026, 12, 7), Meal.breakfast, true);
      await a.setReminder(Meal.dinner, enabled: false);
      final b = await makeStore(repo);
      expect(b.isTaken(DateTime(2026, 12, 7), Meal.breakfast), isTrue);
      expect(b.settings.reminders[Meal.dinner]!.enabled, isFalse);
    });

    test('markTaken (notification action) does not double-log', () async {
      final repo = FakeRepository();
      // markTaken goes through loadLog/saveLog, so the fake covers it.
      expect(await repo.markTaken(DateTime(2026, 12, 7), Meal.lunch), isTrue);
      expect(await repo.markTaken(DateTime(2026, 12, 7), Meal.lunch), isFalse);
      expect(repo.log['2026-12-07']!.length, 1);
    });
  });

  testWidgets('tapping a meal card logs it and updates the month total', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = await makeStore();
    await tester.pumpWidget(TiftimApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('0 of 3 done'), findsOneWidget);
    await tester.tap(find.text('Lunch').last);
    await tester.pumpAndSettle();

    expect(store.isTaken(DateTime.now(), Meal.lunch), isTrue);
    expect(find.text('1 of 3 done'), findsOneWidget);
    expect(find.text('₹100'), findsWidgets);

    // Tap again to remove (mistake).
    Nav.messenger.currentState!.removeCurrentSnackBar();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Lunch').last);
    await tester.pumpAndSettle();
    expect(store.isTaken(DateTime.now(), Meal.lunch), isFalse);

    // Undo from the snackbar brings it back.
    await tester.tap(find.text('Undo'));
    await tester.pumpAndSettle();
    expect(store.isTaken(DateTime.now(), Meal.lunch), isTrue);
  });

  testWidgets('all tabs render', (tester) async {
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = await makeStore();
    await store.setTaken(DateTime.now(), Meal.breakfast, true);
    await tester.pumpWidget(TiftimApp(store: store));
    await tester.pumpAndSettle();
    for (final label in ['Calendar', 'Spends', 'Settings', 'Today']) {
      await tester.tap(find.widgetWithText(NavigationDestination, label));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    }
  });
}
