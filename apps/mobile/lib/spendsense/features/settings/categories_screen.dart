import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/category_icons.dart';
import '../../data/db/database.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

const _palette = [
  0xFF2E7D32,
  0xFFE64A19,
  0xFFC2185B,
  0xFF1565C0,
  0xFF6D4C41,
  0xFF283593,
  0xFF00796B,
  0xFFD32F2F,
  0xFF7B1FA2,
  0xFF0097A7,
  0xFFFFA000,
  0xFF689F38,
  0xFF455A64,
  0xFF5E35B1,
];

class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoriesProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: FloatingActionButton(
        heroTag: 'cat_fab',
        tooltip: 'Add category',
        onPressed: () => _edit(context, ref, null),
        child: const Icon(Icons.add),
      ),
      body: AsyncBody(
        value: cats,
        builder: (list) => ListView(
          children: [
            for (final kind in ['expense', 'income']) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                child: Text(kind == 'expense' ? 'Expense' : 'Income', style: Theme.of(context).textTheme.labelLarge),
              ),
              for (final c in list.where((c) => c.kind == kind))
                ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Color(c.colorValue).withValues(alpha: 0.15),
                    child: Icon(categoryIcon(c.iconCode), color: Color(c.colorValue)),
                  ),
                  title: Text(c.name),
                  subtitle: c.isSystem ? const Text('Built-in') : null,
                  onTap: () => _edit(context, ref, c),
                ),
            ],
            const SizedBox(height: 80),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, WidgetRef ref, Category? c) async {
    final name = TextEditingController(text: c?.name);
    var icon = c?.iconCode ?? Icons.category.codePoint;
    var color = c?.colorValue ?? _palette.first;
    var kind = c?.kind ?? 'expense';
    final db = ref.read(dbProvider);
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
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  textCapitalization: TextCapitalization.words,
                ),
                const SizedBox(height: 8),
                SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'expense', label: Text('Expense')),
                    ButtonSegment(value: 'income', label: Text('Income')),
                  ],
                  selected: {kind},
                  onSelectionChanged: (v) => setState(() => kind = v.first),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final col in _palette)
                      GestureDetector(
                        onTap: () => setState(() => color = col),
                        child: CircleAvatar(
                          radius: 14,
                          backgroundColor: Color(col),
                          child: color == col ? const Icon(Icons.check, size: 16, color: Colors.white) : null,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 140,
                  child: GridView.count(
                    crossAxisCount: 8,
                    children: [
                      for (final i in pickableCategoryIcons)
                        IconButton(
                          isSelected: icon == i.codePoint,
                          icon: Icon(i, color: icon == i.codePoint ? Color(color) : null),
                          onPressed: () => setState(() => icon = i.codePoint),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    if (c != null && !c.isSystem)
                      TextButton(
                        onPressed: () async {
                          if (await confirmDialog(
                            ctx,
                            'Delete category?',
                            'Transactions in it become uncategorised.',
                          )) {
                            await (db.delete(db.categories)..where((x) => x.id.equals(c.id))).go();
                            if (ctx.mounted) Navigator.pop(ctx);
                          }
                        },
                        child: const Text('Delete'),
                      ),
                    const Spacer(),
                    FilledButton(
                      onPressed: () async {
                        if (name.text.trim().isEmpty) return;
                        try {
                          if (c == null) {
                            await db
                                .into(db.categories)
                                .insert(
                                  CategoriesCompanion.insert(
                                    name: name.text.trim(),
                                    iconCode: icon,
                                    colorValue: color,
                                    kind: Value(kind),
                                    sortOrder: const Value(100),
                                  ),
                                );
                          } else {
                            await db
                                .update(db.categories)
                                .replace(
                                  c.copyWith(name: name.text.trim(), iconCode: icon, colorValue: color, kind: kind),
                                );
                          }
                          if (ctx.mounted) Navigator.pop(ctx);
                        } catch (e) {
                          if (ctx.mounted) showSnack(ctx, 'A category with this name already exists');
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
