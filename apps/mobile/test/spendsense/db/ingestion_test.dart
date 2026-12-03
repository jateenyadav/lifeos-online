import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/mappers.dart';
import 'package:lifeos_mobile/spendsense/domain/ledger/ledger.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/services/event_pump.dart';
import 'package:lifeos_mobile/spendsense/services/ingestion_service.dart';
import 'package:lifeos_mobile/spendsense/services/native_bridge.dart';

void main() {
  late AppDatabase db;
  late IngestionService svc;
  late AccountsRepo accounts;
  late int hdfc, sbi;
  final t0 = DateTime(2026, 11, 15, 10, 0);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    svc = IngestionService(db);
    accounts = AccountsRepo(db);
    hdfc = await accounts.create(
      bankName: 'HDFC Bank',
      nickname: 'HDFC',
      suffix: '1234',
      type: AccountType.savings,
      openingBalancePaise: 3000000,
    );
    sbi = await accounts.create(
      bankName: 'SBI',
      nickname: 'SBI',
      suffix: '5678',
      type: AccountType.savings,
      openingBalancePaise: 2000000,
    );
  });
  tearDown(() => db.close());

  Future<int> bal(int id) async => (await accounts.balances()).firstWhere((b) => b.account.id == id).balancePaise;
  Future<PeriodTotals> totals() async =>
      PeriodCalculator.totals((await db.select(db.transactions).get()).map(toLedger));

  test('valid debit and credit are captured and balances update', () async {
    final r1 = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: 'Sent Rs.450.00\nFrom HDFC Bank A/C *1234\nTo SHARMA STORE\nOn 15/11/26\nRef 432109876543\nNot You?',
    );
    final r2 = await svc.ingestSms(
      sender: 'JD-SBIINB',
      receivedAt: t0.add(const Duration(hours: 3)),
      body:
          'Dear SBI User, your A/c X5678-credited by Rs.2000 on 15Nov26 transfer from RAHUL KUMAR Ref No 432109876222 -SBI',
    );
    expect(r1.status, IngestStatus.imported);
    expect(r2.status, IngestStatus.imported);
    expect(await bal(hdfc), 3000000 - 45000);
    expect(await bal(sbi), 2000000 + 200000);
    final t = await totals();
    expect(t.expensePaise, 45000);
    expect(t.incomePaise, 200000);
  });

  test('OTP and promotional messages are ignored', () async {
    final otp = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: '123456 is your OTP for txn of Rs.450.00 at AMAZON. Do not share.',
    );
    final promo = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: 'Congratulations! You are pre-approved for a Personal Loan of Rs.5,00,000. Apply now: https://x.y',
    );
    expect(otp.status, IngestStatus.ignored);
    expect(promo.status, IngestStatus.ignored);
    expect(await db.select(db.transactions).get(), isEmpty);
    expect((await db.select(db.notificationEvents).get()).map((e) => e.status), everyElement('ignored'));
  });

  test('same SMS twice and same reference via different wording are not double counted', () async {
    const body = 'Rs.300.00 debited from HDFC Bank A/c XX1234 on 15-11-26 to ZOMATO. Ref 998877665544';
    final a = await svc.ingestSms(sender: 'VM-HDFCBK', body: body, receivedAt: t0);
    final b = await svc.ingestSms(sender: 'VM-HDFCBK', body: body, receivedAt: t0);
    final c = await svc.ingestSms(
      sender: 'AD-HDFCBK',
      receivedAt: t0.add(const Duration(minutes: 1)),
      body: 'Update: INR 300.00 debited from A/c XX1234 for ZOMATO. UPI Ref No 998877665544',
    );
    expect(a.status, IngestStatus.imported);
    expect(b.status, IngestStatus.alreadyProcessed);
    expect(c.status, IngestStatus.duplicate);
    expect((await db.select(db.transactions).get()), hasLength(1));
    expect(await bal(hdfc), 3000000 - 30000);
  });

  test('weak duplicate (no reference) is kept and flagged, never dropped', () async {
    await svc.ingestSms(sender: 'VM-XYZBNK', body: 'Your a/c XX1234 debited Rs 99 at CAFE', receivedAt: t0);
    final second = await svc.ingestSms(
      sender: 'VM-XYZBNK',
      body: 'A/c XX1234 debited for Rs 99 at CAFE today',
      receivedAt: t0.add(const Duration(minutes: 5)),
    );
    expect(second.status, IngestStatus.imported);
    expect(second.needsReview, isTrue);
    expect(second.reason, contains('possible_duplicate'));
    expect(await db.select(db.transactions).get(), hasLength(2));
  });

  test('self-transfer HDFC -> SBI is linked and excluded from income/expense', () async {
    await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: 'Rs.5000.00 debited from HDFC Bank A/c XX1234 to A/c XX5678 via IMPS on 15-11-26. Ref 556677889900',
    );
    final credit = await svc.ingestSms(
      sender: 'JD-SBIINB',
      receivedAt: t0.add(const Duration(minutes: 2)),
      body:
          'Dear SBI User, your A/c X5678-credited by Rs.5000 on 15Nov26 transfer from AARAV Ref No 556677889900 -SBI',
    );
    expect(credit.status, IngestStatus.imported);
    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(2));
    expect(rows.every((r) => r.isTransfer && r.transferGroupId != null), isTrue);
    expect(rows.first.transferGroupId, rows.last.transferGroupId);
    expect(await bal(hdfc), 2500000);
    expect(await bal(sbi), 2500000);
    final all = await accounts.balances();
    expect(BalanceCalculator.netWorth(all.map((b) => b.balancePaise)), 5000000);
    final t = await totals();
    expect(t.expensePaise, 0);
    expect(t.incomePaise, 0);
    expect(t.transferPaise, 500000);
  });

  test('amount+time only is suggested (not auto-linked) as transfer', () async {
    await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: 'Rs.700 debited from HDFC Bank A/c XX1234 to RAHUL. Ref 111111111111',
    );
    final c = await svc.ingestSms(
      sender: 'JD-SBIINB',
      receivedAt: t0.add(const Duration(minutes: 3)),
      body: 'Your A/c X5678 credited by Rs.700 on 15Nov26 by NEFT from AMIT Ref No 222222222222 -SBI',
    );
    final row = await svc.txns.byId(c.transactionId!);
    expect(row!.isTransfer, isFalse);
    expect(row.reviewReason, contains('transfer_suggest'));
  });

  test('unknown merchant asks; after categorising, next txn auto-categorises', () async {
    final first = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: 'Sent Rs.450.00\nFrom HDFC Bank A/C *1234\nTo SHARMA STORE\nOn 15/11/26\nRef 432109876001\n',
    );
    var row = await svc.txns.byId(first.transactionId!);
    expect(row!.categoryId, isNull);
    final groceries = await (db.select(db.categories)..where((c) => c.name.equals('Groceries'))).getSingle();
    await svc.txns.setCategory(row.id, groceries.id);
    final second = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0.add(const Duration(days: 1)),
      body: 'Sent Rs.280.00\nFrom HDFC Bank A/C *1234\nTo SHARMA STORE\nOn 16/11/26\nRef 432109876002\n',
    );
    row = await svc.txns.byId(second.transactionId!);
    expect(row!.categoryId, groceries.id);
    // A different shop with a similar name is NOT auto-categorised.
    final third = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0.add(const Duration(days: 2)),
      body: 'Sent Rs.120.00\nFrom HDFC Bank A/C *1234\nTo VERMA STORE\nOn 17/11/26\nRef 432109876003\n',
    );
    row = await svc.txns.byId(third.transactionId!);
    expect(row!.categoryId, isNull);
  });

  test('refund is linked to original purchase and reduces expenses', () async {
    await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: 'Spent Rs.1,299 On HDFC Bank Card 1234 At AMAZON On 2026-11-15:10:22:33',
    );
    final r = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0.add(const Duration(days: 2)),
      body: 'Refund of Rs.1,299.00 from AMAZON credited to HDFC Bank A/c XX1234 on 17-11-26. Ref 112233445566',
    );
    final row = await svc.txns.byId(r.transactionId!);
    expect(row!.isRefund, isTrue);
    expect(row.refundOfId, isNotNull);
    final t = await totals();
    expect(t.expensePaise, 0);
    expect(t.incomePaise, 0);
    expect(await bal(hdfc), 3000000);
  });

  test('notification then SMS for same payment are merged into one transaction', () async {
    final n = await svc.ingestNotification(
      packageName: 'com.phonepe.app',
      title: 'Payment successful',
      text: 'Paid ₹450 to Sharma Store',
      postedAt: t0,
    );
    expect(n.status, IngestStatus.imported);
    final s = await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0.add(const Duration(seconds: 40)),
      body: 'Sent Rs.450.00\nFrom HDFC Bank A/C *1234\nTo SHARMA STORE\nOn 15/11/26\nRef 432109876543\n',
    );
    expect(s.status, IngestStatus.merged);
    final rows = await db.select(db.transactions).get();
    expect(rows, hasLength(1));
    expect(rows.single.accountId, hdfc);
    expect(rows.single.reference, '432109876543');
    expect(rows.single.hasSmsSource && rows.single.hasNotificationSource, isTrue);
    expect(await bal(hdfc), 3000000 - 45000);
  });

  test('unknown account suffix auto-creates account calibrated from Avl Bal', () async {
    final r = await svc.ingestSms(
      sender: 'VM-ICICIB',
      receivedAt: t0,
      body:
          'ICICI Bank Acct XX999 debited for Rs 100.00 on 15-Nov-26; SWIGGY credited. UPI:432109870099. Avl Bal Rs 9,900.00',
    );
    final row = await svc.txns.byId(r.transactionId!);
    final acct = await accounts.byId(row!.accountId!);
    expect(acct!.suffix, '999');
    expect(await bal(acct.id), 990000);
  });

  test('failed transaction does not affect balance', () async {
    await svc.ingestSms(
      sender: 'VM-HDFCBK',
      receivedAt: t0,
      body: 'Rs.450 debit from HDFC Bank A/c XX1234 to SHARMA STORE failed. Ref 432109870000.',
    );
    expect(await bal(hdfc), 3000000);
  });

  test('event pump drains native queue and applies banner category hint', () async {
    final bridge = FakeNativeBridge();
    final pump = EventPump(db, bridge);
    final food = await (db.select(db.categories)..where((c) => c.name.equals('Food & Dining'))).getSingle();
    bridge.push(
      NativeEvent('notification', {
        'package': 'com.google.android.apps.nbu.paisa.user',
        'title': 'Payment sent',
        'text': 'You paid ₹250 to Dosa Corner',
        'timestamp': t0.millisecondsSinceEpoch,
        'hash': 'h1',
      }),
    );
    bridge.push(NativeEvent('category_hint', {'hash': 'h1', 'categoryId': food.id}));
    final stats = await pump.pump();
    expect(stats.imported, 1);
    final row = (await db.select(db.transactions).get()).single;
    expect(row.categoryId, food.id);
    expect(row.source, 'notification');
    await pump.dispose();
  });

  test('sms history import is idempotent and recorded as an import job', () async {
    final bridge = FakeNativeBridge();
    bridge.inbox.addAll([
      {
        'sender': 'VM-HDFCBK',
        'body': 'Rs.100 debited from HDFC Bank A/c XX1234 on 10-11-26. Ref 556677880001',
        'timestamp': t0.millisecondsSinceEpoch,
      },
      {'sender': 'VM-HDFCBK', 'body': '998877 is your OTP. Do not share', 'timestamp': t0.millisecondsSinceEpoch},
    ]);
    final pump = EventPump(db, bridge);
    final s1 = await pump.importSmsHistory();
    final s2 = await pump.importSmsHistory();
    expect(s1.imported, 1);
    expect(s1.ignored, 1);
    expect(s2.already, 2);
    expect(await db.select(db.transactions).get(), hasLength(1));
    final jobs = await db.select(db.importJobs).get();
    expect(jobs.every((j) => j.status == 'done'), isTrue);
    await pump.dispose();
  });

  test('manual split must sum to total', () async {
    final id = await svc.txns.addManual(
      amountPaise: 100000,
      direction: TxnDirection.debit,
      occurredAt: t0,
      accountId: hdfc,
    );
    final cats = await db.select(db.categories).get();
    await svc.txns.split(id, [SplitPart(cats[0].id, 60000), SplitPart(cats[1].id, 40000)]);
    expect(await svc.txns.splitsFor([id]), hasLength(2));
    expect(() => svc.txns.split(id, [SplitPart(cats[0].id, 60000), SplitPart(cats[1].id, 30000)]), throwsArgumentError);
    expect(await svc.txns.splitsFor([id]), hasLength(2));
  });

  test('deleting one side of a transfer flags the partner for review', () async {
    final a = await svc.txns.addManual(
      amountPaise: 1000,
      direction: TxnDirection.debit,
      occurredAt: t0,
      accountId: hdfc,
    );
    final b = await svc.txns.addManual(
      amountPaise: 1000,
      direction: TxnDirection.credit,
      occurredAt: t0,
      accountId: sbi,
    );
    await svc.txns.linkTransfer(a, b);
    await svc.txns.delete(a);
    final partner = await svc.txns.byId(b);
    expect(partner!.transferGroupId, isNull);
    expect(partner.needsReview, isTrue);
  });

  test('audit log records categorisation changes', () async {
    final id = await svc.txns.addManual(
      amountPaise: 1000,
      direction: TxnDirection.debit,
      occurredAt: t0,
      accountId: hdfc,
      merchantName: 'Cafe',
    );
    final cat = (await db.select(db.categories).get()).first;
    await svc.txns.setCategory(id, cat.id);
    final logs = await (db.select(
      db.auditLogs,
    )..where((l) => l.entityType.equals('transaction') & l.entityId.equals(id))).get();
    expect(logs.map((l) => l.action), containsAll(['create', 'categorize']));
  });
}
