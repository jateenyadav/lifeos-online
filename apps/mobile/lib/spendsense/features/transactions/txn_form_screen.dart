import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/category_icons.dart';
import '../../core/format.dart';
import '../../core/money.dart';
import '../../data/db/database.dart';
import '../../data/repos/mappers.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/paid_from.dart';
import '../../widgets/pickers.dart';

class TxnFormScreen extends ConsumerStatefulWidget {
  final int? editId;
  final int? initialAccountId;
  const TxnFormScreen({super.key, this.editId, this.initialAccountId});
  @override
  ConsumerState<TxnFormScreen> createState() => _TxnFormScreenState();
}

class _TxnFormScreenState extends ConsumerState<TxnFormScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _merchant = TextEditingController();
  final _note = TextEditingController();
  TxnDirection _dir = TxnDirection.debit;
  TxnStatus _status = TxnStatus.cleared;
  int? _accountId;
  Category? _category;
  DateTime _when = DateTime.now();
  TxnRow? _editing;
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _accountId = widget.initialAccountId;
    if (widget.editId != null) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final repo = ref.read(txnRepoProvider);
    final row = await repo.byId(widget.editId!);
    if (row != null) {
      final cats = ref.read(categoryMapProvider);
      final merchant = row.merchantId == null ? null : await ref.read(merchantsRepoProvider).byId(row.merchantId!);
      _editing = row;
      _amount.text = Money.toInput(row.amountPaise);
      _merchant.text = merchant?.displayName ?? row.merchantRaw ?? '';
      _note.text = row.note ?? '';
      _dir = row.dir;
      _status = row.stat;
      _accountId = row.accountId;
      _category = row.categoryId == null ? null : cats[row.categoryId];
      _when = row.occurredAt;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    final paise = Money.fromUserInput(_amount.text)!;
    setState(() => _saving = true);
    final repo = ref.read(txnRepoProvider);
    try {
      final merchantName = _merchant.text.trim().isEmpty ? null : _merchant.text.trim();
      final note = _note.text.trim().isEmpty ? null : _note.text.trim();
      if (_editing == null) {
        await repo.addManual(
          amountPaise: paise,
          direction: _dir,
          occurredAt: _when,
          accountId: _accountId,
          categoryId: _category?.id,
          merchantName: merchantName,
          note: note,
          status: _status,
        );
      } else {
        final e = _editing!;
        int? merchantId = e.merchantId;
        if (merchantName != null && merchantName != (e.merchantRaw ?? '')) {
          merchantId = (await ref.read(merchantsRepoProvider).resolve(merchantName))?.merchant.id;
        }
        await repo.updateRow(
          e.id,
          TransactionsCompanion(
            amountPaise: Value(paise),
            direction: Value(_dir.name),
            status: Value(_status.name),
            occurredAt: Value(_when),
            accountId: Value(_accountId),
            categoryId: Value(_category?.id),
            merchantId: Value(merchantId),
            merchantRaw: Value(merchantName),
            note: Value(note),
            needsReview: Value(_accountId == null ? e.needsReview : false),
            reviewReason: Value(_accountId == null ? e.reviewReason : null),
            isVerified: const Value(true),
          ),
          action: 'edit',
        );
        if (merchantId != null && _category != null && _category!.id != e.categoryId && !e.isTransfer) {
          await ref.read(merchantsRepoProvider).learnCategory(merchantId, _category!.id);
        }
      }
      if (mounted) {
        showSnack(context, _editing == null ? 'Transaction added' : 'Transaction updated');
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
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.editId == null ? 'Add transaction' : 'Edit transaction')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  SegmentedButton<TxnDirection>(
                    segments: const [
                      ButtonSegment(value: TxnDirection.debit, label: Text('Expense'), icon: Icon(Icons.north_east)),
                      ButtonSegment(value: TxnDirection.credit, label: Text('Income'), icon: Icon(Icons.south_west)),
                    ],
                    selected: {_dir},
                    onSelectionChanged: (s) => setState(() {
                      _dir = s.first;
                      _category = null;
                    }),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const Key('amount_field'),
                    controller: _amount,
                    autofocus: widget.editId == null,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    style: Theme.of(context).textTheme.headlineMedium,
                    decoration: const InputDecoration(labelText: 'Amount', prefixText: '₹ '),
                    validator: (v) {
                      final p = Money.fromUserInput(v ?? '');
                      if (p == null) return 'Enter a valid amount (up to 2 decimals)';
                      if (p <= 0) return 'Amount must be more than ₹0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const Key('merchant_field'),
                    controller: _merchant,
                    textCapitalization: TextCapitalization.words,
                    decoration: InputDecoration(
                      labelText: _dir == TxnDirection.debit ? 'Paid to / description' : 'Received from / description',
                      prefixIcon: const Icon(Icons.storefront_outlined),
                    ),
                  ),
                  const SizedBox(height: 12),
                  PaidFromField(
                    value: _accountId,
                    received: _dir == TxnDirection.credit,
                    onChanged: (v) => setState(() => _accountId = v),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    key: const Key('category_tile'),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    tileColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                    leading: _category == null
                        ? const Icon(Icons.category_outlined)
                        : Icon(categoryIcon(_category!.iconCode), color: Color(_category!.colorValue)),
                    title: Text(_category?.name ?? 'Choose category'),
                    subtitle: const Text('Remembered for this merchant'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () async {
                      final c = await pickCategory(context, kind: _dir == TxnDirection.debit ? 'expense' : 'income');
                      if (c != null) setState(() => _category = c);
                    },
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    tileColor: cs.surfaceContainerHighest.withValues(alpha: 0.5),
                    leading: const Icon(Icons.event),
                    title: Text(Fmt.day(_when)),
                    subtitle: Text(Fmt.time(_when)),
                    trailing: const Icon(Icons.edit_calendar_outlined),
                    onTap: () async {
                      final d = await pickDateTime(context, _when);
                      if (d != null) setState(() => _when = d);
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<TxnStatus>(
                    initialValue: _status,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Status', prefixIcon: Icon(Icons.flag_outlined)),
                    items: const [
                      DropdownMenuItem(
                        value: TxnStatus.cleared,
                        child: Text('Completed', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: TxnStatus.pending,
                        child: Text('Pending (not in balance yet)', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: TxnStatus.failed,
                        child: Text('Failed', overflow: TextOverflow.ellipsis),
                      ),
                      DropdownMenuItem(
                        value: TxnStatus.reversed,
                        child: Text('Reversed', overflow: TextOverflow.ellipsis),
                      ),
                    ],
                    onChanged: (v) => setState(() => _status = v ?? TxnStatus.cleared),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _note,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Note (optional)', prefixIcon: Icon(Icons.notes)),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const Key('save_txn'),
                    onPressed: _saving ? null : _save,
                    icon: _saving
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                        : const Icon(Icons.check),
                    label: const Text('Save'),
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  ),
                ],
              ),
            ),
    );
  }
}
