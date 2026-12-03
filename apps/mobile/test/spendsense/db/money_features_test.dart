import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/khata_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/mappers.dart';
import 'package:lifeos_mobile/spendsense/data/repos/money_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/cards/card_math.dart';
import 'package:lifeos_mobile/spendsense/domain/ledger/ledger.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/domain/peer/peer.dart';
import 'package:lifeos_mobile/spendsense/domain/recurring/recurring.dart';
import 'package:lifeos_mobile/spendsense/services/backup_service.dart';
import 'package:lifeos_mobile/spendsense/services/ingestion_service.dart';

void main() {
  group('friend or shop?', () {
    test('people', () {
      for (final n in ['Rahul Kumar', 'PRIYA SINGH', 'Mom', 'Neha', 'MR AMIT K']) {
        expect(PeerRules.looksLikePerson(n), isTrue, reason: n);
      }
      expect(PeerRules.looksLikePerson(null, upiId: '9876543210@ybl'), isTrue);
    });
    test('shops and services', () {
      for (final n in [
        'Maiz Mexican Kitchen',
        'Sharma General Store',
        'ZOMATO LTD',
        'Urban Clap Services',
        'Apollo Pharmacy',
        'Jio Recharge',
        'A1',
        'DMART AVENUE SUPERMARTS',
      ]) {
        expect(PeerRules.looksLikePerson(n), isFalse, reason: n);
      }
      expect(PeerRules.looksLikePerson('Ramesh', upiId: 'paytmqr281005050101@paytm'), isFalse);
      expect(PeerRules.looksLikePerson('Raju', upiId: 'paytm.s1100nz@pty'), isFalse);
    });
    test('a known Khata contact always counts as a person', () {
      expect(PeerRules.looksLikePerson('Chotu Bhai Store', knownContact: true), isTrue);
    });
    test('what each answer means', () {
      expect(PeerRules.outcome(PeerAnswer.lent, 50000).peerSharePaise, 50000);
      final split3 = PeerRules.outcome(PeerAnswer.split, 90000, people: 3);
      expect(split3.khataPaise, 60000, reason: 'two friends owe 2/3');
      expect(split3.khataDirection, 'gave');
      expect(PeerRules.outcome(PeerAnswer.gotBack, 1000).khataDirection, 'got');
      expect(PeerRules.outcome(PeerAnswer.personal, 1000).khataDirection, isNull);
      expect(PeerRules.contactName('MR RAHUL KUMAR'), 'Rahul Kumar');
    });
  });

  group('credit card maths', () {
    final now = DateTime(2026, 11, 17);
    test('limit, available, utilisation, bill from statement day', () {
      final s = CardMath.summarise(
        ledgerBalancePaise: -3000000, // owes ₹30,000
        settings: const CardSettings(creditLimitPaise: 10000000, statementDay: 5, dueDay: 25),
        txns: [
          CardTxn(2000000, false, DateTime(2026, 10, 20)), // last cycle
          CardTxn(1000000, false, DateTime(2026, 11, 8)), // this cycle
        ],
        now: now,
      );
      expect(s.outstandingPaise, 3000000);
      expect(s.availablePaise, 7000000);
      expect(s.utilisation, 30);
      expect(s.cycleSpendPaise, 1000000);
      expect(s.billPaise, 2000000, reason: 'owed before this cycle');
      expect(s.dueDate, DateTime(2026, 11, 25));
      expect(s.daysToDue, 8);
      expect(s.dueState, DueState.upcoming);
      expect(s.minDuePaise, 100000, reason: '5% of 20,000');
      expect(s.nextStatementDate, DateTime(2026, 12, 5));
    });
    test('bank statement SMS wins, due soon, then paid', () {
      final base = CardSettings(
        statementDay: 5,
        lastStatementPaise: 1234567,
        lastMinDuePaise: 62000,
        lastStatementAt: DateTime(2026, 11, 5),
        lastDueDate: DateTime(2026, 11, 20),
      );
      final s = CardMath.summarise(ledgerBalancePaise: -1500000, settings: base, txns: const [], now: now);
      expect(s.billPaise, 1234567);
      expect(s.minDuePaise, 62000);
      expect(s.dueState, DueState.dueSoon);
      expect(s.advice, contains('3 days'));
      final paid = CardMath.summarise(
        ledgerBalancePaise: 0,
        settings: base,
        txns: [CardTxn(1234567, true, DateTime(2026, 11, 15))],
        now: now,
      );
      expect(paid.dueState, DueState.paid);
    });
    test('overdue', () {
      final s = CardMath.summarise(
        ledgerBalancePaise: -500000,
        settings: CardSettings(
          lastStatementPaise: 500000,
          lastStatementAt: DateTime(2026, 10, 20),
          lastDueDate: DateTime(2026, 11, 10),
        ),
        txns: const [],
        now: now,
      );
      expect(s.dueState, DueState.overdue);
      expect(s.daysToDue, -7);
    });
    test('day 31 due dates clamp to short months', () {
      expect(CardMath.dueDateFor(DateTime(2027, 2, 5), 31), DateTime(2027, 2, 28));
    });
  });

  group('repeating payments', () {
    final now = DateTime(2026, 11, 17);
    test('monthly Netflix and yearly insurance found; random shop ignored', () {
      final txns = [
        for (var m = 6; m <= 11; m++) RecurringInput('netflix', 'Netflix', 64900, DateTime(2026, m, 3)),
        RecurringInput('lic', 'LIC Premium', 1200000, DateTime(2025, 11, 10)),
        RecurringInput('lic', 'LIC Premium', 1200000, DateTime(2026, 11, 9)),
        RecurringInput('shop', 'Random Shop', 30000, DateTime(2026, 9, 1)),
        RecurringInput('shop', 'Random Shop', 90000, DateTime(2026, 9, 9)),
        RecurringInput('shop', 'Random Shop', 12000, DateTime(2026, 11, 2)),
      ];
      final r = RecurringDetector.detect(txns, now: now);
      final netflix = r.firstWhere((x) => x.key == 'netflix');
      expect(netflix.cadence, Cadence.monthly);
      expect(netflix.nextAt, DateTime(2026, 12, 3));
      expect(netflix.monthlyPaise, 64900);
      final lic = r.firstWhere((x) => x.key == 'lic');
      expect(lic.cadence, Cadence.yearly);
      expect(lic.monthlyPaise, 100000);
      expect(r.where((x) => x.key == 'shop'), isEmpty);
    });
    test('stopped subscriptions disappear', () {
      final txns = [for (var m = 1; m <= 5; m++) RecurringInput('gym', 'Gym', 150000, DateTime(2026, m, 1))];
      expect(RecurringDetector.detect(txns, now: now), isEmpty);
    });
  });

  group('database', () {
    late AppDatabase db;
    late AccountsRepo accounts;
    late TransactionsRepo txns;
    late KhataRepo khata;
    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      accounts = AccountsRepo(db);
      txns = TransactionsRepo(db);
      khata = KhataRepo(db);
    });
    tearDown(() => db.close());

    test('"Rahul owes me": khata entry + not counted as my spending; undo restores', () async {
      final now = DateTime.now();
      final id = await txns.addManual(
        amountPaise: 50000,
        direction: TxnDirection.debit,
        occurredAt: now,
        merchantName: 'Rahul Kumar',
        channel: TxnChannel.upi,
      );
      await txns.addManual(
        amountPaise: 30000,
        direction: TxnDirection.debit,
        occurredAt: now,
        merchantName: 'Sharma General Store',
        channel: TxnChannel.upi,
      );
      final peers = PeerRepo(db, khata);
      final pending = await peers.pending();
      expect(pending.map((p) => p.name), ['Rahul Kumar']);

      await peers.answer(id, PeerAnswer.lent);
      expect(await peers.pending(), isEmpty);
      final contacts = await khata.contactBalances();
      expect(contacts.single.contact.name, 'Rahul Kumar');
      expect(contacts.single.balance.adjustedPaise, 50000, reason: 'Rahul owes me');
      final rows = await db.select(db.transactions).get();
      expect(PeriodCalculator.totals(rows.map(toLedger)).expensePaise, 30000, reason: 'only the shop counts');

      await peers.clearAnswer(id);
      expect((await khata.contactBalances()).single.balance.adjustedPaise, 0);
      final after = await db.select(db.transactions).get();
      expect(PeriodCalculator.totals(after.map(toLedger)).expensePaise, 80000);
    });

    test('split a ₹900 dinner with 3: friends owe ₹600, my spend is ₹300', () async {
      final id = await txns.addManual(
        amountPaise: 90000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now(),
        merchantName: 'Neha Gupta',
      );
      await PeerRepo(db, khata).answer(id, PeerAnswer.split, people: 3, contactName: 'Dinner gang');
      final c = (await khata.contactBalances()).single;
      expect(c.contact.name, 'Dinner gang', reason: 'typed names are kept as typed');
      expect(c.balance.adjustedPaise, 60000);
      final rows = await db.select(db.transactions).get();
      expect(PeriodCalculator.totals(rows.map(toLedger)).expensePaise, 30000);
    });

    test('money back from a friend reduces what they owe and is not income', () async {
      final peers = PeerRepo(db, khata);
      final out = await txns.addManual(
        amountPaise: 50000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now(),
        merchantName: 'Rahul Kumar',
      );
      await peers.answer(out, PeerAnswer.lent);
      final back = await txns.addManual(
        amountPaise: 50000,
        direction: TxnDirection.credit,
        occurredAt: DateTime.now(),
        merchantName: 'Rahul Kumar',
      );
      final q = await peers.pending();
      expect(q.single.contact?.name, 'Rahul Kumar', reason: 'matched to the existing contact');
      await peers.answer(back, PeerAnswer.gotBack);
      expect((await khata.contactBalances()).single.balance.adjustedPaise, 0);
      final rows = await db.select(db.transactions).get();
      final t = PeriodCalculator.totals(rows.map(toLedger));
      expect(t.incomePaise, 0);
      expect(t.expensePaise, 0);
    });

    test('card statement SMS creates the card and fills bill + due date', () async {
      final ing = IngestionService(db);
      final at = DateTime(2026, 11, 5, 9);
      final r = await ing.ingestSms(
        sender: 'AD-HDFCBK',
        body:
            'Your HDFC Bank Credit Card XX4521 statement is generated. Total Amt Due: Rs 12,345.67, Min Amt Due: Rs 620.00, Due Date: 25-11-2026.',
        receivedAt: at,
      );
      expect(r.reason, 'card_bill');
      final card = (await accounts.all()).single;
      expect(card.accountType, AccountType.creditCard.name);
      expect(card.suffix, '4521');
      final views = await CardsRepo(db, accounts).cards(now: DateTime(2026, 11, 17));
      expect(views.single.summary.billPaise, 1234567);
      expect(views.single.summary.minDuePaise, 62000);
      expect(views.single.summary.dueDate, DateTime(2026, 11, 25));

      // A spend with "Avl Limit" records the bank's available limit.
      await ing.ingestSms(
        sender: 'AD-HDFCBK',
        body:
            'Spent Rs.1,299.00 On HDFC Bank Credit Card 4521 At AMAZON On 2026-11-17:13:22:10. Avl Limit: Rs 48,701.00',
        receivedAt: DateTime(2026, 11, 17, 13, 22),
      );
      final v2 = (await CardsRepo(db, accounts).cards(now: DateTime(2026, 11, 17))).single;
      expect(v2.bankLimit?.balancePaise, 4870100);
      expect(v2.summary.cycleSpendPaise, 129900);

      // Paying the card bill.
      await ing.ingestSms(
        sender: 'AD-HDFCBK',
        body:
            'Payment of Rs. 12,345.67 received towards your HDFC Bank Credit Card ending 4521 on 18-11-2026. Thank you.',
        receivedAt: DateTime(2026, 11, 18, 10),
      );
      final v3 = (await CardsRepo(db, accounts).cards(now: DateTime(2026, 11, 18, 12))).single;
      expect(v3.summary.dueState, DueState.paid);
    });

    test('bank "Avl Bal" is stored and the balance check can match the bank', () async {
      final ing = IngestionService(db);
      await ing.ingestSms(
        sender: 'VM-PNBSMS',
        body:
            'Your A/c XX7890 has been debited with INR 2,000.00 on 17-11-2026 by UPI ref no 431277788899. Avl Bal INR 12,345.67',
        receivedAt: DateTime(2026, 11, 17, 10),
      );
      final balances = BalanceRepo(db, accounts);
      var checks = await balances.checks();
      expect(checks.single.bank.balancePaise, 1234567);
      expect(checks.single.matches, isTrue, reason: 'auto-created account is calibrated from the first SMS');

      // Manual mode: the user checks and matches themselves.
      await balances.setFollowBank((await accounts.all()).single.id, false);
      // A cash withdrawal the app never saw, then the next SMS shows the real balance.
      await ing.ingestSms(
        sender: 'VM-PNBSMS',
        body:
            'Your A/c XX7890 has been debited with INR 100.00 on 17-11-2026 by UPI ref no 431277788800. Avl Bal INR 10,245.67',
        receivedAt: DateTime(2026, 11, 17, 18),
      );
      checks = await balances.checks();
      expect(checks.single.matches, isFalse);
      expect(checks.single.differencePaise, -200000);
      await balances.matchBank(checks.single);
      checks = await balances.checks();
      expect(checks.single.matches, isTrue);
      final acct = (await accounts.balances()).single;
      expect(acct.balancePaise, 1024567);
    });

    test('repeating payments from the database', () async {
      final now = DateTime.now();
      for (var i = 4; i >= 1; i--) {
        await txns.addManual(
          amountPaise: 64900,
          direction: TxnDirection.debit,
          occurredAt: DateTime(now.year, now.month - i, 3),
          merchantName: 'Netflix',
        );
      }
      final r = await InsightsRepo(db).recurring(now: DateTime(now.year, now.month - 1, 10));
      expect(r.single.name, 'Netflix');
      expect(r.single.cadence, Cadence.monthly);
    });

    test('backup includes the new tables', () async {
      final id = await accounts.create(
        bankName: 'HDFC Bank',
        nickname: 'Card',
        suffix: '4521',
        type: AccountType.creditCard,
      );
      await CardsRepo(db, accounts).saveSettings(id, limitPaise: 10000000, statementDay: 5, dueDay: 25);
      await db
          .into(db.balanceSnapshots)
          .insert(BalanceSnapshotsCompanion.insert(accountId: id, balancePaise: 1, at: DateTime(2026)));
      final svc = BackupService(db, iterations: 1000);
      final blob = await svc.exportEncrypted('k' * 40);
      final tables = (await svc.decrypt(blob, 'k' * 40))['tables'] as Map<String, dynamic>;
      expect((tables['card_details'] as List).single['creditLimitPaise'], 10000000);
      expect(tables['balance_snapshots'], hasLength(1));
      // Restore into a fresh phone keeps them.
      final db2 = AppDatabase(NativeDatabase.memory());
      addTearDown(db2.close);
      await BackupService(db2, iterations: 1000).restore(await svc.decrypt(blob, 'k' * 40));
      expect((await db2.select(db2.cardDetails).get()).single.statementDay, 5);
    });

    test('balance follows the bank SMS by itself (default)', () async {
      final ing = IngestionService(db);
      await ing.ingestSms(
        sender: 'VM-PNBSMS',
        body:
            'Your A/c XX7890 has been debited with INR 2,000.00 on 17-11-2026 by UPI ref no 431277788899. Avl Bal INR 12,345.67',
        receivedAt: DateTime(2026, 11, 17, 10),
      );
      // ₹2,000 cash the app never saw; next SMS has the real balance.
      await ing.ingestSms(
        sender: 'VM-PNBSMS',
        body:
            'Your A/c XX7890 has been debited with INR 100.00 on 17-11-2026 by UPI ref no 431277788800. Avl Bal INR 10,245.67',
        receivedAt: DateTime(2026, 11, 17, 18),
      );
      expect((await accounts.balances()).single.balancePaise, 1024567);
      expect((await BalanceRepo(db, accounts).checks()).single.matches, isTrue);
    });

    test('a manual account follows the bank once an SMS balance arrives (app start)', () async {
      final id = await accounts.create(
        bankName: 'SBI',
        nickname: 'SBI',
        suffix: '4567',
        type: AccountType.savings,
        openingBalancePaise: 1000000,
      );
      final b = BalanceRepo(db, accounts);
      await b.addSnapshot(id, 900000, DateTime.now());
      expect(await b.autoMatchAll(), 1);
      expect((await accounts.balances()).single.balancePaise, 900000);
      expect(await b.autoMatchAll(), 0, reason: 'nothing left to fix');
    });

    test('new account from SMS waits for a quick OK', () async {
      await IngestionService(db).ingestSms(
        sender: 'VM-HDFCBK',
        body:
            'Rs.500.00 debited from a/c **3344 on 17-11-26 to VPA rahul@okaxis (UPI Ref No 431299988877). Avl bal Rs 9,500.00',
        receivedAt: DateTime(2026, 11, 17, 10),
      );
      final a = (await accounts.all()).single;
      expect(a.needsConfirm, isTrue);
      expect(a.suffix, '3344');
      expect((await accounts.balances()).single.balancePaise, 950000, reason: 'balance comes from the SMS');
    });

    test('add-on card on my brother\'s card: spends say "I owe Bhaiya", still my spending', () async {
      final card = await accounts.create(
        bankName: 'HDFC Bank',
        nickname: 'HDFC Add-on',
        suffix: '9012',
        type: AccountType.creditCard,
      );
      final peer = PeerRepo(db, khata);
      // A flight booked before the owner was set.
      final old = await txns.addManual(
        amountPaise: 845000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now().subtract(const Duration(days: 1)),
        accountId: card,
        merchantName: 'IndiGo',
        channel: TxnChannel.card,
      );
      final a = (await accounts.byId(card))!;
      await accounts.update(a.copyWith(ownerName: const Value('Bhaiya')));
      expect(await peer.applyOwnerToAccount(card), 1);

      // A new SMS spend on the same card is added automatically.
      await IngestionService(db).ingestSms(
        sender: 'VM-HDFCBK',
        body:
            'Rs.1,200.00 spent on HDFC Bank Credit Card xx9012 at SWIGGY on 2026-11-17:20:10:11. Avl Limit: Rs.50,000.00',
        receivedAt: DateTime.now(),
      );
      final c = (await khata.contactBalances()).single;
      expect(c.contact.name, 'Bhaiya');
      expect(c.balance.adjustedPaise, -(845000 + 120000), reason: 'negative = I owe him');
      final row = (await txns.byId(old))!;
      expect(row.peerTag, 'owe_owner');
      expect(toLedger(row).ownPaise, 845000, reason: 'the flight is still my spending');

      // Turns out it is my card: entries are removed.
      await accounts.update((await accounts.byId(card))!.copyWith(ownerName: const Value(null)));
      await peer.removeOwnerFromAccount(card);
      expect((await khata.contactBalances()).single.balance.adjustedPaise, 0);
    });

    test('"paid with someone else\'s card" on one payment', () async {
      final id = await txns.addManual(
        amountPaise: 300000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now(),
        merchantName: 'MakeMyTrip',
      );
      await PeerRepo(db, khata).answer(id, PeerAnswer.owedToOwner, contactName: 'Papa');
      final c = (await khata.contactBalances()).single;
      expect(c.contact.name, 'Papa');
      expect(c.balance.adjustedPaise, -300000);
    });

    test('deleting a transaction also removes the Khata line made from it', () async {
      final id = await txns.addManual(
        amountPaise: 50000,
        direction: TxnDirection.debit,
        occurredAt: DateTime.now(),
        merchantName: 'Rahul Kumar',
      );
      await PeerRepo(db, khata).answer(id, PeerAnswer.lent);
      expect((await khata.contactBalances()).single.balance.adjustedPaise, 50000);
      await txns.delete(id);
      expect(await txns.byId(id), isNull);
      expect((await khata.contactBalances()).single.balance.adjustedPaise, 0);
    });

    test('a 1.3.0 backup (no new account columns) restores into 1.4', () async {
      final id = await accounts.create(bankName: 'SBI', nickname: 'SBI', type: AccountType.savings);
      final data = await BackupService(db, iterations: 1000).exportJson();
      final tables = data['tables'] as Map<String, dynamic>;
      for (final r in (tables['bank_accounts'] as List).cast<Map<String, dynamic>>()) {
        r.remove('needsConfirm');
        r.remove('ownerName');
        r.remove('followBankBalance');
      }
      final db2 = AppDatabase(NativeDatabase.memory());
      addTearDown(db2.close);
      await BackupService(db2, iterations: 1000).restore(data);
      final a = (await db2.select(db2.bankAccounts).get()).single;
      expect(a.id, id);
      expect(a.followBankBalance, isTrue);
      expect(a.needsConfirm, isFalse);
    });

    test('app start: balance auto-match racing with SMS being saved stays correct', () async {
      final ing = IngestionService(db);
      final b = BalanceRepo(db, accounts);
      final t0 = DateTime(2026, 11, 18, 12);
      await ing.ingestSms(
        sender: 'VM-HDFCBK',
        body: 'Sent Rs.450.00 From HDFC Bank A/C *1234 To SHARMA STORE Ref 880000000001 Avl bal Rs 29,550.00',
        receivedAt: t0,
      );
      for (var i = 0; i < 5; i++) {
        await Future.wait([
          b.autoMatchAll(),
          ing.ingestSms(
            sender: 'VM-HDFCBK',
            body: 'Rs.1000.00 debited from HDFC Bank A/c XX1234 to A/c XX5678 via IMPS. Ref 88000000010$i',
            receivedAt: t0.add(Duration(minutes: i + 1)),
          ),
          b.autoMatchAll(),
        ]);
      }
      expect((await accounts.balances()).single.balancePaise, 2955000 - 500000);
    });
  });
}
