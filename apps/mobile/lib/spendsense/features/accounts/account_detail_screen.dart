import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repos/accounts_repo.dart';
import '../../data/repos/transactions_repo.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../cards/card_widgets.dart';
import 'account_setup.dart';
import 'accounts_screen.dart';

final _accountTxnsProvider = StreamProvider.family<List<TxnView>, int>(
  (ref, id) => ref.watch(txnRepoProvider).watch(TxnFilter(accountId: id)),
);

class AccountDetailScreen extends ConsumerWidget {
  final int id;
  const AccountDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(accountBalancesProvider).valueOrNull ?? const <AccountBalance>[];
    final b = balances.where((x) => x.account.id == id).firstOrNull;
    final txns = ref.watch(_accountTxnsProvider(id));
    if (b == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: CircularProgressIndicator()),
      );
    }
    final repo = ref.read(accountsRepoProvider);
    return Scaffold(
      appBar: AppBar(
        title: Text(b.account.nickname),
        actions: [
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined),
            onPressed: () => context.push('/accounts/$id/edit'),
          ),
          PopupMenuButton<String>(
            onSelected: (v) async {
              if (v == 'toggle') {
                await repo.setActive(id, !b.account.isActive);
              } else if (v == 'delete') {
                if (b.txnCount > 0) {
                  showSnack(
                    context,
                    'This account has ${b.txnCount} transactions. Deactivate it instead to keep your history.',
                  );
                  return;
                }
                if (await confirmDialog(context, 'Delete account?', 'This cannot be undone.')) {
                  await repo.delete(id);
                  if (context.mounted) context.pop();
                }
              }
            },
            itemBuilder: (_) => [
              PopupMenuItem(value: 'toggle', child: Text(b.account.isActive ? 'Deactivate' : 'Activate')),
              const PopupMenuItem(value: 'delete', child: Text('Delete')),
            ],
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        heroTag: 'acct_detail_fab',
        tooltip: 'Add transaction',
        onPressed: () => context.push('/txn/new?account=$id'),
        child: const Icon(Icons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          SectionCard(
            child: Row(
              children: [
                CircleAvatar(radius: 26, child: Icon(accountIcon(b.type))),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${b.account.bankName} · ${b.type.label}${b.account.suffix != null ? ' ••${b.account.suffix}' : ''}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                      AmountText(
                        b.balancePaise,
                        key: const Key('account_balance'),
                        style: Theme.of(context).textTheme.headlineMedium,
                      ),
                      Row(
                        children: [
                          Text('Opening ', style: Theme.of(context).textTheme.bodySmall),
                          AmountText(b.account.openingBalancePaise, style: Theme.of(context).textTheme.bodySmall),
                          if (b.pendingPaise != 0) ...[
                            Text('  ·  Pending ', style: Theme.of(context).textTheme.bodySmall),
                            AmountText(b.pendingPaise, signed: true, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          AccountOwnerTile(account: b.account),
          if (b.type == AccountType.creditCard) ...[
            const SizedBox(height: 12),
            CardPanel(accountId: id),
          ] else
            BalanceCheckCard(accountId: id),
          const SizedBox(height: 12),
          SectionCard(
            title: 'History',
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
            child: AsyncBody(
              value: txns,
              builder: (list) => list.isEmpty
                  ? const Padding(padding: EdgeInsets.all(16), child: Text('No transactions in this account yet.'))
                  : Column(children: [for (final t in list) TxnTile(t)]),
            ),
          ),
        ],
      ),
    );
  }
}
