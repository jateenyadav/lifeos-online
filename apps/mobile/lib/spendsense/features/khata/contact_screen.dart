import 'package:drift/drift.dart' show Value;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/db/database.dart';
import '../../data/repos/khata_repo.dart';
import '../../domain/khata/khata.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/photos.dart';
import '../../widgets/pickers.dart';

final _khataAuditProvider = FutureProvider.family<List<AuditLog>, int>((ref, id) {
  ref.watch(contactLedgerProvider(id));
  return ref.watch(khataRepoProvider).auditFor(id);
});

class ContactScreen extends ConsumerWidget {
  final int id;
  const ContactScreen({super.key, required this.id});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ledger = ref.watch(contactLedgerProvider(id));
    return AsyncBody(
      value: ledger,
      builder: (l) {
        if (l == null) {
          return Scaffold(
            appBar: AppBar(),
            body: const EmptyState(icon: Icons.person_off, title: 'Not found', message: 'This person was deleted.'),
          );
        }
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(l.contact.name),
              actions: [
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    final repo = ref.read(khataRepoProvider);
                    if (v == 'import') {
                      context.push('/khata/$id/import');
                    } else if (v == 'photo') {
                      final path = await pickAndKeepPhoto(ref, 'khata_contact_$id');
                      if (path == null) return;
                      await repo.addPhoto(id, path);
                      if (context.mounted) showSnack(context, 'Photo kept at the top of ${l.contact.name}\'s entries');
                    } else if (v == 'swap') {
                      if (await confirmDialog(
                        context,
                        'Swap who owes whom?',
                        'Every entry typed or imported for ${l.contact.name} flips: "you gave" becomes "you got" and the other way round. '
                            'Use this if old khata was saved the wrong way. Entries made from payments are not changed.',
                        confirm: 'Swap',
                      )) {
                        final n = await repo.swapDirections(id);
                        if (context.mounted) showSnack(context, '$n entr${n == 1 ? 'y' : 'ies'} swapped');
                      }
                    } else if (v == 'archive') {
                      await repo.updateContact(l.contact.copyWith(isArchived: !l.contact.isArchived));
                      if (context.mounted) context.pop();
                    } else if (v == 'delete') {
                      if (await confirmDialog(
                        context,
                        'Delete ${l.contact.name}?',
                        'All entries, adjustments and settlements with this person will be deleted.',
                      )) {
                        await repo.deleteContact(id);
                        if (context.mounted) context.pop();
                      }
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      key: Key('contact_import'),
                      value: 'import',
                      child: Text('Add old khata (paste notes)'),
                    ),
                    const PopupMenuItem(
                      key: Key('contact_add_photo'),
                      value: 'photo',
                      child: Text('Keep a photo of old khata'),
                    ),
                    const PopupMenuItem(key: Key('contact_swap'), value: 'swap', child: Text('Swap who owes whom')),
                    PopupMenuItem(value: 'archive', child: Text(l.contact.isArchived ? 'Unarchive' : 'Archive')),
                    const PopupMenuItem(value: 'delete', child: Text('Delete person')),
                  ],
                ),
              ],
              bottom: const TabBar(
                isScrollable: true,
                tabs: [
                  Tab(text: 'Entries'),
                  Tab(text: 'Adjustments'),
                  Tab(text: 'Settlements'),
                  Tab(text: 'History'),
                ],
              ),
            ),
            body: Column(
              children: [
                _BalanceHeader(ledger: l),
                Expanded(
                  child: TabBarView(
                    children: [
                      _EntriesTab(ledger: l),
                      _AdjustmentsTab(ledger: l),
                      _SettlementsTab(ledger: l),
                      _HistoryTab(id: id),
                    ],
                  ),
                ),
              ],
            ),
            bottomNavigationBar: SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('you_gave'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.expense,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () => _entrySheet(context, ref, id, KhataDirection.gave),
                        icon: const Icon(Icons.call_made),
                        label: const Text('You gave'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('you_got'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.income,
                          minimumSize: const Size.fromHeight(48),
                        ),
                        onPressed: () => _entrySheet(context, ref, id, KhataDirection.got),
                        icon: const Icon(Icons.call_received),
                        label: const Text('You got'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _BalanceHeader extends ConsumerWidget {
  final ContactLedger ledger;
  const _BalanceHeader({required this.ledger});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ledger.balance;
    final cs = Theme.of(context).colorScheme;
    String label(int v) =>
        v == 0 ? 'Settled' : (v > 0 ? '${ledger.contact.name} owes you' : 'You owe ${ledger.contact.name}');
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Actual balance', style: Theme.of(context).textTheme.bodySmall),
                        AmountText(
                          b.actualPaise.abs(),
                          key: const Key('actual_balance'),
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                        ),
                        Text(label(b.actualPaise), style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Adjusted balance', style: Theme.of(context).textTheme.bodySmall),
                        AmountText(
                          b.adjustedPaise.abs(),
                          key: const Key('adjusted_balance'),
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: b.isSettled ? null : (b.theyOweMe ? AppTheme.income : AppTheme.expense),
                          ),
                        ),
                        Text(label(b.adjustedPaise), style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                ],
              ),
              if (b.adjustmentPaise != 0 || b.disputedPaise != 0 || b.pendingConfirmationPaise != 0) ...[
                const Divider(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: [
                    _pill(context, 'Adjustments', b.adjustmentPaise, signed: true),
                    if (b.disputedPaise != 0) _pill(context, 'Disputed', b.disputedPaise),
                    if (b.pendingConfirmationPaise != 0)
                      _pill(context, 'Pending confirmation', b.pendingConfirmationPaise),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text('Given ', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                  AmountText(b.totalGivenPaise, style: const TextStyle(fontSize: 12)),
                  Text('  ·  Received ', style: TextStyle(color: cs.onSurfaceVariant, fontSize: 12)),
                  AmountText(b.totalReceivedPaise, style: const TextStyle(fontSize: 12)),
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    key: const Key('adjust_btn'),
                    onPressed: () => _adjustmentSheet(context, ref, ledger),
                    child: const Text('Adjust'),
                  ),
                  FilledButton.tonal(
                    key: const Key('settle_btn'),
                    onPressed: b.isSettled ? null : () => _settleSheet(context, ref, ledger),
                    child: const Text('Settle'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pill(BuildContext context, String label, int paise, {bool signed = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text('$label ', style: Theme.of(context).textTheme.bodySmall),
      AmountText(
        paise,
        signed: signed,
        style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ],
  );
}

class _EntriesTab extends ConsumerWidget {
  final ContactLedger ledger;
  const _EntriesTab({required this.ledger});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photos = ref.watch(contactPhotosProvider(ledger.contact.id)).valueOrNull ?? const <Attachment>[];
    if (ledger.entries.isEmpty && photos.isEmpty) {
      return const EmptyState(
        icon: Icons.receipt_outlined,
        title: 'No entries',
        message: 'Use "You gave" or "You got" to record money.',
      );
    }
    final now = DateTime.now();
    final firstOpening = ledger.entries.where((e) => e.isOpening).firstOrNull?.id;
    // Register: balance after each entry (oldest first), shown on every line.
    final after = <int, int>{};
    var run = 0;
    for (final e in ledger.entries.reversed) {
      run += e.direction == 'gave' ? e.amountPaise : -e.amountPaise;
      after[e.id] = run;
    }
    String runLabel(int v) => v == 0
        ? 'Settled after this'
        : v > 0
        ? 'Then they owe ${Money.format(v)}'
        : 'Then you owe ${Money.format(-v)}';
    return ListView(
      padding: const EdgeInsets.only(bottom: 16),
      children: [
        if (photos.isNotEmpty) _OldKhataPhotos(photos: photos),
        if (ledger.entries.length > 1)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text(
              '${ledger.entries.length} entries · newest first',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
        for (final e in ledger.entries) ...[
          if (e.id == firstOpening)
            Padding(
              key: const Key('opening_header'),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
              child: Row(
                children: [
                  const Icon(Icons.history_edu, size: 18),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Old khata · opening balance (before the app)',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  ),
                ],
              ),
            ),
          ListTile(
            key: Key('entry_${e.id}'),
            leading: CircleAvatar(
              backgroundColor: (e.direction == 'gave' ? AppTheme.expense : AppTheme.income).withValues(alpha: 0.15),
              child: Icon(
                e.direction == 'gave' ? Icons.call_made : Icons.call_received,
                color: e.direction == 'gave' ? AppTheme.expense : AppTheme.income,
              ),
            ),
            title: Text(e.direction == 'gave' ? 'You gave' : 'You got'),
            subtitle: Text(
              '${[Fmt.day(e.occurredAt), if (e.note != null) e.note!, if (e.dueDate != null) '${e.dueDate!.isBefore(now) ? 'Overdue' : 'Due'} ${Fmt.dayShort(e.dueDate!)}'].join(' · ')}\n${runLabel(after[e.id]!)}',
            ),
            isThreeLine: true,
            trailing: AmountText(
              e.amountPaise,
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: e.direction == 'gave' ? AppTheme.expense : AppTheme.income,
              ),
            ),
            onTap: () => _entryActions(context, ref, e),
          ),
        ],
      ],
    );
  }
}

/// Screenshots of the old khata, kept at the top of the entries.
class _OldKhataPhotos extends ConsumerWidget {
  final List<Attachment> photos;
  const _OldKhataPhotos({required this.photos});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      key: const Key('khata_photos'),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Old khata photo${photos.length == 1 ? '' : 's'} · tap to open',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 96,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final (i, a) in photos.indexed)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      key: Key('khata_photo_$i'),
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => showPhotoViewer(
                        context,
                        a.filePath,
                        onDelete: () async {
                          if (await confirmDialog(
                            context,
                            'Remove this photo?',
                            'The entries stay as they are.',
                            confirm: 'Remove',
                          )) {
                            await ref.read(khataRepoProvider).removePhoto(a.id);
                          }
                        },
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: photoFile(a.filePath, width: 96, height: 96),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AdjustmentsTab extends ConsumerWidget {
  final ContactLedger ledger;
  const _AdjustmentsTab({required this.ledger});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ledger.adjustments.isEmpty) {
      return const EmptyState(
        icon: Icons.tune,
        title: 'No adjustments',
        message:
            'Adjustments (waived, on me, disputed, discount…) change the adjusted balance only — real entries stay untouched.',
      );
    }
    final repo = ref.read(khataRepoProvider);
    return ListView(
      children: [
        for (final a in ledger.adjustments)
          ListTile(
            leading: Icon(
              a.isActive ? Icons.tune : Icons.undo,
              color: a.isActive ? null : Theme.of(context).disabledColor,
            ),
            title: Text(
              a.label?.isNotEmpty == true
                  ? a.label!
                  : enumByName(AdjustmentType.values, a.type, AdjustmentType.custom).label,
              style: TextStyle(decoration: a.isActive ? null : TextDecoration.lineThrough),
            ),
            subtitle: Text(
              [Fmt.day(a.createdAt), if (!a.isActive) 'reversed', if (a.note != null) a.note!].join(' · '),
            ),
            trailing: AmountText(a.deltaPaise, signed: true, style: const TextStyle(fontWeight: FontWeight.w600)),
            onTap: () => showModalBottomSheet(
              context: context,
              showDragHandle: true,
              builder: (ctx) => SafeArea(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      leading: const Icon(Icons.edit),
                      title: const Text('Edit amount / note'),
                      onTap: () async {
                        Navigator.pop(ctx);
                        final res = await _amountNoteDialog(context, Money.toInput(a.deltaPaise.abs()), a.note);
                        if (res != null) await repo.editAdjustment(a.id, amountPaise: res.$1, note: res.$2);
                      },
                    ),
                    if (a.isActive)
                      ListTile(
                        key: const Key('reverse_adjustment'),
                        leading: const Icon(Icons.undo),
                        title: const Text('Reverse adjustment'),
                        onTap: () async {
                          Navigator.pop(ctx);
                          await repo.reverseAdjustment(a.id);
                        },
                      )
                    else
                      ListTile(
                        leading: const Icon(Icons.redo),
                        title: const Text('Restore adjustment'),
                        onTap: () async {
                          Navigator.pop(ctx);
                          await repo.restoreAdjustment(a.id);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _SettlementsTab extends StatelessWidget {
  final ContactLedger ledger;
  const _SettlementsTab({required this.ledger});
  @override
  Widget build(BuildContext context) {
    if (ledger.settlements.isEmpty) {
      return const EmptyState(
        icon: Icons.handshake_outlined,
        title: 'No settlements',
        message: 'Tap "Settle" to record full or partial repayment.',
      );
    }
    return ListView(
      children: [
        for (final s in ledger.settlements)
          ListTile(
            leading: const Icon(Icons.handshake_outlined),
            title: Row(
              children: [
                Text(s.direction == 'got' ? 'Received ' : 'Paid '),
                AmountText(s.amountPaise, style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
            subtitle: Row(
              children: [
                Text('${Fmt.day(s.settledAt)} · balance '),
                AmountText(s.balanceBeforePaise.abs(), style: Theme.of(context).textTheme.bodySmall),
                const Text(' → '),
                AmountText(s.balanceAfterPaise.abs(), style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
      ],
    );
  }
}

class _HistoryTab extends ConsumerWidget {
  final int id;
  const _HistoryTab({required this.id});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AsyncBody(
      value: ref.watch(_khataAuditProvider(id)),
      builder: (logs) => ListView(
        children: [
          for (final l in logs)
            ListTile(
              dense: true,
              leading: const Icon(Icons.history, size: 18),
              title: Text('${l.entityType.replaceAll('khata_', '').replaceAll('_', ' ')} · ${l.action}'),
              trailing: Text(Fmt.dateTime(l.at)),
            ),
        ],
      ),
    );
  }
}

Future<void> _entrySheet(
  BuildContext context,
  WidgetRef ref,
  int contactId,
  KhataDirection dir, {
  KhataEntry? editing,
}) async {
  final amount = TextEditingController(text: editing == null ? '' : Money.toInput(editing.amountPaise));
  final note = TextEditingController(text: editing?.note ?? '');
  DateTime when = editing?.occurredAt ?? DateTime.now();
  DateTime? due = editing?.dueDate;
  // "They paid for something of mine": also my spending (shows in the charts).
  var forMe = false;
  final name = (await ref.read(khataRepoProvider).contactById(contactId))?.name ?? 'They';
  final formKey = GlobalKey<FormState>();
  if (!context.mounted) return;
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  dir == KhataDirection.gave ? 'You gave money' : 'You got money',
                  style: Theme.of(ctx).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('entry_amount'),
                  controller: amount,
                  autofocus: true,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
                  validator: (v) => (Money.fromUserInput(v ?? '') ?? 0) <= 0 ? 'Enter a valid amount' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: note,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.event),
                        label: Text(Fmt.day(when)),
                        onPressed: () async {
                          final d = await pickDateTime(ctx, when);
                          if (d != null) setState(() => when = d);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        icon: const Icon(Icons.alarm),
                        label: Text(due == null ? 'Due date' : 'Due ${Fmt.dayShort(due!)}'),
                        onPressed: () async {
                          final d = await showDatePicker(
                            context: ctx,
                            initialDate: due ?? DateTime.now().add(const Duration(days: 7)),
                            firstDate: DateTime(2015),
                            lastDate: DateTime(2100),
                          );
                          setState(() => due = d);
                        },
                      ),
                    ),
                  ],
                ),
                if (dir == KhataDirection.got && editing == null) ...[
                  const SizedBox(height: 8),
                  SwitchListTile(
                    key: const Key('entry_paid_for_me'),
                    contentPadding: EdgeInsets.zero,
                    value: forMe,
                    onChanged: (v) => setState(() => forMe = v),
                    title: Text('$name paid for something of mine'),
                    subtitle: Text(
                      forMe
                          ? 'With their card / UPI / cash. You owe $name, and it counts as your spending (charts too).'
                          : 'Off: $name gave or sent you money. Not your spending.',
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('save_entry'),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    final repo = ref.read(khataRepoProvider);
                    final paise = Money.fromUserInput(amount.text)!;
                    final n = note.text.trim().isEmpty ? null : note.text.trim();
                    if (editing == null && forMe) {
                      await repo.paidForMe(
                        contactId: contactId,
                        amountPaise: paise,
                        occurredAt: when,
                        dueDate: due,
                        note: n,
                      );
                    } else if (editing == null) {
                      await repo.addEntry(
                        contactId: contactId,
                        direction: dir,
                        amountPaise: paise,
                        occurredAt: when,
                        dueDate: due,
                        note: n,
                      );
                    } else {
                      await repo.updateEntry(
                        editing.copyWith(amountPaise: paise, occurredAt: when, dueDate: Value(due), note: Value(n)),
                      );
                    }
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<void> _entryActions(BuildContext context, WidgetRef ref, KhataEntry e) async {
  final repo = ref.read(khataRepoProvider);
  await showModalBottomSheet(
    context: context,
    showDragHandle: true,
    builder: (ctx) => Consumer(
      builder: (ctx, ref, _) {
        final atts = ref.watch(_entryAttachmentsProvider(e.id)).valueOrNull ?? const <Attachment>[];
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (atts.isNotEmpty)
                SizedBox(
                  height: 90,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    children: [
                      for (final a in atts)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: InkWell(
                            onTap: () => showPhotoViewer(ctx, a.filePath),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(10),
                              child: photoFile(a.filePath, width: 80, height: 80),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ListTile(
                leading: const Icon(Icons.edit),
                title: const Text('Edit entry'),
                onTap: () {
                  Navigator.pop(ctx);
                  _entrySheet(
                    context,
                    ref,
                    e.contactId,
                    enumByName(KhataDirection.values, e.direction, KhataDirection.gave),
                    editing: e,
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.attach_file),
                title: const Text('Attach photo'),
                onTap: () async {
                  final f = await ImagePicker().pickImage(
                    source: ImageSource.gallery,
                    imageQuality: 80,
                    maxWidth: 2000,
                  );
                  if (f == null) return;
                  final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'attachments'));
                  await dir.create(recursive: true);
                  final dest = p.join(
                    dir.path,
                    'khata_${e.id}_${DateTime.now().millisecondsSinceEpoch}${p.extension(f.path)}',
                  );
                  await File(f.path).copy(dest);
                  await ref.read(txnRepoProvider).addAttachment('khata_entry', e.id, dest, f.mimeType ?? 'image/jpeg');
                },
              ),
              ListTile(
                leading: const Icon(Icons.adjust),
                title: const Text('Add adjustment for this entry'),
                onTap: () async {
                  Navigator.pop(ctx);
                  final l = await repo.ledger(e.contactId);
                  if (l != null && context.mounted) await _adjustmentSheet(context, ref, l, entryId: e.id);
                },
              ),
              ListTile(
                leading: Icon(Icons.delete_outline, color: Theme.of(ctx).colorScheme.error),
                title: const Text('Delete entry'),
                onTap: () async {
                  Navigator.pop(ctx);
                  if (await confirmDialog(
                    context,
                    'Delete entry?',
                    'Balances will be recalculated. The deletion is kept in history.',
                  )) {
                    await repo.deleteEntry(e.id);
                  }
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}

final _entryAttachmentsProvider = StreamProvider.family<List<Attachment>, int>(
  (ref, id) => ref.watch(txnRepoProvider).watchAttachments('khata_entry', id),
);

Future<void> _adjustmentSheet(BuildContext context, WidgetRef ref, ContactLedger ledger, {int? entryId}) async {
  var type = AdjustmentType.waived;
  var reduce = true;
  final amount = TextEditingController();
  final label = TextEditingController();
  final note = TextEditingController();
  final formKey = GlobalKey<FormState>();
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setState) {
        return Padding(
          padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Add adjustment', style: Theme.of(ctx).textTheme.titleMedium),
                const SizedBox(height: 4),
                Text(
                  'Actual entries stay unchanged. Both actual and adjusted balances are shown.',
                  style: Theme.of(ctx).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final t in AdjustmentType.values)
                      ChoiceChip(
                        key: Key('adj_${t.name}'),
                        label: Text(t.label),
                        selected: type == t,
                        onSelected: (_) => setState(() {
                          type = t;
                          reduce = t.reducesByDefault;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('adj_amount'),
                  controller: amount,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
                  validator: (v) => (Money.fromUserInput(v ?? '') ?? 0) <= 0 ? 'Enter a valid amount' : null,
                ),
                if (type == AdjustmentType.custom || type == AdjustmentType.sharedExpense) ...[
                  const SizedBox(height: 8),
                  if (type == AdjustmentType.custom)
                    TextFormField(
                      controller: label,
                      decoration: const InputDecoration(labelText: 'Label (e.g. Interest, Cab share)'),
                    ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(reduce ? 'Reduces the outstanding amount' : 'Increases the outstanding amount'),
                    value: reduce,
                    onChanged: (v) => setState(() => reduce = v),
                  ),
                ],
                const SizedBox(height: 8),
                TextFormField(
                  controller: note,
                  decoration: const InputDecoration(labelText: 'Note (optional)'),
                ),
                const SizedBox(height: 16),
                FilledButton(
                  key: const Key('save_adjustment'),
                  onPressed: () async {
                    if (!formKey.currentState!.validate()) return;
                    await ref
                        .read(khataRepoProvider)
                        .addAdjustment(
                          contactId: ledger.contact.id,
                          type: type,
                          amountPaise: Money.fromUserInput(amount.text)!,
                          reduce: reduce,
                          label: label.text.trim().isEmpty ? null : label.text.trim(),
                          note: note.text.trim().isEmpty ? null : note.text.trim(),
                          entryId: entryId,
                        );
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Save adjustment'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

Future<void> _settleSheet(BuildContext context, WidgetRef ref, ContactLedger ledger) async {
  final outstanding = ledger.balance.adjustedPaise;
  final amount = TextEditingController(text: Money.toInput(outstanding.abs()));
  final note = TextEditingController();
  final formKey = GlobalKey<FormState>();
  await showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
      child: Form(
        key: formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              outstanding > 0 ? '${ledger.contact.name} pays you' : 'You pay ${ledger.contact.name}',
              style: Theme.of(ctx).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              'Outstanding (adjusted): ${Money.format(outstanding.abs())}. Enter less for a partial payment.',
              style: Theme.of(ctx).textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('settle_amount'),
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
              validator: (v) => (Money.fromUserInput(v ?? '') ?? 0) <= 0 ? 'Enter a valid amount' : null,
            ),
            const SizedBox(height: 8),
            TextFormField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note (optional)'),
            ),
            const SizedBox(height: 16),
            FilledButton(
              key: const Key('save_settlement'),
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await ref
                    .read(khataRepoProvider)
                    .settle(
                      contactId: ledger.contact.id,
                      amountPaise: Money.fromUserInput(amount.text)!,
                      note: note.text.trim().isEmpty ? null : note.text.trim(),
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Record settlement'),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<(int, String?)?> _amountNoteDialog(BuildContext context, String amount, String? note) {
  final a = TextEditingController(text: amount);
  final n = TextEditingController(text: note);
  return showDialog<(int, String?)>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Edit adjustment'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: a,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(prefixText: '₹ '),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: n,
            decoration: const InputDecoration(labelText: 'Note'),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final p = Money.fromUserInput(a.text);
            if (p == null || p <= 0) return;
            Navigator.pop(ctx, (p, n.text.trim().isEmpty ? null : n.text.trim()));
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
