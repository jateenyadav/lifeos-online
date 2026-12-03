import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/repos/khata_repo.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../reimburse/reimburse_screen.dart';

enum _KFilter { all, theyOwe, iOwe, settled, overdue }

class KhataScreen extends ConsumerStatefulWidget {
  const KhataScreen({super.key});
  @override
  ConsumerState<KhataScreen> createState() => _KhataScreenState();
}

class _KhataScreenState extends ConsumerState<KhataScreen> {
  String _q = '';
  _KFilter _filter = _KFilter.all;

  @override
  Widget build(BuildContext context) {
    final contacts = ref.watch(khataContactsProvider);
    final s = ref.watch(khataSummaryProvider);
    final now = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Khata Book'),
        actions: [
          IconButton(
            key: const Key('khata_import_all'),
            tooltip: 'Add old khata for everyone',
            icon: const Icon(Icons.playlist_add),
            onPressed: () => context.push('/khata/import-all'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'khata_fab',
        key: const Key('add_contact_fab'),
        onPressed: () => showAddContactDialog(context, ref),
        icon: const Icon(Icons.person_add_alt_1),
        label: const Text('Add person'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          SectionCard(
            child: Row(
              children: [
                Expanded(child: _stat(context, 'You will get', s.receivablePaise, AppTheme.income, 'khata_receivable')),
                Expanded(child: _stat(context, 'You will give', s.payablePaise, AppTheme.expense, 'khata_payable')),
                Expanded(child: _stat(context, 'Net', s.netPaise, null, 'khata_net', signed: true)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          const _LeftTile(),
          const ReimburseKhataTile(),
          TextField(
            decoration: const InputDecoration(hintText: 'Search people', prefixIcon: Icon(Icons.search)),
            onChanged: (v) => setState(() => _q = v.trim().toLowerCase()),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final f in _KFilter.values)
                ChoiceChip(
                  label: Text(switch (f) {
                    _KFilter.all => 'All',
                    _KFilter.theyOwe => 'They owe me',
                    _KFilter.iOwe => 'I owe',
                    _KFilter.settled => 'Settled',
                    _KFilter.overdue => 'Overdue',
                  }),
                  selected: _filter == f,
                  onSelected: (_) => setState(() => _filter = f),
                ),
            ],
          ),
          const SizedBox(height: 8),
          AsyncBody(
            value: contacts,
            builder: (list) {
              final filtered = list.where((c) {
                if (_q.isNotEmpty &&
                    !c.contact.name.toLowerCase().contains(_q) &&
                    !(c.contact.phone ?? '').contains(_q)) {
                  return false;
                }
                return switch (_filter) {
                  _KFilter.all => true,
                  _KFilter.theyOwe => c.balance.adjustedPaise > 0,
                  _KFilter.iOwe => c.balance.adjustedPaise < 0,
                  _KFilter.settled => c.balance.isSettled,
                  _KFilter.overdue => c.nextDue != null && c.nextDue!.isBefore(now) && !c.balance.isSettled,
                };
              }).toList();
              if (list.isEmpty) {
                return EmptyState(
                  icon: Icons.menu_book_outlined,
                  title: 'Your digital Khata',
                  message:
                      'Track money you lend and borrow with friends and family — partial payments, due dates and adjustments included.',
                  action: OutlinedButton.icon(
                    key: const Key('khata_empty_import_all'),
                    onPressed: () => context.push('/khata/import-all'),
                    icon: const Icon(Icons.playlist_add),
                    label: const Text('Paste old khata for everyone'),
                  ),
                );
              }
              if (filtered.isEmpty) {
                return const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(child: Text('No matching people')),
                );
              }
              return Card(child: Column(children: [for (final c in filtered) _ContactTile(c)]));
            },
          ),
        ],
      ),
    );
  }

  Widget _stat(BuildContext context, String label, int paise, Color? color, String k, {bool signed = false}) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      AmountText(
        paise,
        key: Key(k),
        signed: signed,
        colorize: color == null,
        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: color),
      ),
    ],
  );
}

class _ContactTile extends StatelessWidget {
  final ContactBalance c;
  const _ContactTile(this.c);
  @override
  Widget build(BuildContext context) {
    final b = c.balance;
    final overdue = c.nextDue != null && c.nextDue!.isBefore(DateTime.now()) && !b.isSettled;
    final sub = <String>[
      if (b.isSettled) 'Settled up' else (b.theyOweMe ? 'Owes you' : 'You owe'),
      if (b.adjustmentPaise != 0) 'adjusted',
      if (c.nextDue != null && !b.isSettled) '${overdue ? 'Overdue' : 'Due'} ${Fmt.dayShort(c.nextDue!)}',
    ].join(' · ');
    return ListTile(
      onTap: () => context.push('/khata/${c.contact.id}'),
      leading: CircleAvatar(child: Text(c.contact.name.characters.first.toUpperCase())),
      title: Text(c.contact.name),
      subtitle: Text(sub, style: TextStyle(color: overdue ? Theme.of(context).colorScheme.error : null)),
      trailing: AmountText(
        b.adjustedPaise.abs(),
        style: TextStyle(
          fontWeight: FontWeight.w700,
          color: b.isSettled ? null : (b.theyOweMe ? AppTheme.income : AppTheme.expense),
        ),
      ),
    );
  }
}

Future<void> showAddContactDialog(BuildContext context, WidgetRef ref) async {
  final name = TextEditingController();
  final phone = TextEditingController();
  final note = TextEditingController();
  final formKey = GlobalKey<FormState>();
  final id = await showDialog<int>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Add person'),
      content: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              key: const Key('contact_name'),
              controller: name,
              autofocus: true,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: phone,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Phone (optional)'),
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          key: const Key('save_contact'),
          onPressed: () async {
            if (!formKey.currentState!.validate()) return;
            final id = await ref
                .read(khataRepoProvider)
                .addContact(name.text, phone: phone.text, note: note.text.trim().isEmpty ? null : note.text.trim());
            if (ctx.mounted) Navigator.pop(ctx, id);
          },
          child: const Text('Add'),
        ),
      ],
    ),
  );
  if (id != null && context.mounted) context.push('/khata/$id');
}

/// "Left for later (N)": payments the user chose to just leave.
class _LeftTile extends ConsumerWidget {
  const _LeftTile();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = ref.watch(leftTxnsProvider).valueOrNull ?? const [];
    if (left.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        key: const Key('khata_left_tile'),
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.inventory_2_outlined),
          title: Text('Left for later (${left.length})'),
          subtitle: const Text('Payments you chose to just leave · tap to decide'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/khata/left'),
        ),
      ),
    );
  }
}

/// Khata → Left: every "just leave it" payment, kept apart from people.
class LeftPaymentsScreen extends ConsumerWidget {
  const LeftPaymentsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final left = ref.watch(leftTxnsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Left for later')),
      body: AsyncBody(
        value: left,
        builder: (list) {
          if (list.isEmpty) {
            return const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'Nothing left',
              message: 'When you pick "Just leave it" on a payment, it waits here so you can decide later.',
            );
          }
          final total = list.fold<int>(0, (a, r) => a + (r.direction == 'credit' ? r.amountPaise : -r.amountPaise));
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              Text(
                '${list.length} payment${list.length == 1 ? '' : 's'} · counted as your own money · tap one to decide',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 4),
              Text('Net: ${total < 0 ? '-' : '+'}${Money.format(total.abs())}', key: const Key('left_total')),
              const SizedBox(height: 8),
              for (final r in list)
                Card(
                  child: ListTile(
                    key: Key('left_txn_${r.id}'),
                    leading: Icon(r.direction == 'credit' ? Icons.call_received : Icons.call_made),
                    title: Text(r.merchantRaw ?? (r.direction == 'credit' ? 'Money in' : 'Payment')),
                    subtitle: Text([Fmt.day(r.occurredAt), if (r.note != null) r.note!].join(' · ')),
                    trailing: Text(
                      '${r.direction == 'credit' ? '+' : '-'}${Money.format(r.amountPaise)}',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    onTap: () => context.push('/txn/${r.id}'),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
