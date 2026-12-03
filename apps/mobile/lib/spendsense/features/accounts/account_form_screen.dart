import 'package:drift/drift.dart' as drift;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/money.dart';
import '../../data/db/database.dart';
import '../../domain/models.dart';
import '../../domain/parsing/bank_registry.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

class AccountFormScreen extends ConsumerStatefulWidget {
  final int? editId;
  const AccountFormScreen({super.key, this.editId});
  @override
  ConsumerState<AccountFormScreen> createState() => _AccountFormScreenState();
}

class _AccountFormScreenState extends ConsumerState<AccountFormScreen> {
  final _form = GlobalKey<FormState>();
  final _bank = TextEditingController();
  final _nick = TextEditingController();
  final _suffix = TextEditingController();
  final _opening = TextEditingController(text: '0');
  AccountType _type = AccountType.savings;
  bool _negativeOpening = false;
  BankAccount? _editing;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.editId != null) {
      ref.read(accountsRepoProvider).byId(widget.editId!).then((a) {
        if (a == null || !mounted) return;
        setState(() {
          _editing = a;
          _bank.text = a.bankName;
          _nick.text = a.nickname;
          _suffix.text = a.suffix ?? '';
          _opening.text = Money.toInput(a.openingBalancePaise.abs());
          _negativeOpening = a.openingBalancePaise < 0;
          _type = enumByName(AccountType.values, a.accountType, AccountType.other);
        });
      });
    }
  }

  @override
  void dispose() {
    for (final c in [_bank, _nick, _suffix, _opening]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    final repo = ref.read(accountsRepoProvider);
    var opening = Money.fromUserInput(_opening.text.isEmpty ? '0' : _opening.text)!;
    if (_negativeOpening) opening = -opening;
    final nick = _nick.text.trim().isEmpty ? _bank.text.trim() : _nick.text.trim();
    try {
      if (_editing == null) {
        await repo.create(
          bankName: _bank.text.trim(),
          nickname: nick,
          suffix: _suffix.text.trim().isEmpty ? null : _suffix.text.trim(),
          type: _type,
          openingBalancePaise: opening,
        );
      } else {
        await repo.update(
          _editing!.copyWith(
            bankName: _bank.text.trim(),
            nickname: nick,
            suffix: drift.Value(_suffix.text.trim().isEmpty ? null : _suffix.text.trim()),
            accountType: _type.name,
            openingBalancePaise: opening,
          ),
        );
      }
      if (mounted) {
        showSnack(context, _editing == null ? 'Account added' : 'Account updated');
        context.pop();
      }
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isCard = _type == AccountType.creditCard;
    return Scaffold(
      appBar: AppBar(title: Text(widget.editId == null ? 'Add account' : 'Edit account')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final t in AccountType.values)
                  ChoiceChip(label: Text(t.label), selected: _type == t, onSelected: (_) => setState(() => _type = t)),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              key: const Key('bank_field'),
              controller: _bank,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: _type == AccountType.cash ? 'Name (e.g. Cash in hand)' : 'Bank / provider',
                prefixIcon: const Icon(Icons.account_balance),
                suffixIcon: _type == AccountType.cash
                    ? null
                    : IconButton(
                        tooltip: 'Choose bank',
                        icon: const Icon(Icons.arrow_drop_down_circle_outlined),
                        onPressed: () async {
                          final name = await showModalBottomSheet<String>(
                            context: context,
                            showDragHandle: true,
                            builder: (ctx) => SafeArea(
                              child: ListView(
                                shrinkWrap: true,
                                children: [
                                  for (final b in BankRegistry.banks)
                                    ListTile(title: Text(b.name), onTap: () => Navigator.pop(ctx, b.name)),
                                ],
                              ),
                            ),
                          );
                          if (name != null) setState(() => _bank.text = name);
                        },
                      ),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('nickname_field'),
              controller: _nick,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Nickname (optional)',
                prefixIcon: Icon(Icons.label_outline),
              ),
            ),
            const SizedBox(height: 12),
            if (_type != AccountType.cash)
              TextFormField(
                key: const Key('suffix_field'),
                controller: _suffix,
                keyboardType: TextInputType.number,
                maxLength: 4,
                decoration: const InputDecoration(
                  labelText: 'Last 4 digits',
                  helperText: 'Matches bank SMS like "A/c XX1234" to this account',
                  prefixIcon: Icon(Icons.pin_outlined),
                ),
                validator: (v) {
                  if (v == null || v.isEmpty) return null;
                  if (!RegExp(r'^\d{3,4}$').hasMatch(v)) return 'Enter 3–4 digits';
                  return null;
                },
              ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('opening_field'),
              controller: _opening,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: isCard ? 'Outstanding due when added' : 'Opening balance',
                prefixText: '₹ ',
                helperText: isCard
                    ? 'Amount you owe now (not the credit limit)'
                    : 'Balance before tracked transactions',
                prefixIcon: const Icon(Icons.account_balance_wallet_outlined),
              ),
              validator: (v) =>
                  Money.fromUserInput((v == null || v.isEmpty) ? '0' : v) == null ? 'Enter a valid amount' : null,
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(isCard ? 'This is money I owe' : 'Balance is negative (overdraft)'),
              value: isCard ? true : _negativeOpening,
              onChanged: isCard ? null : (v) => setState(() => _negativeOpening = v),
            ),
            if (isCard)
              Text(
                'Card dues are stored as a negative balance so they reduce your net worth correctly.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            const SizedBox(height: 24),
            FilledButton.icon(
              key: const Key('save_account'),
              onPressed: _saving
                  ? null
                  : () {
                      if (isCard) _negativeOpening = true;
                      _save();
                    },
              icon: const Icon(Icons.check),
              label: const Text('Save account'),
              style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            ),
          ],
        ),
      ),
    );
  }
}
