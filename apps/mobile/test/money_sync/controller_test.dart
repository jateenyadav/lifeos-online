import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/money/sync/money_sync.dart';
import 'package:lifeos_mobile/money/sync/money_sync_card.dart';
import 'package:lifeos_mobile/money/sync/money_sync_controller.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/theme/app_theme.dart';
import 'package:lifeos_mobile/theme/tokens.dart';

import 'fake_money_server.dart';
import 'seed.dart';

void main() {
  test('runs only when on; a local change syncs after the pause; a pull '
      'that changed rows runs the Drive sync', () async {
    final server = FakeMoneyServer();
    final phone = Phone(server);
    addTearDown(phone.close);
    final changes = StreamController<void>();
    var drive = 0;
    final c = MoneySyncController(
      sync: phone.sync,
      accountId: 'u',
      localChanges: changes.stream,
      afterPull: () async => drive++,
      debounce: const Duration(milliseconds: 20),
      every: const Duration(hours: 1),
      observeLifecycle: false,
    );
    addTearDown(c.dispose);
    await c.start();
    expect(server.log, isEmpty); // off by default
    await c.setEnabled(true);
    await c.run();
    expect(server.log.first, 'link');
    expect(phone.sync.status, MoneySyncStatus.synced);
    server.log.clear();
    await phone.db
        .into(phone.db.khataContacts)
        .insert(KhataContactsCompanion.insert(name: 'Asha'));
    changes.add(null);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    while (phone.sync.running) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
    expect(server.live('contact'), hasLength(1));
    expect(drive, 0);
    final id = newUid();
    server.webPut('contact', id, {
      'uid': id,
      'name': 'Web',
    }, at: DateTime.now().millisecondsSinceEpoch);
    await c.run();
    expect(drive, 1);
  });

  testWidgets('Money sync card: privacy note, switch, status', (tester) async {
    final server = FakeMoneyServer();
    late Phone phone;
    late MoneySyncController c;
    await tester.runAsync(() async {
      phone = Phone(server);
      c = MoneySyncController(sync: phone.sync, observeLifecycle: false);
      await phone.sync.load(accountId: 'u');
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: buildTheme(Brightness.light, Look.classic),
        home: Scaffold(body: MoneySyncCard(controller: c)),
      ),
    );
    expect(find.textContaining('Message texts are never sent'), findsOneWidget);
    expect(find.textContaining('Off.'), findsOneWidget);
    expect(find.byKey(const Key('money_sync_photos')), findsNothing);
    await tester.runAsync(() async {
      await phone.sync.setEnabled(true);
      await phone.sync.sync();
    });
    await tester.pump();
    expect(find.byKey(const Key('money_sync_photos')), findsOneWidget);
    expect(find.text('Synced just now'), findsOneWidget);
    expect(find.byKey(const Key('money_sync_stop')), findsOneWidget);
    await tester.runAsync(() async {
      c.dispose();
      await phone.db.close();
      await phone.state.close();
    });
  });

  test('status line', () {
    final now = DateTime(2026, 12, 4, 12);
    expect(
      MoneySyncCard.ago(now.subtract(const Duration(minutes: 2)), now),
      '2 min ago',
    );
    expect(
      MoneySyncCard.ago(now.subtract(const Duration(hours: 3)), now),
      '3 h ago',
    );
    expect(
      MoneySyncCard.ago(now.subtract(const Duration(days: 1)), now),
      'yesterday',
    );
  });
}
