// Spending by category: any month, any year or all time; one category month by month.
import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';

import 'helpers.dart';

void main() {
  testWidgets('Insights → Spending → category → month by month', (tester) async {
    final env = newEnv();
    final now = DateTime.now();
    final cat = await io(tester, () async {
      final c = (await env.db.select(env.db.categories).get()).first;
      Future<void> add(int rupees, DateTime at) => env.db
          .into(env.db.transactions)
          .insert(
            TransactionsCompanion.insert(
              amountPaise: rupees * 100,
              direction: 'debit',
              source: 'manual',
              occurredAt: at,
              categoryId: Value(c.id),
              merchantRaw: Value('Shop $rupees'),
            ),
          );
      await add(250, DateTime(now.year, now.month, 1, 10));
      await add(400, DateTime(now.year, now.month - 1, 2, 10));
      return c;
    });
    await pumpApp(tester, env, location: '/analytics');
    await settle(tester);
    await tester.tap(find.byKey(const Key('open_spending')));
    await settle(tester);
    expect(find.text('Spending'), findsOneWidget);
    expect(find.text('₹250'), findsWidgets);

    // Last month, then all time.
    await tester.tap(find.byKey(const Key('spend_prev')));
    await settle(tester);
    expect(find.text('₹400'), findsWidgets);
    await tester.tap(find.text('All time'));
    await settle(tester);
    expect(find.text('₹650'), findsWidgets);

    await tester.tap(find.byKey(Key('spend_cat_${cat.id}')));
    await settle(tester);
    expect(find.text(cat.name), findsWidgets);
    expect(find.text('Every month'), findsOneWidget);
    // Payments of the month picked on Spending (last month), then this month.
    await tester.drag(find.byType(ListView).last, const Offset(0, -500));
    await settle(tester);
    expect(find.text('Shop 400'), findsOneWidget);
    await tester.tap(find.byKey(Key('cat_month_${now.year}_${now.month}')));
    await settle(tester);
    expect(find.text('Shop 250'), findsOneWidget);
    await disposeEnv(tester, env);
  });
}
