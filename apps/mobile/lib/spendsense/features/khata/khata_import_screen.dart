import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/khata/khata.dart';
import '../../domain/khata/text_import.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

/// Paste an old hand-written khata; it is split into dated lines you can
/// check, fix and save, so every old entry stays in the person's register.
class KhataImportScreen extends ConsumerStatefulWidget {
  final int contactId;
  const KhataImportScreen({super.key, required this.contactId});
  @override
  ConsumerState<KhataImportScreen> createState() => _KhataImportScreenState();
}

class _KhataImportScreenState extends ConsumerState<KhataImportScreen> {
  final _text = TextEditingController();
  List<ImportLine> _lines = const [];
  bool _plusTheyOwe = false;
  bool _totalOnly = false;
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _read() {
    FocusScope.of(context).unfocus();
    final lines = KhataTextImport.parse(_text.text);
    setState(() => _lines = lines);
    if (lines.isEmpty) showSnack(context, 'No amounts found. Write it like: 5000 rent 3 oct - 2000 got back');
  }

  /// Positive = they owe me.
  int _owedToMe(ImportLine l) => _plusTheyOwe ? l.signedPaise : -l.signedPaise;

  Future<void> _edit(int i) async {
    final l = _lines[i];
    final amount = TextEditingController(text: (l.amountPaise / 100).toStringAsFixed(l.amountPaise % 100 == 0 ? 0 : 2));
    final note = TextEditingController(text: l.note);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Fix this line'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              key: const Key('import_edit_amount'),
              controller: amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: const InputDecoration(labelText: 'Amount (₹)'),
            ),
            TextField(
              controller: note,
              decoration: const InputDecoration(labelText: 'Note'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    final v = double.tryParse(amount.text.replaceAll(',', ''));
    if (ok == true && v != null && v > 0) {
      setState(() {
        _lines = [..._lines]..[i] = l.copyWith(amountPaise: (v * 100).round(), note: note.text.trim());
      });
    }
  }

  Future<void> _save(String name) async {
    setState(() => _saving = true);
    final repo = ref.read(khataRepoProvider);
    final today = DateTime.now();
    if (_totalOnly) {
      final total = _lines.fold(0, (a, l) => a + _owedToMe(l));
      if (total != 0) {
        await repo.addEntry(
          contactId: widget.contactId,
          direction: total > 0 ? KhataDirection.gave : KhataDirection.got,
          amountPaise: total.abs(),
          occurredAt: today,
          note: 'Old khata balance',
          isOpening: true,
        );
      }
    } else {
      // Undated lines take the date of the line before them.
      DateTime? last;
      for (final l in _lines) {
        last = l.date ?? last;
        final owed = _owedToMe(l);
        await repo.addEntry(
          contactId: widget.contactId,
          direction: owed > 0 ? KhataDirection.gave : KhataDirection.got,
          amountPaise: l.amountPaise,
          occurredAt: last ?? today,
          note: l.note.isEmpty ? 'Old khata' : 'Old khata · ${l.note}',
          isOpening: true,
        );
      }
    }
    if (!mounted) return;
    showSnack(context, _totalOnly ? 'Old balance added for $name' : '${_lines.length} old entries added for $name');
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/khata/${widget.contactId}');
    }
  }

  @override
  Widget build(BuildContext context) {
    final contact = ref.watch(contactLedgerProvider(widget.contactId)).valueOrNull?.contact;
    final name = contact?.name ?? 'them';
    final t = Theme.of(context).textTheme;
    var running = 0;
    final total = _lines.fold(0, (a, l) => a + _owedToMe(l));
    return Scaffold(
      appBar: AppBar(title: Text('Old khata: $name')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Text(
            'Paste your old notes for $name. Each + or - (or new line) becomes one entry. You can fix anything before saving.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('import_text'),
            controller: _text,
            minLines: 4,
            maxLines: 10,
            decoration: const InputDecoration(
              hintText: '60000 + 12000 (maa) - 20000 (rakesh mama 3 sep) - 5000 amit 7 oct',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.tonalIcon(
              key: const Key('import_read'),
              onPressed: _read,
              icon: const Icon(Icons.auto_fix_high),
              label: const Text('Read it'),
            ),
          ),
          if (_lines.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('In your notes, plus (+) means:', style: t.labelLarge),
            const SizedBox(height: 6),
            SegmentedButton<bool>(
              key: const Key('import_plus_mode'),
              segments: [
                ButtonSegment(value: false, label: Text('I owe $name')),
                ButtonSegment(value: true, label: Text('$name owes me')),
              ],
              selected: {_plusTheyOwe},
              onSelectionChanged: (v) => setState(() => _plusTheyOwe = v.first),
            ),
            const SizedBox(height: 12),
            SectionCard(
              key: const Key('import_total'),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      total == 0
                          ? 'All settled: nobody owes anything'
                          : total > 0
                          ? '$name owes you'
                          : 'You owe $name',
                      style: t.titleMedium,
                    ),
                  ),
                  if (total != 0)
                    AmountText(
                      total.abs(),
                      style: t.titleLarge?.copyWith(color: total > 0 ? AppTheme.income : AppTheme.expense),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            SectionCard(
              title: '${_lines.length} lines found',
              padding: const EdgeInsets.fromLTRB(8, 16, 8, 8),
              child: Column(
                children: [
                  for (var i = 0; i < _lines.length; i++)
                    Builder(
                      builder: (_) {
                        final l = _lines[i];
                        final owed = _owedToMe(l);
                        running += owed;
                        return ListTile(
                          key: Key('import_line_$i'),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                          leading: IconButton(
                            key: Key('import_sign_$i'),
                            tooltip: 'Flip + / -',
                            icon: Icon(
                              l.sign > 0 ? Icons.add_circle : Icons.remove_circle,
                              color: owed > 0 ? AppTheme.income : AppTheme.expense,
                            ),
                            onPressed: () => setState(() => _lines = [..._lines]..[i] = l.copyWith(sign: -l.sign)),
                          ),
                          title: Text(
                            l.note.isEmpty ? (owed > 0 ? 'They owe more' : 'They owe less') : l.note,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            [
                              if (l.date != null) Fmt.day(l.date!),
                              'Running: ${running >= 0 ? '' : '-'}${Money.format(running.abs())}',
                            ].join(' · '),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${l.sign > 0 ? '+' : '-'}${Money.format(l.amountPaise)}',
                                style: const TextStyle(fontWeight: FontWeight.w700),
                              ),
                              IconButton(
                                key: Key('import_del_$i'),
                                tooltip: 'Remove line',
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => setState(() => _lines = [..._lines]..removeAt(i)),
                              ),
                            ],
                          ),
                          onTap: () => _edit(i),
                        );
                      },
                    ),
                ],
              ),
            ),
            SwitchListTile(
              key: const Key('import_total_only'),
              title: const Text('Save only the total as one line'),
              subtitle: const Text('Off = every line is kept in the register with its date and note'),
              value: _totalOnly,
              onChanged: (v) => setState(() => _totalOnly = v),
            ),
          ],
        ],
      ),
      bottomNavigationBar: _lines.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton(
                  key: const Key('import_save'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: _saving ? null : () => _save(name),
                  child: Text(_totalOnly ? 'Save total' : 'Save ${_lines.length} entries'),
                ),
              ),
            ),
    );
  }
}
