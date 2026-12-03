import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../data/repos/transactions_repo.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});
  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _update(TxnFilter Function(TxnFilter) f) {
    final n = ref.read(txnFilterProvider.notifier);
    n.state = f(n.state);
  }

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(txnFilterProvider);
    final list = ref.watch(txnListProvider);
    final accounts = ref.watch(accountsProvider).valueOrNull ?? const [];
    final cats = ref.watch(categoriesProvider).valueOrNull ?? const [];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Transactions'),
        actions: [
          IconButton(
            tooltip: 'Import screenshot',
            icon: const Icon(Icons.document_scanner_outlined),
            onPressed: () => context.push('/import/screenshot'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'txn_fab',
        tooltip: 'Add transaction',
        onPressed: () => context.push('/txn/new'),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: TextField(
              key: const Key('txn_search'),
              controller: _search,
              decoration: InputDecoration(
                hintText: 'Search merchant, note, UPI ID, reference',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _search.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          _update((f) => f.copyWith(search: const Value(null)));
                          setState(() {});
                        },
                      ),
              ),
              onChanged: (v) {
                setState(() {});
                _update((f) => f.copyWith(search: Value(v)));
              },
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _FilterChip(
                  label: filter.from == null
                      ? 'Any date'
                      : '${Fmt.dayShort(filter.from!)} – ${Fmt.dayShort(filter.to!.subtract(const Duration(days: 1)))}',
                  active: filter.from != null,
                  onTap: () async {
                    final now = DateTime.now();
                    final r = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2015),
                      lastDate: now.add(const Duration(days: 1)),
                      initialDateRange: filter.from == null
                          ? null
                          : DateTimeRange(start: filter.from!, end: filter.to!.subtract(const Duration(days: 1))),
                    );
                    if (r != null) {
                      _update((f) => f.copyWith(from: Value(r.start), to: Value(r.end.add(const Duration(days: 1)))));
                    }
                  },
                  onClear: () => _update((f) => f.copyWith(from: const Value(null), to: const Value(null))),
                ),
                _MenuChip<int>(
                  label: filter.accountId == null
                      ? 'Account'
                      : accounts.where((a) => a.id == filter.accountId).firstOrNull?.nickname ?? 'Account',
                  active: filter.accountId != null,
                  items: {for (final a in accounts) a.id: a.nickname},
                  onSelected: (v) => _update((f) => f.copyWith(accountId: Value(v))),
                ),
                _MenuChip<int>(
                  label: filter.categoryId == null
                      ? 'Category'
                      : cats.where((c) => c.id == filter.categoryId).firstOrNull?.name ?? 'Category',
                  active: filter.categoryId != null,
                  items: {for (final c in cats) c.id: c.name},
                  onSelected: (v) => _update((f) => f.copyWith(categoryId: Value(v))),
                ),
                _MenuChip<TxnDirection>(
                  label: filter.direction == null
                      ? 'Debit/Credit'
                      : (filter.direction == TxnDirection.debit ? 'Debits' : 'Credits'),
                  active: filter.direction != null,
                  items: const {TxnDirection.debit: 'Debits', TxnDirection.credit: 'Credits'},
                  onSelected: (v) => _update((f) => f.copyWith(direction: Value(v))),
                ),
                _MenuChip<TxnSource>(
                  label: filter.source?.label ?? 'Source',
                  active: filter.source != null,
                  items: {for (final s in TxnSource.values) s: s.label},
                  onSelected: (v) => _update((f) => f.copyWith(source: Value(v))),
                ),
                _MenuChip<TxnStatus>(
                  label: filter.status?.name ?? 'Status',
                  active: filter.status != null,
                  items: {for (final s in TxnStatus.values) s: s.name},
                  onSelected: (v) => _update((f) => f.copyWith(status: Value(v))),
                ),
                _FilterChip(
                  label: 'Needs review',
                  active: filter.needsReviewOnly,
                  onTap: () => _update((f) => f.copyWith(needsReviewOnly: !f.needsReviewOnly)),
                ),
                _FilterChip(
                  label: 'Uncategorised',
                  active: filter.uncategorizedOnly,
                  onTap: () => _update((f) => f.copyWith(uncategorizedOnly: !f.uncategorizedOnly)),
                ),
                if (filter.isActive)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ActionChip(
                      avatar: const Icon(Icons.filter_alt_off, size: 18),
                      label: const Text('Clear'),
                      onPressed: () {
                        _search.clear();
                        ref.read(txnFilterProvider.notifier).state = const TxnFilter();
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child: AsyncBody(
              value: list,
              builder: (items) {
                if (items.isEmpty) {
                  return EmptyState(
                    icon: Icons.receipt_long_outlined,
                    title: filter.isActive ? 'No matching transactions' : 'No transactions yet',
                    message: filter.isActive
                        ? 'Try removing some filters.'
                        : 'Bank SMS and payment notifications appear here automatically once enabled.',
                  );
                }
                // Group by day with daily totals.
                final rows = <Widget>[];
                String? lastDay;
                for (final t in items) {
                  final day = Fmt.relativeDay(t.row.occurredAt);
                  if (day != lastDay) {
                    rows.add(
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                        child: Text(
                          day,
                          style: Theme.of(
                            context,
                          ).textTheme.labelLarge?.copyWith(color: Theme.of(context).colorScheme.primary),
                        ),
                      ),
                    );
                    lastDay = day;
                  }
                  rows.add(SwipeToDeleteTxn(view: t, child: TxnTile(t, showDate: false)));
                }
                rows.add(const SizedBox(height: 96));
                return ListView(key: const Key('txn_list'), children: rows);
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback? onClear;
  const _FilterChip({required this.label, required this.active, required this.onTap, this.onClear});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Text(label),
        selected: active,
        onSelected: (_) => active && onClear != null ? onClear!() : onTap(),
      ),
    );
  }
}

class _MenuChip<T> extends StatelessWidget {
  final String label;
  final bool active;
  final Map<T, String> items;
  final ValueChanged<T?> onSelected;
  const _MenuChip({required this.label, required this.active, required this.items, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [Text(label), const Icon(Icons.arrow_drop_down, size: 18)],
        ),
        selected: active,
        onSelected: (_) async {
          if (active) {
            onSelected(null);
            return;
          }
          final v = await showModalBottomSheet<T>(
            context: context,
            showDragHandle: true,
            builder: (ctx) => SafeArea(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final e in items.entries) ListTile(title: Text(e.value), onTap: () => Navigator.pop(ctx, e.key)),
                ],
              ),
            ),
          );
          if (v != null) onSelected(v);
        },
      ),
    );
  }
}
