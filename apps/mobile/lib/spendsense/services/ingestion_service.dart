import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';

import '../data/db/database.dart';
import '../data/repos/accounts_repo.dart';
import '../data/repos/mappers.dart';
import '../data/repos/khata_repo.dart';
import '../data/repos/merchants_repo.dart';
import '../data/repos/money_repo.dart';
import '../data/repos/settings_repo.dart';
import '../data/repos/transactions_repo.dart';
import '../domain/ledger/ledger.dart';
import '../domain/models.dart';
import '../domain/parsing/card_bill_parser.dart';
import '../domain/parsing/notification_parser.dart';
import '../domain/accounts/app_money.dart';
import '../domain/parsing/sms_parser.dart';

enum IngestStatus { imported, merged, duplicate, ignored, alreadyProcessed }

class IngestResult {
  final IngestStatus status;
  final int? transactionId;
  final ParsedTransaction? parsed;
  final bool needsReview;
  final String reason;
  const IngestResult(this.status, {this.transactionId, this.parsed, this.needsReview = false, this.reason = ''});
  @override
  String toString() => 'IngestResult($status, txn=$transactionId, review=$needsReview, $reason)';
}

class IngestStats {
  int imported = 0, merged = 0, duplicates = 0, ignored = 0, already = 0, failed = 0;
  void add(IngestResult r) {
    switch (r.status) {
      case IngestStatus.imported:
        imported++;
      case IngestStatus.merged:
        merged++;
      case IngestStatus.duplicate:
        duplicates++;
      case IngestStatus.ignored:
        ignored++;
      case IngestStatus.alreadyProcessed:
        already++;
    }
  }
}

/// Turns raw SMS/notifications into ledger transactions:
/// parse -> event dedupe -> account -> transaction dedupe/merge -> merchant
/// & category memory -> refund link -> self-transfer match -> persist.
class IngestionService {
  final AppDatabase db;
  final AccountsRepo accounts;
  final TransactionsRepo txns;
  final MerchantsRepo merchants;
  final SettingsRepo settings;
  final SmsParserEngine smsParser = SmsParserEngine();
  final NotificationParser notifParser = NotificationParser();
  final DuplicateDetector dupes = const DuplicateDetector();
  late final PeerRepo _owner = PeerRepo(db, KhataRepo(db));

  IngestionService(this.db)
    : accounts = AccountsRepo(db),
      txns = TransactionsRepo(db),
      merchants = MerchantsRepo(db),
      settings = SettingsRepo(db);

  static String hashSms(String sender, String body) =>
      sha256.convert(utf8.encode('sms|${sender.trim()}|${body.trim()}')).toString();

  static String hashNotification(String pkg, String title, String text, int whenMillis) =>
      sha256.convert(utf8.encode('notif|$pkg|$title|$text|$whenMillis')).toString();

  Future<IngestResult> ingestSms({
    required String sender,
    required String body,
    required DateTime receivedAt,
    String? hash,
    int? categoryHint,
  }) async {
    final h = hash ?? hashSms(sender, body);
    if (await _eventExists(h)) return const IngestResult(IngestStatus.alreadyProcessed);
    final outcome = smsParser.parse(sender: sender, body: body, receivedAt: receivedAt);
    if (outcome.transaction == null) {
      // Credit-card statements / due reminders / limit updates.
      final bill = CardBillParser.parse(sender, body, reference: receivedAt);
      if (bill != null) {
        final cardId = await CardsRepo(db, accounts).applyBill(bill, receivedAt);
        if (cardId != null) {
          await _recordEvent('sms', sender, receivedAt, h, 'card_bill', reason: 'card bill/limit update');
          return const IngestResult(IngestStatus.ignored, reason: 'card_bill');
        }
      }
      await _recordEvent('sms', sender, receivedAt, h, 'ignored', reason: outcome.classification.kind.name);
      return IngestResult(IngestStatus.ignored, reason: outcome.classification.kind.name);
    }
    return _ingestParsed(outcome.transaction!, TxnSource.sms, sender, receivedAt, h, body, categoryHint);
  }

  Future<IngestResult> ingestNotification({
    required String packageName,
    required String title,
    required String text,
    required DateTime postedAt,
    String? hash,
    int? categoryHint,
  }) async {
    final h = hash ?? hashNotification(packageName, title, text, postedAt.millisecondsSinceEpoch);
    if (await _eventExists(h)) return const IngestResult(IngestStatus.alreadyProcessed);
    final parsed = notifParser.parse(packageName: packageName, title: title, text: text, postedAt: postedAt);
    if (parsed == null) {
      await _recordEvent('notification', packageName, postedAt, h, 'ignored', reason: 'not a transaction');
      return const IngestResult(IngestStatus.ignored, reason: 'not a transaction');
    }
    return _ingestParsed(parsed, TxnSource.notification, packageName, postedAt, h, '$title\n$text', categoryHint);
  }

  Future<bool> _eventExists(String hash) async =>
      (await (db.select(db.notificationEvents)..where((e) => e.contentHash.equals(hash))).getSingleOrNull()) != null;

  Future<void> _recordEvent(
    String source,
    String sender,
    DateTime at,
    String hash,
    String status, {
    int? txnId,
    String? reason,
    String? body,
  }) async {
    await db
        .into(db.notificationEvents)
        .insert(
          NotificationEventsCompanion.insert(
            source: source,
            sender: sender,
            receivedAt: at,
            contentHash: hash,
            status: status,
            transactionId: Value(txnId),
            reason: Value(reason),
            body: Value(body),
          ),
          mode: InsertMode.insertOrIgnore,
        );
  }

  Future<IngestResult> _ingestParsed(
    ParsedTransaction p,
    TxnSource source,
    String sender,
    DateTime receivedAt,
    String hash,
    String body,
    int? categoryHint,
  ) {
    return db.transaction(() async {
      final occurredAt = p.occurredAt ?? receivedAt;

      // 1. Account resolution.
      BankAccount? account = await accounts.findBySuffix(p.accountSuffix, bankName: p.bankName);
      if (account == null &&
          p.accountSuffix != null &&
          p.bankName != null &&
          source == TxnSource.sms &&
          await settings.getBool(SettingKeys.autoCreateAccounts, fallback: true)) {
        account = await _autoCreateAccount(p, body);
      }
      if (account == null && source == TxnSource.notification) {
        final def = await settings.getInt(SettingKeys.notificationDefaultAccount, fallback: 0);
        if (def > 0) account = await accounts.byId(def);
      }
      // UPI Lite / gift card: the money came out of an app, not the bank.
      final appLabel = source == TxnSource.notification ? PaymentApps.label(sender) : null;
      final appMoney = p.direction == TxnDirection.debit ? AppMoney.detectPayment(body, appLabel: appLabel) : null;
      if (appMoney != null) account = await accounts.findOrCreateAppMoney(appMoney.kind, appMoney.app);
      final upiLiteTopUp =
          p.direction == TxnDirection.debit && p.status == TxnStatus.cleared && AppMoney.isUpiLiteTopUp(body);

      // 2. Transaction-level duplicate detection.
      final nearby = await txns.nearby(p.amountPaise, occurredAt, const Duration(days: 3));
      final verdict = dupes.check(
        amountPaise: p.amountPaise,
        direction: p.direction,
        occurredAt: occurredAt,
        source: source,
        reference: p.reference,
        accountSuffix: p.accountSuffix,
        merchant: p.merchant,
        existing: nearby.map(toLedger),
      );
      if (verdict.kind == DuplicateKind.exact) {
        await _recordEvent(
          source.name,
          sender,
          receivedAt,
          hash,
          'duplicate',
          txnId: verdict.match!.id,
          reason: verdict.reason,
        );
        return IngestResult(
          IngestStatus.duplicate,
          transactionId: verdict.match!.id,
          parsed: p,
          reason: verdict.reason,
        );
      }
      if (verdict.kind == DuplicateKind.crossSourceSame) {
        final id = verdict.match!.id;
        await _mergeInto(id, p, source, account);
        await _owner.applyOwner(id);
        await _snapshot(account, p, occurredAt, body);
        await _recordEvent(source.name, sender, receivedAt, hash, 'merged', txnId: id, reason: verdict.reason);
        if (categoryHint != null) await txns.setCategory(id, categoryHint);
        return IngestResult(IngestStatus.merged, transactionId: id, parsed: p, reason: verdict.reason);
      }

      // 3. Merchant + category memory.
      final res = await merchants.resolve(p.merchant, upiId: p.upiId);
      int? categoryId;
      if (res != null && res.matchConfidence >= 85) categoryId = res.merchant.categoryId;

      // 4. Refund linking.
      int? refundOf;
      if (p.isRefund && p.direction == TxnDirection.credit) {
        final original = await _findRefundOriginal(p, occurredAt, res?.merchant.id);
        if (original != null) {
          refundOf = original.id;
          categoryId ??= original.categoryId;
        }
      }

      // 5. Own-account transfer hint from message text.
      final owned = await accounts.all();
      final ownedSuffixes = owned.map((a) => a.suffix).whereType<String>().toSet();
      final toOwnAccount =
          p.counterpartySuffix != null &&
          ownedSuffixes.contains(p.counterpartySuffix) &&
          p.counterpartySuffix != account?.suffix;

      // 6. Review flags (never drop — flag).
      final reasons = <String>[];
      if (p.confidence < 70) reasons.add('low_confidence');
      if (account == null) reasons.add('no_account');
      if (verdict.kind == DuplicateKind.possible) reasons.add('possible_duplicate');
      if (res?.suggestion != null) reasons.add('merchant_suggest:${res!.suggestion!.id}');

      final id = await txns.insert(
        TransactionsCompanion.insert(
          accountId: Value(account?.id),
          amountPaise: p.amountPaise,
          direction: p.direction.name,
          channel: Value(p.channel.name),
          status: Value(p.status.name),
          source: source.name,
          occurredAt: occurredAt,
          merchantId: Value(res?.merchant.id),
          merchantRaw: Value(p.merchant),
          categoryId: Value(toOwnAccount ? null : categoryId),
          upiId: Value(p.upiId),
          reference: Value(p.reference),
          accountSuffix: Value(p.accountSuffix),
          counterpartySuffix: Value(p.counterpartySuffix),
          bankName: Value(p.bankName),
          confidence: Value(p.confidence),
          needsReview: Value(reasons.isNotEmpty),
          reviewReason: Value(reasons.isEmpty ? null : reasons.join(',')),
          isRefund: Value(p.isRefund),
          refundOfId: Value(refundOf),
          isTransfer: Value(toOwnAccount),
          possibleDuplicateOfId: Value(verdict.kind == DuplicateKind.possible ? verdict.match!.id : null),
          hasSmsSource: Value(source == TxnSource.sms),
          hasNotificationSource: Value(source == TxnSource.notification),
        ),
      );

      // 7. Self-transfer matching against the user's other accounts.
      if (upiLiteTopUp) {
        await _linkUpiLiteTopUp(id, p, occurredAt, AppMoney.appIn(body, fallback: appLabel));
      } else {
        await _matchTransfer(id, owned);
      }
      // Add-on / someone else's card: "I owe <owner>" in Khata.
      await _owner.applyOwner(id);
      await _snapshot(account, p, occurredAt, body);

      if (categoryHint != null) await txns.setCategory(id, categoryHint);

      final row = await txns.byId(id);
      await _recordEvent(
        source.name,
        sender,
        receivedAt,
        hash,
        row!.needsReview ? 'review' : 'imported',
        txnId: id,
        reason: row.reviewReason,
        body: row.needsReview ? body : null,
      );
      return IngestResult(
        IngestStatus.imported,
        transactionId: id,
        parsed: p,
        needsReview: row.needsReview,
        reason: row.reviewReason ?? '',
      );
    });
  }

  /// Records the balance / available limit the bank reported in the message.
  Future<void> _snapshot(BankAccount? account, ParsedTransaction p, DateTime at, String body) async {
    if (account == null || p.status != TxnStatus.cleared) return;
    final isCard = account.accountType == AccountType.creditCard.name;
    if (isCard) {
      final limit = CardBillParser.parse('', body)?.availableLimitPaise;
      if (limit != null) await BalanceRepo(db, accounts).addSnapshot(account.id, limit, at, kind: 'available_limit');
    } else if (p.availableBalancePaise != null) {
      final repo = BalanceRepo(db, accounts);
      await repo.addSnapshot(account.id, p.availableBalancePaise!, at);
      await repo.autoMatch(account.id);
    }
  }

  static final _creditCardText = RegExp(r'credit\s*card', caseSensitive: false);

  Future<BankAccount?> _autoCreateAccount(ParsedTransaction p, String body) async {
    // Calibrate opening balance from "Avl Bal" when present so the computed
    // ledger balance matches the bank immediately.
    var opening = 0;
    if (p.availableBalancePaise != null && p.status == TxnStatus.cleared) {
      final signed = p.direction == TxnDirection.credit ? p.amountPaise : -p.amountPaise;
      opening = p.availableBalancePaise! - signed;
    }
    final id = await accounts.create(
      bankName: p.bankName!,
      nickname: '${p.bankName} ••${p.accountSuffix}',
      suffix: p.accountSuffix,
      type:
          _creditCardText.hasMatch(body) ||
              (p.channel == TxnChannel.card && p.direction == TxnDirection.debit && p.availableBalancePaise == null)
          ? AccountType.creditCard
          : AccountType.savings,
      // A card's "available" figure is a limit, not a balance.
      openingBalancePaise: _creditCardText.hasMatch(body) ? 0 : opening,
      // Shown on Home as "New account found" so the user can name / fix it.
      needsConfirm: true,
    );
    return accounts.byId(id);
  }

  Future<void> _mergeInto(int id, ParsedTransaction p, TxnSource source, BankAccount? account) async {
    final row = (await txns.byId(id))!;
    final reasons = (row.reviewReason ?? '').split(',').where((r) => r.isNotEmpty && r != 'no_account').toList();
    final accountId = row.accountId ?? account?.id;
    if (accountId == null) reasons.add('no_account');
    await txns.updateRow(
      id,
      TransactionsCompanion(
        accountId: Value(accountId),
        reference: Value(row.reference ?? p.reference),
        accountSuffix: Value(row.accountSuffix ?? p.accountSuffix),
        upiId: Value(row.upiId ?? p.upiId),
        bankName: Value(source == TxnSource.sms ? (p.bankName ?? row.bankName) : (row.bankName ?? p.bankName)),
        merchantRaw: Value(row.merchantRaw ?? p.merchant),
        confidence: Value(p.confidence > row.confidence ? p.confidence : row.confidence),
        hasSmsSource: Value(row.hasSmsSource || source == TxnSource.sms),
        hasNotificationSource: Value(row.hasNotificationSource || source == TxnSource.notification),
        needsReview: Value(reasons.isNotEmpty && !row.isVerified),
        reviewReason: Value(reasons.isEmpty ? null : reasons.join(',')),
      ),
      action: 'merge_${source.name}',
    );
    if (accountId != null && row.accountId == null) {
      await _matchTransfer(id, await accounts.all());
    }
  }

  Future<TxnRow?> _findRefundOriginal(ParsedTransaction p, DateTime at, int? merchantId) async {
    final candidates =
        await (db.select(db.transactions)
              ..where(
                (t) =>
                    t.direction.equals('debit') &
                    t.amountPaise.isBiggerOrEqualValue(p.amountPaise) &
                    t.occurredAt.isBiggerOrEqualValue(at.subtract(const Duration(days: 90))) &
                    t.occurredAt.isSmallerOrEqualValue(at),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
            .get();
    if (p.reference != null) {
      for (final c in candidates) {
        if (c.reference == p.reference) return c;
      }
    }
    if (merchantId != null) {
      for (final c in candidates) {
        if (c.merchantId == merchantId && c.amountPaise == p.amountPaise) return c;
      }
    }
    // Fallback: a single exact-amount debit on the same account.
    final exact = candidates
        .where((c) => c.amountPaise == p.amountPaise && p.accountSuffix != null && c.accountSuffix == p.accountSuffix)
        .toList();
    return exact.length == 1 ? exact.first : null;
  }

  /// Bank -> UPI Lite top-up: not spending. Adds the matching credit to the
  /// UPI Lite account so its balance stays right, and links both as a transfer.
  Future<void> _linkUpiLiteTopUp(int debitId, ParsedTransaction p, DateTime at, String? app) async {
    final lite = await accounts.findOrCreateAppMoney(AppMoneyKind.upiLite, app);
    final debit = await txns.byId(debitId);
    if (debit == null || debit.accountId == lite.id) {
      await txns.markOneSidedTransfer(debitId);
      return;
    }
    final creditId = await txns.insert(
      TransactionsCompanion.insert(
        accountId: Value(lite.id),
        amountPaise: p.amountPaise,
        direction: TxnDirection.credit.name,
        channel: const Value('upi'),
        status: const Value('cleared'),
        source: TxnSource.manual.name,
        occurredAt: at,
        note: const Value('Added to UPI Lite'),
      ),
    );
    await txns.linkTransfer(debitId, creditId);
    await txns.setNote(debitId, 'Added to UPI Lite');
  }

  Future<void> _matchTransfer(int id, List<BankAccount> owned) async {
    final row = await txns.byId(id);
    if (row == null || row.accountId == null || row.transferGroupId != null) return;
    final windowMin = await settings.getInt(SettingKeys.transferWindowMin, fallback: 120);
    final matcher = SelfTransferMatcher(window: Duration(minutes: windowMin));
    final candidates = await txns.nearby(row.amountPaise, row.occurredAt, Duration(minutes: windowMin));
    final match = matcher.findCounterpart(
      entry: toLedger(row),
      candidates: candidates.map(toLedger),
      ownedAccounts: owned.map((a) => OwnedAccount(a.id, a.suffix, a.bankName)).toList(),
      userDisplayName: await settings.get(SettingKeys.userName),
    );
    if (match == null) return;
    // A debit already flagged "to own account XX" + matching credit is strong.
    final partner = candidates.firstWhere((c) => c.id == match.counterpart.id);
    final textHint = row.isTransfer || partner.isTransfer;
    if (match.autoLink || (textHint && match.score >= 50)) {
      await txns.linkTransfer(id, match.counterpart.id);
    } else if (match.score >= 50) {
      final reasons = {
        ...(row.reviewReason ?? '').split(',').where((r) => r.isNotEmpty),
        'transfer_suggest:${partner.id}',
      };
      await txns.updateRow(
        id,
        TransactionsCompanion(needsReview: const Value(true), reviewReason: Value(reasons.join(','))),
        action: 'suggest_transfer',
      );
    }
  }

  /// Applies a category chosen from the floating banner to the transaction
  /// created from the event with [hash] (if it was already ingested).
  Future<bool> applyCategoryHint(String hash, int categoryId) async {
    final ev = await (db.select(db.notificationEvents)..where((e) => e.contentHash.equals(hash))).getSingleOrNull();
    if (ev?.transactionId == null) return false;
    await txns.setCategory(ev!.transactionId!, categoryId);
    return true;
  }
}
