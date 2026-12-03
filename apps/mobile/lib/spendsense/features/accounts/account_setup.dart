import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../data/db/database.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

/// Kind of account in simple words.
enum _Kind { bank, card, wallet }

/// Name an account found in bank messages, set its type, or mark it as an
/// add-on / someone else's card (spends then go to Khata as "I owe them").
Future<void> showAccountSetupSheet(BuildContext context, WidgetRef ref, BankAccount account) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (_) => _AccountSetupSheet(account: account),
    );

class _AccountSetupSheet extends ConsumerStatefulWidget {
  final BankAccount account;
  const _AccountSetupSheet({required this.account});
  @override
  ConsumerState<_AccountSetupSheet> createState() => _AccountSetupSheetState();
}

class _AccountSetupSheetState extends ConsumerState<_AccountSetupSheet> {
  late final _name = TextEditingController(text: widget.account.nickname);
  late final _owner = TextEditingController(text: widget.account.ownerName ?? '');
  late _Kind _kind = switch (enumByName(AccountType.values, widget.account.accountType, AccountType.savings)) {
    AccountType.creditCard => _Kind.card,
    AccountType.wallet ||
    AccountType.cash ||
    AccountType.upiLite ||
    AccountType.giftCard ||
    AccountType.other => _Kind.wallet,
    _ => _Kind.bank,
  };
  late bool _someoneElse = widget.account.ownerName != null;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _owner.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final owner = _someoneElse ? _owner.text.trim() : '';
    if (_someoneElse && owner.isEmpty) {
      showSnack(context, 'Type whose card / account it is');
      return;
    }
    setState(() => _busy = true);
    final a = widget.account;
    final type = switch (_kind) {
      _Kind.card => AccountType.creditCard,
      _Kind.wallet => switch (enumByName(AccountType.values, a.accountType, AccountType.wallet)) {
        AccountType.upiLite => AccountType.upiLite,
        AccountType.giftCard => AccountType.giftCard,
        AccountType.cash => AccountType.cash,
        _ => AccountType.wallet,
      },
      _Kind.bank =>
        a.accountType == AccountType.creditCard.name ||
                a.accountType == AccountType.wallet.name ||
                a.accountType == AccountType.upiLite.name ||
                a.accountType == AccountType.giftCard.name
            ? AccountType.savings
            : enumByName(AccountType.values, a.accountType, AccountType.savings),
    };
    final peer = ref.read(peerRepoProvider);
    final hadOwner = a.ownerName;
    await ref
        .read(accountsRepoProvider)
        .update(
          a.copyWith(
            nickname: _name.text.trim().isEmpty ? a.nickname : _name.text.trim(),
            accountType: type.name,
            ownerName: Value(owner.isEmpty ? null : owner),
            needsConfirm: false,
          ),
        );
    var msg = 'Saved';
    if (hadOwner != null && hadOwner != owner) await peer.removeOwnerFromAccount(a.id);
    if (owner.isNotEmpty && hadOwner != owner) {
      final n = await peer.applyOwnerToAccount(a.id);
      msg = n == 0
          ? 'Saved. New spends on it will show in Khata: you owe $owner'
          : 'Saved. $n past payment${n == 1 ? '' : 's'} added to Khata: you owe $owner';
    } else if (owner.isEmpty && hadOwner != null) {
      msg = 'Saved. Removed it from $hadOwner\'s Khata';
    }
    if (!mounted) return;
    showSnack(context, msg);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final a = widget.account;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${a.bankName}${a.suffix != null ? ' ••${a.suffix}' : ''}', style: t.titleMedium),
            const SizedBox(height: 4),
            Text('What is this account?', style: t.bodyMedium),
            const SizedBox(height: 12),
            TextField(
              key: const Key('acc_name_field'),
              controller: _name,
              decoration: const InputDecoration(labelText: 'Name', prefixIcon: Icon(Icons.edit_outlined)),
            ),
            const SizedBox(height: 12),
            SegmentedButton<_Kind>(
              key: const Key('acc_kind'),
              segments: const [
                ButtonSegment(value: _Kind.bank, label: Text('Bank account'), icon: Icon(Icons.account_balance)),
                ButtonSegment(value: _Kind.card, label: Text('Credit card'), icon: Icon(Icons.credit_card)),
                ButtonSegment(value: _Kind.wallet, label: Text('Wallet'), icon: Icon(Icons.wallet)),
              ],
              selected: {_kind},
              onSelectionChanged: (v) => setState(() => _kind = v.first),
            ),
            const SizedBox(height: 8),
            SwitchListTile(
              key: const Key('acc_someone_else'),
              contentPadding: EdgeInsets.zero,
              title: Text(_kind == _Kind.card ? 'Add-on card / someone else\'s card' : 'Someone else\'s account'),
              subtitle: const Text('The money is theirs, so every spend is added to Khata as "I owe them"'),
              value: _someoneElse,
              onChanged: (v) => setState(() => _someoneElse = v),
            ),
            if (_someoneElse)
              TextField(
                key: const Key('acc_owner_field'),
                controller: _owner,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Whose is it? (e.g. Bhaiya)',
                  prefixIcon: Icon(Icons.person_outline),
                ),
              ),
            const SizedBox(height: 16),
            FilledButton(key: const Key('acc_setup_save'), onPressed: _busy ? null : _save, child: const Text('Save')),
          ],
        ),
      ),
    );
  }
}

/// Home: accounts the app created from bank messages, waiting for a quick OK.
class NewAccountsCard extends ConsumerWidget {
  const NewAccountsCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(accountBalancesProvider).valueOrNull ?? const [];
    final list = balances.where((b) => b.account.needsConfirm && b.account.isActive).toList();
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        key: const Key('new_accounts'),
        title: list.length == 1 ? 'New account found' : '${list.length} new accounts found',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Found in your bank messages. Is this right?', style: Theme.of(context).textTheme.bodySmall),
            for (final b in list.take(3))
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        child: Icon(b.type == AccountType.creditCard ? Icons.credit_card : Icons.account_balance),
                      ),
                      title: Text(b.account.nickname),
                      subtitle: Text(b.type == AccountType.creditCard ? 'Credit card' : 'Bank account'),
                      trailing: b.type == AccountType.creditCard
                          ? null
                          : AmountText(b.balancePaise, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          key: Key('new_acc_edit_${b.account.id}'),
                          onPressed: () => showAccountSetupSheet(context, ref, b.account),
                          child: const Text('Change'),
                        ),
                        const SizedBox(width: 8),
                        FilledButton.tonalIcon(
                          key: Key('new_acc_ok_${b.account.id}'),
                          style: FilledButton.styleFrom(foregroundColor: AppTheme.income),
                          onPressed: () =>
                              ref.read(accountsRepoProvider).update(b.account.copyWith(needsConfirm: false)),
                          icon: const Icon(Icons.check),
                          label: const Text('Looks right'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Account screen: who the account belongs to.
class AccountOwnerTile extends ConsumerWidget {
  final BankAccount account;
  const AccountOwnerTile({super.key, required this.account});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = account.ownerName;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SectionCard(
        padding: EdgeInsets.zero,
        child: ListTile(
          key: const Key('account_owner'),
          leading: Icon(owner == null ? Icons.person_outline : Icons.group_outlined),
          title: Text(owner == null ? 'My own account' : "$owner's card (add-on)"),
          subtitle: Text(
            owner == null
                ? 'Tap if this is an add-on card or someone else\'s account'
                : 'Every spend is added to Khata: you owe $owner',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => showAccountSetupSheet(context, ref, account),
        ),
      ),
    );
  }
}
