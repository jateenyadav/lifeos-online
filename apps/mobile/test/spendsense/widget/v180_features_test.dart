// 1.8.0: "What was it for?" on shared payments; Paid from UPI Lite / gift card.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';

import 'helpers.dart';

Future<String> _tempFile(WidgetTester tester, String name, String text) => io(tester, () async {
  final dir = await Directory.systemTemp.createTemp('ss_share');
  final f = File('${dir.path}/$name');
  await f.writeAsString(text);
  return f.path;
});

void main() {
  testWidgets('shared UPI Lite payment asks what it was for and offers UPI Lite', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env, ocr: const []);
    final txt = await _tempFile(
      tester,
      'text-1.txt',
      'I have paid ₹40 to Chai Point using UPI Lite on Tata Neu. UPI Ref No: 668878203799',
    );
    env.bridge.share([txt]);
    await settle(tester, rounds: 10);
    expect(find.byKey(const Key('candidate_0')), findsOneWidget);
    expect(find.text('What was it for?'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('share_purpose_field')), 'Tea with team');
    await settle(tester);
    expect(find.byKey(const Key('use_app_money_0')), findsOneWidget);
    expect(find.textContaining('UPI Lite · Tata Neu'), findsOneWidget);
    await tester.tap(find.byKey(const Key('use_app_money_0')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('confirm_import')));
    await settle(tester);
    final row = (await io(tester, () => env.db.select(env.db.transactions).get())).single;
    expect(row.note, 'Tea with team');
    final acct = (await io(tester, () => env.db.select(env.db.bankAccounts).get())).single;
    expect(row.accountId, acct.id);
    expect(acct.nickname, 'UPI Lite · Tata Neu');
    expect(acct.accountType, AccountType.upiLite.name);
    await disposeEnv(tester, env);
  });

  testWidgets('shared payment without a note saves no fake note', (tester) async {
    final env = newEnv();
    await pumpApp(tester, env, ocr: const []);
    final txt = await _tempFile(
      tester,
      'text-2.txt',
      'I have paid ₹160 to AJOY SEN using Tata Neu UPI. UPI Ref No: 668878203763',
    );
    env.bridge.share([txt]);
    await settle(tester, rounds: 10);
    await tester.tap(find.byKey(const Key('confirm_import')));
    await settle(tester);
    final row = (await io(tester, () => env.db.select(env.db.transactions).get())).single;
    expect(row.note, isNull);
    await disposeEnv(tester, env);
  });

  testWidgets('payment detail: Paid from → new gift card of Amazon Pay', (tester) async {
    final env = newEnv();
    final id = await io(
      tester,
      () => TransactionsRepo(env.db).addManual(
        amountPaise: 29900,
        direction: TxnDirection.debit,
        occurredAt: DateTime(2026, 11, 24, 10),
        merchantName: 'Swiggy',
      ),
    );
    await pumpApp(tester, env, location: '/txn/$id');
    await tester.ensureVisible(find.byKey(const Key('detail_paid_from')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('detail_paid_from')));
    await settle(tester);
    await tester.ensureVisible(find.byKey(const Key('paid_from_add_gift')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('paid_from_add_gift')));
    await settle(tester);
    await tester.tap(find.byKey(const Key('app_chip_Amazon Pay')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('app_name_save')));
    await settle(tester, rounds: 10);
    final row = (await io(tester, () => env.db.select(env.db.transactions).get())).single;
    final acct = (await io(tester, () => env.db.select(env.db.bankAccounts).get())).single;
    expect(row.accountId, acct.id);
    expect(acct.nickname, 'Gift card · Amazon Pay');
    expect(find.text('Gift card · Amazon Pay'), findsOneWidget);
    await disposeEnv(tester, env);
  });
}
