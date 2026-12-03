import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/category_icons.dart';
import '../data/db/database.dart';
import '../domain/models.dart';
import '../providers.dart';

/// Bottom sheet grid of categories. Returns the chosen category, or null.
Future<Category?> pickCategory(BuildContext context, {String? kind}) {
  return showModalBottomSheet<Category>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final cats = (ref.watch(categoriesProvider).valueOrNull ?? const <Category>[])
            .where((c) => kind == null || c.kind == kind)
            .toList();
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.7),
            child: GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
              children: [
                for (final c in cats)
                  InkWell(
                    key: Key('cat_${c.name}'),
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => Navigator.pop(ctx, c),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          backgroundColor: Color(c.colorValue).withValues(alpha: 0.15),
                          child: Icon(categoryIcon(c.iconCode), color: Color(c.colorValue)),
                        ),
                        const SizedBox(height: 6),
                        Text(c.name, maxLines: 2, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class AccountDropdown extends ConsumerWidget {
  final int? value;
  final ValueChanged<int?> onChanged;
  final String label;
  final bool allowNone;
  const AccountDropdown({
    super.key,
    required this.value,
    required this.onChanged,
    this.label = 'Account',
    this.allowNone = true,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = (ref.watch(accountsProvider).valueOrNull ?? const <BankAccount>[])
        .where((a) => a.isActive || a.id == value)
        .toList();
    return DropdownButtonFormField<int?>(
      key: const Key('account_dropdown'),
      initialValue: accounts.any((a) => a.id == value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(labelText: label, prefixIcon: const Icon(Icons.account_balance_wallet_outlined)),
      items: [
        if (allowNone)
          const DropdownMenuItem<int?>(
            value: null,
            child: Text('No account / decide later', overflow: TextOverflow.ellipsis),
          ),
        for (final a in accounts)
          DropdownMenuItem<int?>(
            value: a.id,
            child: Text(
              '${a.nickname}${a.suffix != null ? ' ••${a.suffix}' : ''} · ${enumByName(AccountType.values, a.accountType, AccountType.other).label}',
              overflow: TextOverflow.ellipsis,
            ),
          ),
      ],
      onChanged: onChanged,
    );
  }
}

Future<DateTime?> pickDateTime(BuildContext context, DateTime initial) async {
  final d = await showDatePicker(
    context: context,
    initialDate: initial,
    firstDate: DateTime(2015),
    lastDate: DateTime.now().add(const Duration(days: 365)),
  );
  if (d == null || !context.mounted) return null;
  final t = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
  return DateTime(d.year, d.month, d.day, t?.hour ?? initial.hour, t?.minute ?? initial.minute);
}
