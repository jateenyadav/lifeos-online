import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/gym/gym_controller.dart';
import 'package:lifeos_mobile/gym/health/gym_health.dart';
import 'package:lifeos_mobile/home_widgets/home_widgets.dart';
import 'package:lifeos_mobile/main.dart';
import 'spendsense/widget/helpers.dart' show settle;
import 'support/auth_fixture.dart';

class _FakeWidgets implements HomeWidgetsChannel {
  final sent = <Map<String, dynamic>>[];
  var cleared = 0;
  @override
  Future<void> publish(String json) async =>
      sent.add(jsonDecode(json) as Map<String, dynamic>);
  @override
  Future<void> clear() async => cleared++;
  final pinned = <String>[];
  @override
  Future<bool> pin(String kind) async {
    pinned.add(kind);
    return true;
  }
}

void main() {
  late _FakeWidgets widgets;
  setUp(() {
    widgets = _FakeWidgets();
    homeWidgetsChannel = widgets;
  });
  tearDown(resetHomeWidgetsChannel);

  Future<void> open(WidgetTester tester, String? request) async {
    final native = FakeGymNative()..open = request;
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
  }

  lifeTest('LifeOS sends the widgets a snapshot of today', (tester) async {
    await open(tester, null);
    await tester.pump(const Duration(seconds: 1));
    await settle(tester);
    expect(widgets.sent, isNotEmpty);
    final s = widgets.sent.last;
    expect(s['date'], isA<String>());
    expect(s['usualsTotal'], 0);
    expect(s['day'], startsWith('DAY '));
    expect(s['spentToday'], '₹0');
  });

  lifeTest('the "+ Payment" widget button opens the new payment form', (
    tester,
  ) async {
    await open(tester, 'widget:payment');
    await skipMoneyWelcome(tester);
    await settle(tester, rounds: 10);
    expect(find.text('Add transaction'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  lifeTest('the "+ Note" widget button opens the note editor', (tester) async {
    await open(tester, 'widget:note');
    await tester.pumpAndSettle();
    expect(find.byType(TextField), findsWidgets);
    expect(find.byKey(const Key('today_summary')), findsNothing);
  });

  lifeTest('the "+ Workout" widget button opens Gym → Workout', (tester) async {
    await open(tester, 'widget:workout');
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('workout_start')), findsOneWidget);
    expect(find.byKey(const Key('workout_watch')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  lifeTest('More lists the five widgets with an Add button each', (
    tester,
  ) async {
    await open(tester, null);
    await tester.tap(find.byKey(const Key('nav_more')));
    await tester.pumpAndSettle();
    final add = find.byKey(const Key('widget_add_money'));
    await tester.scrollUntilVisible(
      add,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    for (final kind in HomeWidgetKind.values) {
      expect(find.byKey(Key('widget_add_${kind.id}')), findsOneWidget);
    }
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(widgets.pinned, ['money']);
    expect(find.textContaining('Confirm on the next screen'), findsOneWidget);
  });
}
