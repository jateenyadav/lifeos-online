import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/db/database.dart';
import '../domain/accounts/app_money.dart';
import '../domain/models.dart';
import '../providers.dart';

/// Result of the "Paid from" sheet. [accountId] null = "decide later".
class PaidFromChoice {
  final int? accountId;
  const PaidFromChoice(this.accountId);
}

String accountLabel(BankAccount a, {bool withType = true}) {
  final t = enumByName(AccountType.values, a.accountType, AccountType.other);
  final kind = AppMoneyKindX.fromAccountType(a.accountType);
  final suffix = a.suffix != null && !a.nickname.contains('••${a.suffix}') ? ' ••${a.suffix}' : '';
  // "UPI Lite · PhonePe" already says what it is.
  if (kind != null || !withType) return '${a.nickname}${kind != null ? '' : suffix}';
  return '${a.nickname}$suffix · ${t.label}';
}

IconData _icon(String type) => switch (enumByName(AccountType.values, type, AccountType.other)) {
  AccountType.creditCard => Icons.credit_card,
  AccountType.cash => Icons.payments_outlined,
  AccountType.wallet => Icons.account_balance_wallet_outlined,
  AccountType.upiLite => Icons.bolt,
  AccountType.giftCard => Icons.card_giftcard,
  _ => Icons.account_balance_outlined,
};

/// Bottom sheet: bank accounts & cards, UPI Lite (per app) and gift card /
/// app balance (per app). New UPI Lite / gift card entries are created here
/// in one tap. [appHint] pre-selects the app (e.g. read from a screenshot).
Future<PaidFromChoice?> pickPaidFrom(BuildContext context, {int? current, String? appHint, bool received = false}) {
  return showModalBottomSheet<PaidFromChoice>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useRootNavigator: true,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final all = (ref.watch(accountsProvider).valueOrNull ?? const <BankAccount>[])
            .where((a) => a.isActive || a.id == current)
            .toList();
        final banks = all.where((a) => AppMoneyKindX.fromAccountType(a.accountType) == null).toList();
        final lite = all.where((a) => a.accountType == AccountType.upiLite.name).toList();
        final gift = all.where((a) => a.accountType == AccountType.giftCard.name).toList();

        Widget tile(BankAccount a) => ListTile(
          key: Key('paid_from_${a.id}'),
          leading: Icon(_icon(a.accountType)),
          title: Text(accountLabel(a), overflow: TextOverflow.ellipsis),
          trailing: a.id == current ? const Icon(Icons.check_circle) : null,
          onTap: () => Navigator.pop(ctx, PaidFromChoice(a.id)),
        );

        Widget header(String t) => Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(t, style: Theme.of(ctx).textTheme.labelLarge),
        );

        Future<void> add(AppMoneyKind kind) async {
          final app = await _askApp(ctx, kind, appHint);
          if (app == null) return;
          final acct = await ref.read(accountsRepoProvider).findOrCreateAppMoney(kind, app.isEmpty ? null : app);
          if (ctx.mounted) Navigator.pop(ctx, PaidFromChoice(acct.id));
        }

        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
            child: ListView(
              shrinkWrap: true,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Text(received ? 'Received in' : 'Paid from', style: Theme.of(ctx).textTheme.titleMedium),
                ),
                ListTile(
                  key: const Key('paid_from_none'),
                  leading: const Icon(Icons.help_outline),
                  title: const Text('Decide later'),
                  trailing: current == null ? const Icon(Icons.check_circle) : null,
                  onTap: () => Navigator.pop(ctx, const PaidFromChoice(null)),
                ),
                if (banks.isNotEmpty) header('Bank, cards & cash'),
                for (final a in banks) tile(a),
                header('UPI Lite'),
                for (final a in lite) tile(a),
                ListTile(
                  key: const Key('paid_from_add_lite'),
                  leading: const Icon(Icons.add),
                  title: Text(lite.isEmpty ? 'UPI Lite of an app' : 'UPI Lite of another app'),
                  subtitle: const Text('PhonePe, Google Pay, Paytm, BHIM…'),
                  onTap: () => add(AppMoneyKind.upiLite),
                ),
                header('Gift card / app balance'),
                for (final a in gift) tile(a),
                ListTile(
                  key: const Key('paid_from_add_gift'),
                  leading: const Icon(Icons.add),
                  title: Text(gift.isEmpty ? 'Gift card or balance of an app' : 'Gift card of another app'),
                  subtitle: const Text('Amazon Pay balance, Flipkart, Tata Neu…'),
                  onTap: () => add(AppMoneyKind.giftCard),
                ),
                const SizedBox(height: 8),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Which app's UPI Lite / gift card? Returns the app name ('' = no app), or null when cancelled.
Future<String?> _askApp(BuildContext context, AppMoneyKind kind, String? hint) {
  final apps = kind == AppMoneyKind.upiLite ? AppMoney.upiLiteApps : AppMoney.giftCardApps;
  final c = TextEditingController(text: hint ?? '');
  return showDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => AlertDialog(
        title: Text(kind == AppMoneyKind.upiLite ? 'UPI Lite of which app?' : 'Gift card / balance of which app?'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: [
                  for (final a in apps)
                    ChoiceChip(
                      key: Key('app_chip_$a'),
                      label: Text(a),
                      selected: c.text.trim().toLowerCase() == a.toLowerCase(),
                      onSelected: (_) => setState(() => c.text = a),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              TextField(
                key: const Key('app_name_field'),
                controller: c,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'App name', hintText: 'e.g. PhonePe'),
                onChanged: (_) => setState(() {}),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            key: const Key('app_name_save'),
            onPressed: () => Navigator.pop(ctx, c.text.trim()),
            child: const Text('Use this'),
          ),
        ],
      ),
    ),
  );
}

/// Form-field look-alike that opens [pickPaidFrom].
class PaidFromField extends ConsumerWidget {
  final int? value;
  final ValueChanged<int?> onChanged;
  final String? appHint;
  final bool received;
  const PaidFromField({super.key, required this.value, required this.onChanged, this.appHint, this.received = false});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = ref.watch(accountsProvider).valueOrNull ?? const <BankAccount>[];
    final a = accounts.where((x) => x.id == value).firstOrNull;
    return InkWell(
      key: const Key('paid_from_field'),
      borderRadius: BorderRadius.circular(12),
      onTap: () async {
        final r = await pickPaidFrom(context, current: value, appHint: appHint, received: received);
        if (r != null) onChanged(r.accountId);
      },
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: received ? 'Received in' : 'Paid from',
          prefixIcon: Icon(a == null ? Icons.account_balance_wallet_outlined : _icon(a.accountType)),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: Text(
          a == null ? 'Bank, card, UPI Lite or gift card' : accountLabel(a),
          overflow: TextOverflow.ellipsis,
          maxLines: 1,
        ),
      ),
    );
  }
}
