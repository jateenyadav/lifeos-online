import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/khata_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/khata/khata.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:sqlite3/sqlite3.dart' as s3;

void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  test('insert, read, update, delete an account', () async {
    final repo = AccountsRepo(db);
    final id = await repo.create(
      bankName: 'HDFC Bank',
      nickname: 'Salary',
      suffix: 'XX1234',
      type: AccountType.salary,
      openingBalancePaise: 3000000,
    );
    var a = (await repo.byId(id))!;
    expect(a.suffix, '1234');
    expect(a.openingBalancePaise, 3000000);
    await repo.update(a.copyWith(nickname: 'Main'));
    a = (await repo.byId(id))!;
    expect(a.nickname, 'Main');
    await repo.delete(id);
    expect(await repo.byId(id), isNull);
    final logs = await db.select(db.auditLogs).get();
    expect(logs.map((l) => l.action), containsAll(['create', 'update', 'delete']));
  });

  test('FK: account with transactions cannot be deleted (RESTRICT)', () async {
    final accounts = AccountsRepo(db);
    final txns = TransactionsRepo(db);
    final id = await accounts.create(bankName: 'SBI', nickname: 'SBI', type: AccountType.savings);
    await txns.addManual(amountPaise: 100, direction: TxnDirection.debit, occurredAt: DateTime.now(), accountId: id);
    expect(() => accounts.delete(id), throwsA(isA<AccountInUseException>()));
    // Even raw SQL is blocked by the foreign key.
    expect(() => db.customStatement('DELETE FROM bank_accounts WHERE id = ?', [id]), throwsA(anything));
  });

  test('FK: transaction with unknown account id is rejected', () async {
    expect(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              accountId: const Value(999),
              amountPaise: 100,
              direction: 'debit',
              source: 'manual',
              occurredAt: DateTime.now(),
            ),
          ),
      throwsA(anything),
    );
  });

  test('CHECK: non-positive amounts are rejected', () async {
    expect(
      () => db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              amountPaise: 0,
              direction: 'debit',
              source: 'manual',
              occurredAt: DateTime.now(),
            ),
          ),
      throwsA(anything),
    );
  });

  test('FK cascade: deleting a Khata contact removes entries and adjustments', () async {
    final k = KhataRepo(db);
    final c = await k.addContact('Rahul');
    await k.addEntry(contactId: c, direction: KhataDirection.gave, amountPaise: 500000, occurredAt: DateTime.now());
    await k.addAdjustment(contactId: c, type: AdjustmentType.waived, amountPaise: 50000);
    await k.deleteContact(c);
    expect(await db.select(db.khataEntries).get(), isEmpty);
    expect(await db.select(db.khataAdjustments).get(), isEmpty);
  });

  test('transaction rollback leaves no partial writes', () async {
    final accounts = AccountsRepo(db);
    try {
      await db.transaction(() async {
        await accounts.create(bankName: 'HDFC', nickname: 'A', type: AccountType.savings);
        throw StateError('boom');
      });
    } catch (_) {}
    expect(await accounts.all(), isEmpty);
    expect(await db.select(db.auditLogs).get(), isEmpty);
  });

  test('split validation failure rolls back and keeps original splits', () async {
    final txns = TransactionsRepo(db);
    final id = await txns.addManual(amountPaise: 1000, direction: TxnDirection.debit, occurredAt: DateTime.now());
    expect(() => txns.split(id, const []), throwsArgumentError);
    expect(await db.select(db.transactionSplits).get(), isEmpty);
  });

  test('persistence across restart (file database)', () async {
    final dir = await Directory.systemTemp.createTemp('ss_db');
    final file = File('${dir.path}/test.sqlite');
    var d1 = AppDatabase(NativeDatabase(file));
    final id = await AccountsRepo(
      d1,
    ).create(bankName: 'Axis', nickname: 'Axis', type: AccountType.current, openingBalancePaise: 12345);
    await d1.close();
    final d2 = AppDatabase(NativeDatabase(file));
    final a = await AccountsRepo(d2).byId(id);
    expect(a?.openingBalancePaise, 12345);
    expect((await d2.select(d2.categories).get()).length, defaultCategories.length, reason: 'seed only once');
    await d2.close();
    await dir.delete(recursive: true);
  });

  /// Builds an on-disk database as an older app version would have left it:
  /// the current DDL minus everything added after [version].
  Future<String> buildOldDb(Directory dir, int version, {List<String> extra = const []}) async {
    final path = '${dir.path}/v$version.sqlite';
    final probe = AppDatabase(NativeDatabase.memory());
    final ddl = await probe
        .customSelect(
          "SELECT sql FROM sqlite_master WHERE type IN ('table','index') AND sql IS NOT NULL AND name NOT LIKE 'sqlite_%'",
        )
        .get();
    await probe.close();
    final raw = s3.sqlite3.open(path);
    for (final row in ddl) {
      var sql = row.read<String>('sql');
      // v6 additions (every old version lacks them): uid columns + indexes.
      if (RegExp(r'CREATE UNIQUE INDEX ux_\w+_uid ').hasMatch(sql)) continue;
      sql = sql.replaceFirst(', "uid" TEXT NULL', '');
      if (version >= 5) {
        raw.execute(sql);
        continue;
      }
      // v5 additions.
      if (sql.contains('CREATE TABLE "khata_entries"')) {
        sql = sql.replaceFirst(
          RegExp(r', "is_opening" INTEGER NOT NULL DEFAULT 0 CHECK \("is_opening" IN \(0, 1\)\)'),
          '',
        );
      }
      if (sql.contains('CREATE TABLE "transactions"')) {
        sql = sql.replaceFirst(', "reimburse_tag" TEXT NULL', '');
        sql = sql.replaceFirst(', "reimburse_paise" INTEGER NOT NULL DEFAULT 0', '');
        sql = sql.replaceFirst(', "reimbursed_by_id" INTEGER NULL', '');
      }
      if (version >= 4) {
        raw.execute(sql);
        continue;
      }
      // v4 additions (every old version lacks them).
      if (sql.contains('CREATE TABLE "bank_accounts"')) {
        sql = sql.replaceFirst(
          RegExp(r', "needs_confirm" INTEGER NOT NULL DEFAULT 0 CHECK \("needs_confirm" IN \(0, 1\)\)'),
          '',
        );
        sql = sql.replaceFirst(', "owner_name" TEXT NULL', '');
        sql = sql.replaceFirst(
          RegExp(r', "follow_bank_balance" INTEGER NOT NULL DEFAULT 1 CHECK \("follow_bank_balance" IN \(0, 1\)\)'),
          '',
        );
        if (version >= 3) {
          raw.execute(sql);
          continue;
        }
      }
      if (version >= 3) {
        raw.execute(sql);
        continue;
      }
      // v3 additions.
      if (sql.contains('card_details') || sql.contains('balance_snapshot')) continue;
      if (sql.contains('CREATE TABLE "transactions"')) {
        sql = sql.replaceFirst(RegExp(r',\s*"peer_tag" TEXT NULL'), '');
        sql = sql.replaceFirst(RegExp(r',\s*"peer_share_paise" INTEGER NOT NULL DEFAULT 0'), '');
      }
      if (version < 2) {
        if (sql.contains('"transaction_splits"')) continue;
        if (sql.contains('CREATE TABLE "merchants"')) {
          sql = sql.replaceFirst(RegExp(r'"notes" TEXT NULL, '), '');
        }
      }
      raw.execute(sql);
    }
    raw.execute(
      "INSERT INTO categories (name, icon_code, color_value, kind, is_system, sort_order) VALUES ('Groceries', 1, 1, 'expense', 1, 0)",
    );
    raw.execute(
      "INSERT INTO merchants (display_name, normalized_key, txn_count, created_at, updated_at) VALUES ('Sharma Store', 'SHARMA STORE', 0, 0, 0)",
    );
    for (final e in extra) {
      raw.execute(e);
    }
    raw.execute('PRAGMA user_version = $version');
    final accCols = raw.select('PRAGMA table_info(bank_accounts)').map((r) => r['name']).toList();
    expect(accCols.contains('owner_name'), version >= 4);
    final entryCols = raw.select('PRAGMA table_info(khata_entries)').map((r) => r['name']).toList();
    expect(entryCols.contains('is_opening'), version >= 5);
    expect(entryCols.contains('uid'), isFalse);
    final txCols = raw.select('PRAGMA table_info(transactions)').map((r) => r['name']).toList();
    expect(txCols.contains('peer_tag'), version >= 3);
    if (version < 2) {
      final cols = raw.select('PRAGMA table_info(merchants)').map((r) => r['name']).toList();
      expect(cols.contains('notes'), isFalse);
    }
    raw.close();
    return path;
  }

  test('migration v1 -> latest creates splits table, adds merchant notes, keeps data', () async {
    final dir = await Directory.systemTemp.createTemp('ss_mig');
    final path = await buildOldDb(dir, 1);
    final migrated = AppDatabase(NativeDatabase(File(path)));
    final merchants = await migrated.select(migrated.merchants).get();
    expect(merchants.single.displayName, 'Sharma Store');
    expect(merchants.single.notes, isNull);
    final tables = await migrated
        .customSelect("SELECT name FROM sqlite_master WHERE type='table' AND name='transaction_splits'")
        .get();
    expect(tables, hasLength(1));
    final version = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, kSchemaVersion);
    await migrated.close();
    await dir.delete(recursive: true);
  });

  test('migration v2 -> v3 (1.2.x users) adds cards, balances, friend fields and keeps transactions', () async {
    final dir = await Directory.systemTemp.createTemp('ss_mig3');
    final path = await buildOldDb(
      dir,
      2,
      extra: [
        "INSERT INTO bank_accounts (bank_name, nickname, suffix, account_type, opening_balance_paise, currency, is_active, created_at) VALUES ('HDFC Bank', 'HDFC', '1234', 'savings', 100000, 'INR', 1, 0)",
        "INSERT INTO transactions (account_id, amount_paise, direction, channel, status, source, occurred_at, merchant_raw, confidence, needs_review, is_verified, is_transfer, is_refund, has_sms_source, has_notification_source, created_at, updated_at) VALUES (1, 25900, 'debit', 'upi', 'cleared', 'sms', 1794900000, 'Maiz Mexican Kitchen', 90, 0, 0, 0, 0, 1, 0, 0, 0)",
      ],
    );
    final migrated = AppDatabase(NativeDatabase(File(path)));
    final txns = await migrated.select(migrated.transactions).get();
    expect(txns.single.amountPaise, 25900);
    expect(txns.single.peerTag, isNull);
    expect(txns.single.peerSharePaise, 0);
    expect(await migrated.select(migrated.cardDetails).get(), isEmpty);
    expect(await migrated.select(migrated.balanceSnapshots).get(), isEmpty);
    final balances = await AccountsRepo(migrated).balances();
    expect(balances.single.balancePaise, 100000 - 25900);
    final version = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, kSchemaVersion);
    final idx = await migrated
        .customSelect("SELECT name FROM sqlite_master WHERE type='index' AND name='idx_balance_snapshot_account'")
        .get();
    expect(idx, hasLength(1), reason: 'index created on upgrade');
    await migrated.close();
    await dir.delete(recursive: true);
  });

  test('migration v3 -> v4 (1.3.0 users) adds account confirm / owner / auto balance and keeps data', () async {
    final dir = await Directory.systemTemp.createTemp('ss_mig4');
    final path = await buildOldDb(
      dir,
      3,
      extra: [
        "INSERT INTO bank_accounts (bank_name, nickname, suffix, account_type, opening_balance_paise, currency, is_active, created_at) VALUES ('SBI', 'SBI', '4567', 'savings', 500000, 'INR', 1, 0)",
        "INSERT INTO transactions (account_id, amount_paise, direction, channel, status, source, occurred_at, merchant_raw, confidence, needs_review, is_verified, is_transfer, is_refund, has_sms_source, has_notification_source, created_at, updated_at, peer_tag, peer_share_paise) VALUES (1, 50000, 'debit', 'upi', 'cleared', 'sms', 1794900000, 'Rahul', 90, 0, 0, 0, 0, 1, 0, 0, 0, 'lent', 50000)",
      ],
    );
    final migrated = AppDatabase(NativeDatabase(File(path)));
    final acc = (await migrated.select(migrated.bankAccounts).get()).single;
    expect(acc.needsConfirm, isFalse, reason: 'accounts you already have are not asked about again');
    expect(acc.ownerName, isNull);
    expect(acc.followBankBalance, isTrue);
    final t = (await migrated.select(migrated.transactions).get()).single;
    expect(t.peerTag, 'lent');
    final version = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, kSchemaVersion);
    await migrated.close();
    await dir.delete(recursive: true);
  });

  test('migration v4 -> v5 (1.4-1.6 users): old khata becomes the opening balance, reimbursement fields added', () async {
    final dir = await Directory.systemTemp.createTemp('ss_mig5');
    final path = await buildOldDb(
      dir,
      4,
      extra: [
        "INSERT INTO khata_contacts (name, is_archived, created_at) VALUES ('Rohan', 0, 0)",
        "INSERT INTO transactions (amount_paise, direction, channel, status, source, occurred_at, merchant_raw, confidence, needs_review, is_verified, is_transfer, is_refund, has_sms_source, has_notification_source, created_at, updated_at, peer_tag, peer_share_paise) VALUES (1186400, 'debit', 'card', 'cleared', 'sms', 1795100000, 'IndiGo', 90, 0, 0, 0, 0, 1, 0, 0, 0, 'owe_owner', 0)",
        "INSERT INTO khata_entries (contact_id, direction, amount_paise, occurred_at, note, created_at, updated_at) VALUES (1, 'got', 9540000, 1795200000, 'Old khata', 0, 0)",
        "INSERT INTO khata_entries (contact_id, direction, amount_paise, occurred_at, note, created_at, updated_at) VALUES (1, 'gave', 9540000, 1795200000, 'Old khata · correction to match my total', 0, 0)",
        "INSERT INTO khata_entries (contact_id, direction, amount_paise, occurred_at, note, linked_transaction_id, created_at, updated_at) VALUES (1, 'got', 1186400, 1795100000, 'Paid with their card', 1, 0, 0)",
        "INSERT INTO khata_entries (contact_id, direction, amount_paise, occurred_at, note, created_at, updated_at) VALUES (1, 'got', 500, 1795300000, 'Old khata by hand', 0, 0)",
      ],
    );
    final migrated = AppDatabase(NativeDatabase(File(path)));
    final entries = await (migrated.select(migrated.khataEntries)..orderBy([(e) => OrderingTerm.asc(e.id)])).get();
    expect(entries.map((e) => e.isOpening), [true, true, false, true]);
    final t = (await migrated.select(migrated.transactions).get()).single;
    expect((t.peerTag, t.reimburseTag, t.reimbursePaise, t.reimbursedById), ('owe_owner', null, 0, null));
    final version = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, kSchemaVersion);
    await migrated.close();
    await dir.delete(recursive: true);
  });
  test('migration v5 -> v6 (1.7-1.9 users): every row gets a distinct uid, system categories a fixed one', () async {
    final dir = await Directory.systemTemp.createTemp('ss_mig6');
    final path = await buildOldDb(
      dir,
      5,
      extra: [
        "INSERT INTO categories (name, icon_code, color_value, kind, is_system, sort_order) VALUES ('Salary', 1, 1, 'income', 1, 1)",
        "INSERT INTO categories (name, icon_code, color_value, kind, is_system, sort_order) VALUES ('Pets', 1, 1, 'expense', 0, 2)",
        "INSERT INTO merchant_aliases (merchant_id, alias, source) VALUES (1, 'SHARMA', 'auto')",
        "INSERT INTO bank_accounts (bank_name, nickname, suffix, account_type, opening_balance_paise, currency, is_active, created_at) VALUES ('Bank A', 'A', '1111', 'savings', 100, 'INR', 1, 0)",
        "INSERT INTO bank_accounts (bank_name, nickname, suffix, account_type, opening_balance_paise, currency, is_active, created_at) VALUES ('Bank B', 'B', '2222', 'credit_card', 0, 'INR', 1, 0)",
        "INSERT INTO card_details (account_id, updated_at) VALUES (2, 0)",
        "INSERT INTO balance_snapshots (account_id, balance_paise, kind, at, source) VALUES (1, 100, 'balance', 0, 'sms')",
        for (var i = 0; i < 3; i++)
          "INSERT INTO transactions (account_id, amount_paise, direction, channel, status, source, occurred_at, merchant_id, category_id, confidence, needs_review, is_verified, is_transfer, is_refund, has_sms_source, has_notification_source, created_at, updated_at) VALUES (1, ${100 + i}, 'debit', 'upi', 'cleared', 'manual', 0, 1, 1, 100, 0, 0, 0, 0, 0, 0, 0, 0)",
        "INSERT INTO transaction_splits (transaction_id, category_id, amount_paise) VALUES (1, 1, 50)",
        "INSERT INTO khata_contacts (name, is_archived, created_at) VALUES ('Person', 0, 0)",
        "INSERT INTO khata_entries (contact_id, direction, amount_paise, occurred_at, created_at, updated_at) VALUES (1, 'gave', 100, 0, 0, 0)",
        "INSERT INTO khata_adjustments (contact_id, type, delta_paise, is_active, created_at, updated_at) VALUES (1, 'waived', -10, 1, 0, 0)",
        "INSERT INTO settlements (contact_id, amount_paise, direction, balance_before_paise, balance_after_paise, settled_at) VALUES (1, 90, 'got', 90, 0, 0)",
        "INSERT INTO attachments (owner_type, owner_id, file_path, mime_type, created_at) VALUES ('transaction', 1, '/x.jpg', 'image/jpeg', 0)",
        "INSERT INTO budgets (category_id, monthly_limit_paise, is_active, created_at) VALUES (1, 1000, 1, 0)",
      ],
    );
    final migrated = AppDatabase(NativeDatabase(File(path)));
    final hex24 = RegExp(r'^[0-9a-f]{24}$');
    final all = <String>[];
    for (final t in migrated.uidTables) {
      final rows = await migrated.customSelect('SELECT uid FROM "${t.actualTableName}"').get();
      expect(rows, isNotEmpty, reason: '${t.actualTableName} has test rows');
      for (final r in rows) {
        final uid = r.read<String?>('uid');
        expect(uid, matches(hex24), reason: t.actualTableName);
        all.add(uid!);
      }
    }
    expect(all.toSet(), hasLength(all.length), reason: 'uids are distinct');
    final cats = {for (final c in await migrated.select(migrated.categories).get()) c.name: c.uid};
    expect(cats['Groceries'], systemCategoryUid('Groceries'));
    expect(cats['Salary'], systemCategoryUid('Salary'));
    expect(cats['Pets'], isNot(systemCategoryUid('Pets')), reason: 'user categories get a random uid');
    final idx = await migrated
        .customSelect("SELECT name FROM sqlite_master WHERE type='index' AND name LIKE 'ux_%_uid'")
        .get();
    expect(idx, hasLength(migrated.uidTables.length));
    // The unique index rejects a second row with the same uid.
    await expectLater(
      migrated.customStatement('UPDATE categories SET uid = ? WHERE name = ?', [cats['Groceries'], 'Pets']),
      throwsA(anything),
    );
    final version = await migrated.customSelect('PRAGMA user_version').getSingle();
    expect(version.data.values.first, 6);
    await migrated.close();
    await dir.delete(recursive: true);
  });

  test('system category fixed uid is sha1("sys:" + name), first 24 hex chars', () {
    // Same algorithm the LifeOS server uses (MONEY_SYNC.md §2).
    // Checked with: printf 'sys:Groceries' | shasum -a 1 | cut -c1-24
    expect(systemCategoryUid('Groceries'), 'fcf9eef343716f10a875a46b');
    expect(systemCategoryUid('Food & Dining'), '4023147c6e1f60dabddc3dcc');
  });
}
