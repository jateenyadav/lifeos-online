import 'package:drift/drift.dart';

import '../../domain/accounts/app_money.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/models.dart';
import '../../domain/ocr/account_list_parser.dart';
import '../db/database.dart';
import 'audit.dart';
import 'mappers.dart';

class AccountBalance {
  final BankAccount account;
  final int balancePaise;
  final int pendingPaise;
  final int txnCount;
  const AccountBalance(this.account, this.balancePaise, this.pendingPaise, this.txnCount);
  AccountType get type => enumByName(AccountType.values, account.accountType, AccountType.other);
}

class AccountInUseException implements Exception {
  final int txnCount;
  AccountInUseException(this.txnCount);
  @override
  String toString() => 'Account has $txnCount transactions. Deactivate it instead.';
}

class AccountsRepo {
  final AppDatabase db;
  final AuditLogger audit;
  AccountsRepo(this.db) : audit = AuditLogger(db);

  Stream<List<BankAccount>> watchAll({bool includeInactive = true}) {
    final q = db.select(db.bankAccounts)
      ..orderBy([(a) => OrderingTerm.desc(a.isActive), (a) => OrderingTerm.asc(a.nickname)]);
    if (!includeInactive) q.where((a) => a.isActive.equals(true));
    return q.watch();
  }

  Future<List<BankAccount>> all({bool activeOnly = false}) {
    final q = db.select(db.bankAccounts);
    if (activeOnly) q.where((a) => a.isActive.equals(true));
    return q.get();
  }

  Future<BankAccount?> byId(int id) => (db.select(db.bankAccounts)..where((a) => a.id.equals(id))).getSingleOrNull();

  Future<int> create({
    required String bankName,
    required String nickname,
    String? suffix,
    required AccountType type,
    int openingBalancePaise = 0,
    int? colorValue,
    bool needsConfirm = false,
    String? ownerName,
  }) async {
    return db.transaction(() async {
      final id = await db
          .into(db.bankAccounts)
          .insert(
            BankAccountsCompanion.insert(
              bankName: bankName.trim(),
              nickname: nickname.trim(),
              suffix: Value(_cleanSuffix(suffix)),
              accountType: type.name,
              openingBalancePaise: Value(openingBalancePaise),
              colorValue: Value(colorValue),
              needsConfirm: Value(needsConfirm),
              ownerName: Value(ownerName?.trim().isEmpty ?? true ? null : ownerName!.trim()),
            ),
          );
      final row = await byId(id);
      await audit.log('account', id, 'create', after: row!.toJson());
      return id;
    });
  }

  /// UPI Lite / gift card accounts, optionally only of one kind.
  Future<List<BankAccount>> appMoneyAccounts({AppMoneyKind? kind}) async => (await all(activeOnly: true)).where((a) {
    final k = AppMoneyKindX.fromAccountType(a.accountType);
    return k != null && (kind == null || k == kind);
  }).toList();

  /// The UPI Lite / gift card account for [app]: the exact app match first,
  /// then (when [app] is unknown) the only account of that kind.
  Future<BankAccount?> findAppMoney(AppMoneyKind kind, String? app) async {
    final list = await appMoneyAccounts(kind: kind);
    for (final a in list) {
      if (AppMoney.sameApp(a.bankName, app)) return a;
    }
    if (app == null && list.length == 1) return list.first;
    return null;
  }

  Future<BankAccount> findOrCreateAppMoney(AppMoneyKind kind, String? app) async {
    final existing = await findAppMoney(kind, app);
    if (existing != null) return existing;
    final name = app?.trim().isEmpty ?? true ? null : app!.trim();
    final list = await appMoneyAccounts(kind: kind);
    if (name == null && list.isNotEmpty) return list.first;
    // A plain "UPI Lite" (made from a bank top-up SMS that names no app)
    // takes the app's name the first time the app is known.
    final plain = list.where((a) => a.bankName == kind.label).firstOrNull;
    if (name != null && plain != null) {
      await update(plain.copyWith(bankName: name, nickname: kind.nickname(name)));
      return (await byId(plain.id))!;
    }
    final id = await create(bankName: name ?? kind.label, nickname: kind.nickname(name), type: kind.accountType);
    return (await byId(id))!;
  }

  Future<void> update(BankAccount updated) async {
    await db.transaction(() async {
      final before = await byId(updated.id);
      await db.update(db.bankAccounts).replace(updated.copyWith(suffix: Value(_cleanSuffix(updated.suffix))));
      await audit.log('account', updated.id, 'update', before: before?.toJson(), after: updated.toJson());
    });
  }

  Future<void> setActive(int id, bool active) async {
    final row = await byId(id);
    if (row == null) return;
    await update(row.copyWith(isActive: active));
  }

  /// Deletes an account that has no transactions. Accounts with history must
  /// be deactivated (the FK is ON DELETE RESTRICT to protect the ledger).
  Future<void> delete(int id) async {
    await db.transaction(() async {
      final count = await _txnCount(id);
      if (count > 0) throw AccountInUseException(count);
      final before = await byId(id);
      await (db.delete(db.bankAccounts)..where((a) => a.id.equals(id))).go();
      await audit.log('account', id, 'delete', before: before?.toJson());
    });
  }

  Future<int> _txnCount(int id) async {
    final c = db.transactions.id.count();
    final q = db.selectOnly(db.transactions)
      ..addColumns([c])
      ..where(db.transactions.accountId.equals(id));
    return (await q.getSingle()).read(c) ?? 0;
  }

  /// Finds the user's account for a parsed suffix/bank. Banks mask to 3-4
  /// digits, so suffixes match when one ends with the other (min 3 digits).
  Future<BankAccount?> findBySuffix(String? suffix, {String? bankName}) async {
    if (suffix == null || suffix.length < 3) return null;
    final accounts = await all();
    final matches = accounts.where((a) {
      final s = a.suffix;
      if (s == null || s.length < 3) return false;
      return s.endsWith(suffix) || suffix.endsWith(s);
    }).toList();
    if (matches.isEmpty) return null;
    if (matches.length == 1) return matches.first;
    if (bankName != null) {
      final b = bankName.toLowerCase().split(' ').first;
      final byBank = matches.where((a) => a.bankName.toLowerCase().contains(b)).toList();
      if (byBank.length == 1) return byBank.first;
    }
    final active = matches.where((a) => a.isActive).toList();
    return active.length == 1 ? active.first : null;
  }

  /// The account already in the app for an account read from a screenshot:
  /// same last digits (either may be shorter, min 2), same kind (card or not),
  /// and the same bank when both names are known.
  Future<BankAccount?> findExisting(FoundAccount f) async {
    final accounts = await all();
    final firstWord = f.bankName.toLowerCase().split(' ').first;
    final matches = accounts.where((a) {
      final s = a.suffix;
      if (s == null || s.length < 2) return false;
      if (!(s.endsWith(f.suffix) || f.suffix.endsWith(s))) return false;
      final isCard = a.accountType == AccountType.creditCard.name;
      if (isCard != f.isCard) return false;
      return true;
    }).toList();
    if (matches.length <= 1) {
      final m = matches.firstOrNull;
      if (m == null) return null;
      // Two-digit endings ("card 91") need the bank to agree too.
      if (f.suffix.length < 3 || (m.suffix?.length ?? 0) < 3) {
        return m.bankName.toLowerCase().contains(firstWord) ? m : null;
      }
      return m;
    }
    final byBank = matches.where((a) => a.bankName.toLowerCase().contains(firstWord)).toList();
    return byBank.length == 1 ? byBank.first : null;
  }

  /// Adds accounts read from a screenshot. Ones already in the app are only
  /// confirmed (and get the longer number / card type). Returns (added, alreadyThere).
  Future<(int, int)> importFound(List<FoundAccount> found) async {
    return db.transaction(() async {
      var added = 0, existing = 0;
      for (final f in found) {
        final have = await findExisting(f);
        if (have == null) {
          await create(bankName: f.bankName, nickname: f.nickname, suffix: f.suffix, type: f.type);
          added++;
        } else {
          existing++;
          final longer = (have.suffix?.length ?? 0) < f.suffix.length ? f.suffix : have.suffix;
          final updated = have.copyWith(needsConfirm: false, suffix: Value(longer), isActive: true);
          if (updated != have) await update(updated);
        }
      }
      return (added, existing);
    });
  }

  Stream<List<AccountBalance>> watchBalances() {
    final accounts = watchAll();
    return accounts.asyncMap((list) => _balancesFor(list));
  }

  /// Recomputes on any transaction change as well.
  Stream<List<AccountBalance>> watchBalancesLive() {
    return db
        .customSelect(
          'SELECT COUNT(*) AS c, MAX(updated_at) AS u FROM transactions',
          readsFrom: {db.transactions, db.bankAccounts},
        )
        .watch()
        .asyncMap((_) async => _balancesFor(await all()));
  }

  Future<List<AccountBalance>> balances() async => _balancesFor(await all());

  Future<List<AccountBalance>> _balancesFor(List<BankAccount> accounts) async {
    final rows = await (db.select(db.transactions)..where((t) => t.accountId.isNotNull())).get();
    final byAccount = <int, List<LedgerEntry>>{};
    for (final r in rows) {
      byAccount.putIfAbsent(r.accountId!, () => []).add(toLedger(r));
    }
    return accounts.map((a) {
      final entries = byAccount[a.id] ?? const [];
      return AccountBalance(
        a,
        BalanceCalculator.balance(a.openingBalancePaise, entries),
        BalanceCalculator.pendingDelta(entries),
        entries.length,
      );
    }).toList();
  }

  static String? _cleanSuffix(String? s) {
    if (s == null) return null;
    final d = s.replaceAll(RegExp(r'\D'), '');
    if (d.isEmpty) return null;
    return d.length > 4 ? d.substring(d.length - 4) : d;
  }
}
