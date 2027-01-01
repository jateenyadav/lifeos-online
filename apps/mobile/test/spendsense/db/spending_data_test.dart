import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/features/analytics/spending_data.dart';

void main() {
  late AppDatabase db;
  late int food, travel;
  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    final cats = await db.select(db.categories).get();
    food = cats[0].id;
    travel = cats[1].id;
  });
  tearDown(() => db.close());

  Future<int> add(
    int rupees,
    DateTime at, {
    int? cat,
    String dir = 'debit',
    bool refund = false,
    bool transfer = false,
    String status = 'cleared',
  }) => db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          amountPaise: rupees * 100,
          direction: dir,
          source: 'manual',
          occurredAt: at,
          categoryId: Value(cat),
          isRefund: Value(refund),
          isTransfer: Value(transfer),
          status: Value(status),
        ),
      );

  Future<SpendingData> load() async =>
      SpendingData.from(await db.select(db.transactions).get(), await db.select(db.transactionSplits).get());

  test('adds up each category for a month, a year and all time', () async {
    await add(100, DateTime(2026, 11, 3), cat: food);
    await add(50, DateTime(2026, 11, 20), cat: food);
    await add(300, DateTime(2026, 12, 1), cat: travel);
    await add(200, DateTime(2025, 12, 31), cat: food);
    await add(70, DateTime(2026, 12, 2)); // uncategorised
    final d = await load();
    final nov = DateTime(2026, 11), dec = DateTime(2026, 12);
    expect(d.categories(SpendPeriod.month, nov), {food: 15000});
    expect(d.counts(SpendPeriod.month, nov), {food: 2});
    expect(d.categories(SpendPeriod.month, dec), {travel: 30000, null: 7000});
    expect(d.categories(SpendPeriod.year, dec), {food: 15000, travel: 30000, null: 7000});
    expect(d.categories(SpendPeriod.all, dec), {food: 35000, travel: 30000, null: 7000});
    expect(d.total(SpendPeriod.all, dec), 72000);
    expect(d.categoryTotal(food, SpendPeriod.year, DateTime(2025, 1)), 20000);
    expect(d.monthsOf(food), [(nov, 15000), (DateTime(2025, 12), 20000)]);
    expect(d.firstMonth, DateTime(2025, 12));
    final last3 = d.lastMonths(food, dec, 3);
    expect(last3, [(DateTime(2026, 10), 0), (nov, 15000), (dec, 0)]);
  });

  test('refunds come off, income, transfers and failed payments do not count', () async {
    await add(500, DateTime(2026, 12, 1), cat: food);
    await add(120, DateTime(2026, 12, 2), cat: food, dir: 'credit', refund: true);
    await add(9000, DateTime(2026, 12, 3), cat: food, dir: 'credit'); // salary-like income
    await add(800, DateTime(2026, 12, 4), cat: food, transfer: true);
    await add(60, DateTime(2026, 12, 5), cat: food, status: 'failed');
    final d = await load();
    expect(d.categories(SpendPeriod.month, DateTime(2026, 12)), {food: 38000});
    expect(d.counts(SpendPeriod.month, DateTime(2026, 12)), {food: 1});
  });

  test('a split payment counts each part in its own category', () async {
    final id = await add(1000, DateTime(2026, 12, 1), cat: food);
    await db
        .into(db.transactionSplits)
        .insert(TransactionSplitsCompanion.insert(transactionId: id, amountPaise: 60000, categoryId: Value(food)));
    await db
        .into(db.transactionSplits)
        .insert(TransactionSplitsCompanion.insert(transactionId: id, amountPaise: 40000, categoryId: Value(travel)));
    final d = await load();
    expect(d.categories(SpendPeriod.month, DateTime(2026, 12)), {food: 60000, travel: 40000});
  });
}
