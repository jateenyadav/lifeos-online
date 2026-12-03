import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../data/db/database.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/pickers.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final budgets = ref.watch(budgetsProvider);
    final cats = ref.watch(categoryMapProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Monthly budgets')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'budget_fab',
        onPressed: () => _edit(context, ref, null),
        icon: const Icon(Icons.add),
        label: const Text('Add budget'),
      ),
      body: AsyncBody(
        value: budgets,
        builder: (list) => list.isEmpty
            ? const EmptyState(
                icon: Icons.savings_outlined,
                title: 'No budgets',
                message: 'Set an overall or per-category monthly limit. Progress shows in Analytics.',
              )
            : ListView(
                children: [
                  for (final b in list)
                    ListTile(
                      leading: const Icon(Icons.savings_outlined),
                      title: Text(b.categoryId == null ? 'Overall spending' : (cats[b.categoryId]?.name ?? 'Category')),
                      trailing: AmountText(b.monthlyLimitPaise, style: const TextStyle(fontWeight: FontWeight.w600)),
                      onTap: () => _edit(context, ref, b),
                    ),
                ],
              ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Budget? b) async {
    final db = ref.read(dbProvider);
    final amount = TextEditingController(text: b == null ? '' : Money.toInput(b.monthlyLimitPaise));
    int? categoryId = b?.categoryId;
    String catName = b == null || b.categoryId == null
        ? 'Overall spending'
        : (ref.read(categoryMapProvider)[b.categoryId]?.name ?? '');
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ListTile(
                  title: Text(catName),
                  subtitle: const Text('Tap to choose category'),
                  trailing: const Icon(Icons.arrow_drop_down),
                  onTap: b != null
                      ? null
                      : () async {
                          final c = await pickCategory(ctx, kind: 'expense');
                          if (c != null) setState(() => (categoryId, catName) = (c.id, c.name));
                        },
                ),
                TextField(
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Monthly limit', prefixText: '₹ '),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    if (b != null)
                      TextButton(
                        onPressed: () async {
                          await (db.delete(db.budgets)..where((x) => x.id.equals(b.id))).go();
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        child: const Text('Delete'),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () async {
                        final p = Money.fromUserInput(amount.text);
                        if (p == null || p <= 0) return;
                        try {
                          if (b == null) {
                            await db
                                .into(db.budgets)
                                .insert(BudgetsCompanion.insert(categoryId: Value(categoryId), monthlyLimitPaise: p));
                          } else {
                            await db.update(db.budgets).replace(b.copyWith(monthlyLimitPaise: p));
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (_) {
                          if (ctx.mounted) showSnack(ctx, 'A budget for this category already exists');
                        }
                      },
                      child: const Text('Save'),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
