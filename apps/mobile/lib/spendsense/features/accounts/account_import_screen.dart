import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../domain/models.dart';
import '../../domain/ocr/account_list_parser.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../import/screenshot_import_screen.dart' show screenshotPickerProvider;
import 'accounts_screen.dart' show accountIcon;

/// Add all bank accounts and cards at once from one screenshot of a list,
/// e.g. Google Pay → Check balance, PhonePe → Bank accounts.
class AccountImportScreen extends ConsumerStatefulWidget {
  final List<FoundAccount>? initial;
  const AccountImportScreen({super.key, this.initial});
  @override
  ConsumerState<AccountImportScreen> createState() => _AccountImportScreenState();
}

class _Row {
  FoundAccount account;
  bool include = true;
  bool exists = false;
  _Row(this.account);
}

class _AccountImportScreenState extends ConsumerState<AccountImportScreen> {
  List<_Row> _rows = [];
  bool _busy = false;
  String? _message;

  @override
  void initState() {
    super.initState();
    if (widget.initial?.isNotEmpty == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _show(widget.initial!));
    }
  }

  Future<void> _show(List<FoundAccount> found) async {
    final repo = ref.read(accountsRepoProvider);
    final rows = <_Row>[];
    for (final f in found) {
      final r = _Row(f)..exists = await repo.findExisting(f) != null;
      rows.add(r);
    }
    if (!mounted) return;
    setState(() {
      _rows = rows;
      _message = rows.isEmpty
          ? 'No bank accounts or cards found. Use a screenshot that lists them with their last digits, like Google Pay → Check balance.'
          : null;
    });
  }

  Future<void> _pick() async {
    final path = await ref.read(screenshotPickerProvider)();
    if (path == null) return;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final lines = await ref.read(ocrServiceProvider).recognize(path);
      await _show(AccountListParser.parse(lines));
    } catch (_) {
      if (mounted) setState(() => _message = 'Could not read this image. Try another screenshot.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _edit(_Row r) async {
    final name = TextEditingController(text: r.account.bankName);
    var type = r.account.type;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text('Ending ${r.account.suffix}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                key: const Key('acc_import_name'),
                controller: name,
                decoration: const InputDecoration(labelText: 'Bank'),
              ),
              const SizedBox(height: 12),
              SegmentedButton<AccountType>(
                segments: const [
                  ButtonSegment(value: AccountType.savings, label: Text('Bank')),
                  ButtonSegment(value: AccountType.creditCard, label: Text('Credit card')),
                  ButtonSegment(value: AccountType.wallet, label: Text('Wallet')),
                ],
                selected: {type == AccountType.creditCard || type == AccountType.wallet ? type : AccountType.savings},
                onSelectionChanged: (v) => setD(() => type = v.first),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
          ],
        ),
      ),
    );
    if (ok == true && name.text.trim().isNotEmpty) {
      final keepType =
          type == AccountType.savings &&
              r.account.type != AccountType.creditCard &&
              r.account.type != AccountType.wallet
          ? r.account.type
          : type;
      r.account = r.account.copyWith(bankName: name.text.trim(), type: keepType);
      r.exists = await ref.read(accountsRepoProvider).findExisting(r.account) != null;
      if (mounted) setState(() {});
    }
  }

  Future<void> _save() async {
    final chosen = _rows.where((r) => r.include).map((r) => r.account).toList();
    setState(() => _busy = true);
    final (added, existing) = await ref.read(accountsRepoProvider).importFound(chosen);
    if (!mounted) return;
    showSnack(
      context,
      [
        if (added > 0) 'Added $added account${added == 1 ? '' : 's'}',
        if (existing > 0) '$existing already in the app',
      ].join(' · '),
    );
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/accounts');
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final count = _rows.where((r) => r.include).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Add accounts from screenshot')),
      bottomNavigationBar: _rows.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  key: const Key('acc_import_save'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  onPressed: count == 0 || _busy ? null : _save,
                  child: Text('Add $count'),
                ),
              ),
            ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add all your banks and cards in one go', style: t.titleMedium),
                const SizedBox(height: 6),
                const Text(
                  'Open Google Pay → your photo → Bank accounts → Check balance (or PhonePe / Paytm bank list), '
                  'take a screenshot and choose it here. It is read on this phone.\n\n'
                  'Balances fill in by themselves from your bank SMS. You can also set one yourself later.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('acc_import_pick'),
                  onPressed: _busy ? null : _pick,
                  icon: _busy
                      ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.image_search),
                  label: Text(_busy ? 'Reading…' : 'Choose screenshot'),
                ),
              ],
            ),
          ),
          if (_message != null)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(_message!, key: const Key('acc_import_message'), textAlign: TextAlign.center),
            ),
          if (_rows.isNotEmpty)
            SectionCard(
              title: '${_rows.length} found · tap one to fix it',
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
              child: Column(
                children: [
                  for (final (i, r) in _rows.indexed)
                    ListTile(
                      key: Key('acc_import_row_$i'),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: Checkbox(
                        key: Key('acc_import_check_$i'),
                        value: r.include,
                        onChanged: (v) => setState(() => r.include = v ?? false),
                      ),
                      title: Text(r.account.nickname),
                      subtitle: Text(
                        r.exists ? 'Already in the app: will just be confirmed' : 'New · ${r.account.type.label}',
                      ),
                      trailing: Icon(accountIcon(r.account.type)),
                      onTap: () => _edit(r),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
