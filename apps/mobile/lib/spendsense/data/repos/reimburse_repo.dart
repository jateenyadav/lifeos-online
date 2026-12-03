import 'package:drift/drift.dart';

import '../../domain/models.dart';
import '../../domain/peer/peer.dart';
import '../../domain/reimburse/reimburse.dart';
import '../db/database.dart';
import 'audit.dart';

/// One payment I will get back (or already got back).
class ReimburseItem {
  final TxnRow row;

  /// Paid with this person's card / money ("I owe Rohan"): pay them back
  /// once the money comes. Null when it was my own money.
  final String? payBackTo;

  /// The incoming payment that paid it back (null = still waiting).
  final TxnRow? paidBy;
  const ReimburseItem(this.row, this.payBackTo, this.paidBy);
  bool get waiting => row.reimbursedById == null;
}

class ReimburseRepo {
  final AppDatabase db;
  final AuditLogger audit;
  ReimburseRepo(this.db) : audit = AuditLogger(db);

  static const claim = 'claim';
  static const received = 'received';

  /// My own part of a payment (a friend's share is not mine to claim).
  static int ownPart(TxnRow r) => (r.amountPaise - r.peerSharePaise).clamp(0, r.amountPaise);

  Future<TxnRow> _row(int id) => (db.select(db.transactions)..where((t) => t.id.equals(id))).getSingle();

  /// "I'll get this back": the payment stops counting as my spending.
  /// [amountPaise] defaults to my whole part of it.
  Future<void> markClaim(int txnId, {int? amountPaise}) async {
    await db.transaction(() async {
      final r = await _row(txnId);
      if (r.direction != TxnDirection.debit.name) throw ArgumentError('Only money paid out can be claimed back');
      if (r.reimbursedById != null) throw StateError('Already paid back');
      final own = ownPart(r);
      final amt = (amountPaise ?? own).clamp(0, own);
      if (amt <= 0) throw ArgumentError('Nothing of this payment is yours to claim');
      await (db.update(db.transactions)..where((t) => t.id.equals(txnId))).write(
        TransactionsCompanion(
          reimburseTag: const Value(claim),
          reimbursePaise: Value(amt),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await audit.log('transaction', txnId, 'reimburse_claim', after: {'amount': amt});
    });
  }

  /// Not getting it back after all: counts as my spending again.
  Future<void> removeClaim(int txnId) async {
    await db.transaction(() async {
      final r = await _row(txnId);
      if (r.reimbursedById != null) await undoReceived(r.reimbursedById!);
      await (db.update(db.transactions)..where((t) => t.id.equals(txnId))).write(
        TransactionsCompanion(
          reimburseTag: const Value(null),
          reimbursePaise: const Value(0),
          reimbursedById: const Value(null),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await audit.log('transaction', txnId, 'reimburse_claim_removed');
    });
  }

  /// Payments still waiting to be paid back, oldest first.
  Future<List<TxnRow>> waitingClaims() =>
      (db.select(db.transactions)
            ..where((t) => t.reimburseTag.equals(claim) & t.reimbursedById.isNull())
            ..orderBy([(t) => OrderingTerm.asc(t.occurredAt), (t) => OrderingTerm.asc(t.id)]))
          .get();

  /// What marking [receivedPaise] against [claimIds] would do (for the preview).
  Future<ReimburseSplit> preview(int receivedPaise, List<int> claimIds) async {
    final rows = await _claimsInOrder(claimIds);
    return Reimburse.allocate(receivedPaise, [for (final r in rows) ReimburseClaim(r.id, r.reimbursePaise)]);
  }

  Future<List<TxnRow>> _claimsInOrder(List<int> ids) async {
    if (ids.isEmpty) return const [];
    return (db.select(db.transactions)
          ..where((t) => t.id.isIn(ids))
          ..orderBy([(t) => OrderingTerm.asc(t.occurredAt), (t) => OrderingTerm.asc(t.id)]))
        .get();
  }

  /// Money that came in is the reimbursement for [claimIds]. The part that
  /// pays the claims is not income; anything extra is. A claim paid only in
  /// part counts the missing part as my spending.
  Future<ReimburseSplit> markReceived(int creditTxnId, List<int> claimIds) async {
    return db.transaction(() async {
      final credit = await _row(creditTxnId);
      if (credit.direction != TxnDirection.credit.name) throw ArgumentError('Only money that came in can pay claims');
      if (credit.reimburseTag == received) await undoReceived(creditTxnId);
      final claims = (await _claimsInOrder(
        claimIds,
      )).where((r) => r.reimburseTag == claim && r.reimbursedById == null).toList();
      if (claims.isEmpty) throw ArgumentError('Choose at least one payment');
      // Income part of the credit (a friend's share is already excluded).
      final available = ownPart(credit);
      final split = Reimburse.allocate(available, [for (final r in claims) ReimburseClaim(r.id, r.reimbursePaise)]);
      final now = DateTime.now();
      for (final r in claims) {
        await (db.update(db.transactions)..where((t) => t.id.equals(r.id))).write(
          TransactionsCompanion(
            reimbursePaise: Value(split.covered[r.id] ?? 0),
            reimbursedById: Value(creditTxnId),
            updatedAt: Value(now),
          ),
        );
      }
      await (db.update(db.transactions)..where((t) => t.id.equals(creditTxnId))).write(
        TransactionsCompanion(
          reimburseTag: const Value(received),
          reimbursePaise: Value(split.matchedPaise),
          updatedAt: Value(now),
        ),
      );
      await audit.log(
        'transaction',
        creditTxnId,
        'reimburse_received',
        after: {'claims': claims.map((c) => c.id).toList(), 'matched': split.matchedPaise, 'extra': split.extraPaise},
      );
      return split;
    });
  }

  /// Undo "this is the reimbursement": the claims wait again (for my whole part).
  Future<void> undoReceived(int creditTxnId) async {
    await db.transaction(() async {
      final claims = await (db.select(db.transactions)..where((t) => t.reimbursedById.equals(creditTxnId))).get();
      final now = DateTime.now();
      for (final r in claims) {
        await (db.update(db.transactions)..where((t) => t.id.equals(r.id))).write(
          TransactionsCompanion(
            reimbursePaise: Value(ownPart(r)),
            reimbursedById: const Value(null),
            updatedAt: Value(now),
          ),
        );
      }
      await (db.update(db.transactions)..where((t) => t.id.equals(creditTxnId))).write(
        TransactionsCompanion(reimburseTag: const Value(null), reimbursePaise: const Value(0), updatedAt: Value(now)),
      );
      await audit.log('transaction', creditTxnId, 'reimburse_received_undo');
    });
  }

  /// Claims paid back by [creditTxnId].
  Future<List<TxnRow>> claimsPaidBy(int creditTxnId) =>
      (db.select(db.transactions)
            ..where((t) => t.reimbursedById.equals(creditTxnId))
            ..orderBy([(t) => OrderingTerm.asc(t.occurredAt)]))
          .get();

  /// Every claim, waiting ones first (newest first inside each group).
  Future<List<ReimburseItem>> items() async {
    final rows =
        await (db.select(db.transactions)
              ..where((t) => t.reimburseTag.equals(claim))
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt), (t) => OrderingTerm.desc(t.id)]))
            .get();
    if (rows.isEmpty) return const [];
    final ids = rows.map((r) => r.id).toList();
    final entries = await (db.select(db.khataEntries)..where((e) => e.linkedTransactionId.isIn(ids))).get();
    final contacts = {for (final c in await db.select(db.khataContacts).get()) c.id: c.name};
    final payerIds = rows.map((r) => r.reimbursedById).whereType<int>().toSet();
    final payers = payerIds.isEmpty
        ? <int, TxnRow>{}
        : {for (final p in await (db.select(db.transactions)..where((t) => t.id.isIn(payerIds))).get()) p.id: p};
    final out = [
      for (final r in rows)
        ReimburseItem(
          r,
          r.peerTag == PeerAnswer.owedToOwner.tag
              ? contacts[entries.where((e) => e.linkedTransactionId == r.id).firstOrNull?.contactId]
              : null,
          r.reimbursedById == null ? null : payers[r.reimbursedById],
        ),
    ];
    out.sort((a, b) => a.waiting == b.waiting ? 0 : (a.waiting ? -1 : 1));
    return out;
  }

  Stream<List<ReimburseItem>> watchItems() => db
      .customSelect(
        'SELECT COUNT(*) AS c, MAX(updated_at) AS u FROM transactions',
        readsFrom: {db.transactions, db.khataEntries},
      )
      .watch()
      .asyncMap((_) => items());
}
