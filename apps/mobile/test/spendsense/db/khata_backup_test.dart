import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/khata_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/khata/khata.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/services/backup_service.dart';

void main() {
  late AppDatabase db;
  late KhataRepo k;
  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    k = KhataRepo(db);
  });
  tearDown(() => db.close());

  test('Rahul example with partial payment and waiver', () async {
    final rahul = await k.addContact('Rahul');
    await k.addEntry(
      contactId: rahul,
      direction: KhataDirection.gave,
      amountPaise: 500000,
      occurredAt: DateTime(2026, 11, 1),
    );
    await k.addEntry(
      contactId: rahul,
      direction: KhataDirection.got,
      amountPaise: 200000,
      occurredAt: DateTime(2026, 11, 5),
    );
    var b = await k.balanceFor(rahul);
    expect(b.actualPaise, 300000);

    final adj = await k.addAdjustment(contactId: rahul, type: AdjustmentType.waived, amountPaise: 50000);
    b = await k.balanceFor(rahul);
    expect(b.actualPaise, 300000, reason: 'actual entries untouched');
    expect(b.adjustedPaise, 250000);
    expect(await db.select(db.khataEntries).get(), hasLength(2), reason: 'no entry created by adjustment');

    await k.editAdjustment(adj, amountPaise: 60000);
    expect((await k.balanceFor(rahul)).adjustedPaise, 240000);
    await k.reverseAdjustment(adj);
    expect((await k.balanceFor(rahul)).adjustedPaise, 300000);
    await k.restoreAdjustment(adj);
    expect((await k.balanceFor(rahul)).adjustedPaise, 240000);

    final logs = await k.auditFor(rahul);
    expect(
      logs.where((l) => l.entityType == 'khata_adjustment').map((l) => l.action),
      containsAll(['create', 'edit', 'reverse', 'restore']),
    );
  });

  test('partial then full settlement', () async {
    final c = await k.addContact('Amit');
    await k.addEntry(
      contactId: c,
      direction: KhataDirection.gave,
      amountPaise: 100000,
      occurredAt: DateTime(2026, 11, 1),
    );
    await k.settle(contactId: c, amountPaise: 40000);
    expect((await k.balanceFor(c)).adjustedPaise, 60000);
    await k.settle(contactId: c);
    expect((await k.balanceFor(c)).isSettled, isTrue);
    final s = await db.select(db.settlements).get();
    expect(s.map((x) => (x.balanceBeforePaise, x.balanceAfterPaise)), [(100000, 60000), (60000, 0)]);
    expect(() => k.settle(contactId: c), throwsStateError);
  });

  test('I owe someone: settlement pays them', () async {
    final c = await k.addContact('Priya');
    await k.addEntry(
      contactId: c,
      direction: KhataDirection.got,
      amountPaise: 80000,
      occurredAt: DateTime(2026, 11, 1),
    );
    expect((await k.balanceFor(c)).adjustedPaise, -80000);
    await k.addAdjustment(contactId: c, type: AdjustmentType.discount, amountPaise: 5000);
    expect((await k.balanceFor(c)).adjustedPaise, -75000);
    await k.settle(contactId: c);
    final b = await k.balanceFor(c);
    expect(b.isSettled, isTrue);
    expect(b.actualPaise, -5000, reason: 'actual still shows the discount gap; adjusted is zero');
  });

  test('summary across contacts', () async {
    final a = await k.addContact('A');
    final b = await k.addContact('B');
    await k.addEntry(contactId: a, direction: KhataDirection.gave, amountPaise: 300000, occurredAt: DateTime.now());
    await k.addEntry(contactId: b, direction: KhataDirection.got, amountPaise: 50000, occurredAt: DateTime.now());
    final list = await k.contactBalances();
    final s = KhataSummary.fromBalances(list.map((c) => c.balance.adjustedPaise));
    expect(s.receivablePaise, 300000);
    expect(s.payablePaise, 50000);
    expect(s.netPaise, 250000);
  });

  test('encrypted backup round-trip restores identical data; wrong password fails', () async {
    final acc = await AccountsRepo(db).create(
      bankName: 'HDFC',
      nickname: 'HDFC',
      suffix: '1234',
      type: AccountType.savings,
      openingBalancePaise: 1234500,
    );
    await TransactionsRepo(db).addManual(
      amountPaise: 45000,
      direction: TxnDirection.debit,
      occurredAt: DateTime(2026, 11, 15, 10, 30),
      accountId: acc,
      merchantName: 'Sharma Store',
    );
    final c = await k.addContact('Rahul');
    await k.addEntry(
      contactId: c,
      direction: KhataDirection.gave,
      amountPaise: 500000,
      occurredAt: DateTime(2026, 11, 1),
    );

    final svc = BackupService(db, iterations: 1000);
    final blob = await svc.exportEncrypted('secret123');
    expect(String.fromCharCodes(blob).contains('Sharma'), isFalse, reason: 'backup must be encrypted');
    expect(() => svc.decrypt(blob, 'wrongpass'), throwsA(isA<BackupException>()));

    final db2 = AppDatabase(NativeDatabase.memory());
    final svc2 = BackupService(db2, iterations: 1000);
    final data = await svc2.decrypt(blob, 'secret123');
    await svc2.restore(data);
    final accounts = await AccountsRepo(db2).balances();
    expect(accounts.single.balancePaise, 1234500 - 45000);
    final txn = (await db2.select(db2.transactions).get()).single;
    expect(txn.occurredAt, DateTime(2026, 11, 15, 10, 30));
    expect((await KhataRepo(db2).balanceFor(c)).actualPaise, 500000);
    await db2.close();
  });
}
