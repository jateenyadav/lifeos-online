import 'dart:async';
import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/main.dart';
import 'package:lifeos_mobile/screens/home_screen.dart' show navLabels;
import 'package:lifeos_mobile/spendsense/core/money.dart' as ss;
import 'spendsense/widget/helpers.dart' show settle, io;
import 'package:lifeos_mobile/gym/gym_controller.dart';
import 'package:lifeos_mobile/gym/health/gym_health.dart';
import 'support/auth_fixture.dart';
import 'support/workspace_fixture.dart';

void main() {
  Future<void> openSpace(WidgetTester tester, int index) async {
    if (find.byKey(const Key('money_exit')).evaluate().isNotEmpty) {
      await tester.tap(find.byKey(const Key('money_exit')));
      await settle(tester);
    }
    await tester.tap(find.byKey(Key('nav_${navLabels[index].toLowerCase()}')));
    // Money (SpendSense) reads its database with real I/O.
    if (index == 1) {
      await settle(tester, rounds: 10);
      // First visit shows SpendSense's Google sign-in / restore.
      await skipMoneyWelcome(tester);
    } else {
      await tester.pumpAndSettle();
    }
  }

  Future<void> openWorkouts(WidgetTester tester) async {
    await openSpace(tester, 3);
    await tester.ensureVisible(find.byKey(const Key('habits_workouts')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('habits_workouts')));
    await tester.pumpAndSettle();
  }

  Future<void> save(WidgetTester tester) async {
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
  }

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  lifeTest('restores Today and opens all independent spaces', (tester) async {
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    for (final label in navLabels) {
      expect(find.byKey(Key('nav_${label.toLowerCase()}')), findsOneWidget);
      expect(find.bySemanticsLabel(label), findsWidgets);
    }
    expect(find.byKey(const Key('today_summary')), findsOneWidget);
    for (final entry in {
      1: 'SpendSense',
      2: 'Notes & reminders',
      3: 'Daily routines',
      4: 'Quick session (10 min)',
      5: 'Appearance',
    }.entries) {
      await openSpace(tester, entry.key);
      expect(find.text(entry.value), findsWidgets);
      expect(tester.takeException(), isNull);
    }
    // Habits is routines only; the old journal hides while it is empty.
    await openSpace(tester, 3);
    expect(find.byKey(const Key('habits_workouts')), findsNothing);
    // Today's + Workout opens Gym → Workout (exercise picker, watch import).
    await openSpace(tester, 0);
    await tester.ensureVisible(find.byKey(const Key('today_add_workout')));
    await tester.tap(find.byKey(const Key('today_add_workout')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workout_start')), findsOneWidget);
    expect(find.byKey(const Key('workout_watch')), findsOneWidget);
  });

  lifeTest('sharing a payment screenshot to LifeOS opens Money', (
    tester,
  ) async {
    final native = FakeGymNative()..open = GymController.moneyShareOpen;
    final previous = GymEnv.native;
    GymEnv.native = () => native;
    addTearDown(() => GymEnv.native = previous);
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await settle(tester, rounds: 10);
    // Money (SpendSense, whose reader takes the shared images) is open,
    // without tapping the Money tab.
    expect(find.byKey(const Key('today_summary')), findsNothing);
    await skipMoneyWelcome(tester);
    expect(find.text('SpendSense'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  lifeTest('with the keyboard open, Money forms reach right down to the '
      'keyboard (like SpendSense on its own)', (tester) async {
    final native = FakeGymNative()..open = GymController.moneyShareOpen;
    final previous = GymEnv.native;
    GymEnv.native = () => native;
    addTearDown(() => GymEnv.native = previous);
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await settle(tester, rounds: 10);
    await skipMoneyWelcome(tester);
    final inMoney = tester.element(find.text('SpendSense').first);
    unawaited(GoRouter.of(inMoney).push('/txn/new'));
    await settle(tester, rounds: 10);
    final form = find.byType(Scaffold).last;
    final screen = tester.view.physicalSize / tester.view.devicePixelRatio;
    // No keyboard: the form stops above LifeOS's nav bar.
    expect(tester.getRect(form).bottom, lessThan(screen.height - 40));
    // Keyboard up: the nav bar is under the keyboard, so the form ends
    // exactly at the keyboard's top edge, not a nav bar's height above it.
    const keyboard = 250.0;
    tester.view.viewInsets = FakeViewPadding(
      bottom: keyboard * tester.view.devicePixelRatio,
    );
    addTearDown(tester.view.resetViewInsets);
    await settle(tester, rounds: 5);
    expect(tester.getRect(form).bottom, screen.height - keyboard);
    // ...and so does the form's scrolling list: the keyboard is not taken
    // off a second time (that left the form blank under its first fields).
    final list = find.descendant(of: form, matching: find.byType(Scrollable));
    expect(
      tester.getRect(list.first).bottom,
      greaterThan(screen.height - keyboard - 1),
    );
    expect(tester.takeException(), isNull);
  });

  lifeTest('creates and edits a note through the shared authenticated API', (
    tester,
  ) async {
    final fixture = WorkspaceFixture();
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
      workspaceRespond: fixture.respond,
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    await openSpace(tester, 2);
    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Title'), 'A real note');
    await tester.enterText(field('Details'), 'My saved thought');
    await save(tester);
    expect(find.text('A real note'), findsOneWidget);
    expect(fixture.data['notes']!.first['body'], 'My saved thought');
    expect(
      fixture.requests.last.headers['Authorization'],
      'Bearer saved-session',
    );
    await tester.ensureVisible(find.byTooltip('Actions for A real note'));
    await tester.tap(find.byTooltip('Actions for A real note'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Edit'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Title'), 'Updated real note');
    await save(tester);
    expect(find.text('Updated real note'), findsOneWidget);
    expect(fixture.data['notes']!.length, 1);
  });

  lifeTest('creates a routine and persists reversible daily check-ins', (
    tester,
  ) async {
    final fixture = WorkspaceFixture();
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
      workspaceRespond: fixture.respond,
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    await openSpace(tester, 3);
    await tester.tap(find.text('Add routine'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Title'), 'My daily skin care');
    await save(tester);
    await tester.ensureVisible(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(
      (fixture.data['routines']!.first['completedDates'] as List).length,
      1,
    );
    await openSpace(tester, 0);
    await tester.ensureVisible(find.byType(Checkbox).first);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
    await tester.tap(find.byType(Checkbox).first);
    await tester.pumpAndSettle();
    expect(fixture.data['routines']!.first['completedDates'], isEmpty);
  });

  lifeTest('the old workout journal stays readable; Today\'s Payment opens '
      'Money and saves there', (tester) async {
    final fixture = WorkspaceFixture();
    fixture.data['workouts']!.add({
      'id': 'w1',
      'title': 'Morning walk',
      'date': '2026-01-05',
      'type': 'Cardio',
      'duration': 20,
      'exercises': '',
      'effort': 'Easy',
    });
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
      workspaceRespond: fixture.respond,
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    await openWorkouts(tester);
    expect(find.text('Morning walk'), findsWidgets);
    await tester.pageBack();
    await tester.pumpAndSettle();

    await openSpace(tester, 0);
    await tester.ensureVisible(find.byKey(const Key('today_add_payment')));
    await tester.tap(find.byKey(const Key('today_add_payment')));
    await settle(tester, rounds: 14);
    expect(find.byKey(const Key('money_nav')), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Amount'),
      '25.05',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Paid to / description'),
      'Lunch',
    );
    await tester.ensureVisible(find.text('Save'));
    await tester.tap(find.text('Save'));
    await settle(tester, rounds: 14);
    final rows = await io(
      tester,
      () => moneyEnv.db.select(moneyEnv.db.transactions).get(),
    );
    expect(rows, hasLength(1));
    expect(rows.single.amountPaise, 2505);
    expect(ss.Money.format(rows.single.amountPaise), contains('25.05'));
  });

  lifeTest('failed saves retain the draft and never claim success', (
    tester,
  ) async {
    final fixture = WorkspaceFixture();
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
      workspaceRespond: fixture.respond,
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    await openSpace(tester, 2);
    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Title'), 'Keep my draft');
    fixture.failSave = true;
    await save(tester);
    expect(find.text('Cannot save right now.'), findsOneWidget);
    expect(
      tester.widget<TextFormField>(field('Title')).controller!.text,
      'Keep my draft',
    );
    expect(fixture.data['notes'], isEmpty);
  });

  lifeTest(
    'logout errors remain visible and successful logout returns to login',
    (tester) async {
      var failLogout = true;
      final tokenStore = MemoryTokenStore()..token = 'saved-session';
      final controller = makeController(
        store: tokenStore,
        respond: (request) async => request.url.path == '/api/auth/logout'
            ? failLogout
                  ? jsonResponse({
                      'message': 'Please try signing out again.',
                    }, 503)
                  : jsonResponse({}, 204)
            : jsonResponse({'user': testAccount}),
      );
      addTearDown(controller.dispose);
      await controller.restoreSession();
      await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
      await tester.pumpAndSettle();
      await openSpace(tester, 5);
      await tester.ensureVisible(find.byKey(const Key('more_sign_out')));
      await tester.tap(find.byKey(const Key('more_sign_out')));
      await tester.pumpAndSettle();
      expect(find.text('Please try signing out again.'), findsOneWidget);
      failLogout = false;
      await tester.ensureVisible(find.byKey(const Key('more_sign_out')));
      await tester.tap(find.byKey(const Key('more_sign_out')));
      await tester.pumpAndSettle();
      expect(find.text('Welcome back.'), findsOneWidget);
      expect(find.byKey(const Key('main_nav')), findsNothing);
      expect(tokenStore.token, isNull);
    },
  );

  lifeTest('expired sessions close the editor and return to login', (
    tester,
  ) async {
    final fixture = WorkspaceFixture();
    final tokenStore = MemoryTokenStore()..token = 'saved-session';
    final controller = makeController(
      store: tokenStore,
      respond: (_) async => jsonResponse({'user': testAccount}),
      workspaceRespond: (request) async => request.method == 'GET'
          ? fixture.respond(request)
          : jsonResponse({
              'message': 'Your session has expired. Please sign in again.',
            }, 401),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    await openSpace(tester, 2);
    await tester.tap(find.text('New note'));
    await tester.pumpAndSettle();
    await tester.enterText(field('Title'), 'An expired draft');
    await save(tester);
    expect(find.text('Welcome back.'), findsOneWidget);
    expect(controller.account, isNull);
    expect(tokenStore.token, isNull);
    expect(fixture.data['notes'], isEmpty);
    expect(tester.takeException(), isNull);
  });

  lifeTest('all entry editors fit a narrow phone with enlarged text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(280, 640);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final controller = makeController(
      store: MemoryTokenStore()..token = 'saved-session',
      respond: (_) async => jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    for (final entry in [(2, 'New note'), (3, 'Add routine')]) {
      await openSpace(tester, entry.$1);
      await tester.ensureVisible(find.text(entry.$2));
      await tester.tap(find.text(entry.$2));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('Save'));
      expect(find.text('Save').hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  for (final size in [
    const Size(390, 844),
    const Size(280, 640),
    const Size(320, 740),
    const Size(844, 390),
    const Size(1024, 768),
  ]) {
    lifeTest('spaces fit $size with enlarged text', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final controller = makeController(
        store: MemoryTokenStore()..token = 'saved-session',
        respond: (_) async => jsonResponse({'user': testAccount}),
      );
      addTearDown(controller.dispose);
      await controller.restoreSession();
      await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      for (var index = 1; index < 5; index++) {
        await openSpace(tester, index);
        final e = tester.takeException();
        if (e != null) debugPrint('OVERFLOW at space $index: $e');
        expect(e, isNull);
      }
      await openSpace(tester, 1);
      for (final tab in ['payments', 'accounts', 'khata', 'insights', 'home']) {
        await tester.tap(find.byKey(Key('money_nav_$tab')));
        await settle(tester, rounds: 8);
        final e = tester.takeException();
        if (e != null) debugPrint('OVERFLOW at $tab: $e');
        expect(e, isNull);
      }
    });
  }
}
