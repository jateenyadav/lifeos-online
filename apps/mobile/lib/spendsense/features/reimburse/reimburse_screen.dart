import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/db/database.dart';
import '../../data/repos/reimburse_repo.dart';
import '../../data/repos/transactions_repo.dart';
import '../../domain/reimburse/reimburse.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

String _txnName(TxnRow r) => r.note ?? r.merchantRaw ?? (r.direction == 'credit' ? 'Money received' : 'Payment');

/// On a payment's page: "Will you get this back?" (money out) or
/// "Is this a reimbursement?" (money in).
class ReimburseTile extends ConsumerWidget {
  final TxnView view;
  const ReimburseTile({super.key, required this.view});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = view.row;
    final isCredit = r.direction == 'credit';
    if (!isCredit) {
      if (r.reimburseTag == ReimburseRepo.claim) {
        final paid = r.reimbursedById != null;
        return ListTile(
          key: const Key('detail_reimburse'),
          leading: Icon(paid ? Icons.task_alt : Icons.hourglass_top, color: paid ? AppTheme.income : AppTheme.gold),
          title: Text(
            paid ? 'Got back ${Money.format(r.reimbursePaise)}' : 'Getting back ${Money.format(r.reimbursePaise)}',
          ),
          subtitle: Text(
            paid
                ? 'Reimbursed · tap to see the money that came in'
                : 'Office / insurance will pay it back · not counted as your spending · tap to change',
          ),
          onTap: () async {
            if (paid) {
              context.push('/txn/${r.reimbursedById}');
            } else {
              await showClaimSheet(context, ref, r);
            }
          },
        );
      }
      return ListTile(
        key: const Key('detail_reimburse'),
        leading: const Icon(Icons.currency_exchange),
        title: const Text('Will you get this back?'),
        subtitle: const Text('Office, client or insurance pays it back: not your spending'),
        onTap: () => showClaimSheet(context, ref, r),
      );
    }
    if (r.reimburseTag == ReimburseRepo.received) {
      final extra = ReimburseRepo.ownPart(r) - r.reimbursePaise;
      return ListTile(
        key: const Key('detail_reimburse'),
        leading: Icon(Icons.task_alt, color: AppTheme.income),
        title: Text('Reimbursement: paid back ${Money.format(r.reimbursePaise)}'),
        subtitle: Text(
          extra > 0
              ? 'Extra ${Money.format(extra)} counts as your income · tap to see'
              : 'Not counted as income · tap to see',
        ),
        onTap: () => showReceivedSheet(context, ref, r),
      );
    }
    return ListTile(
      key: const Key('detail_reimburse'),
      leading: const Icon(Icons.currency_exchange),
      title: const Text('Is this a reimbursement?'),
      subtitle: const Text('Money paying back something you spent (office, insurance…)'),
      onTap: () => showReceivedSheet(context, ref, r),
    );
  }
}

/// Money out: mark (or unmark) "I'll get this back".
Future<void> showClaimSheet(BuildContext context, WidgetRef ref, TxnRow r) async {
  final repo = ref.read(reimburseRepoProvider);
  final own = ReimburseRepo.ownPart(r);
  final claimed = r.reimburseTag == ReimburseRepo.claim;
  final amount = TextEditingController(text: Money.toInput(claimed ? r.reimbursePaise : own));
  String? error;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) => Padding(
        padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Will you get this back?', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 6),
            const Text(
              'While you wait it is not counted as your spending. When the money comes in, open it and tap '
              '"Is this a reimbursement?". Anything extra counts as your income.',
            ),
            const SizedBox(height: 12),
            TextField(
              key: const Key('reimb_amount'),
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Amount you will get back',
                prefixText: '₹ ',
                helperText: own < r.amountPaise ? 'Your part of this payment: ${Money.format(own)}' : null,
                errorText: error,
              ),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('reimb_claim_save'),
              onPressed: () async {
                final v = Money.fromUserInput(amount.text) ?? 0;
                if (v <= 0 || v > own) {
                  setState(() => error = 'Enter up to ${Money.format(own)}');
                  return;
                }
                await repo.markClaim(r.id, amountPaise: v);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  showSnack(context, 'Waiting to get ${Money.format(v)} back. See Khata → Getting money back.');
                }
              },
              child: const Text("I'll get it back"),
            ),
            if (claimed)
              TextButton(
                key: const Key('reimb_claim_remove'),
                onPressed: () async {
                  await repo.removeClaim(r.id);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) showSnack(context, 'Counts as your spending again');
                },
                child: const Text('Not getting it back'),
              ),
          ],
        ),
      ),
    ),
  );
}

/// Money in: choose which waiting payments it paid back (or undo).
Future<void> showReceivedSheet(BuildContext context, WidgetRef ref, TxnRow credit) async {
  final repo = ref.read(reimburseRepoProvider);
  final isDone = credit.reimburseTag == ReimburseRepo.received;
  final rows = isDone ? await repo.claimsPaidBy(credit.id) : await repo.waitingClaims();
  if (!context.mounted) return;
  final picked = <int>{if (isDone) ...rows.map((r) => r.id)};
  final available = ReimburseRepo.ownPart(credit);
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final chosen = rows.where((r) => picked.contains(r.id)).toList();
        final split = Reimburse.allocate(available, [
          for (final r in chosen) ReimburseClaim(r.id, isDone ? ReimburseRepo.ownPart(r) : r.reimbursePaise),
        ]);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  isDone ? 'This paid back' : 'Which payments did ${Money.format(credit.amountPaise)} pay back?',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                if (rows.isEmpty)
                  const Padding(
                    key: Key('reimb_none'),
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'Nothing is waiting to be paid back. First open the payment you made and tap '
                      '"Will you get this back?".',
                    ),
                  ),
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.45),
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final r in rows)
                        CheckboxListTile(
                          key: Key('reimb_pick_${r.id}'),
                          contentPadding: EdgeInsets.zero,
                          value: picked.contains(r.id),
                          onChanged: isDone
                              ? null
                              : (v) => setState(() => v == true ? picked.add(r.id) : picked.remove(r.id)),
                          title: Text(_txnName(r), maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${Fmt.day(r.occurredAt)} · ${Money.format(r.reimbursePaise)}'),
                        ),
                    ],
                  ),
                ),
                if (chosen.isNotEmpty && !isDone) ...[
                  const SizedBox(height: 8),
                  Text(
                    [
                      'Pays back ${Money.format(split.matchedPaise)}: not income.',
                      if (split.extraPaise > 0) 'Extra ${Money.format(split.extraPaise)} is yours: counts as income.',
                      if (split.shortPaise > 0) '${Money.format(split.shortPaise)} short: counts as your spending.',
                    ].join('\n'),
                    key: const Key('reimb_preview'),
                  ),
                ],
                const SizedBox(height: 16),
                if (!isDone)
                  FilledButton(
                    key: const Key('reimb_received_save'),
                    onPressed: chosen.isEmpty
                        ? null
                        : () async {
                            final s = await repo.markReceived(credit.id, chosen.map((r) => r.id).toList());
                            if (ctx.mounted) Navigator.pop(ctx);
                            if (context.mounted) {
                              showSnack(
                                context,
                                s.extraPaise > 0
                                    ? 'Reimbursed · extra ${Money.format(s.extraPaise)} counted as income'
                                    : 'Reimbursed',
                              );
                            }
                          },
                    child: const Text('Yes, it paid these back'),
                  )
                else
                  OutlinedButton(
                    key: const Key('reimb_received_undo'),
                    onPressed: () async {
                      await repo.undoReceived(credit.id);
                      if (ctx.mounted) Navigator.pop(ctx);
                      if (context.mounted) showSnack(context, 'Undone · those payments are waiting again');
                    },
                    child: const Text('Not a reimbursement (undo)'),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Khata → "Getting money back": every payment the office / insurance owes me.
class ReimbursementsScreen extends ConsumerWidget {
  const ReimbursementsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(reimburseItemsProvider).valueOrNull ?? const <ReimburseItem>[];
    final waiting = items.where((i) => i.waiting).toList();
    final done = items.where((i) => !i.waiting).toList();
    final waitingTotal = waiting.fold<int>(0, (a, i) => a + i.row.reimbursePaise);
    // Pay people back once the money comes ("paid with Rohan's card").
    final owe = <String, int>{};
    for (final i in items) {
      if (i.payBackTo != null) owe[i.payBackTo!] = (owe[i.payBackTo!] ?? 0) + i.row.amountPaise;
    }
    Widget tile(ReimburseItem i) => ListTile(
      key: Key('reimb_item_${i.row.id}'),
      leading: Icon(
        i.waiting ? Icons.hourglass_top : Icons.task_alt,
        color: i.waiting ? AppTheme.gold : AppTheme.income,
      ),
      title: Text(_txnName(i.row), maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
        [
          Fmt.day(i.row.occurredAt),
          if (i.payBackTo != null) "${i.payBackTo}'s card",
          if (!i.waiting && i.paidBy != null) 'back on ${Fmt.dayShort(i.paidBy!.occurredAt)}',
        ].join(' · '),
      ),
      trailing: AmountText(i.row.reimbursePaise, style: const TextStyle(fontWeight: FontWeight.w700)),
      onTap: () => context.push('/txn/${i.row.id}'),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Getting money back')),
      body: items.isEmpty
          ? const EmptyState(
              icon: Icons.currency_exchange,
              title: 'Nothing to get back',
              message: 'Open a payment and tap "Will you get this back?" for office, client or insurance expenses.',
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SectionCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Still to get back', style: Theme.of(context).textTheme.labelLarge),
                      const SizedBox(height: 4),
                      AmountText(
                        waitingTotal,
                        key: const Key('reimb_waiting_total'),
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Not counted as your spending. When the money comes in, open it and tap '
                        '"Is this a reimbursement?". Anything extra is your income.',
                      ),
                      for (final e in owe.entries)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Paid with ${e.key}\'s card: pay ${e.key} back in Khata when the money comes.',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                    ],
                  ),
                ),
                if (waiting.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SectionCard(
                    title: 'Waiting (${waiting.length})',
                    padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                    child: Column(children: [for (final i in waiting) tile(i)]),
                  ),
                ],
                if (done.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  SectionCard(
                    title: 'Got back (${done.length})',
                    padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
                    child: Column(children: [for (final i in done) tile(i)]),
                  ),
                ],
              ],
            ),
    );
  }
}

/// Khata page shortcut, shown once anything was marked.
class ReimburseKhataTile extends ConsumerWidget {
  const ReimburseKhataTile({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(reimburseItemsProvider).valueOrNull ?? const <ReimburseItem>[];
    if (items.isEmpty) return const SizedBox.shrink();
    final waiting = items.where((i) => i.waiting).toList();
    final total = waiting.fold<int>(0, (a, i) => a + i.row.reimbursePaise);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        key: const Key('khata_reimb_tile'),
        padding: EdgeInsets.zero,
        child: ListTile(
          leading: const Icon(Icons.currency_exchange),
          title: Text(waiting.isEmpty ? 'Getting money back' : 'Getting money back (${waiting.length})'),
          subtitle: Text(
            waiting.isEmpty ? 'All paid back · tap to see' : '${Money.format(total)} still to come · tap to see',
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/reimbursements'),
        ),
      ),
    );
  }
}
