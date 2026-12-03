import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/theme.dart';
import '../../domain/peer/peer.dart';
import '../peer/peer_sheet.dart';
import '../reimburse/reimburse_screen.dart';
import '../../core/category_icons.dart';
import '../../core/format.dart';
import '../../core/money.dart';
import '../../data/db/database.dart';
import '../../data/repos/audit.dart';
import '../../data/repos/khata_repo.dart';
import '../../data/repos/mappers.dart';
import '../../data/repos/transactions_repo.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/paid_from.dart';
import '../../widgets/pickers.dart';

final _auditProvider = StreamProvider.family<List<AuditLog>, int>(
  (ref, id) => AuditLogger(ref.watch(dbProvider)).watchFor('transaction', id),
);
final _splitsProvider = StreamProvider.family<List<TxnSplit>, int>(
  (ref, id) => ref.watch(txnRepoProvider).watchSplits(id),
);
final _attachmentsProvider = StreamProvider.family<List<Attachment>, int>(
  (ref, id) => ref.watch(txnRepoProvider).watchAttachments('transaction', id),
);

class TxnDetailScreen extends ConsumerWidget {
  final int id;
  const TxnDetailScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final txn = ref.watch(txnProvider(id));
    return Scaffold(
      appBar: AppBar(
        title: const Text('Transaction'),
        actions: [
          if (txn.valueOrNull != null) ...[
            IconButton(
              tooltip: 'Edit',
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => context.push('/txn/$id/edit'),
            ),
            IconButton(
              key: const Key('detail_delete'),
              tooltip: 'Delete',
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (await confirmDeleteTxn(context, ref, id) && context.mounted && context.canPop()) context.pop();
              },
            ),
            _Menu(view: txn.value!),
          ],
        ],
      ),
      body: AsyncBody(
        value: txn,
        builder: (v) => v == null
            ? const EmptyState(
                icon: Icons.delete_outline,
                title: 'Transaction deleted',
                message: 'This transaction no longer exists.',
              )
            : _Body(view: v),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  final TxnView view;
  const _Body({required this.view});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = view.row;
    final cs = Theme.of(context).colorScheme;
    final repo = ref.read(txnRepoProvider);
    final splits = ref.watch(_splitsProvider(r.id)).valueOrNull ?? const [];
    final attachments = ref.watch(_attachmentsProvider(r.id)).valueOrNull ?? const [];
    final cats = ref.watch(categoryMapProvider);
    final reasons = (r.reviewReason ?? '').split(',').where((s) => s.isNotEmpty).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Center(
          child: Column(
            children: [
              CategoryAvatar(category: view.category, isTransfer: r.isTransfer, isCredit: r.isCredit, size: 64),
              const SizedBox(height: 12),
              Text(view.title, style: Theme.of(context).textTheme.titleLarge, textAlign: TextAlign.center),
              const SizedBox(height: 4),
              AmountText(
                r.signedPaise,
                signed: true,
                colorize: !r.isTransfer,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                children: [
                  if (r.isTransfer) const Chip(label: Text('Self-transfer'), visualDensity: VisualDensity.compact),
                  if (r.isRefund) const Chip(label: Text('Refund'), visualDensity: VisualDensity.compact),
                  if (r.stat != TxnStatus.cleared) Chip(label: Text(r.stat.name), visualDensity: VisualDensity.compact),
                  if (r.isVerified)
                    const Chip(
                      avatar: Icon(Icons.verified, size: 16),
                      label: Text('Verified'),
                      visualDensity: VisualDensity.compact,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        for (final reason in reasons) _ReviewCard(view: view, reason: reason),
        if (r.needsReview && reasons.isEmpty) _ReviewCard(view: view, reason: 'review'),
        SectionCard(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            children: [
              _PurposeTile(view: view),
              if (!r.isTransfer && r.stat == TxnStatus.cleared) _PeerTile(view: view),
              if (!r.isTransfer && r.stat == TxnStatus.cleared && !r.isRefund) ReimburseTile(view: view),
              if (!r.isTransfer)
                ListTile(
                  key: const Key('detail_category'),
                  leading: view.category == null
                      ? const Icon(Icons.category_outlined)
                      : Icon(categoryIcon(view.category!.iconCode), color: Color(view.category!.colorValue)),
                  title: Text(view.category?.name ?? 'Uncategorised'),
                  subtitle: Text(
                    view.merchant != null
                        ? 'Tap to change · remembered for ${view.merchant!.displayName}'
                        : 'Tap to change',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () async {
                    final c = await pickCategory(context, kind: r.isCredit && !r.isRefund ? 'income' : 'expense');
                    if (c != null) {
                      await repo.setCategory(r.id, c.id);
                      if (context.mounted) {
                        showSnack(
                          context,
                          view.merchant != null
                              ? 'Saved. Future ${view.merchant!.displayName} payments will use ${c.name}.'
                              : 'Category saved',
                        );
                      }
                    }
                  },
                ),
              ListTile(
                key: const Key('detail_paid_from'),
                dense: true,
                leading: const Icon(Icons.account_balance_outlined, size: 20),
                title: Text(r.isCredit ? 'Received in' : 'Paid from'),
                subtitle: const Text('Bank, card, UPI Lite or gift card · tap to change'),
                trailing: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 180),
                  child: Text(
                    view.account == null ? 'Not assigned' : accountLabel(view.account!, withType: false),
                    textAlign: TextAlign.end,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 2,
                  ),
                ),
                onTap: () async {
                  final c = await pickPaidFrom(
                    context,
                    current: r.accountId,
                    appHint: r.bankName,
                    received: r.isCredit,
                  );
                  if (c == null || c.accountId == r.accountId) return;
                  await repo.setAccount(r.id, c.accountId);
                  if (context.mounted) showSnack(context, 'Saved');
                },
              ),
              _row(Icons.event, 'Date', '${Fmt.day(r.occurredAt)}, ${Fmt.time(r.occurredAt)}'),
              _row(
                Icons.input,
                'Source',
                r.src.label + (r.hasSmsSource && r.hasNotificationSource ? ' (SMS + notification)' : ''),
              ),
              _row(Icons.swap_vert, 'Type', '${r.isCredit ? 'Credit' : 'Debit'} · ${r.chan.label}'),
              if (r.bankName != null) _row(Icons.account_balance, 'Bank / app', r.bankName!),
              if (r.upiId != null) _row(Icons.alternate_email, 'UPI ID', r.upiId!),
              if (r.reference != null && r.reference != KhataRepo.paidForMeRef)
                _row(Icons.tag, 'Reference / UTR', r.reference!),
              if (r.accountSuffix != null) _row(Icons.credit_card, 'Account suffix', '••${r.accountSuffix}'),
              if (r.src == TxnSource.sms || r.src == TxnSource.notification || r.src == TxnSource.screenshot)
                _row(Icons.speed, 'Capture confidence', '${r.confidence}%'),
              if (view.merchant?.notes != null)
                _row(Icons.sticky_note_2_outlined, 'Merchant note', view.merchant!.notes!),
            ],
          ),
        ),
        if (splits.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionCard(
            title: 'Split',
            action: TextButton(onPressed: () => repo.clearSplits(r.id), child: const Text('Remove split')),
            child: Column(
              children: [
                for (final s in splits)
                  Row(
                    children: [
                      Expanded(child: Text(cats[s.categoryId]?.name ?? 'Uncategorised')),
                      AmountText(s.amountPaise),
                    ],
                  ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        SectionCard(
          title: 'Receipts',
          action: TextButton.icon(
            onPressed: () => _attach(context, ref, r.id),
            icon: const Icon(Icons.attach_file),
            label: const Text('Attach'),
          ),
          child: attachments.isEmpty
              ? Text('No receipt attached.', style: TextStyle(color: cs.onSurfaceVariant))
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final a in attachments)
                      GestureDetector(
                        onLongPress: () async {
                          if (await confirmDialog(
                            context,
                            'Remove receipt?',
                            'The image will be removed from this transaction.',
                            confirm: 'Remove',
                          )) {
                            await repo.removeAttachment(a.id);
                          }
                        },
                        onTap: () => showDialog(
                          context: context,
                          builder: (_) => Dialog(child: Image.file(File(a.filePath))),
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(
                            File(a.filePath),
                            width: 84,
                            height: 84,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 84,
                              height: 84,
                              color: cs.surfaceContainerHighest,
                              child: const Icon(Icons.broken_image),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        const SizedBox(height: 12),
        _AuditCard(id: r.id),
        const SizedBox(height: 32),
      ],
    );
  }

  Widget _row(IconData icon, String label, String value) => ListTile(
    dense: true,
    leading: Icon(icon, size: 20),
    title: Text(label),
    trailing: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 200),
      child: Text(value, textAlign: TextAlign.end, overflow: TextOverflow.ellipsis, maxLines: 2),
    ),
  );
}

Future<void> _attach(BuildContext context, WidgetRef ref, int txnId) async {
  final picker = ImagePicker();
  final source = await showModalBottomSheet<ImageSource>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: const Icon(Icons.photo_camera),
            title: const Text('Camera'),
            onTap: () => Navigator.pop(ctx, ImageSource.camera),
          ),
          ListTile(
            leading: const Icon(Icons.photo_library),
            title: const Text('Gallery'),
            onTap: () => Navigator.pop(ctx, ImageSource.gallery),
          ),
        ],
      ),
    ),
  );
  if (source == null) return;
  final file = await picker.pickImage(source: source, imageQuality: 80, maxWidth: 2000);
  if (file == null) return;
  final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'attachments'));
  await dir.create(recursive: true);
  final dest = p.join(dir.path, 'txn_${txnId}_${DateTime.now().millisecondsSinceEpoch}${p.extension(file.path)}');
  await File(file.path).copy(dest);
  await ref.read(txnRepoProvider).addAttachment('transaction', txnId, dest, file.mimeType ?? 'image/jpeg');
}

class _ReviewCard extends ConsumerWidget {
  final TxnView view;
  final String reason;
  const _ReviewCard({required this.view, required this.reason});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final repo = ref.read(txnRepoProvider);
    final r = view.row;
    final cs = Theme.of(context).colorScheme;
    String title;
    String message;
    List<Widget> actions;

    Future<void> dropReason() async {
      final rest = (r.reviewReason ?? '').split(',').where((s) => s.isNotEmpty && s != reason).toList();
      await repo.updateRow(
        r.id,
        TransactionsCompanion(
          reviewReason: Value(rest.isEmpty ? null : rest.join(',')),
          needsReview: Value(rest.isNotEmpty),
        ),
        action: 'review_resolved',
      );
    }

    if (reason == 'possible_duplicate') {
      title = 'Possible duplicate';
      message =
          'Another transaction with the same amount was recorded close to this time. It was kept so nothing is lost.';
      actions = [
        TextButton(
          onPressed: () async {
            if (await confirmDialog(
              context,
              'Delete duplicate?',
              'This copy will be deleted. The other transaction stays.',
            )) {
              await repo.resolveDuplicate(r.id, isDuplicate: true);
              if (context.mounted) context.pop();
            }
          },
          child: const Text('It is a duplicate'),
        ),
        FilledButton.tonal(
          onPressed: () => repo.resolveDuplicate(r.id, isDuplicate: false),
          child: const Text('Not a duplicate'),
        ),
      ];
    } else if (reason.startsWith('transfer_suggest:')) {
      final partnerId = int.tryParse(reason.split(':').last);
      title = 'Self-transfer?';
      message =
          'A matching ${r.isCredit ? 'debit' : 'credit'} of the same amount was found in another of your accounts.';
      actions = [
        TextButton(onPressed: dropReason, child: const Text('Not a transfer')),
        FilledButton.tonal(
          onPressed: partnerId == null
              ? null
              : () async {
                  try {
                    await repo.linkTransfer(r.id, partnerId);
                  } catch (e) {
                    if (context.mounted) showSnack(context, '$e');
                  }
                },
          child: const Text('Link as transfer'),
        ),
      ];
    } else if (reason.startsWith('merchant_suggest:')) {
      final otherId = int.tryParse(reason.split(':').last);
      title = 'Same merchant?';
      message = 'This looks similar to a merchant you already have. Merge them so categories are remembered?';
      actions = [
        TextButton(onPressed: dropReason, child: const Text('Different')),
        FilledButton.tonal(
          onPressed: otherId == null || r.merchantId == null
              ? null
              : () async {
                  await ref.read(merchantsRepoProvider).merge(fromId: r.merchantId!, intoId: otherId);
                  await dropReason();
                },
          child: const Text('Same, merge'),
        ),
      ];
    } else if (reason == 'no_account') {
      title = 'Which account?';
      message = 'The account could not be identified. Choose it so balances stay correct.';
      actions = [
        SizedBox(
          width: 260,
          child: AccountDropdown(
            value: null,
            allowNone: false,
            onChanged: (v) async {
              if (v == null) return;
              final rest = (r.reviewReason ?? '').split(',').where((s) => s.isNotEmpty && s != 'no_account').toList();
              await repo.updateRow(
                r.id,
                TransactionsCompanion(
                  accountId: Value(v),
                  reviewReason: Value(rest.isEmpty ? null : rest.join(',')),
                  needsReview: Value(rest.isNotEmpty),
                ),
                action: 'assign_account',
              );
            },
          ),
        ),
      ];
    } else if (reason == 'transfer_partner_deleted') {
      title = 'Transfer partner deleted';
      message = 'The other side of this self-transfer was deleted.';
      actions = [
        TextButton(onPressed: () => repo.unmarkTransfer(r.id), child: const Text('Not a transfer')),
        FilledButton.tonal(onPressed: dropReason, child: const Text('Keep as transfer')),
      ];
    } else {
      title = reason == 'low_confidence' ? 'Please verify' : 'Needs review';
      message =
          'SpendSense was not fully sure about this capture (${r.confidence}% confidence). Check amount, account and merchant.';
      actions = [
        TextButton(onPressed: () => context.push('/txn/${r.id}/edit'), child: const Text('Edit')),
        FilledButton.tonal(onPressed: () => repo.setVerified(r.id, true), child: const Text('Looks right')),
      ];
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        color: cs.tertiaryContainer,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.error_outline, color: cs.onTertiaryContainer),
                  const SizedBox(width: 8),
                  Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 6),
              Text(message),
              const SizedBox(height: 8),
              Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions),
            ],
          ),
        ),
      ),
    );
  }
}

class _AuditCard extends ConsumerWidget {
  final int id;
  const _AuditCard({required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final logs = ref.watch(_auditProvider(id)).valueOrNull ?? const [];
    return Card(
      child: ExpansionTile(
        shape: const Border(),
        leading: const Icon(Icons.history),
        title: const Text('History'),
        subtitle: Text('${logs.length} change${logs.length == 1 ? '' : 's'}'),
        children: [
          for (final l in logs)
            ListTile(dense: true, title: Text(l.action.replaceAll('_', ' ')), trailing: Text(Fmt.dateTime(l.at))),
        ],
      ),
    );
  }
}

class _Menu extends ConsumerWidget {
  final TxnView view;
  const _Menu({required this.view});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = view.row;
    final repo = ref.read(txnRepoProvider);
    return PopupMenuButton<String>(
      onSelected: (v) async {
        switch (v) {
          case 'verify':
            await repo.setVerified(r.id, !r.isVerified);
          case 'note':
            final note = await _textDialog(context, 'Note', r.note);
            if (note != null) await repo.setNote(r.id, note.isEmpty ? null : note);
          case 'split':
            if (context.mounted) await _splitSheet(context, ref, r);
          case 'refund':
            if (r.isRefund) {
              await repo.unmarkRefund(r.id);
            } else {
              await repo.markRefund(r.id);
            }
          case 'transfer':
            if (context.mounted) await _transferSheet(context, ref, r);
          case 'untransfer':
            await repo.unmarkTransfer(r.id);
          case 'delete':
            if (context.mounted && await confirmDeleteTxn(context, ref, r.id) && context.mounted && context.canPop()) {
              context.pop();
            }
        }
      },
      itemBuilder: (_) => [
        PopupMenuItem(value: 'verify', child: Text(r.isVerified ? 'Mark unverified' : 'Mark as verified')),
        const PopupMenuItem(value: 'note', child: Text('Add / edit note')),
        if (!r.isCredit && !r.isTransfer) const PopupMenuItem(value: 'split', child: Text('Split by category')),
        if (r.isCredit) PopupMenuItem(value: 'refund', child: Text(r.isRefund ? 'Not a refund' : 'Mark as refund')),
        if (!r.isTransfer) const PopupMenuItem(value: 'transfer', child: Text('Mark as self-transfer')),
        if (r.isTransfer) const PopupMenuItem(value: 'untransfer', child: Text('Not a self-transfer')),
        const PopupMenuItem(value: 'delete', child: Text('Delete')),
      ],
    );
  }
}

/// Quick ideas for "What was it for?".
const kPurposeIdeas = [
  'Flight', 'Train', 'Cab', 'Food', 'Groceries', 'Shopping', 'Bills', 'Rent', //
  'Medicine', 'Fuel', 'Gift', 'Family', 'EMI', 'Fees',
];

/// "What was it for?": a visible, one-tap note on every payment.
class _PurposeTile extends ConsumerWidget {
  final TxnView view;
  const _PurposeTile({required this.view});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = view.row;
    final has = r.note != null && r.note!.trim().isNotEmpty;
    return ListTile(
      key: const Key('detail_purpose'),
      leading: Icon(Icons.edit_note, color: has ? AppTheme.income : null),
      title: Text(has ? r.note! : 'What was it for?'),
      subtitle: Text(has ? 'What it was for · tap to change' : 'Add a note, e.g. "Flight to Delhi"'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        final v = await showPurposeSheet(context, r.note);
        if (v == null) return;
        await ref.read(txnRepoProvider).setNote(r.id, v.isEmpty ? null : v);
        if (context.mounted) showSnack(context, v.isEmpty ? 'Note removed' : 'Saved: $v');
      },
    );
  }
}

/// Text box + quick ideas. Returns the new text ('' = remove) or null when cancelled.
Future<String?> showPurposeSheet(BuildContext context, String? initial) {
  final c = TextEditingController(text: initial);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(ctx).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('What was it for?', style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: 12),
          TextField(
            key: const Key('purpose_field'),
            controller: c,
            autofocus: initial == null,
            textCapitalization: TextCapitalization.sentences,
            maxLength: 120,
            decoration: const InputDecoration(
              hintText: 'e.g. Flight to Delhi for Diwali',
              border: OutlineInputBorder(),
            ),
          ),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              for (final idea in kPurposeIdeas)
                ActionChip(
                  key: Key('purpose_idea_$idea'),
                  label: Text(idea),
                  onPressed: () {
                    final t = c.text.trim();
                    c.text = t.isEmpty ? idea : (t.toLowerCase().contains(idea.toLowerCase()) ? t : '$idea · $t');
                  },
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              if (initial != null)
                TextButton(
                  key: const Key('purpose_clear'),
                  onPressed: () => Navigator.pop(ctx, ''),
                  child: const Text('Remove'),
                ),
              const Spacer(),
              TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
              const SizedBox(width: 8),
              FilledButton(
                key: const Key('purpose_save'),
                onPressed: () => Navigator.pop(ctx, c.text.trim()),
                child: const Text('Save'),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

/// "Money with a friend?": lent / split / paid back, linked to Khata.
class _PeerTile extends ConsumerWidget {
  final TxnView view;
  const _PeerTile({required this.view});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = view.row;
    final answer = PeerAnswerX.fromTag(r.peerTag);
    final name = PeerRules.contactName(view.title);
    if (answer == null || answer == PeerAnswer.personal || answer == PeerAnswer.left) {
      return ListTile(
        key: const Key('detail_peer'),
        leading: Icon(answer == PeerAnswer.left ? Icons.inventory_2_outlined : Icons.people_outline),
        title: Text(
          answer == PeerAnswer.left
              ? 'Left for later'
              : (r.isCredit ? 'I owe / they paid back / leave it?' : 'They owe / I owe / split / leave it?'),
        ),
        subtitle: Text(switch (answer) {
          PeerAnswer.personal => 'Marked as just mine · tap to change',
          PeerAnswer.left => 'In Khata → Left · counts as my ${r.isCredit ? 'income' : 'spending'} · tap to decide',
          _ => 'Track who owes whom in Khata',
        }),
        onTap: () async {
          if (answer != null) await ref.read(peerRepoProvider).clearAnswer(r.id);
          if (!context.mounted) return;
          await showPeerSheet(context, ref, txnId: r.id, amountPaise: r.amountPaise, outgoing: !r.isCredit, name: name);
        },
      );
    }
    final label = switch (answer) {
      PeerAnswer.lent => 'Lent: they owe you ${Money.format(r.peerSharePaise)}',
      PeerAnswer.split => 'Split: they owe you ${Money.format(r.peerSharePaise)}',
      PeerAnswer.repaid => 'Paid back what you owed',
      PeerAnswer.borrowed => 'Borrowed: you owe ${Money.format(r.peerSharePaise)}',
      PeerAnswer.gotBack => 'They paid you back',
      PeerAnswer.personal || PeerAnswer.left => '',
      PeerAnswer.owedToOwner =>
        r.isCredit
            ? 'Refund on their card: you owe ${Money.format(r.amountPaise)} less'
            : "Someone else's card: you owe ${Money.format(r.amountPaise)}",
    };
    return ListTile(
      key: const Key('detail_peer'),
      leading: Icon(Icons.people, color: AppTheme.income),
      title: Text(label),
      subtitle: Text(
        answer == PeerAnswer.owedToOwner
            ? (r.reimburseTag != null
                  ? 'In Khata · you will get it back (see below), then pay them'
                  : 'In Khata · still counted as your spending')
            : 'In Khata · not counted as your spending/income',
      ),
      trailing: TextButton(
        key: const Key('detail_peer_undo'),
        onPressed: () async {
          await ref.read(peerRepoProvider).clearAnswer(r.id);
          if (context.mounted) showSnack(context, 'Removed from Khata');
        },
        child: const Text('Undo'),
      ),
    );
  }
}

Future<String?> _textDialog(BuildContext context, String title, String? initial) {
  final c = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(controller: c, autofocus: true, maxLines: 3),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(onPressed: () => Navigator.pop(ctx, c.text.trim()), child: const Text('Save')),
      ],
    ),
  );
}

Future<void> _transferSheet(BuildContext context, WidgetRef ref, TxnRow r) async {
  final repo = ref.read(txnRepoProvider);
  final partners = await repo.transferPartners(r.id);
  final accounts = {for (final a in await ref.read(accountsRepoProvider).all()) a.id: a};
  if (!context.mounted) return;
  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              'Pick the matching transaction in your other account, or mark it as a transfer to an account you do not track. Transfers are excluded from income and expenses.',
            ),
          ),
          for (final p in partners)
            ListTile(
              leading: const Icon(Icons.swap_horiz),
              title: Text(
                '${p.isCredit ? 'Credit' : 'Debit'} ${Money.format(p.amountPaise)} · ${accounts[p.accountId]?.nickname ?? 'No account'}',
              ),
              subtitle: Text(Fmt.dateTime(p.occurredAt)),
              onTap: () async {
                Navigator.pop(ctx);
                try {
                  await repo.linkTransfer(r.id, p.id);
                } catch (e) {
                  if (context.mounted) showSnack(context, '$e');
                }
              },
            ),
          ListTile(
            leading: const Icon(Icons.call_split),
            title: const Text('Transfer to/from an untracked own account'),
            subtitle: const Text('e.g. wallet top-up, another bank not added'),
            onTap: () async {
              Navigator.pop(ctx);
              await repo.markOneSidedTransfer(r.id);
            },
          ),
        ],
      ),
    ),
  );
}

Future<void> _splitSheet(BuildContext context, WidgetRef ref, TxnRow r) async {
  final parts = <(Category?, TextEditingController)>[(null, TextEditingController()), (null, TextEditingController())];
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        final sum = parts.fold<int>(0, (a, e) => a + (Money.fromUserInput(e.$2.text) ?? 0));
        final remaining = r.amountPaise - sum;
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Split ${Money.format(r.amountPaise)}', style: Theme.of(ctx).textTheme.titleMedium),
              const SizedBox(height: 8),
              for (var i = 0; i < parts.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () async {
                            final c = await pickCategory(ctx, kind: 'expense');
                            if (c != null) setState(() => parts[i] = (c, parts[i].$2));
                          },
                          child: Text(parts[i].$1?.name ?? 'Category', overflow: TextOverflow.ellipsis),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 120,
                        child: TextField(
                          controller: parts[i].$2,
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          decoration: const InputDecoration(prefixText: '₹ ', isDense: true),
                          onChanged: (_) => setState(() {}),
                        ),
                      ),
                    ],
                  ),
                ),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: () => setState(() => parts.add((null, TextEditingController()))),
                    icon: const Icon(Icons.add),
                    label: const Text('Add part'),
                  ),
                  const Spacer(),
                  Text(
                    remaining == 0 ? 'Balanced' : 'Remaining ${Money.format(remaining)}',
                    style: TextStyle(color: remaining == 0 ? Colors.green : Theme.of(ctx).colorScheme.error),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: () async {
                  final split = [for (final e in parts) SplitPart(e.$1?.id, Money.fromUserInput(e.$2.text) ?? 0)];
                  final err = SplitValidator.validate(r.amountPaise, split);
                  if (err != null) {
                    showSnack(ctx, err);
                    return;
                  }
                  await ref.read(txnRepoProvider).split(r.id, split);
                  if (ctx.mounted) Navigator.pop(ctx);
                },
                child: const Text('Save split'),
              ),
            ],
          ),
        );
      },
    ),
  );
}
