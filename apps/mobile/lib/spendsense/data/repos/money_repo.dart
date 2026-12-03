import 'package:drift/drift.dart';

import '../../domain/cards/card_math.dart';
import '../../domain/khata/khata.dart';
import '../../domain/merchant/merchant_matcher.dart';
import '../../domain/models.dart';
import '../../domain/parsing/card_bill_parser.dart';
import '../../domain/peer/peer.dart';
import '../../domain/recurring/recurring.dart';
import '../db/database.dart';
import 'accounts_repo.dart';
import 'audit.dart';
import 'khata_repo.dart';
import 'mappers.dart';

/// A credit card with its live numbers.
class CardView {
  final BankAccount account;
  final CardDetail? detail;
  final CardSummary summary;

  /// Latest "available limit" the bank reported by SMS, if any.
  final BalanceSnapshot? bankLimit;
  const CardView(this.account, this.detail, this.summary, this.bankLimit);
}

/// A bank account balance the bank reported vs what the app computed.
class BalanceCheck {
  final BankAccount account;
  final int appPaise;
  final BalanceSnapshot bank;
  const BalanceCheck(this.account, this.appPaise, this.bank);
  int get differencePaise => bank.balancePaise - appPaise;
  bool get matches => differencePaise.abs() < 100; // within ₹1
}

/// A payment to / from a person that the user has not explained yet.
class PeerQuestion {
  final TxnRow txn;
  final String name;

  /// Existing khata contact with the same name, if any.
  final KhataContact? contact;
  const PeerQuestion(this.txn, this.name, this.contact);
  bool get isOutgoing => txn.direction == TxnDirection.debit.name;
}

class CardsRepo {
  final AppDatabase db;
  final AccountsRepo accounts;
  final AuditLogger audit;
  CardsRepo(this.db, this.accounts) : audit = AuditLogger(db);

  Future<CardDetail?> detailFor(int accountId) =>
      (db.select(db.cardDetails)..where((c) => c.accountId.equals(accountId))).getSingleOrNull();

  Future<void> saveSettings(int accountId, {int? limitPaise, int? statementDay, int? dueDay}) async {
    final existing = await detailFor(accountId);
    final companion = CardDetailsCompanion(
      accountId: Value(accountId),
      creditLimitPaise: Value(limitPaise),
      statementDay: Value(statementDay),
      dueDay: Value(dueDay),
      updatedAt: Value(DateTime.now()),
    );
    if (existing == null) {
      await db.into(db.cardDetails).insert(companion);
    } else {
      await (db.update(db.cardDetails)..where((c) => c.id.equals(existing.id))).write(companion);
    }
    await audit.log('card', accountId, 'settings', after: {'limit': limitPaise, 'stmt': statementDay, 'due': dueDay});
  }

  Future<void> markBillPaid(int accountId, {DateTime? at}) async {
    final existing = await detailFor(accountId);
    final when = at ?? DateTime.now();
    if (existing == null) {
      await db.into(db.cardDetails).insert(CardDetailsCompanion.insert(accountId: accountId, billPaidAt: Value(when)));
    } else {
      await (db.update(db.cardDetails)..where((c) => c.id.equals(existing.id))).write(
        CardDetailsCompanion(billPaidAt: Value(when), updatedAt: Value(DateTime.now())),
      );
    }
  }

  /// Applies a statement / reminder / limit SMS to the matching card. Creates
  /// the card account when the bank and last 4 digits are known.
  /// Returns the card account id, or null when no card could be matched.
  Future<int?> applyBill(CardBillInfo info, DateTime at) async {
    BankAccount? card;
    if (info.cardSuffix != null) {
      card = await accounts.findBySuffix(info.cardSuffix, bankName: info.bankName);
      if (card == null && info.bankName != null && info.hasBill) {
        final id = await accounts.create(
          bankName: info.bankName!,
          nickname: '${info.bankName} card ••${info.cardSuffix}',
          suffix: info.cardSuffix,
          type: AccountType.creditCard,
        );
        card = await accounts.byId(id);
      }
    } else if (info.bankName != null) {
      final cards = (await accounts.all(
        activeOnly: true,
      )).where((a) => a.accountType == AccountType.creditCard.name && a.bankName == info.bankName).toList();
      if (cards.length == 1) card = cards.single;
    }
    if (card == null || card.accountType != AccountType.creditCard.name) return null;

    if (info.hasBill) {
      final existing = await detailFor(card.id);
      final c = CardDetailsCompanion(
        accountId: Value(card.id),
        lastStatementPaise: info.totalDuePaise != null ? Value(info.totalDuePaise) : const Value.absent(),
        lastMinDuePaise: info.minDuePaise != null ? Value(info.minDuePaise) : const Value.absent(),
        lastDueDate: info.dueDate != null ? Value(info.dueDate) : const Value.absent(),
        lastStatementAt: info.isStatement || existing?.lastStatementAt == null
            ? Value(DateTime(at.year, at.month, at.day))
            : const Value.absent(),
        // A new statement means a new bill to pay.
        billPaidAt: info.isStatement ? const Value(null) : const Value.absent(),
        updatedAt: Value(DateTime.now()),
      );
      if (existing == null) {
        await db.into(db.cardDetails).insert(c);
      } else {
        await (db.update(db.cardDetails)..where((x) => x.id.equals(existing.id))).write(c);
      }
    }
    if (info.availableLimitPaise != null) {
      await db
          .into(db.balanceSnapshots)
          .insert(
            BalanceSnapshotsCompanion.insert(
              accountId: card.id,
              balancePaise: info.availableLimitPaise!,
              kind: const Value('available_limit'),
              at: at,
            ),
          );
    }
    return card.id;
  }

  Stream<List<CardView>> watchCards() => db
      .customSelect(
        'SELECT (SELECT COUNT(*) FROM transactions) + (SELECT COUNT(*) FROM card_details) AS c, '
        '(SELECT MAX(updated_at) FROM transactions) AS u, (SELECT MAX(updated_at) FROM card_details) AS d, '
        '(SELECT COUNT(*) FROM balance_snapshots) AS s',
        readsFrom: {db.transactions, db.cardDetails, db.bankAccounts, db.balanceSnapshots},
      )
      .watch()
      .asyncMap((_) => cards());

  Future<List<CardView>> cards({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final balances = await accounts.balances();
    final out = <CardView>[];
    for (final b in balances) {
      if (b.type != AccountType.creditCard || !b.account.isActive) continue;
      final detail = await detailFor(b.account.id);
      final rows =
          await (db.select(db.transactions)..where(
                (t) =>
                    t.accountId.equals(b.account.id) &
                    t.status.equals(TxnStatus.cleared.name) &
                    t.occurredAt.isBiggerOrEqualValue(at.subtract(const Duration(days: 70))),
              ))
              .get();
      final summary = CardMath.summarise(
        ledgerBalancePaise: b.balancePaise,
        settings: CardSettings(
          creditLimitPaise: detail?.creditLimitPaise,
          statementDay: detail?.statementDay,
          dueDay: detail?.dueDay,
          lastStatementPaise: detail?.lastStatementPaise,
          lastMinDuePaise: detail?.lastMinDuePaise,
          lastStatementAt: detail?.lastStatementAt,
          lastDueDate: detail?.lastDueDate,
          billPaidAt: detail?.billPaidAt,
        ),
        txns: [for (final r in rows) CardTxn(r.amountPaise, r.isCredit, r.occurredAt)],
        now: at,
      );
      final limitSnap =
          await (db.select(db.balanceSnapshots)
                ..where((s) => s.accountId.equals(b.account.id) & s.kind.equals('available_limit'))
                ..orderBy([(s) => OrderingTerm.desc(s.at)])
                ..limit(1))
              .getSingleOrNull();
      out.add(CardView(b.account, detail, summary, limitSnap));
    }
    return out;
  }
}

class BalanceRepo {
  final AppDatabase db;
  final AccountsRepo accounts;
  final AuditLogger audit;
  BalanceRepo(this.db, this.accounts) : audit = AuditLogger(db);

  Future<void> addSnapshot(int accountId, int balancePaise, DateTime at, {String kind = 'balance'}) async {
    await db
        .into(db.balanceSnapshots)
        .insert(
          BalanceSnapshotsCompanion.insert(accountId: accountId, balancePaise: balancePaise, kind: Value(kind), at: at),
        );
  }

  Future<BalanceSnapshot?> latest(int accountId, {String kind = 'balance'}) =>
      (db.select(db.balanceSnapshots)
            ..where((s) => s.accountId.equals(accountId) & s.kind.equals(kind))
            ..orderBy([(s) => OrderingTerm.desc(s.at)])
            ..limit(1))
          .getSingleOrNull();

  Future<List<BalanceSnapshot>> history(int accountId, {int limit = 60}) =>
      (db.select(db.balanceSnapshots)
            ..where((s) => s.accountId.equals(accountId) & s.kind.equals('balance'))
            ..orderBy([(s) => OrderingTerm.desc(s.at)])
            ..limit(limit))
          .get();

  /// Bank-reported vs app balance for every bank account with an SMS balance.
  Future<List<BalanceCheck>> checks() => db.transaction(() async {
    final out = <BalanceCheck>[];
    for (final b in await accounts.balances()) {
      final c = await _checkFor(b);
      if (c != null) out.add(c);
    }
    return out;
  });

  Future<BalanceCheck?> _checkFor(AccountBalance b) async {
    if (b.type == AccountType.creditCard || !b.account.isActive) return null;
    final snap = await latest(b.account.id);
    if (snap == null) return null;
    // App balance as of the snapshot time (later transactions excluded).
    final later =
        await (db.select(db.transactions)..where(
              (t) =>
                  t.accountId.equals(b.account.id) &
                  t.status.equals(TxnStatus.cleared.name) &
                  t.occurredAt.isBiggerThanValue(snap.at),
            ))
            .get();
    var atSnap = b.balancePaise;
    for (final r in later) {
      atSnap -= r.signedPaise;
    }
    return BalanceCheck(b.account, atSnap, snap);
  }

  /// Balance comes from the bank by itself: when the account follows the
  /// bank's SMS balance, the app balance is set to it. Returns true if changed.
  Future<bool> autoMatch(int accountId) {
    // One transaction: SMS being saved at the same moment (app start) must not
    // land between reading the balance and reading the later transactions.
    return db.transaction(() async {
      final all = await accounts.balances();
      final b = all.where((x) => x.account.id == accountId).firstOrNull;
      if (b == null || !b.account.followBankBalance) return false;
      final c = await _checkFor(b);
      if (c == null || c.matches) return false;
      await matchBank(c, auto: true);
      return true;
    });
  }

  /// [autoMatch] for every account (run on app start).
  Future<int> autoMatchAll() async {
    var n = 0;
    for (final a in await accounts.all(activeOnly: true)) {
      if (await autoMatch(a.id)) n++;
    }
    return n;
  }

  Future<void> setFollowBank(int accountId, bool follow) async {
    final acct = await accounts.byId(accountId);
    if (acct == null) return;
    await accounts.update(acct.copyWith(followBankBalance: follow));
    if (follow) await autoMatch(accountId);
  }

  Stream<List<BalanceCheck>> watchChecks() => db
      .customSelect(
        'SELECT (SELECT COUNT(*) FROM transactions) AS c, (SELECT MAX(updated_at) FROM transactions) AS u, '
        '(SELECT COUNT(*) FROM balance_snapshots) AS s, (SELECT COUNT(*) FROM bank_accounts) AS a',
        readsFrom: {db.transactions, db.balanceSnapshots, db.bankAccounts},
      )
      .watch()
      .asyncMap((_) => checks());

  /// Makes the app balance equal the bank's by moving the opening balance.
  /// Transactions are never changed.
  Future<void> matchBank(BalanceCheck c, {bool auto = false}) => db.transaction(() async {
    final acct = await accounts.byId(c.account.id);
    if (acct == null) return;
    // Re-check now: a payment may have arrived since the screen showed [c].
    final b = (await accounts.balances()).where((x) => x.account.id == acct.id).firstOrNull;
    final fresh = b == null ? null : await _checkFor(b);
    final delta = (fresh ?? c).differencePaise;
    if (delta == 0) return;
    await accounts.update(acct.copyWith(openingBalancePaise: acct.openingBalancePaise + delta));
    await audit.log(
      'account',
      acct.id,
      auto ? 'auto_match_bank_balance' : 'match_bank_balance',
      after: {'delta': delta},
    );
  });
}

class PeerRepo {
  final AppDatabase db;
  final KhataRepo khata;
  final AuditLogger audit;
  PeerRepo(this.db, this.khata) : audit = AuditLogger(db);

  /// Unanswered payments to/from people in the last [days] days.
  Future<List<PeerQuestion>> pending({int days = 45, DateTime? now}) async {
    final since = (now ?? DateTime.now()).subtract(Duration(days: days));
    final rows =
        await (db.select(db.transactions)
              ..where(
                (t) =>
                    t.peerTag.isNull() &
                    t.reimburseTag.isNull() &
                    t.isTransfer.equals(false) &
                    t.isRefund.equals(false) &
                    t.status.equals(TxnStatus.cleared.name) &
                    t.occurredAt.isBiggerOrEqualValue(since),
              )
              ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
            .get();
    if (rows.isEmpty) return const [];
    final contacts = await (db.select(db.khataContacts)..where((c) => c.isArchived.equals(false))).get();
    final byName = {for (final c in contacts) c.name.toLowerCase(): c};
    final merchantNames = {for (final m in await db.select(db.merchants).get()) m.id: m};
    final linked = {
      for (final e in await (db.select(db.khataEntries)..where((e) => e.linkedTransactionId.isNotNull())).get())
        e.linkedTransactionId!,
    };
    final out = <PeerQuestion>[];
    for (final r in rows) {
      if (linked.contains(r.id)) continue;
      // Card spends and salary-like credits are never "a friend".
      if (r.channel == TxnChannel.card.name || r.channel == TxnChannel.atm.name) continue;
      final merchant = r.merchantId == null ? null : merchantNames[r.merchantId];
      // A merchant the user already categorised as a shop is not a person.
      if (merchant?.categoryId != null) continue;
      final raw = merchant?.displayName ?? r.merchantRaw;
      if (raw == null) continue;
      final name = PeerRules.contactName(raw);
      final contact = byName[name.toLowerCase()];
      if (!PeerRules.looksLikePerson(raw, upiId: r.upiId, knownContact: contact != null)) continue;
      out.add(PeerQuestion(r, name, contact));
    }
    return out;
  }

  Stream<List<PeerQuestion>> watchPending() => db
      .customSelect(
        'SELECT (SELECT COUNT(*) FROM transactions) AS c, (SELECT MAX(updated_at) FROM transactions) AS u, '
        '(SELECT COUNT(*) FROM khata_entries) AS k',
        readsFrom: {db.transactions, db.khataEntries, db.khataContacts},
      )
      .watch()
      .asyncMap((_) => pending());

  /// Records the user's answer: writes the khata entry (creating the contact
  /// if needed) and excludes the friend's part from income/expense.
  Future<void> answer(int txnId, PeerAnswer answer, {String? contactName, int people = 2}) async {
    await db.transaction(() async {
      final r = await (db.select(db.transactions)..where((t) => t.id.equals(txnId))).getSingle();
      final credit = r.direction == TxnDirection.credit.name;
      final o = PeerRules.outcome(answer, r.amountPaise, people: people, credit: credit);
      if (o.khataDirection != null && o.khataPaise > 0) {
        final name = PeerRules.contactName(contactName ?? r.merchantRaw ?? 'Friend');
        final existing = await (db.select(
          db.khataContacts,
        )..where((c) => c.name.lower().equals(name.toLowerCase()))).get();
        final contactId = existing.isNotEmpty ? existing.first.id : await khata.addContact(name);
        final note = switch (answer) {
          PeerAnswer.lent => 'Lent (auto from payment)',
          PeerAnswer.split => 'Split bill: their share of ${people == 2 ? 'half' : '1/$people each'}',
          PeerAnswer.repaid => 'Paid back',
          PeerAnswer.borrowed => 'Borrowed',
          PeerAnswer.gotBack => 'Got back',
          PeerAnswer.personal || PeerAnswer.left => null,
          PeerAnswer.owedToOwner => credit ? 'Refund on their card' : 'Paid with their card',
        };
        await khata.addEntry(
          contactId: contactId,
          direction: o.khataDirection == 'gave' ? KhataDirection.gave : KhataDirection.got,
          amountPaise: o.khataPaise,
          occurredAt: r.occurredAt,
          note: note,
          linkedTransactionId: r.id,
        );
      }
      await (db.update(db.transactions)..where((t) => t.id.equals(txnId))).write(
        TransactionsCompanion(
          peerTag: Value(answer.tag),
          peerSharePaise: Value(o.peerSharePaise),
          updatedAt: Value(DateTime.now()),
        ),
      );
      await audit.log('transaction', txnId, 'peer_answer', after: {'answer': answer.tag, 'share': o.peerSharePaise});
    });
  }

  /// Payments the user chose to "just leave" (newest first).
  Stream<List<TxnRow>> watchLeft() =>
      (db.select(db.transactions)
            ..where((t) => t.peerTag.equals(PeerAnswer.left.tag))
            ..orderBy([(t) => OrderingTerm.desc(t.occurredAt)]))
          .watch();

  /// Spends on an add-on / someone else's card: "I owe [owner]" in Khata.
  /// Returns true when a khata entry was written.
  Future<bool> applyOwner(int txnId) async {
    final r = await (db.select(db.transactions)..where((t) => t.id.equals(txnId))).getSingleOrNull();
    if (r == null || r.accountId == null || r.peerTag != null) return false;
    if (r.status != TxnStatus.cleared.name) return false;
    final acct = await (db.select(db.bankAccounts)..where((a) => a.id.equals(r.accountId!))).getSingleOrNull();
    final owner = acct?.ownerName;
    if (owner == null || owner.isEmpty) return false;
    await answer(txnId, PeerAnswer.owedToOwner, contactName: owner);
    return true;
  }

  /// Applies the owner to every past transaction on the account. Returns how many.
  Future<int> applyOwnerToAccount(int accountId) async {
    final rows = await (db.select(
      db.transactions,
    )..where((t) => t.accountId.equals(accountId) & t.peerTag.isNull())).get();
    var n = 0;
    for (final r in rows) {
      if (await applyOwner(r.id)) n++;
    }
    return n;
  }

  /// The card is mine after all: removes the "I owe [owner]" entries.
  Future<void> removeOwnerFromAccount(int accountId) async {
    final rows = await (db.select(
      db.transactions,
    )..where((t) => t.accountId.equals(accountId) & t.peerTag.equals(PeerAnswer.owedToOwner.tag))).get();
    for (final r in rows) {
      await clearAnswer(r.id);
    }
  }

  /// Undo an answer: removes the linked khata entry and counts the payment normally again.
  Future<void> clearAnswer(int txnId) async {
    await db.transaction(() async {
      final entries = await (db.select(db.khataEntries)..where((e) => e.linkedTransactionId.equals(txnId))).get();
      for (final e in entries) {
        await khata.deleteEntry(e.id);
      }
      await (db.update(db.transactions)..where((t) => t.id.equals(txnId))).write(
        TransactionsCompanion(
          peerTag: const Value(null),
          peerSharePaise: const Value(0),
          updatedAt: Value(DateTime.now()),
        ),
      );
    });
  }
}

class InsightsRepo {
  final AppDatabase db;
  InsightsRepo(this.db);

  /// Repeating payments from the last 13 months of debits.
  Future<List<RecurringPayment>> recurring({DateTime? now}) async {
    final at = now ?? DateTime.now();
    final rows =
        await (db.select(db.transactions)..where(
              (t) =>
                  t.direction.equals(TxnDirection.debit.name) &
                  t.status.equals(TxnStatus.cleared.name) &
                  t.isTransfer.equals(false) &
                  t.occurredAt.isBiggerOrEqualValue(DateTime(at.year - 1, at.month - 1, at.day)),
            ))
            .get();
    final merchants = {for (final m in await db.select(db.merchants).get()) m.id: m.displayName};
    final inputs = <RecurringInput>[];
    for (final r in rows) {
      if (r.peerTag != null && r.peerTag != 'personal') continue;
      final name = r.merchantId != null ? merchants[r.merchantId] : r.merchantRaw;
      if (name == null) continue;
      final key = r.merchantId != null ? 'm${r.merchantId}' : MerchantNormalizer.normalize(name);
      if (key.isEmpty) continue;
      inputs.add(RecurringInput(key, name, r.amountPaise, r.occurredAt));
    }
    return RecurringDetector.detect(inputs, now: at);
  }

  Stream<List<RecurringPayment>> watchRecurring() => db
      .customSelect('SELECT COUNT(*) AS c, MAX(updated_at) AS u FROM transactions', readsFrom: {db.transactions})
      .watch()
      .asyncMap((_) => recurring());
}
