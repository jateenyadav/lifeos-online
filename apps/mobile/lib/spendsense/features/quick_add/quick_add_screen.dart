import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/category_icons.dart';
import '../../core/money.dart';
import '../../data/db/database.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/buddy.dart';
import '../../widgets/common.dart';

/// Lightweight entry screen opened from the Quick Settings tile.
class QuickAddScreen extends ConsumerStatefulWidget {
  const QuickAddScreen({super.key});
  @override
  ConsumerState<QuickAddScreen> createState() => _QuickAddScreenState();
}

class _QuickAddScreenState extends ConsumerState<QuickAddScreen> {
  final _amount = TextEditingController();
  final _merchant = TextEditingController();
  TxnDirection _dir = TxnDirection.debit;
  int? _accountId;
  int? _categoryId;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _amount.dispose();
    _merchant.dispose();
    super.dispose();
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      // Launched from the tile in its own activity: finish it.
      SystemNavigator.pop();
    }
  }

  Future<void> _save() async {
    final paise = Money.fromUserInput(_amount.text);
    if (paise == null || paise <= 0) {
      setState(() => _error = 'Enter a valid amount');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(txnRepoProvider)
          .addManual(
            amountPaise: paise,
            direction: _dir,
            occurredAt: DateTime.now(),
            accountId: _accountId,
            categoryId: _categoryId,
            merchantName: _merchant.text.trim().isEmpty ? null : _merchant.text.trim(),
          );
      if (mounted) {
        showSnack(context, 'Saved ${Money.format(paise)}');
        _close();
      }
    } catch (e) {
      setState(() => _error = 'Could not save: $e');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = (ref.watch(accountsProvider).valueOrNull ?? const <BankAccount>[])
        .where((a) => a.isActive)
        .toList();
    final cats = (ref.watch(categoriesProvider).valueOrNull ?? const <Category>[])
        .where((c) => c.kind == (_dir == TxnDirection.debit ? 'expense' : 'income'))
        .toList();
    _accountId ??= accounts.isNotEmpty ? accounts.first.id : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Quick add'),
        leading: IconButton(tooltip: 'Close', icon: const Icon(Icons.close), onPressed: _close),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          BuddySays(
            size: 64,
            mood: _dir == TxnDirection.credit ? BuddyMood.excited : BuddyMood.happy,
            message: _dir == TxnDirection.credit ? 'Money in? Love it! How much?' : 'Quick one! What did you spend?',
          ),
          const SizedBox(height: 8),
          SegmentedButton<TxnDirection>(
            segments: const [
              ButtonSegment(value: TxnDirection.debit, label: Text('Spent')),
              ButtonSegment(value: TxnDirection.credit, label: Text('Received')),
            ],
            selected: {_dir},
            onSelectionChanged: (s) => setState(() {
              _dir = s.first;
              _categoryId = null;
            }),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('quick_amount'),
            controller: _amount,
            autofocus: true,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w700),
            decoration: InputDecoration(prefixText: '₹ ', hintText: '0', errorText: _error),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('quick_merchant'),
            controller: _merchant,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(
              labelText: 'Merchant or description',
              prefixIcon: Icon(Icons.storefront_outlined),
            ),
          ),
          const SizedBox(height: 16),
          Text('Account', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final a in accounts)
                ChoiceChip(
                  label: Text(a.nickname),
                  selected: _accountId == a.id,
                  onSelected: (_) => setState(() => _accountId = a.id),
                ),
              ChoiceChip(
                label: const Text('None'),
                selected: _accountId == null && accounts.isEmpty,
                onSelected: (_) => setState(() => _accountId = null),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text('Category', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final c in cats)
                ChoiceChip(
                  avatar: Icon(categoryIcon(c.iconCode), size: 18, color: Color(c.colorValue)),
                  label: Text(c.name),
                  selected: _categoryId == c.id,
                  onSelected: (_) => setState(() => _categoryId = c.id),
                ),
            ],
          ),
          const SizedBox(height: 24),
          FilledButton(
            key: const Key('quick_save'),
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }
}
