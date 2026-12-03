import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../domain/khata/bulk_import.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../import/screenshot_import_screen.dart' show screenshotPickerProvider;
import '../../widgets/photos.dart';

/// Paste (or screenshot) the old khata notes for everyone at once. Each
/// person becomes a contact with all their old lines; a "pending" section
/// with your own totals is used to check them.
class KhataBulkImportScreen extends ConsumerStatefulWidget {
  const KhataBulkImportScreen({super.key});
  @override
  ConsumerState<KhataBulkImportScreen> createState() => _KhataBulkImportScreenState();
}

class _KhataBulkImportScreenState extends ConsumerState<KhataBulkImportScreen> {
  final _text = TextEditingController();
  List<BulkPerson> _people = [];
  final Set<String> _existing = {};
  bool _busy = false;

  /// Screenshots the notes were read from: kept with every person saved.
  final List<String> _shots = [];

  /// Save only each person's total (the screenshot keeps the details).
  bool _onlyTotals = false;

  void _applyTotals() {
    for (final p in _people) {
      if (p.choice == BulkChoice.skip) continue;
      p.choice = _onlyTotals
          ? BulkChoice.totalOnly
          : (p.lines.isEmpty ? BulkChoice.totalOnly : (p.matches ? BulkChoice.lines : BulkChoice.linesAndFix));
    }
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _read() async {
    FocusScope.of(context).unfocus();
    final people = KhataBulkImport.parse(_text.text);
    final repo = ref.read(khataRepoProvider);
    _existing.clear();
    for (final p in people) {
      if (await repo.contactByName(p.name) != null) _existing.add(p.key);
    }
    if (!mounted) return;
    setState(() {
      _people = people;
      _applyTotals();
    });
    if (people.isEmpty) {
      showSnack(context, 'No people found. Start each person on a new line: Name - 5000 + 2000 - 1000');
    }
  }

  Future<void> _fromScreenshot() async {
    final path = await ref.read(screenshotPickerProvider)();
    if (path == null) return;
    setState(() => _busy = true);
    try {
      final lines = await ref.read(ocrServiceProvider).recognize(path);
      final text = KhataBulkImport.textFromOcr(lines);
      if (!mounted) return;
      _text.text = _text.text.trim().isEmpty ? text : '${_text.text.trim()}\n\n$text';
      setState(() {
        _shots.add(path);
        _onlyTotals = true;
      });
      showSnack(context, 'Text read from the screenshot. Check it, then tap Read it.');
    } catch (_) {
      if (mounted) showSnack(context, 'Could not read this image');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _rename(BulkPerson p) async {
    final c = TextEditingController(text: p.name);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Name'),
        content: TextField(key: const Key('bulk_rename_field'), controller: c, autofocus: true),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('OK')),
        ],
      ),
    );
    if (ok == true && c.text.trim().isNotEmpty) {
      p.name = c.text.trim();
      final exists = await ref.read(khataRepoProvider).contactByName(p.name) != null;
      exists ? _existing.add(p.key) : _existing.remove(p.key);
      if (mounted) setState(() {});
    }
  }

  Future<void> _save() async {
    setState(() => _busy = true);
    final kept = <String>[];
    for (final s in _shots) {
      try {
        kept.add(await ref.read(photoStoreProvider)(s, 'old_khata'));
      } catch (_) {
        // The photo is a bonus: the khata is still saved without it.
      }
    }
    final (people, entries) = await ref.read(khataRepoProvider).importBulk(_people, photoPaths: kept);
    if (!mounted) return;
    showSnack(context, 'Saved old khata for $people ${people == 1 ? 'person' : 'people'} ($entries entries)');
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/khata');
    }
  }

  String _who(BulkPerson p, int owedToMe) => owedToMe == 0
      ? 'All settled with ${p.name}'
      : owedToMe > 0
      ? '${p.name} owes you ${Money.format(owedToMe)}'
      : 'You owe ${p.name} ${Money.format(-owedToMe)}';

  Widget _person(BuildContext context, int i, BulkPerson p) {
    final t = Theme.of(context).textTheme;
    final hasStated = p.statedPaise != null;
    final choices = <(BulkChoice, String)>[
      if (p.lines.isNotEmpty && hasStated && !p.matches)
        (BulkChoice.linesAndFix, 'All lines + correction to match my total'),
      if (p.lines.isNotEmpty) (BulkChoice.lines, 'All lines as written'),
      (BulkChoice.totalOnly, hasStated ? 'Only my total' : 'Only the total'),
      (BulkChoice.skip, 'Skip this person'),
    ];
    if (!choices.any((c) => c.$1 == p.choice)) p.choice = choices.first.$1;
    var running = 0;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: SectionCard(
        key: Key('bulk_person_$i'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    key: Key('bulk_name_$i'),
                    onTap: () => _rename(p),
                    child: Row(
                      children: [
                        Flexible(
                          child: Text(p.name, style: t.titleLarge, overflow: TextOverflow.ellipsis),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.edit, size: 16),
                      ],
                    ),
                  ),
                ),
                Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text(_existing.contains(p.key) ? 'Already in Khata' : 'New person'),
                ),
              ],
            ),
            if (p.tag != null) Text(p.tag!, style: t.bodySmall),
            const SizedBox(height: 6),
            Text(
              [
                '${p.lines.length} lines add up to ${p.linesPaise < 0 ? '-' : ''}${Money.format(p.linesPaise.abs())}',
                if (hasStated) 'your total: ${p.statedPaise! < 0 ? '-' : ''}${Money.format(p.statedPaise!.abs())}',
              ].join(' · '),
              style: t.bodyMedium,
            ),
            if (hasStated)
              Text(
                p.matches
                    ? '✓ Matches your total'
                    : '⚠ Differs by ${Money.format(p.fixPaise.abs())}. Check the lines below.',
                key: Key('bulk_check_$i'),
                style: TextStyle(color: p.matches ? AppTheme.income : AppTheme.expense, fontWeight: FontWeight.w600),
              ),
            const SizedBox(height: 10),
            Text('In these notes, plus (+) means:', style: t.labelLarge),
            const SizedBox(height: 4),
            SegmentedButton<bool>(
              key: Key('bulk_plus_$i'),
              segments: [
                ButtonSegment(value: false, label: Text('I owe ${p.name}', overflow: TextOverflow.ellipsis)),
                ButtonSegment(value: true, label: Text('${p.name} owes me', overflow: TextOverflow.ellipsis)),
              ],
              selected: {p.plusTheyOwe},
              onSelectionChanged: (v) => setState(() => p.plusTheyOwe = v.first),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<BulkChoice>(
              key: Key('bulk_choice_$i'),
              initialValue: p.choice,
              isExpanded: true,
              decoration: const InputDecoration(labelText: 'Save', border: OutlineInputBorder()),
              items: [for (final (v, label) in choices) DropdownMenuItem(value: v, child: Text(label))],
              onChanged: (v) => setState(() => p.choice = v ?? p.choice),
            ),
            const SizedBox(height: 8),
            if (p.choice != BulkChoice.skip)
              Text(
                'After saving: ${_who(p, p.owedToMe(p.finalPaise))}',
                key: Key('bulk_result_$i'),
                style: t.titleSmall,
              ),
            if (p.lines.isNotEmpty)
              ExpansionTile(
                key: Key('bulk_lines_$i'),
                tilePadding: EdgeInsets.zero,
                title: Text('See ${p.lines.length} lines'),
                children: [
                  for (var j = 0; j < p.lines.length; j++)
                    Builder(
                      builder: (_) {
                        final l = p.lines[j];
                        final owed = p.owedToMe(l.signedPaise);
                        running += owed;
                        return ListTile(
                          key: Key('bulk_line_${i}_$j'),
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: IconButton(
                            key: Key('bulk_sign_${i}_$j'),
                            tooltip: 'Flip + / -',
                            icon: Icon(
                              l.sign > 0 ? Icons.add_circle : Icons.remove_circle,
                              color: owed > 0 ? AppTheme.income : AppTheme.expense,
                            ),
                            onPressed: () => setState(() => p.lines = [...p.lines]..[j] = l.copyWith(sign: -l.sign)),
                          ),
                          title: Text(l.note.isEmpty ? '—' : l.note, maxLines: 2, overflow: TextOverflow.ellipsis),
                          subtitle: Text(
                            [
                              if (l.date != null) Fmt.day(l.date!),
                              'Running: ${running < 0 ? '-' : ''}${Money.format(running.abs())}',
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
                                key: Key('bulk_del_${i}_$j'),
                                tooltip: 'Remove line',
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => setState(() => p.lines = [...p.lines]..removeAt(j)),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final saving = _people.where((p) => p.choice != BulkChoice.skip).length;
    return Scaffold(
      appBar: AppBar(title: const Text('Old khata for everyone')),
      bottomNavigationBar: _people.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton(
                  key: const Key('bulk_save'),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                  onPressed: saving == 0 || _busy ? null : _save,
                  child: Text('Save $saving ${saving == 1 ? 'person' : 'people'}'),
                ),
              ),
            ),
      body: ListView(
        key: const Key('bulk_scroll'),
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 120),
        children: [
          Text(
            'Paste all your old khata notes at once. Start each person on a new line with their name. '
            'If you wrote your own totals under "pending", they are used to check everything.',
            style: t.bodyMedium,
          ),
          const SizedBox(height: 12),
          TextField(
            key: const Key('bulk_text'),
            controller: _text,
            minLines: 6,
            maxLines: 14,
            decoration: const InputDecoration(
              hintText:
                  'Dadaji - 50000 + 2000 (rent 3 oct) - 1000\nMaa - 60000 - 15000 (mama)\n\npending\nDadaji - 51000\nMaa - 48000',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton.icon(
                key: const Key('bulk_from_shot'),
                onPressed: _busy ? null : _fromScreenshot,
                icon: const Icon(Icons.image_search),
                label: const Text('From screenshot'),
              ),
              FilledButton.tonalIcon(
                key: const Key('bulk_read'),
                onPressed: _busy ? null : _read,
                icon: const Icon(Icons.auto_fix_high),
                label: const Text('Read it'),
              ),
            ],
          ),
          if (_shots.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Screenshot kept with each person (open it from their page):', style: t.labelLarge),
            const SizedBox(height: 6),
            SizedBox(
              key: const Key('bulk_shots'),
              height: 72,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  for (final (i, path) in _shots.indexed)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: photoFile(path, width: 72, height: 72),
                          ),
                          Positioned(
                            right: 0,
                            top: 0,
                            child: InkWell(
                              key: Key('bulk_shot_remove_$i'),
                              onTap: () => setState(() => _shots.removeAt(i)),
                              child: const CircleAvatar(radius: 11, child: Icon(Icons.close, size: 14)),
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
          if (_people.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text('${_people.length} people found', key: const Key('bulk_count'), style: t.titleMedium),
            SwitchListTile(
              key: const Key('bulk_totals_only'),
              contentPadding: EdgeInsets.zero,
              value: _onlyTotals,
              onChanged: (v) => setState(() {
                _onlyTotals = v;
                _applyTotals();
              }),
              title: const Text('Only save each person\'s total'),
              subtitle: Text(
                _shots.isEmpty
                    ? 'One line per person. Off: every line is saved.'
                    : 'One line per person; the screenshot keeps the details. Off: every line is saved.',
              ),
            ),
            Text('Saved as the opening balance: new payments always show above it.', style: t.bodySmall),
            const SizedBox(height: 8),
            Text('In all these notes, plus (+) means:', style: t.labelLarge),
            const SizedBox(height: 4),
            SegmentedButton<bool>(
              key: const Key('bulk_plus_all'),
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(value: false, label: Text('I owe them'), icon: Icon(Icons.call_received)),
                ButtonSegment(value: true, label: Text('They owe me'), icon: Icon(Icons.call_made)),
              ],
              selected: {
                if (_people.every((p) => !p.plusTheyOwe)) false,
                if (_people.every((p) => p.plusTheyOwe)) true,
              },
              onSelectionChanged: (v) {
                if (v.isEmpty) return;
                setState(() {
                  for (final p in _people) {
                    p.plusTheyOwe = v.first;
                  }
                });
              },
            ),
            Text(
              'E.g. "Dadaji pending = 1,12,500 + ..." where it is Dadaji\'s money kept with you = I owe them. You can still change one person below.',
              style: t.bodySmall,
            ),
            for (final (i, p) in _people.indexed) _person(context, i, p),
          ],
        ],
      ),
    );
  }
}
