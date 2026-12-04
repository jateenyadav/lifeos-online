import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'dart:ui' show Tristate;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:lifeos_mobile/gym/data/models.dart' show dateKey;
import 'package:lifeos_mobile/main.dart';
import 'package:lifeos_mobile/screens/home_screen.dart' show navLabels;
import 'package:lifeos_mobile/theme/app_theme.dart';
import 'package:lifeos_mobile/theme/theme_controller.dart';
import 'package:lifeos_mobile/theme/tokens.dart';
import 'package:lifeos_mobile/widgets/look_fx.dart';
import 'spendsense/widget/helpers.dart' show settle;
import 'support/auth_fixture.dart';

/// Beast Mode and Level Up (docs/design/LOOKS.md).
void main() {
  /// A few days of gym records, so the Gym screens have real content.
  Map<String, dynamic> gymSync() {
    final now = DateTime.now();
    String day(int back) =>
        dateKey(DateTime(now.year, now.month, now.day - back));
    final at = now.millisecondsSinceEpoch;
    Map<String, dynamic> change(String col, String id, Map data) => {
      'col': col,
      'id': id,
      'updatedAt': at,
      'deleted': false,
      'data': data,
    };
    return {
      'cursor': 1,
      'more': false,
      'changes': [
        change('profile', 'me', {
          'sex': 'male',
          'birthYear': 1999,
          'heightCm': 174,
          'weightKg': 71.5,
          'stepGoal': 8000,
          'gymDaysPerWeek': 3,
        }),
        for (var i = 1; i <= 9; i++)
          change('day', day(i), {
            'gym': i.isOdd,
            'food': i % 3 == 0,
            'steps': i % 2 == 0,
            'note': i == 2 ? 'Felt strong' : '',
          }),
        change('health', day(0), {
          'steps': 6240,
          'source': 'phone',
          'syncedAt': now.toUtc().toIso8601String(),
        }),
        change('session', '7f1c2a8e-1111-4a5b-9c3d-000000000001', {
          'date': day(1),
          'title': 'Push day',
          'startedAt': now
              .subtract(const Duration(days: 1, hours: 1))
              .toUtc()
              .toIso8601String(),
          'endedAt': now
              .subtract(const Duration(days: 1))
              .toUtc()
              .toIso8601String(),
          'entries': [
            {
              'exerciseId': 'Barbell_Bench_Press_-_Medium_Grip',
              'sets': [
                {'reps': 8, 'weightKg': 60, 'done': true},
                {'reps': 8, 'weightKg': 62.5, 'done': true},
              ],
            },
          ],
        }),
        change('meal', '7f1c2a8e-2222-4a5b-9c3d-000000000002', {
          'date': day(0),
          'slot': 'lunch',
          'name': 'Dal rice',
          'kcal': 620,
          'proteinG': 22,
        }),
      ],
    };
  }

  var synced = false;
  Future<http.Response> respond(http.Request request) async {
    if (request.url.path == '/api/gym/sync') {
      final first = !synced;
      synced = true;
      return jsonResponse(
        first ? gymSync() : {'cursor': 1, 'more': false, 'changes': []},
      );
    }
    return jsonResponse({'user': testAccount});
  }

  Future<ThemeController> themeFor(
    Look look, [
    MemoryPreferenceStore? p,
    ThemeMode mode = ThemeMode.dark,
  ]) async {
    final prefs = p ?? MemoryPreferenceStore();
    prefs.values['look'] = look.id;
    prefs.values['theme'] = mode.name;
    final theme = ThemeController(prefs);
    await theme.load();
    return theme;
  }

  Future<void> signedIn(WidgetTester tester, ThemeController theme) async {
    synced = false;
    final controller = makeController(
      store: MemoryTokenStore()..token = 's',
      respond: respond,
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(
      withMoney(LifeOsApp(controller: controller, theme: theme)),
    );
    await tester.pumpAndSettle();
  }

  group('ThemeController look', () {
    tearDown(() => ThemeController.defaultLook = Look.classic);

    test('defaults to Beast Mode and is saved on the device', () async {
      ThemeController.defaultLook = Look.beast;
      final prefs = MemoryPreferenceStore();
      final theme = ThemeController(prefs);
      await theme.load();
      expect(theme.look, Look.beast);
      expect(theme.effectiveMode, ThemeMode.system);
      await theme.setLook(Look.arcade);
      expect(prefs.values['look'], 'arcade');
      final again = ThemeController(prefs);
      await again.load();
      expect(again.look, Look.arcade);
      await again.setLook(Look.classic);
      await again.setMode(ThemeMode.light);
      final third = ThemeController(prefs);
      await third.load();
      expect(third.look, Look.classic);
      expect(third.effectiveMode, ThemeMode.light);
    });

    test('an unknown saved value falls back to Beast Mode', () async {
      final prefs = MemoryPreferenceStore()..values['look'] = 'neon';
      final theme = ThemeController(prefs);
      await theme.load();
      expect(theme.look, Look.beast);
      expect(Look.fromId(null), Look.beast);
      expect(Look.values.map((l) => l.id), ['beast', 'arcade', 'classic']);
    });

    test(
      'every look follows Light / Dark / System, saved per device',
      () async {
        for (final look in Look.values) {
          for (final mode in ThemeMode.values) {
            final prefs = MemoryPreferenceStore();
            final theme = ThemeController(prefs);
            await theme.setLook(look);
            await theme.setMode(mode);
            expect(theme.effectiveMode, mode);
            final again = ThemeController(prefs);
            await again.load();
            expect((again.look, again.effectiveMode), (look, mode));
          }
        }
      },
    );

    test('Beast Mode and Level Up have light and dark palettes (§1b)', () {
      expect(
        LifeColors.of(Look.beast, Brightness.dark).bg,
        LifeColors.beastTokens.bg,
      );
      expect(
        LifeColors.of(Look.arcade, Brightness.dark).bg,
        LifeColors.arcadeTokens.bg,
      );
      final beast = LifeColors.of(Look.beast, Brightness.light);
      final arcade = LifeColors.of(Look.arcade, Brightness.light);
      expect(beast.bg, const Color(0xFFF2F2EC));
      expect(beast.text, const Color(0xFF0B0B0B));
      expect(beast.primary, LifeColors.lime);
      expect(beast.link, const Color(0xFF4A5C00));
      expect(beast.ink(LifeColors.hotOrange), const Color(0xFFB83200));
      expect(arcade.bg, const Color(0xFFF1ECFF));
      expect(arcade.text, const Color(0xFF1A1040));
      expect(arcade.link, const Color(0xFF006E7F));
      expect(arcade.ink(LifeColors.pixelGreen), const Color(0xFF1F6B12));
      expect(arcade.headingShadows(16)!.single.color, LifeColors.pixelPink);
      for (final look in [Look.beast, Look.arcade]) {
        for (final b in Brightness.values) {
          final theme = buildTheme(b, look);
          expect(theme.brightness, b);
          expect(theme.extension<LifeColors>()!.look, look);
          expect(theme.extension<LifeColors>()!.dark, b == Brightness.dark);
        }
      }
    });

    test('light palettes keep text and accent inks at 4.5:1 or more', () {
      double ratio(Color a, Color b) {
        final la = a.computeLuminance(), lb = b.computeLuminance();
        return (math.max(la, lb) + .05) / (math.min(la, lb) + .05);
      }

      for (final look in [Look.beast, Look.arcade]) {
        final c = LifeColors.of(look, Brightness.light);
        for (final ground in [c.bg, c.surface, c.surface2]) {
          for (final ink in [
            c.text,
            c.muted,
            c.link,
            for (final accent in [
              LifeColors.lime,
              LifeColors.hotOrange,
              LifeColors.pixelCyan,
              LifeColors.pixelGreen,
              LifeColors.pixelYellow,
              LifeColors.pixelPink,
            ])
              c.ink(accent),
          ]) {
            expect(
              ratio(ink, ground),
              greaterThanOrEqualTo(4.5),
              reason: '${look.id}: $ink on $ground',
            );
          }
        }
        // Black text on the loud fills.
        for (final fill in [c.primary, c.hot, LifeColors.lime]) {
          expect(ratio(const Color(0xFF000000), fill), greaterThan(4.5));
        }
      }
    });
  });

  lifeTest('the Look picker switches looks and saves them; the light/dark '
      'choice shows in every look', (tester) async {
    final prefs = MemoryPreferenceStore();
    final theme = await themeFor(Look.classic, prefs);
    await signedIn(tester, theme);
    await tester.tap(find.byKey(const Key('nav_more')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('theme_toggle')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const Key('look_beast')));
    await tester.tap(find.byKey(const Key('look_beast')));
    await tester.pumpAndSettle();
    expect(prefs.values['look'], 'beast');
    expect(find.byKey(const Key('theme_toggle')), findsOneWidget);
    var ctx = tester.element(find.byKey(const Key('look_beast')));
    expect(ctx.lc.bg, LifeColors.beastTokens.bg);
    expect(Theme.of(ctx).brightness, Brightness.dark);

    // Beast Mode light: picked from the same choice, saved, and applied.
    await tester.ensureVisible(find.byKey(const Key('theme_toggle')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('theme_toggle')),
        matching: find.text('Light'),
      ),
    );
    await tester.pumpAndSettle();
    expect(prefs.values['theme'], 'light');
    ctx = tester.element(find.byKey(const Key('look_beast')));
    expect(ctx.lc.bg, LifeColors.beastLightTokens.bg);
    expect(Theme.of(ctx).brightness, Brightness.light);
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('theme_toggle')),
        matching: find.text('Dark'),
      ),
    );
    await tester.pumpAndSettle();
    expect(prefs.values['theme'], 'dark');
    ctx = tester.element(find.byKey(const Key('look_beast')));
    final node = tester.getSemantics(find.byKey(const Key('look_beast')));
    expect(node.label, 'Beast Mode look');
    expect(node.flagsCollection.isSelected, Tristate.isTrue);

    await tester.ensureVisible(find.byKey(const Key('look_arcade')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('look_arcade')));
    await tester.pumpAndSettle();
    expect(prefs.values['look'], 'arcade');
    ctx = tester.element(find.byKey(const Key('look_arcade')));
    expect(ctx.lc.primary, LifeColors.pixelPink);
    expect(find.byKey(const Key('theme_toggle')), findsOneWidget);
    await tester.ensureVisible(find.byKey(const Key('theme_toggle')));
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byKey(const Key('theme_toggle')),
        matching: find.text('Light'),
      ),
    );
    await tester.pumpAndSettle();
    ctx = tester.element(find.byKey(const Key('look_arcade')));
    expect(ctx.lc.bg, LifeColors.arcadeLightTokens.bg);
    expect(Theme.of(ctx).brightness, Brightness.light);

    await tester.ensureVisible(find.byKey(const Key('look_classic')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('look_classic')));
    await tester.pumpAndSettle();
    expect(prefs.values['look'], 'classic');
    expect(find.byKey(const Key('theme_toggle')), findsOneWidget);
  });

  testWidgets('Level Up shows a LEVEL UP banner that slides away', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.dark, Look.arcade),
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () => showLevelUp(context, 13),
            child: const Text('go'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('go'));
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('LEVEL UP! LVL 13'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('LEVEL UP! LVL 13'), findsNothing);
  });

  lifeTest('Beast Mode login: copy, and signing in with LET’S GO', (
    tester,
  ) async {
    final controller = makeController(
      respond: (_) async => jsonResponse({'token': 't', 'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(
      withMoney(
        LifeOsApp(
          controller: controller,
          theme: ThemeController(MemoryPreferenceStore(), look: Look.beast),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('NO ZERO\nDAYS.'), findsOneWidget);
    expect(
      find.text('Your gym, your food, your steps. One app. Now go.'),
      findsOneWidget,
    );
    expect(find.text('GET IN'), findsOneWidget);
    expect(find.text('NEW HERE? JOIN'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.enterText(find.byType(TextFormField).at(0), 'learner');
    await tester.enterText(find.byType(TextFormField).at(1), 'password1');
    await tester.ensureVisible(find.text('LET’S GO'));
    await tester.tap(find.text('LET’S GO'));
    await tester.pumpAndSettle();
    expect(controller.account?.id, 'user-1');
    expect(find.byKey(const Key('main_nav')), findsOneWidget);
  });

  lifeTest('Level Up login: copy and the new-player form', (tester) async {
    final controller = makeController(respond: (_) async => jsonResponse({}));
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await tester.pumpWidget(
      withMoney(
        LifeOsApp(
          controller: controller,
          theme: ThemeController(MemoryPreferenceStore(), look: Look.arcade),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('PLAYER 1\nREADY?'), findsOneWidget);
    expect(find.text('> LOG IN'), findsOneWidget);
    expect(find.text('PRESS START'), findsOneWidget);
    expect(find.text('GOOGLE'), findsOneWidget);
    expect(find.bySemanticsLabel('Pixel lifter'), findsOneWidget);
    await tester.ensureVisible(find.text('NEW PLAYER'));
    await tester.tap(find.text('NEW PLAYER'));
    await tester.pumpAndSettle();
    expect(find.text('> NEW PLAYER'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(4));
  });

  for (final look in [Look.beast, Look.arcade]) {
    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      lifeTest('${look.label} ${mode.name}: Gym header shows XP, the tick '
          'celebrates', (tester) async {
        await signedIn(tester, await themeFor(look, null, mode));
        expect(
          Theme.of(
            tester.element(find.byKey(const Key('main_nav'))),
          ).brightness,
          mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
        );
        await tester.tap(find.byKey(const Key('nav_gym')));
        await tester.pumpAndSettle();
        if (look == Look.beast) {
          expect(find.byKey(const Key('gym_day_number')), findsOneWidget);
          expect(find.text('YOU SAID YOU WOULD.'), findsOneWidget);
          expect(find.text("STREAK. DON'T BREAK IT."), findsOneWidget);
        } else {
          expect(find.byKey(const Key('gym_xp')), findsOneWidget);
          expect(find.text('SHOW UP'), findsOneWidget);
          expect(find.text('WEEK COMBO'), findsOneWidget);
          expect(find.text('FUEL'), findsOneWidget);
        }
        expect(find.textContaining('LVL'), findsWidgets);
        await tester.tap(find.byKey(const Key('gym_tick')));
        await tester.pump(const Duration(milliseconds: 300));
        expect(
          find.text(look == Look.beast ? 'BEAST.' : '+50 XP'),
          findsOneWidget,
        );
        await tester.pumpAndSettle();
        expect(
          find.text(look == Look.beast ? 'BEAST.' : '+50 XP'),
          findsNothing,
        );
        expect(tester.takeException(), isNull);
      });
    }

    lifeTest('${look.label}: no celebration under reduced motion', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await signedIn(tester, await themeFor(look));
      await tester.tap(find.byKey(const Key('nav_gym')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('gym_tick')));
      await tester.pump();
      expect(find.text(look == Look.beast ? 'BEAST.' : '+50 XP'), findsNothing);
    });

    for (final mode in [ThemeMode.dark, ThemeMode.light]) {
      for (final size in [
        const Size(390, 844),
        const Size(280, 640),
        const Size(320, 740),
        const Size(844, 390),
        const Size(1024, 768),
      ]) {
        lifeTest('${look.label} ${mode.name}: login, spaces, Gym tabs and a '
            'workout fit $size with enlarged text', (tester) async {
          tester.view.physicalSize = size;
          tester.view.devicePixelRatio = 1;
          tester.platformDispatcher.textScaleFactorTestValue = 2;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          void check(String where) {
            final e = tester.takeException();
            if (e != null) {
              debugPrint('OVERFLOW (${look.id} ${mode.name}) at $where: $e');
            }
            expect(e, isNull, reason: where);
          }

          // Signed out: the login and registration screens.
          final out = makeController(respond: (_) async => jsonResponse({}));
          addTearDown(out.dispose);
          await out.restoreSession();
          await tester.pumpWidget(
            withMoney(
              LifeOsApp(
                controller: out,
                theme: await themeFor(look, null, mode),
              ),
            ),
          );
          await tester.pumpAndSettle();
          check('login');
          final switchText = look == Look.beast
              ? 'NEW HERE? JOIN'
              : 'NEW PLAYER';
          await tester.ensureVisible(find.text(switchText));
          await tester.tap(find.text(switchText));
          await tester.pumpAndSettle();
          check('registration');
          await endMoney(tester);

          await signedIn(tester, await themeFor(look, null, mode));
          check('today');
          for (var index = 1; index < navLabels.length; index++) {
            if (find.byKey(const Key('money_exit')).evaluate().isNotEmpty) {
              await tester.tap(find.byKey(const Key('money_exit')));
              await settle(tester);
            }
            await tester.tap(
              find.byKey(Key('nav_${navLabels[index].toLowerCase()}')),
            );
            if (index == 1) {
              await settle(tester, rounds: 10);
              await skipMoneyWelcome(tester);
              for (final tab in ['payments', 'home']) {
                await tester.tap(find.byKey(Key('money_nav_$tab')));
                await settle(tester, rounds: 8);
                check('money $tab');
              }
            } else {
              await tester.pumpAndSettle();
            }
            check('space ${navLabels[index]}');
          }
          await tester.tap(find.byKey(const Key('nav_gym')));
          await tester.pumpAndSettle();
          for (final tab in [
            'workout',
            'food',
            'progress',
            'calendar',
            'today',
          ]) {
            final pill = find.byKey(Key('gym_tab_$tab'));
            for (var i = 0; i < 10 && pill.evaluate().isEmpty; i++) {
              await tester.drag(
                find.byKey(const Key('gym_tabs')),
                Offset(tab == 'today' ? 400 : -150, 0),
              );
              await tester.pumpAndSettle();
            }
            await tester.ensureVisible(pill);
            await tester.pumpAndSettle();
            await tester.tap(find.byKey(Key('gym_tab_$tab')));
            await tester.pumpAndSettle();
            check('gym $tab');
          }
          await tester.ensureVisible(find.byKey(const Key('gym_quick')));
          await tester.pumpAndSettle();
          // Very large text makes the card taller than the screen: tap its top.
          await tester.tapAt(
            tester.getTopLeft(find.byKey(const Key('gym_quick'))) +
                const Offset(24, 24),
          );
          await tester.pumpAndSettle();
          check('workout');
          expect(find.byKey(const Key('session_clock')), findsOneWidget);
          final tick = find.byKey(const Key('set_0_0_done'));
          if (tick.evaluate().isNotEmpty) {
            await tester.ensureVisible(tick);
            await tester.pumpAndSettle();
            await tester.tap(tick);
            await tester.pumpAndSettle();
            check('set done');
          }
        });
      }
    }
  }
}
