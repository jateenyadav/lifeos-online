import 'dart:math';

import 'package:drift/drift.dart';

import '../../domain/ledger/ledger.dart';
import '../../domain/models.dart';
import '../db/database.dart';
import 'audit.dart';
import 'mappers.dart';
import 'merchants_repo.dart';

class TxnView {
  final TxnRow row;
  final BankAccount? account;
  final Category? category;
  final Merchant? merchant;
  const TxnView(this.row, this.account, this.category, this.merchant);

  String get title {
    final name = merchant?.displayName ?? row.merchantRaw;
    if (name != null) return name;
    if (row.isTransfer) {
      final other = row.counterpartySuffix != null ? ' ••${row.counterpartySuffix}' : '';
      return row.isCredit ? 'Transfer in$other' : 'Transfer out$other';
    }
    return row.note ?? (row.isCredit ? 'Money received' : 'Payment');
  }
}

class TxnFilter {
  final DateTime? from;
  final DateTime? to;
  final int? accountId;
  final int? categoryId;
  final int? merchantId;
  final TxnDirection? direction;
  final TxnSource? source;
  final TxnStatus? status;
  final String? search;
  final bool needsReviewOnly;
  final bool uncategorizedOnly;
  final int? limit;
  const TxnFilter({
    this.from,
    this.to,
    this.accountId,
    this.categoryId,
    this.merchantId,
    this.direction,
    this.source,
    this.status,
    this.search,
    this.needsReviewOnly = false,
    this.uncategorizedOnly = false,
    this.limit,
  });

  TxnFilter copyWith({
    Value<DateTime?>? from,
    Value<DateTime?>? to,
    Value<int?>? accountId,
    Value<int?>? categoryId,
    Value<int?>? merchantId,
    Value<TxnDirection?>? direction,
    Value<TxnSource?>? source,
    Value<TxnStatus?>? status,
    Value<String?>? search,
    bool? needsReviewOnly,
    bool? uncategorizedOnly,
  }) => TxnFilter(
    from: from == null ? this.from : from.value,
    to: to == null ? this.to : to.value,
    accountId: accountId == null ? this.accountId : accountId.value,
    categoryId: categoryId == null ? this.categoryId : categoryId.value,
    merchantId: merchantId == null ? this.merchantId : merchantId.value,
    direction: direction == null ? this.direction : direction.value,
    source: source == null ? this.source : source.value,
    status: status == null ? this.status : status.value,
    search: search == null ? this.search : search.value,
    needsReviewOnly: needsReviewOnly ?? this.needsReviewOnly,
    uncategorizedOnly: uncategorizedOnly ?? this.uncategorizedOnly,
    limit: limit,
  );

  bool get isActive =>
      from != null ||
      to != null ||
      accountId != null ||
      categoryId != null ||
      merchantId != null ||
      direction != null ||
      source != null ||
      status != null ||
      (search?.isNotEmpty ?? false) ||
      needsReviewOnly ||
      uncategorizedOnly;
}

class TransactionsRepo {
  final AppDatabase db;
  final AuditLogger audit;
  final MerchantsRepo merchants;
  TransactionsRepo(this.db) : audit = AuditLogger(db), merchants = MerchantsRepo(db);

  JoinedSelectStatement<HasResultSet, dynamic> _joined(TxnFilter f) {
    final t = db.transactions;
    final q = db.select(t).join([
      leftOuterJoin(db.bankAccounts, db.bankAccounts.id.equalsExp(t.accountId)),
      leftOuterJoin(db.categories, db.categories.id.equalsExp(t.categoryId)),
      leftOuterJoin(db.merchants, db.merchants.id.equalsExp(t.merchantId)),
    ]);
    Expression<bool> where = const Constant(true);
    if (f.from != null) where = where & t.occurredAt.isBiggerOrEqualValue(f.from!);
    if (f.to != null) where = where & t.occurredAt.isSmallerThanValue(f.to!);
    if (f.accountId != null) where = where & t.accountId.equals(f.accountId!);
    if (f.categoryId != null) where = where & t.categoryId.equals(f.categoryId!);
    if (f.merchantId != null) where = where & t.merchantId.equals(f.merchantId!);
    if (f.direction != null) where = where & t.direction.equals(f.direction!.name);
    if (f.source != null) where = where & t.source.equals(f.source!.name);
    if (f.status != null) where = where & t.status.equals(f.status!.name);
    if (f.needsReviewOnly) where = where & t.needsReview.equals(true);
    if (f.uncategorizedOnly) {
      where = where & t.categoryId.isNull() & t.isTransfer.equals(false);
    }
    final s = f.search?.trim();
    if (s != null && s.isNotEmpty) {
      final like = '%${s.replaceAll('%', '')}%';
      where =
          where &
          (t.merchantRaw.like(like) |
              t.note.like(like) |
              t.reference.like(like) |
              t.upiId.like(like) |
              db.merchants.displayName.like(like) |
              db.categories.name.like(like));
    }
    q.where(where);
    q.orderBy([OrderingTerm.desc(t.occurredAt), OrderingTerm.desc(t.id)]);
    if (f.limit != null) q.limit(f.limit!);
    return q;
  }

  TxnView _map(TypedResult r) => TxnView(
    r.readTable(db.transactions),
    r.readTableOrNull(db.bankAccounts),
    r.readTableOrNull(db.categories),
    r.readTableOrNull(db.merchants),
  );

  Stream<List<TxnView>> watch(TxnFilter f) => _joined(f).watch().map((rows) => rows.map(_map).toList());
  Future<List<TxnView>> query(TxnFilter f) async => (await _joined(f).get()).map(_map).toList();

  Stream<TxnView?> watchOne(int id) {
    final t = db.transactions;
    final q = db.select(t).join([
      leftOuterJoin(db.bankAccounts, db.bankAccounts.id.equalsExp(t.accountId)),
      leftOuterJoin(db.categories, db.categories.id.equalsExp(t.categoryId)),
      leftOuterJoin(db.merchants, db.merchants.id.equalsExp(t.merchantId)),
    ])..where(t.id.equals(id));
    return q.watchSingleOrNull().map((r) => r == null ? null : _map(r));
  }

  Future<TxnRow?> byId(int id) => (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingleOrNull();

  Stream<int> watchReviewCount() {
    final c = db.transactions.id.count();
    final q = db.selectOnly(db.transactions)
      ..addColumns([c])
      ..where(db.transactions.needsReview.equals(true));
    return q.watchSingle().map((r) => r.read(c) ?? 0);
  }

  Future<List<TxnRow>> rowsBetween(DateTime from, DateTime to) => (db.select(
    db.transactions,
  )..where((t) => t.occurredAt.isBiggerOrEqualValue(from) & t.occurredAt.isSmallerThanValue(to))).get();

  Stream<List<TxnRow>> watchRowsBetween(DateTime from, DateTime to) => (db.select(
    db.transactions,
  )..where((t) => t.occurredAt.isBiggerOrEqualValue(from) & t.occurredAt.isSmallerThanValue(to))).watch();

  /// Candidate rows for duplicate / transfer matching.
  Future<List<TxnRow>> nearby(int amountPaise, DateTime at, Duration window) =>
      (db.select(db.transactions)..where(
            (t) =>
                t.amountPaise.equals(amountPaise) &
                t.occurredAt.isBiggerOrEqualValue(at.subtract(window)) &
                t.occurredAt.isSmallerOrEqualValue(at.add(window)),
          ))
          .get();

  Future<int> insert(TransactionsCompanion c, {String action = 'create'}) async {
    return db.transaction(() async {
      final id = await db.into(db.transactions).insert(c);
      final row = await byId(id);
      await audit.log('transaction', id, action, after: row!.toJson());
      if (row.merchantId != null) await merchants.incrementCount(row.merchantId!);
      return id;
    });
  }

  /// Manual entry helper (also used by Quick Add and screenshot import).
  Future<int> addManual({
    required int amountPaise,
    required TxnDirection direction,
    required DateTime occurredAt,
    int? accountId,
    int? categoryId,
    String? merchantName,
    String? note,
    TxnSource source = TxnSource.manual,
    TxnChannel channel = TxnChannel.other,
    TxnStatus status = TxnStatus.cleared,
    String? reference,
    bool learnCategory = true,
  }) async {
    return db.transaction(() async {
      final res = await merchants.resolve(merchantName);
      final merchantId = res?.merchant.id;
      var cat = categoryId;
      if (cat == null && res != null && res.matchConfidence >= 85) cat = res.merchant.categoryId;
      final id = await insert(
        TransactionsCompanion.insert(
          accountId: Value(accountId),
          amountPaise: amountPaise,
          direction: direction.name,
          channel: Value(channel.name),
          status: Value(status.name),
          source: source.name,
          occurredAt: occurredAt,
          merchantId: Value(merchantId),
          merchantRaw: Value(merchantName),
          categoryId: Value(cat),
          note: Value(note),
          reference: Value(reference),
          isVerified: const Value(true),
          needsReview: Value(accountId == null),
          reviewReason: Value(accountId == null ? 'no_account' : null),
        ),
      );
      if (learnCategory && merchantId != null && categoryId != null) {
        await merchants.learnCategory(merchantId, categoryId);
      }
      return id;
    });
  }

  Future<void> updateRow(int id, TransactionsCompanion changes, {String action = 'update'}) async {
    await db.transaction(() async {
      final before = await byId(id);
      if (before == null) return;
      await (db.update(
        db.transactions,
      )..where((t) => t.id.equals(id))).write(changes.copyWith(updatedAt: Value(DateTime.now())));
      final after = await byId(id);
      await audit.log('transaction', id, action, before: before.toJson(), after: after?.toJson());
    });
  }

  Future<void> delete(int id) async {
    await db.transaction(() async {
      final before = await byId(id);
      if (before == null) return;
      // Unlink transfer partner so it does not stay a half-transfer silently.
      if (before.transferGroupId != null) {
        await (db.update(
          db.transactions,
        )..where((t) => t.transferGroupId.equals(before.transferGroupId!) & t.id.equals(id).not())).write(
          const TransactionsCompanion(
            transferGroupId: Value(null),
            needsReview: Value(true),
            reviewReason: Value('transfer_partner_deleted'),
          ),
        );
      }
      await (db.update(
        db.transactions,
      )..where((t) => t.refundOfId.equals(id))).write(const TransactionsCompanion(refundOfId: Value(null)));
      await (db.update(db.transactions)..where((t) => t.possibleDuplicateOfId.equals(id))).write(
        const TransactionsCompanion(possibleDuplicateOfId: Value(null)),
      );
      await (db.delete(db.attachments)..where((a) => a.ownerType.equals('transaction') & a.ownerId.equals(id))).go();
      // Khata lines made from this payment ("Rahul owes you") go with it.
      final linked = await (db.select(db.khataEntries)..where((e) => e.linkedTransactionId.equals(id))).get();
      for (final e in linked) {
        await (db.delete(db.khataEntries)..where((k) => k.id.equals(e.id))).go();
        await audit.log('khata_entry', e.id, 'delete', before: e.toJson());
      }
      await (db.delete(db.transactions)..where((t) => t.id.equals(id))).go();
      await audit.log('transaction', id, 'delete', before: before.toJson());
    });
  }

  /// Categorise and (optionally) remember the category for this merchant.
  Future<void> setCategory(int id, int? categoryId, {bool remember = true}) async {
    await db.transaction(() async {
      final row = await byId(id);
      if (row == null) return;
      await updateRow(
        id,
        TransactionsCompanion(
          categoryId: Value(categoryId),
          needsReview: Value(row.reviewReason == 'uncategorized' ? false : row.needsReview),
        ),
        action: 'categorize',
      );
      if (remember && row.merchantId != null && !row.isTransfer) {
        await merchants.learnCategory(row.merchantId!, categoryId);
      }
    });
  }

  Future<void> setVerified(int id, bool verified) => updateRow(
    id,
    TransactionsCompanion(
      isVerified: Value(verified),
      needsReview: verified ? const Value(false) : const Value.absent(),
      reviewReason: verified ? const Value(null) : const Value.absent(),
    ),
    action: verified ? 'verify' : 'unverify',
  );

  /// Which account / UPI Lite / gift card the money moved through.
  Future<void> setAccount(int id, int? accountId) async {
    final row = await byId(id);
    if (row == null) return;
    final rest = (row.reviewReason ?? '').split(',').where((s) => s.isNotEmpty && s != 'no_account').toList();
    await updateRow(
      id,
      TransactionsCompanion(
        accountId: Value(accountId),
        reviewReason: accountId == null ? const Value.absent() : Value(rest.isEmpty ? null : rest.join(',')),
        needsReview: accountId == null ? const Value.absent() : Value(rest.isNotEmpty),
      ),
      action: 'assign_account',
    );
  }

  Future<void> setNote(int id, String? note) => updateRow(id, TransactionsCompanion(note: Value(note)), action: 'note');

  // ---- Splits ----
  Stream<List<TxnSplit>> watchSplits(int txnId) =>
      (db.select(db.transactionSplits)..where((s) => s.transactionId.equals(txnId))).watch();

  Future<List<TxnSplit>> splitsFor(Iterable<int> txnIds) => txnIds.isEmpty
      ? Future.value(const [])
      : (db.select(db.transactionSplits)..where((s) => s.transactionId.isIn(txnIds))).get();

  Future<void> split(int txnId, List<SplitPart> parts) async {
    final row = await byId(txnId);
    if (row == null) throw StateError('Transaction not found');
    final err = SplitValidator.validate(row.amountPaise, parts);
    if (err != null) throw ArgumentError(err);
    await db.transaction(() async {
      final before = await (db.select(db.transactionSplits)..where((s) => s.transactionId.equals(txnId))).get();
      await (db.delete(db.transactionSplits)..where((s) => s.transactionId.equals(txnId))).go();
      for (final p in parts) {
        await db
            .into(db.transactionSplits)
            .insert(
              TransactionSplitsCompanion.insert(
                transactionId: txnId,
                categoryId: Value(p.categoryId),
                amountPaise: p.amountPaise,
                note: Value(p.note),
              ),
            );
      }
      await audit.log(
        'transaction',
        txnId,
        'split',
        before: {'splits': before.map((s) => s.toJson()).toList()},
        after: {
          'splits': parts.map((p) => {'categoryId': p.categoryId, 'amountPaise': p.amountPaise}).toList(),
        },
      );
    });
  }

  Future<void> clearSplits(int txnId) async {
    await db.transaction(() async {
      await (db.delete(db.transactionSplits)..where((s) => s.transactionId.equals(txnId))).go();
      await audit.log('transaction', txnId, 'unsplit');
    });
  }

  // ---- Refunds ----
  Future<void> markRefund(int creditId, {int? originalId}) async {
    final credit = await byId(creditId);
    if (credit == null || !credit.isCredit) throw ArgumentError('Only credits can be refunds');
    TxnRow? original;
    if (originalId != null) original = await byId(originalId);
    await updateRow(
      creditId,
      TransactionsCompanion(
        isRefund: const Value(true),
        refundOfId: Value(originalId),
        categoryId: original?.categoryId != null ? Value(original!.categoryId) : const Value.absent(),
      ),
      action: 'mark_refund',
    );
  }

  Future<void> unmarkRefund(int id) => updateRow(
    id,
    const TransactionsCompanion(isRefund: Value(false), refundOfId: Value(null)),
    action: 'unmark_refund',
  );

  // ---- Transfers ----
  static String newGroupId() => 'tg_${DateTime.now().microsecondsSinceEpoch}_${Random().nextInt(1 << 20)}';

  Future<void> linkTransfer(int aId, int bId) async {
    final a = await byId(aId), b = await byId(bId);
    if (a == null || b == null) throw StateError('Transaction not found');
    if (a.amountPaise != b.amountPaise || a.direction == b.direction) {
      throw ArgumentError('A transfer needs one debit and one credit of the same amount');
    }
    if (a.accountId != null && a.accountId == b.accountId) {
      throw ArgumentError('Both sides are in the same account');
    }
    final gid = newGroupId();
    await db.transaction(() async {
      for (final id in [aId, bId]) {
        await updateRow(
          id,
          TransactionsCompanion(
            isTransfer: const Value(true),
            transferGroupId: Value(gid),
            categoryId: const Value(null),
            needsReview: const Value(false),
            reviewReason: const Value(null),
          ),
          action: 'link_transfer',
        );
      }
    });
  }

  /// Marks a single transaction as a transfer to/from an own account that is
  /// not tracked (e.g. wallet top-up) — excluded from income/expense.
  Future<void> markOneSidedTransfer(int id) => updateRow(
    id,
    const TransactionsCompanion(
      isTransfer: Value(true),
      categoryId: Value(null),
      needsReview: Value(false),
      reviewReason: Value(null),
    ),
    action: 'mark_transfer',
  );

  Future<void> unmarkTransfer(int id) async {
    final row = await byId(id);
    if (row == null) return;
    await db.transaction(() async {
      final ids = row.transferGroupId == null
          ? [id]
          : (await (db.select(
              db.transactions,
            )..where((t) => t.transferGroupId.equals(row.transferGroupId!))).get()).map((r) => r.id).toList();
      for (final i in ids) {
        await updateRow(
          i,
          const TransactionsCompanion(isTransfer: Value(false), transferGroupId: Value(null)),
          action: 'unlink_transfer',
        );
      }
    });
  }

  Future<List<TxnRow>> transferPartners(int id) async {
    final row = await byId(id);
    if (row == null) return const [];
    // Opposite-direction, same-amount, different-account rows within 3 days.
    final rows = await nearby(row.amountPaise, row.occurredAt, const Duration(days: 3));
    return rows
        .where(
          (r) =>
              r.id != id && r.direction != row.direction && r.accountId != row.accountId && r.transferGroupId == null,
        )
        .toList();
  }

  // ---- Duplicates ----
  Future<void> resolveDuplicate(int id, {required bool isDuplicate}) async {
    if (isDuplicate) {
      await delete(id);
    } else {
      await updateRow(
        id,
        const TransactionsCompanion(
          possibleDuplicateOfId: Value(null),
          needsReview: Value(false),
          reviewReason: Value(null),
        ),
        action: 'not_duplicate',
      );
    }
  }

  // ---- Attachments ----
  Stream<List<Attachment>> watchAttachments(String ownerType, int ownerId) =>
      (db.select(db.attachments)..where((a) => a.ownerType.equals(ownerType) & a.ownerId.equals(ownerId))).watch();

  Future<int> addAttachment(String ownerType, int ownerId, String path, String mime) async {
    final id = await db
        .into(db.attachments)
        .insert(
          AttachmentsCompanion.insert(ownerType: ownerType, ownerId: ownerId, filePath: path, mimeType: Value(mime)),
        );
    await audit.log(ownerType, ownerId, 'attach', after: {'attachmentId': id});
    return id;
  }

  Future<void> removeAttachment(int id) => (db.delete(db.attachments)..where((a) => a.id.equals(id))).go();

  Future<List<LedgerEntry>> ledgerBetween(DateTime from, DateTime to) async =>
      (await rowsBetween(from, to)).map(toLedger).toList();
}
