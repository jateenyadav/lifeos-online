import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../data/db/database.dart';
import '../../data/repos/settings_repo.dart';
import '../../domain/accounts/app_money.dart';
import '../../domain/merchant/merchant_matcher.dart';
import '../../domain/models.dart';
import '../../domain/ocr/account_list_parser.dart';
import '../../domain/ocr/screenshot_parser.dart';
import '../../domain/ocr/shared_text_parser.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/paid_from.dart';
import '../../widgets/pickers.dart';
import '../transactions/txn_detail_screen.dart' show kPurposeIdeas;

/// Picks a screenshot path. Overridable in tests.
final screenshotPickerProvider = Provider<Future<String?> Function()>(
  (ref) => () async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    return f?.path;
  },
);

class ImportCandidate {
  ScreenshotTxn parsed;
  int? amountPaise;
  DateTime? occurredAt;
  String? merchant;
  int? categoryId;
  int? accountId;
  bool include;
  int? duplicateOfId;
  String? duplicateReason;

  /// "What was it for?" typed by the user.
  final note = TextEditingController();

  /// Paid with UPI Lite / gift card (read from the screen) but no such account yet.
  AppMoneyHint? appMoneySuggestion;
  ImportCandidate(this.parsed)
    : amountPaise = parsed.amountPaise,
      occurredAt = parsed.occurredAt,
      merchant = parsed.merchant,
      include = parsed.status != TxnStatus.failed;
  bool get complete => amountPaise != null && occurredAt != null;
}

class ScreenshotImportScreen extends ConsumerStatefulWidget {
  /// Screenshots shared into the app; read automatically on open.
  final List<String>? initialPaths;
  const ScreenshotImportScreen({super.key, this.initialPaths});
  @override
  ConsumerState<ScreenshotImportScreen> createState() => _ScreenshotImportScreenState();
}

class _ScreenshotImportScreenState extends ConsumerState<ScreenshotImportScreen> {
  bool _busy = false;
  String? _message;
  List<ImportCandidate> _items = [];

  /// Bank accounts / cards seen in a screenshot with no payment in it.
  List<FoundAccount> _accounts = [];

  /// What was shared, shown when nothing could be read so the user can see why.
  List<String> _receivedImages = [];
  String? _receivedText;

  /// Payment app seen on the screenshot (PhonePe, Tata Neu…), for UPI Lite / gift card.
  String? _appHint;

  @override
  void dispose() {
    for (final c in _items) {
      c.note.dispose();
    }
    super.dispose();
  }

  bool get _fromShare => widget.initialPaths?.isNotEmpty == true;

  @override
  void initState() {
    super.initState();
    if (_fromShare) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _process(widget.initialPaths!));
    }
  }

  Future<void> _pick() async {
    final path = await ref.read(screenshotPickerProvider)();
    if (path == null) return;
    await _process([path]);
  }

  Future<void> _process(List<String> paths) async {
    setState(() {
      _busy = true;
      _message = null;
      _items = [];
      _accounts = [];
      _receivedImages = [];
      _receivedText = null;
    });
    try {
      final images = paths.where((p) => !p.toLowerCase().endsWith('.txt')).toList();
      final texts = paths.where((p) => p.toLowerCase().endsWith('.txt')).toList();
      final fromImages = <ScreenshotTxn>[];
      final fromText = <ScreenshotTxn>[];
      final allLines = <OcrLine>[];
      var unreadable = 0;
      for (final path in images) {
        try {
          final lines = await ref.read(ocrServiceProvider).recognize(path);
          allLines.addAll(lines);
          fromImages.addAll(ScreenshotParserEngine().parse(lines));
        } catch (_) {
          unreadable++;
        }
      }
      String? sharedText;
      for (final path in texts) {
        try {
          final t = await File(path).readAsString();
          sharedText = sharedText == null ? t : '$sharedText\n$t';
          fromText.addAll(SharedTextParser.parse(t));
        } catch (_) {}
      }
      final items = SharedTextParser.merge(fromImages, fromText).map(ImportCandidate.new).toList();
      final screenText = [...allLines.map((l) => l.text), ?sharedText].join('\n');
      _appHint = AppMoney.appIn(screenText);
      await _enrich(items, AppMoney.detectPayment(screenText, appLabel: _appHint, loose: true));
      // No payment: maybe it is a list of bank accounts (Google Pay "Check balance").
      final accounts = items.isEmpty
          ? AccountListParser.parse([
              ...allLines,
              if (sharedText != null) ...sharedText.split('\n').map((l) => OcrLine(l.trim())),
            ])
          : <FoundAccount>[];
      if (!mounted) return;
      setState(() {
        _items = items;
        _accounts = accounts;
        if (items.isEmpty && accounts.isEmpty) {
          _receivedImages = images;
          _receivedText = sharedText;
        }
        _message = items.isNotEmpty
            ? (unreadable > 0 ? '$unreadable image(s) could not be read.' : null)
            : accounts.isNotEmpty
            ? null
            : (images.isNotEmpty && unreadable == images.length && sharedText == null
                  ? 'Could not open this image. Try sharing the screenshot again.'
                  : 'No payment found in what was shared. Share the payment success / receipt screen from Google Pay, PhonePe, Paytm or your bank app, or take a screenshot and choose it here.');
      });
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Merchant memory + duplicate detection against existing transactions.
  Future<void> _enrich(List<ImportCandidate> items, [AppMoneyHint? appMoney]) async {
    final repo = ref.read(txnRepoProvider);
    final appAccount = appMoney == null
        ? null
        : await ref.read(accountsRepoProvider).findAppMoney(appMoney.kind, appMoney.app);
    final merchants = ref.read(merchantsRepoProvider);
    final defaultAccount = await ref.read(settingsRepoProvider).getInt(SettingKeys.notificationDefaultAccount);
    final candidates = await merchants.candidates();
    final matcher = MerchantMatcher();
    final allMerchants = {
      for (final m in await ref.read(dbProvider).select(ref.read(dbProvider).merchants).get()) m.id: m,
    };
    for (final c in items) {
      c.accountId = defaultAccount > 0 ? defaultAccount : null;
      if (appMoney != null && c.parsed.direction == TxnDirection.debit) {
        if (appAccount != null) {
          c.accountId = appAccount.id;
        } else {
          c.appMoneySuggestion = appMoney;
        }
      }
      if (c.merchant != null) {
        final m = matcher.match(c.merchant, null, candidates);
        if (m != null && m.autoApply) c.categoryId = m.candidate.categoryId;
      }
      if (c.amountPaise == null) continue;
      final near = await repo.nearby(c.amountPaise!, c.occurredAt ?? DateTime.now(), const Duration(days: 1));
      for (final n in near) {
        if (n.direction != c.parsed.direction.name) continue;
        if (c.parsed.reference != null &&
            n.reference != null &&
            c.parsed.reference!.replaceAll(RegExp(r'\D'), '') == n.reference!.replaceAll(RegExp(r'\D'), '')) {
          c.duplicateOfId = n.id;
          c.duplicateReason = 'Same reference already recorded';
          break;
        }
        final existingName = allMerchants[n.merchantId]?.displayName ?? n.merchantRaw;
        final sameMinute =
            c.occurredAt != null && n.occurredAt.difference(c.occurredAt!).abs() <= const Duration(minutes: 2);
        final similar =
            c.merchant != null &&
            existingName != null &&
            MerchantMatcher.similarity(
                  MerchantNormalizer.normalize(c.merchant!),
                  MerchantNormalizer.normalize(existingName),
                ) >=
                85;
        if (sameMinute || similar) {
          c.duplicateOfId = n.id;
          c.duplicateReason = similar
              ? 'Same amount and merchant already recorded'
              : 'Same amount at the same time already recorded';
          break;
        }
      }
      if (c.duplicateOfId != null) c.include = false;
    }
  }

  Future<void> _import() async {
    final selected = _items.where((c) => c.include).toList();
    if (selected.any((c) => !c.complete)) {
      showSnack(context, 'Fill in the missing amount/date for selected items');
      return;
    }
    final db = ref.read(dbProvider);
    final repo = ref.read(txnRepoProvider);
    final jobId = await db
        .into(db.importJobs)
        .insert(ImportJobsCompanion.insert(type: 'screenshot', status: 'running', startedAt: DateTime.now()));
    var n = 0;
    for (final c in selected) {
      await repo.addManual(
        amountPaise: c.amountPaise!,
        direction: c.parsed.direction,
        occurredAt: c.occurredAt!,
        accountId: c.accountId,
        categoryId: c.categoryId,
        merchantName: c.merchant,
        source: TxnSource.screenshot,
        channel: TxnChannel.upi,
        status: c.parsed.status,
        reference: c.parsed.reference,
        note: c.note.text.trim().isEmpty ? null : c.note.text.trim(),
      );
      n++;
    }
    await (db.update(db.importJobs)..where((j) => j.id.equals(jobId))).write(
      ImportJobsCompanion(
        status: const Value('done'),
        finishedAt: Value(DateTime.now()),
        totalItems: Value(_items.length),
        imported: Value(n),
        duplicates: Value(_items.where((c) => c.duplicateOfId != null).length),
        ignored: Value(_items.length - n),
      ),
    );
    if (!mounted) return;
    showSnack(context, 'Imported $n transaction${n == 1 ? '' : 's'}');
    if (_fromShare) {
      // Came from the share sheet: go back to where the user was.
      Navigator.of(context).maybePop();
      return;
    }
    setState(() {
      _items = [];
      _message = 'Imported $n transaction${n == 1 ? '' : 's'}. Pick another screenshot to continue.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final cats = ref.watch(categoryMapProvider);
    final selectedCount = _items.where((c) => c.include).length;
    return Scaffold(
      appBar: AppBar(title: Text(_fromShare ? 'Shared payment' : 'Import screenshot')),
      bottomNavigationBar: _items.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: FilledButton(
                  key: const Key('confirm_import'),
                  onPressed: selectedCount == 0 ? null : _import,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                  child: Text(_fromShare ? 'Save $selectedCount' : 'Import $selectedCount'),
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
                Text(
                  _fromShare
                      ? 'Read on this phone from what you shared. Check the details, pick the account and category, then save.'
                      : 'UPI Lite payments often send no bank SMS. Import a screenshot of your UPI app\'s history or a payment receipt — text is read on this phone (ML Kit, offline) and you confirm each item.',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('pick_screenshot'),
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
              child: Text(_message!, key: const Key('import_message'), textAlign: TextAlign.center),
            ),
          if (_accounts.isNotEmpty)
            SectionCard(
              key: const Key('found_accounts_card'),
              title: 'This looks like your list of accounts',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final a in _accounts)
                    Padding(padding: const EdgeInsets.symmetric(vertical: 2), child: Text('• ${a.nickname}')),
                  const SizedBox(height: 8),
                  FilledButton.icon(
                    key: const Key('found_accounts_add'),
                    onPressed: () => context.push('/accounts/import', extra: _accounts),
                    icon: const Icon(Icons.account_balance),
                    label: Text('Add ${_accounts.length} account${_accounts.length == 1 ? '' : 's'}'),
                  ),
                ],
              ),
            ),
          if (_receivedImages.isNotEmpty || _receivedText != null)
            SectionCard(
              key: const Key('received_preview'),
              title: 'What the app received',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final p in _receivedImages)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.file(
                          File(p),
                          height: 220,
                          fit: BoxFit.contain,
                          errorBuilder: (_, _, _) => const Text('(image could not be shown)'),
                        ),
                      ),
                    ),
                  if (_receivedText != null)
                    Text(
                      _receivedText!.length > 600 ? '${_receivedText!.substring(0, 600)}…' : _receivedText!,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ),
          for (final (i, c) in _items.indexed)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Card(
                key: Key('candidate_$i'),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Checkbox(value: c.include, onChanged: (v) => setState(() => c.include = v ?? false)),
                          Expanded(
                            child: Text(
                              c.merchant ?? 'Unknown merchant',
                              style: Theme.of(context).textTheme.titleMedium,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (c.amountPaise != null)
                            Text(
                              '${c.parsed.direction == TxnDirection.credit ? '+' : '-'}${Money.format(c.amountPaise!)}',
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                        ],
                      ),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (c.occurredAt != null)
                            Chip(label: Text(Fmt.dateTime(c.occurredAt!)), visualDensity: VisualDensity.compact),
                          Chip(
                            label: Text(c.parsed.status == TxnStatus.cleared ? 'Completed' : c.parsed.status.name),
                            visualDensity: VisualDensity.compact,
                          ),
                          if (c.parsed.reference != null)
                            Chip(label: Text('Ref ${c.parsed.reference}'), visualDensity: VisualDensity.compact),
                          if (c.categoryId != null)
                            Chip(
                              avatar: const Icon(Icons.auto_awesome, size: 16),
                              label: Text(cats[c.categoryId]?.name ?? ''),
                              visualDensity: VisualDensity.compact,
                            ),
                        ],
                      ),
                      if (c.duplicateOfId != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(
                            '⚠ ${c.duplicateReason}. Unticked to avoid a duplicate.',
                            key: Key('dup_warning_$i'),
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                        ),
                      // Ask only for what is missing.
                      if (c.amountPaise == null)
                        TextField(
                          decoration: const InputDecoration(labelText: 'Amount (missing)', prefixText: '₹ '),
                          keyboardType: const TextInputType.numberWithOptions(decimal: true),
                          onChanged: (v) => setState(() => c.amountPaise = Money.fromUserInput(v)),
                        ),
                      if (c.parsed.merchant == null)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: TextField(
                            key: Key('missing_merchant_$i'),
                            decoration: const InputDecoration(labelText: 'Merchant (missing)'),
                            onChanged: (v) => setState(() => c.merchant = v.trim().isEmpty ? null : v.trim()),
                          ),
                        ),
                      if (c.parsed.occurredAt == null)
                        TextButton.icon(
                          key: Key('missing_date_$i'),
                          icon: const Icon(Icons.event),
                          label: Text(c.occurredAt == null ? 'Date missing — set date' : Fmt.dateTime(c.occurredAt!)),
                          onPressed: () async {
                            final d = await pickDateTime(context, c.occurredAt ?? DateTime.now());
                            if (d != null) setState(() => c.occurredAt = d);
                          },
                        ),
                      const SizedBox(height: 12),
                      _PurposeField(
                        key: Key('share_purpose_$i'),
                        controller: c.note,
                        autofocus: _fromShare && i == 0 && _items.length == 1,
                      ),
                      const SizedBox(height: 12),
                      if (c.appMoneySuggestion != null && c.accountId == null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: ActionChip(
                            key: Key('use_app_money_$i'),
                            avatar: Icon(
                              c.appMoneySuggestion!.kind == AppMoneyKind.upiLite ? Icons.bolt : Icons.card_giftcard,
                              size: 18,
                            ),
                            label: Text(
                              'Paid with ${c.appMoneySuggestion!.kind.nickname(c.appMoneySuggestion!.app)}? Tap to use',
                            ),
                            onPressed: () async {
                              final a = await ref
                                  .read(accountsRepoProvider)
                                  .findOrCreateAppMoney(c.appMoneySuggestion!.kind, c.appMoneySuggestion!.app);
                              setState(() => c.accountId = a.id);
                            },
                          ),
                        ),
                      PaidFromField(
                        key: Key('paid_from_$i'),
                        value: c.accountId,
                        appHint: c.appMoneySuggestion?.app ?? _appHint,
                        received: c.parsed.direction == TxnDirection.credit,
                        onChanged: (v) => setState(() => c.accountId = v),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        key: Key('share_category_$i'),
                        onPressed: () async {
                          final cat = await pickCategory(context);
                          if (cat != null) setState(() => c.categoryId = cat.id);
                        },
                        icon: const Icon(Icons.category_outlined),
                        label: Text(c.categoryId == null ? 'Category' : (cats[c.categoryId]?.name ?? 'Category')),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// "What was it for?" right on the shared payment, with one-tap ideas.
class _PurposeField extends StatefulWidget {
  final TextEditingController controller;
  final bool autofocus;
  const _PurposeField({super.key, required this.controller, this.autofocus = false});
  @override
  State<_PurposeField> createState() => _PurposeFieldState();
}

class _PurposeFieldState extends State<_PurposeField> {
  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const Key('share_purpose_field'),
          controller: c,
          autofocus: widget.autofocus,
          textCapitalization: TextCapitalization.sentences,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'What was it for?',
            hintText: 'e.g. Dinner with friends',
            prefixIcon: Icon(Icons.edit_note),
            counterText: '',
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final idea in kPurposeIdeas)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ActionChip(
                    key: Key('share_idea_$idea'),
                    visualDensity: VisualDensity.compact,
                    label: Text(idea),
                    onPressed: () => setState(() {
                      final t = c.text.trim();
                      c.text = t.isEmpty ? idea : (t.toLowerCase().contains(idea.toLowerCase()) ? t : '$idea · $t');
                    }),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

// Re-export for tests.
typedef OcrLines = List<OcrLine>;
