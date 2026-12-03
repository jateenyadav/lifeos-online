import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/repos/money_repo.dart';
import '../../domain/cards/card_math.dart';
import '../../domain/recurring/recurring.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

Color dueColor(BuildContext context, DueState s) => switch (s) {
  DueState.overdue || DueState.dueToday => Theme.of(context).colorScheme.error,
  DueState.dueSoon => Colors.orange,
  DueState.paid => AppTheme.income,
  _ => Theme.of(context).colorScheme.onSurfaceVariant,
};

String dueLabel(CardSummary s) => switch (s.dueState) {
  DueState.overdue => 'Overdue by ${-(s.daysToDue ?? 0)} day${s.daysToDue == -1 ? '' : 's'}',
  DueState.dueToday => 'Due today',
  DueState.dueSoon || DueState.upcoming => 'Due in ${s.daysToDue} day${s.daysToDue == 1 ? '' : 's'}',
  DueState.paid => 'Bill paid',
  DueState.none => 'No bill yet',
};

/// Usage bar: green < 30%, orange < 75%, red above.
class UtilisationBar extends StatelessWidget {
  final double percent;
  const UtilisationBar(this.percent, {super.key});
  @override
  Widget build(BuildContext context) {
    final color = percent < 30 ? AppTheme.income : (percent < 75 ? Colors.orange : Theme.of(context).colorScheme.error);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: LinearProgressIndicator(
        value: (percent / 100).clamp(0, 1),
        minHeight: 10,
        color: color,
        backgroundColor: color.withValues(alpha: 0.15),
      ),
    );
  }
}

/// Full credit-card panel for the card's account screen.
class CardPanel extends ConsumerWidget {
  final int accountId;
  const CardPanel({super.key, required this.accountId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final card = (ref.watch(cardsProvider).valueOrNull ?? const <CardView>[])
        .where((c) => c.account.id == accountId)
        .firstOrNull;
    if (card == null) return const SizedBox.shrink();
    final s = card.summary;
    final t = Theme.of(context).textTheme;
    Widget kv(String k, Widget v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(k, style: t.bodyMedium)),
          v,
        ],
      ),
    );
    const bold = TextStyle(fontWeight: FontWeight.w700);
    return SectionCard(
      key: const Key('card_panel'),
      title: 'Credit card',
      action: TextButton.icon(
        key: const Key('card_settings'),
        onPressed: () => showCardSettings(context, ref, card),
        icon: const Icon(Icons.tune, size: 18),
        label: const Text('Limit & dates'),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (s.utilisation != null) ...[
            Row(
              children: [
                Expanded(child: Text('Used ${s.utilisation!.toStringAsFixed(0)}% of limit', style: t.bodySmall)),
                AmountText(s.limitPaise!, style: t.bodySmall),
              ],
            ),
            const SizedBox(height: 6),
            UtilisationBar(s.utilisation!),
            const SizedBox(height: 10),
          ] else
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('Add your credit limit to see how much you can still spend.', style: t.bodySmall),
            ),
          kv('Outstanding (you owe)', AmountText(s.outstandingPaise, key: const Key('card_outstanding'), style: bold)),
          if (s.availablePaise != null)
            kv('Available to spend', AmountText(s.availablePaise!, key: const Key('card_available'), style: bold)),
          if (card.bankLimit != null)
            kv(
              'Bank says available (${Fmt.relativeDay(card.bankLimit!.at)})',
              AmountText(card.bankLimit!.balancePaise, style: t.bodyMedium),
            ),
          kv('Spent this cycle', AmountText(s.cycleSpendPaise, style: t.bodyMedium)),
          if (s.nextStatementDate != null) kv('Next statement', Text(Fmt.day(s.nextStatementDate!))),
          const Divider(height: 20),
          if (s.billPaise != null) ...[
            kv('Bill amount', AmountText(s.billPaise!, key: const Key('card_bill'), style: bold)),
            if (s.minDuePaise != null) kv('Minimum due', AmountText(s.minDuePaise!)),
            if (s.dueDate != null) kv('Due date', Text(Fmt.day(s.dueDate!))),
            const SizedBox(height: 6),
            Row(
              children: [
                Icon(Icons.event, size: 18, color: dueColor(context, s.dueState)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    dueLabel(s),
                    key: const Key('card_due_state'),
                    style: TextStyle(color: dueColor(context, s.dueState), fontWeight: FontWeight.w700),
                  ),
                ),
                if (s.dueState != DueState.paid && s.dueState != DueState.none)
                  FilledButton.tonal(
                    key: const Key('card_mark_paid'),
                    onPressed: () async {
                      await ref.read(cardsRepoProvider).markBillPaid(accountId);
                      if (context.mounted) showSnack(context, 'Bill marked as paid');
                    },
                    child: const Text('Mark paid'),
                  ),
              ],
            ),
          ] else
            Text(
              'Set the statement and due day (or wait for the bank\'s statement SMS) to track bills.',
              style: t.bodySmall,
            ),
          const SizedBox(height: 8),
          Text(s.advice, key: const Key('card_advice'), style: t.bodySmall),
        ],
      ),
    );
  }
}

Future<void> showCardSettings(BuildContext context, WidgetRef ref, CardView card) async {
  final limit = TextEditingController(
    text: card.detail?.creditLimitPaise == null ? '' : Money.toInput(card.detail!.creditLimitPaise!),
  );
  final stmt = TextEditingController(text: card.detail?.statementDay?.toString() ?? '');
  final due = TextEditingController(text: card.detail?.dueDay?.toString() ?? '');
  final ok = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Card limit & dates'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('card_limit_field'),
              controller: limit,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Credit limit', prefixText: '₹ '),
            ),
            TextField(
              key: const Key('card_stmt_field'),
              controller: stmt,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Statement day (1-28)', helperText: 'Day the bill is made'),
            ),
            TextField(
              key: const Key('card_due_field'),
              controller: due,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(labelText: 'Due day (1-31)', helperText: 'Last day to pay'),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          key: const Key('card_settings_save'),
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  int? day(String s, int max) {
    final v = int.tryParse(s.trim());
    if (v == null || v < 1) return null;
    return v > max ? max : v;
  }

  await ref
      .read(cardsRepoProvider)
      .saveSettings(
        card.account.id,
        limitPaise: limit.text.trim().isEmpty ? null : Money.parseToPaise(limit.text.trim()),
        statementDay: day(stmt.text, 28),
        dueDay: day(due.text, 31),
      );
}

/// "Bank says ₹X, app shows ₹Y": one tap to match.
class BalanceCheckCard extends ConsumerWidget {
  final int accountId;
  const BalanceCheckCard({super.key, required this.accountId});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = (ref.watch(balanceChecksProvider).valueOrNull ?? const <BalanceCheck>[])
        .where((x) => x.account.id == accountId)
        .firstOrNull;
    if (c == null) return const SizedBox.shrink();
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SectionCard(
        key: const Key('balance_check'),
        title: 'Bank balance check',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: Text('Bank SMS said (${Fmt.dateTime(c.bank.at)})', style: t.bodyMedium)),
                AmountText(c.bank.balancePaise, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            Row(
              children: [
                Expanded(child: Text('App balance at that time', style: t.bodyMedium)),
                AmountText(c.appPaise),
              ],
            ),
            const SizedBox(height: 8),
            if (c.matches)
              Row(
                children: [
                  Icon(Icons.verified, color: AppTheme.income, size: 18),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      c.account.followBankBalance ? 'Balance taken from your bank SMS' : 'Matches your bank',
                      key: const Key('balance_matches'),
                    ),
                  ),
                ],
              )
            else ...[
              Text(
                'Off by ${Money.format(c.differencePaise.abs())}. Usually a payment the app missed (cash withdrawal, auto-debit, charges).',
                style: t.bodySmall,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: FilledButton.tonal(
                  key: const Key('balance_match'),
                  onPressed: () async {
                    await ref.read(balanceRepoProvider).matchBank(c);
                    if (context.mounted) showSnack(context, 'Balance now matches your bank');
                  },
                  child: const Text('Match bank balance'),
                ),
              ),
            ],
            SwitchListTile(
              key: const Key('balance_follow'),
              contentPadding: EdgeInsets.zero,
              title: const Text('Update balance from bank SMS'),
              subtitle: const Text('Every "Avl Bal" in a bank message sets the balance here automatically'),
              value: c.account.followBankBalance,
              onChanged: (v) => ref.read(balanceRepoProvider).setFollowBank(c.account.id, v),
            ),
          ],
        ),
      ),
    );
  }
}

/// Home: card bills due soon + repeating payments in the next 2 weeks.
class ComingUpCard extends ConsumerWidget {
  const ComingUpCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = DateTime.now();
    final cards = (ref.watch(cardsProvider).valueOrNull ?? const <CardView>[])
        .where(
          (c) =>
              c.summary.dueState == DueState.overdue ||
              c.summary.dueState == DueState.dueToday ||
              c.summary.dueState == DueState.dueSoon ||
              (c.summary.dueState == DueState.upcoming && (c.summary.daysToDue ?? 99) <= 14),
        )
        .toList();
    final subs = (ref.watch(recurringProvider).valueOrNull ?? const <RecurringPayment>[])
        .where(
          (r) => r.nextAt.difference(now).inDays <= 14 && !r.nextAt.isBefore(DateTime(now.year, now.month, now.day)),
        )
        .toList();
    if (cards.isEmpty && subs.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        key: const Key('coming_up'),
        title: 'Coming up',
        action: TextButton(onPressed: () => context.push('/subscriptions'), child: const Text('Repeating')),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            for (final c in cards)
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => context.push('/accounts/${c.account.id}'),
                leading: Icon(Icons.credit_card, color: dueColor(context, c.summary.dueState)),
                title: Text('${c.account.nickname} bill'),
                subtitle: Text(dueLabel(c.summary), style: TextStyle(color: dueColor(context, c.summary.dueState))),
                trailing: AmountText(c.summary.billPaise ?? 0, style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            for (final r in subs.take(4))
              ListTile(
                contentPadding: EdgeInsets.zero,
                onTap: () => context.push('/subscriptions'),
                leading: const Icon(Icons.autorenew),
                title: Text(r.name),
                subtitle: Text('${r.cadenceLabel} · expected ${Fmt.relativeDay(r.nextAt)}'),
                trailing: AmountText(r.typicalPaise),
              ),
          ],
        ),
      ),
    );
  }
}

/// All repeating payments with the monthly total.
class SubscriptionsScreen extends ConsumerWidget {
  const SubscriptionsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(recurringProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Subscriptions & bills')),
      body: AsyncBody(
        value: list,
        builder: (items) {
          if (items.isEmpty) {
            return const EmptyState(
              icon: Icons.autorenew,
              title: 'Nothing repeating yet',
              message:
                  'Payments you make every week, month or year (rent, OTT, phone, EMIs) appear here automatically.',
            );
          }
          final monthly = items.fold<int>(0, (a, r) => a + r.monthlyPaise);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Repeating payments cost you', style: Theme.of(context).textTheme.bodySmall),
                    AmountText(
                      monthly,
                      key: const Key('subs_monthly'),
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    Text(
                      'per month · ${Money.format(monthly * 12)} a year',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                padding: const EdgeInsets.fromLTRB(0, 8, 0, 8),
                child: Column(
                  children: [
                    for (final r in items)
                      ListTile(
                        leading: const Icon(Icons.autorenew),
                        title: Text(r.name),
                        subtitle: Text(
                          '${r.cadenceLabel} · last ${Fmt.dayShort(r.lastAt)} · next ~${Fmt.dayShort(r.nextAt)} · seen ${r.count}×',
                        ),
                        trailing: AmountText(r.typicalPaise, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
