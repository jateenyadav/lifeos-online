import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/main.dart';
import 'package:lifeos_mobile/spendsense/features/khata/khata_screen.dart';
import 'package:lifeos_mobile/theme/theme_controller.dart';
import 'package:lifeos_mobile/theme/tokens.dart';
import 'spendsense/widget/helpers.dart' show settle;
import 'support/auth_fixture.dart';

void main() {
  Future<void> openMore(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('nav_more')));
    await tester.pumpAndSettle();
  }

  lifeTest('theme toggle switches light / dark and is saved on the device', (
    tester,
  ) async {
    final prefs = MemoryPreferenceStore();
    final theme = ThemeController(prefs);
    await theme.load();
    final controller = makeController(
      store: MemoryTokenStore()..token = 's',
      respond: (_) async => jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(
      withMoney(LifeOsApp(controller: controller, theme: theme)),
    );
    await tester.pumpAndSettle();
    await openMore(tester);
    await tester.ensureVisible(find.text('Dark'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(prefs.values['theme'], 'dark');
    final ctx = tester.element(find.byKey(const Key('theme_toggle')));
    expect(Theme.of(ctx).brightness, Brightness.dark);
    expect(ctx.lc.bg, LifeColors.darkTokens.bg);
    await tester.ensureVisible(find.text('Light'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(prefs.values['theme'], 'light');
    expect(
      Theme.of(
        tester.element(find.byKey(const Key('theme_toggle'))),
      ).brightness,
      Brightness.light,
    );
    final restored = ThemeController(prefs);
    await restored.load();
    expect(restored.mode, ThemeMode.light);
    await tester.ensureVisible(find.byKey(const Key('lumi_toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('lumi_toggle')));
    await tester.pumpAndSettle();
    expect(prefs.values['lumi'], 'off');
  });

  for (final available in [false, true]) {
    lifeTest(
      'AI is ${available ? 'shown' : 'hidden'} when LifeOS AI available=$available',
      (tester) async {
        final controller = makeController(
          store: MemoryTokenStore()..token = 's',
          respond: (_) async => jsonResponse({'user': testAccount}),
          aiRespond: (_) async => jsonResponse({
            'lifeos': {'available': available},
          }),
        );
        addTearDown(controller.dispose);
        await controller.restoreSession();
        await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('today_ai')),
          available ? findsOneWidget : findsNothing,
        );
        await openMore(tester);
        expect(
          find.byKey(const Key('more_ai')),
          available ? findsOneWidget : findsNothing,
        );
        expect(find.textContaining('Ollama'), findsNothing);
      },
    );
  }

  lifeTest('Money is the whole SpendSense app with its own sections', (
    tester,
  ) async {
    final controller = makeController(
      store: MemoryTokenStore()..token = 's',
      respond: (_) async => jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('main_nav')), findsOneWidget);

    await tester.tap(find.byKey(const Key('nav_money')));
    await settle(tester, rounds: 10);
    // First visit: SpendSense's own Google sign-in that restores its backup.
    expect(find.text('Welcome to SpendSense'), findsOneWidget);
    await skipMoneyWelcome(tester);
    // The bottom bar stays the same; Money's five sections are tabs on top.
    expect(find.byKey(const Key('money_nav')), findsOneWidget);
    expect(find.byKey(const Key('main_nav')), findsOneWidget);
    expect(find.byKey(const Key('money_exit')), findsNothing);
    expect(find.text('SpendSense'), findsWidgets);

    await tester.tap(find.byKey(const Key('money_nav_khata')));
    await settle(tester, rounds: 10);
    expect(find.text('Khata'), findsWidgets);

    // A form hides the tabs; closing it brings them back.
    await tester.tap(find.byKey(const Key('money_nav_home')));
    await settle(tester, rounds: 10);
    final expense = find.byIcon(Icons.remove_circle_outline);
    await tester.ensureVisible(expense);
    await settle(tester);
    await tester.tap(expense);
    await settle(tester, rounds: 10);
    expect(find.text('Add transaction'), findsOneWidget);
    expect(find.byKey(const Key('money_nav')), findsNothing);
    expect(find.byKey(const Key('main_nav')), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester, rounds: 10);
    expect(find.byKey(const Key('money_nav')), findsOneWidget);

    // Tapping Money again goes back to Money's first screen.
    await tester.tap(find.byKey(const Key('money_nav_khata')));
    await settle(tester, rounds: 10);
    expect(find.byType(KhataScreen), findsOneWidget);
    await tester.tap(find.byKey(const Key('nav_money')));
    await settle(tester, rounds: 10);
    expect(find.byType(KhataScreen), findsNothing);
    expect(find.byKey(const Key('money_nav')), findsOneWidget);

    // Any other space is one tap away.
    await tester.tap(find.byKey(const Key('nav_today')));
    await settle(tester, rounds: 10);
    expect(find.byKey(const Key('money_nav')), findsNothing);
  });

  lifeTest('More opens Drive backup with "Change" Google account and sync', (
    tester,
  ) async {
    final controller = makeController(
      store: MemoryTokenStore()..token = 's',
      respond: (_) async => jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.6;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(withMoney(LifeOsApp(controller: controller)));
    await tester.pumpAndSettle();
    await openMore(tester);
    await tester.tap(find.byKey(const Key('more_drive')));
    await settle(tester, rounds: 12);
    expect(find.text('Google Drive backup'), findsOneWidget);
    await tester.tap(find.byKey(const Key('drive_connect')));
    await settle(tester, rounds: 12);
    expect(find.text('me@example.com'), findsOneWidget);
    expect(find.byKey(const Key('drive_change_account')), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byKey(const Key('drive_sync')),
      300,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Keep in sync with SpendSense'), findsOneWidget);
  });
}
