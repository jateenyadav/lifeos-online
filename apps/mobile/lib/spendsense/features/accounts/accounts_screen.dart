import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/repos/accounts_repo.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

IconData accountIcon(AccountType t) => switch (t) {
  AccountType.creditCard => Icons.credit_card,
  AccountType.cash => Icons.payments_outlined,
  AccountType.wallet => Icons.account_balance_wallet_outlined,
  AccountType.upiLite => Icons.bolt,
  AccountType.giftCard => Icons.card_giftcard,
  AccountType.salary => Icons.work_outline,
  _ => Icons.account_balance_outlined,
};

class AccountsScreen extends ConsumerWidget {
  const AccountsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(accountBalancesProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Accounts'),
        actions: [
          IconButton(
            key: const Key('accounts_from_screenshot'),
            tooltip: 'Add from screenshot',
            icon: const Icon(Icons.add_photo_alternate_outlined),
            onPressed: () => context.push('/accounts/import'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'acct_fab',
        key: const Key('add_account_fab'),
        onPressed: () => context.push('/accounts/new'),
        icon: const Icon(Icons.add),
        label: const Text('Add account'),
      ),
      body: AsyncBody(
        value: balances,
        builder: (list) {
          if (list.isEmpty) {
            return EmptyState(
              icon: Icons.account_balance_outlined,
              title: 'No accounts yet',
              message:
                  'Add bank accounts, credit cards, cash and wallets. Accounts are also created automatically from bank SMS.',
              action: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  FilledButton.icon(
                    key: const Key('empty_accounts_screenshot'),
                    onPressed: () => context.push('/accounts/import'),
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Add all from a screenshot'),
                  ),
                  const SizedBox(height: 8),
                  OutlinedButton(onPressed: () => context.push('/accounts/new'), child: const Text('Add one by hand')),
                ],
              ),
            );
          }
          final active = list.where((b) => b.account.isActive).toList();
          final inactive = list.where((b) => !b.account.isActive).toList();
          final assets = active
              .where((b) => b.type != AccountType.creditCard)
              .fold<int>(0, (a, b) => a + b.balancePaise);
          final cards = active
              .where((b) => b.type == AccountType.creditCard)
              .fold<int>(0, (a, b) => a + b.balancePaise);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
            children: [
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Net balance', style: Theme.of(context).textTheme.bodySmall),
                    AmountText(
                      BalanceCalculator.netWorth(
                        active.where((b) => b.account.ownerName == null).map((b) => b.balancePaise),
                      ),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _mini(context, 'Bank, cash & wallets', assets)),
                        Expanded(child: _mini(context, 'Credit card dues', cards)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Credit limits are never counted as money. Self-transfers move money between accounts without changing the total.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              for (final b in active) _AccountCard(b),
              if (inactive.isNotEmpty) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
                  child: Text('Inactive', style: Theme.of(context).textTheme.labelLarge),
                ),
                for (final b in inactive) _AccountCard(b),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _mini(BuildContext context, String label, int paise) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      AmountText(paise, style: const TextStyle(fontWeight: FontWeight.w600)),
    ],
  );
}

class _AccountCard extends StatelessWidget {
  final AccountBalance b;
  const _AccountCard(this.b);
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          onTap: () => context.push('/accounts/${b.account.id}'),
          leading: CircleAvatar(
            backgroundColor: cs.primaryContainer,
            child: Icon(accountIcon(b.type), color: cs.onPrimaryContainer),
          ),
          title: Text(b.account.nickname, style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(
            '${b.account.bankName} · ${b.type.label}${b.account.suffix != null ? ' ••${b.account.suffix}' : ''}'
            '${b.pendingPaise != 0 ? ' · pending ' : ''}',
          ),
          trailing: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              AmountText(b.balancePaise, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text('${b.txnCount} txns', style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
      ),
    );
  }
}
