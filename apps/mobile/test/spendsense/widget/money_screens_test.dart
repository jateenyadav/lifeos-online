import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/khata_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/money_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/settings_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/features/onboarding/welcome_screen.dart';
import 'package:lifeos_mobile/spendsense/services/drive_backup.dart';
import 'package:lifeos_mobile/spendsense/services/native_bridge.dart';

import 'helpers.dart';

void main() {
  group('first open: Google sign-in restores', () {
    testWidgets('brand-new phone: Continue with Google brings the old data back, no password', (tester) async {
      final env = newEnv();
      // The "old phone" made a backup into the same Google account.
      await io(tester, () async {
        final old = AppDatabase(NativeDatabase.memory());
        final acc = await AccountsRepo(old).create(bankName: 'HDFC Bank', nickname: 'HDFC', type: AccountType.savings);
        await TransactionsRepo(old).addManual(
          amountPaise: 25900,
          direction: TxnDirection.debit,
          occurredAt: DateTime(2026, 11, 17, 12, 54),
          accountId: acc,
          merchantName: 'Maiz Mexican Kitchen',
        );
        final oldSvc = DriveBackupService(
          old,
          DriveAppDataClient(env.driveAuth, env.drive.client),
          MemorySecretStore(),
          kdfIterations: 1000,
        );
        await oldSvc.connect();
        await oldSvc.backupNow();
        await old.close();
      });

      await pumpApp(tester, env, welcome: true);
      await settle(tester, rounds: 10);
      expect(find.text('Welcome to SpendSense'), findsOneWidget);
      await tester.tap(find.byKey(const Key('welcome_google')));
      await settle(tester, rounds: 30);
      expect(find.text('Welcome to SpendSense'), findsNothing);
      final rows = await io(tester, () => env.db.select(env.db.transactions).get());
      expect(rows.single.merchantRaw, 'Maiz Mexican Kitchen');
      final settings = await io(tester, () => SettingsRepo(env.db).getAll());
      expect(settings[kWelcomeDone], 'true');
      expect(settings[SettingKeys.driveFrequency], 'daily');
      await disposeEnv(tester, env);
    });

    testWidgets('Skip goes to the home screen and is not shown again', (tester) async {
      final env = newEnv();
      await pumpApp(tester, env, welcome: true);
      await settle(tester, rounds: 10);
      await tester.tap(find.byKey(const Key('welcome_skip')));
      await settle(tester, rounds: 10);
      expect(find.text('Welcome to SpendSense'), findsNothing);
      final settings = await io(tester, () => SettingsRepo(env.db).getAll());
      expect(settings[kWelcomeDone], 'true');
      await disposeEnv(tester, env);
    });

    testWidgets('Google setup missing: explains and lets you skip', (tester) async {
      final env = newEnv();
      env.driveAuth.error = DriveAuthException('Google sign-in is not set up for this app yet.', isSetupMissing: true);
      await pumpApp(tester, env, welcome: true);
      await settle(tester, rounds: 10);
      await tester.tap(find.byKey(const Key('welcome_google')));
      await settle(tester, rounds: 10);
      expect(find.textContaining('has not been registered yet'), findsOneWidget);
      expect(find.byKey(const Key('welcome_skip')), findsOneWidget);
      await disposeEnv(tester, env);
    });

    testWidgets('not shown when the phone already has data', (tester) async {
      final env = newEnv();
      await io(
        tester,
        () => TransactionsRepo(
          env.db,
        ).addManual(amountPaise: 100, direction: TxnDirection.debit, occurredAt: DateTime.now()),
      );
      await pumpApp(tester, env, welcome: true);
      await settle(tester, rounds: 10);
      expect(find.text('Welcome to SpendSense'), findsNothing);
      await disposeEnv(tester, env);
    });
  });

  group('money with friends', () {
    testWidgets('home asks "Does Rahul owe you?" and Yes adds him to Khata', (tester) async {
      final env = newEnv(status: const PermissionStatus(sms: true, notificationListener: true));
      final id = await io(
        tester,
        () => TransactionsRepo(env.db).addManual(
          amountPaise: 50000,
          direction: TxnDirection.debit,
          occurredAt: DateTime.now(),
          merchantName: 'RAHUL KUMAR',
          channel: TxnChannel.upi,
        ),
      );
      await pumpApp(tester, env);
      await settle(tester, rounds: 10);
      expect(find.byKey(const Key('peer_questions')), findsOneWidget);
      expect(find.text('Sent to Rahul Kumar'), findsOneWidget);
      await tester.tap(find.byKey(Key('peer_q_$id')));
      await tester.pumpAndSettle();
      expect(find.text('Who owes whom?'), findsOneWidget);
      expect(find.text('Rahul Kumar owes me ₹500'), findsOneWidget);
      await tester.tap(find.byKey(const Key('peer_lent')));
      await settle(tester, rounds: 10);
      expect(find.byKey(const Key('peer_questions')), findsNothing);
      final contacts = await io(tester, () => KhataRepo(env.db).contactBalances());
      expect(contacts.single.contact.name, 'Rahul Kumar');
      expect(contacts.single.balance.adjustedPaise, 50000);
      await disposeEnv(tester, env);
    });

    testWidgets('transaction screen: split with 3 people, then undo', (tester) async {
      final env = newEnv();
      final id = await io(
        tester,
        () => TransactionsRepo(env.db).addManual(
          amountPaise: 90000,
          direction: TxnDirection.debit,
          occurredAt: DateTime.now(),
          merchantName: 'Neha Gupta',
        ),
      );
      await pumpApp(tester, env, location: '/txn/$id');
      await settle(tester, rounds: 8);
      await tester.tap(find.byKey(const Key('detail_peer')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('3'));
      await tester.pump();
      expect(find.textContaining('owes ₹600'), findsOneWidget);
      await tester.tap(find.byKey(const Key('peer_split')));
      await settle(tester, rounds: 10);
      expect(find.text('Split: they owe you ₹600'), findsOneWidget);
      await tester.tap(find.byKey(const Key('detail_peer_undo')));
      await settle(tester, rounds: 10);
      expect(find.text('They owe / I owe / split / leave it?'), findsOneWidget);
      expect((await io(tester, () => KhataRepo(env.db).contactBalances())).single.balance.adjustedPaise, 0);
      await disposeEnv(tester, env);
    });
  });

  group('credit cards and balances', () {
    testWidgets('card screen: set limit and dates, see available, bill and due', (tester) async {
      final env = newEnv();
      final now = DateTime.now();
      final id = await io(tester, () async {
        final a = AccountsRepo(env.db);
        final id = await a.create(
          bankName: 'HDFC Bank',
          nickname: 'HDFC Regalia',
          suffix: '4521',
          type: AccountType.creditCard,
        );
        await TransactionsRepo(env.db).addManual(
          amountPaise: 2000000,
          direction: TxnDirection.debit,
          occurredAt: now.subtract(const Duration(days: 1)),
          accountId: id,
          merchantName: 'Amazon',
          channel: TxnChannel.card,
        );
        return id;
      });
      await pumpApp(tester, env, location: '/accounts/$id');
      await settle(tester, rounds: 8);
      expect(find.byKey(const Key('card_panel')), findsOneWidget);
      expect(find.text('Add your credit limit to see how much you can still spend.'), findsOneWidget);
      await tester.tap(find.byKey(const Key('card_settings')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('card_limit_field')), '100000');
      await tester.enterText(find.byKey(const Key('card_stmt_field')), '${now.day}');
      await tester.enterText(find.byKey(const Key('card_due_field')), '28');
      await tester.tap(find.byKey(const Key('card_settings_save')));
      await settle(tester, rounds: 10);
      expect(find.text('Used 20% of limit'), findsOneWidget);
      expect(
        find.descendant(of: find.byKey(const Key('card_available')), matching: find.text('₹80,000')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('card_bill')), findsOneWidget);
      await disposeEnv(tester, env);
    });

    testWidgets('bank account: SMS balance differs, Match bank balance fixes it', (tester) async {
      final env = newEnv();
      final id = await io(tester, () async {
        final a = AccountsRepo(env.db);
        final id = await a.create(
          bankName: 'SBI',
          nickname: 'SBI Savings',
          suffix: '4567',
          type: AccountType.savings,
          openingBalancePaise: 1000000,
        );
        final b = BalanceRepo(env.db, a);
        await b.setFollowBank(id, false); // manual mode for this test
        await b.addSnapshot(id, 900000, DateTime.now());
        return id;
      });
      await pumpApp(tester, env, location: '/accounts/$id');
      await settle(tester, rounds: 8);
      expect(find.byKey(const Key('balance_check')), findsOneWidget);
      expect(find.textContaining('Off by ₹1,000'), findsOneWidget);
      await tester.tap(find.byKey(const Key('balance_match')));
      await settle(tester, rounds: 10);
      expect(find.byKey(const Key('balance_matches')), findsOneWidget);
      final b = await io(tester, () => AccountsRepo(env.db).balances());
      expect(b.single.balancePaise, 900000);
      await disposeEnv(tester, env);
    });

    testWidgets('subscriptions screen shows monthly total', (tester) async {
      final env = newEnv();
      final now = DateTime.now();
      await io(tester, () async {
        for (var i = 3; i >= 0; i--) {
          await TransactionsRepo(env.db).addManual(
            amountPaise: 64900,
            direction: TxnDirection.debit,
            occurredAt: DateTime(now.year, now.month - i, 1),
            merchantName: 'Netflix',
          );
        }
      });
      await pumpApp(tester, env, location: '/subscriptions');
      await settle(tester, rounds: 8);
      expect(find.text('Netflix'), findsOneWidget);
      expect(find.descendant(of: find.byKey(const Key('subs_monthly')), matching: find.text('₹649')), findsOneWidget);
      await disposeEnv(tester, env);
    });
  });
}
