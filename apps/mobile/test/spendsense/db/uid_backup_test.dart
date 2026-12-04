import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/khata_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/settings_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/khata/khata.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/services/backup_service.dart';

/// Schema v6: stable row uids that survive backup / restore (MONEY_SYNC.md §2).
void main() {
  late AppDatabase db;
  setUp(() => db = AppDatabase(NativeDatabase.memory()));
  tearDown(() => db.close());

  final hex24 = RegExp(r'^[0-9a-f]{24}$');

  Future<void> seed(AppDatabase d) async {
    final acc = await AccountsRepo(d).create(bankName: 'Bank A', nickname: 'A', type: AccountType.savings);
    final txns = TransactionsRepo(d);
    await txns.addManual(
      amountPaise: 100,
      direction: TxnDirection.debit,
      occurredAt: DateTime(2026, 12, 1),
      accountId: acc,
    );
    await txns.addManual(
      amountPaise: 200,
      direction: TxnDirection.credit,
      occurredAt: DateTime(2026, 12, 2),
      accountId: acc,
    );
    final k = KhataRepo(d);
    final c = await k.addContact('Person');
    await k.addEntry(contactId: c, direction: KhataDirection.gave, amountPaise: 300, occurredAt: DateTime(2026, 12, 3));
    await d.into(d.categories).insert(CategoriesCompanion.insert(name: 'Pets', iconCode: 1, colorValue: 1));
  }

  /// table -> (int id -> uid), for the tables that have uids.
  Future<Map<String, Map<int, String?>>> uids(AppDatabase d) async => {
    for (final t in d.uidTables)
      t.actualTableName: {
        for (final r in await d.customSelect('SELECT id, uid FROM "${t.actualTableName}"').get())
          r.read<int>('id'): r.read<String?>('uid'),
      },
  };

  test('new install: system categories have the fixed uids, new rows get a uid automatically', () async {
    for (final c in await db.select(db.categories).get()) {
      expect(c.uid, systemCategoryUid(c.name));
    }
    await seed(db);
    final all = <String>[];
    for (final m in (await uids(db)).values) {
      for (final u in m.values) {
        expect(u, matches(hex24));
        all.add(u!);
      }
    }
    expect(all.toSet(), hasLength(all.length));
    final pets = await (db.select(db.categories)..where((c) => c.name.equals('Pets'))).getSingle();
    expect(pets.uid, isNot(systemCategoryUid('Pets')));

    // Editing a row keeps its uid.
    final acc = (await db.select(db.bankAccounts).get()).single;
    await AccountsRepo(db).update(acc.copyWith(nickname: 'Main'));
    expect((await db.select(db.bankAccounts).get()).single.uid, acc.uid);
  });

  test('ensureUids fills a missing uid and leaves existing ones alone', () async {
    await seed(db);
    final before = await uids(db);
    await db.customStatement("UPDATE transactions SET uid = NULL WHERE amount_paise = 100");
    await db.customStatement("UPDATE categories SET uid = NULL WHERE name IN ('Groceries', 'Pets')");
    await db.ensureUids();
    final after = await uids(db);
    for (final t in after.keys) {
      for (final e in after[t]!.entries) {
        expect(e.value, matches(hex24));
      }
    }
    final cats = {for (final c in await db.select(db.categories).get()) c.name: c.uid};
    expect(cats['Groceries'], systemCategoryUid('Groceries'));
    expect(after['bank_accounts'], before['bank_accounts']);
  });

  test('uids survive export -> restore unchanged and backups carry them', () async {
    await seed(db);
    final svc = BackupService(db, iterations: 1000);
    final data = await svc.exportJson();
    expect(data['schema'], 6);
    final txJson = (data['tables'] as Map)['transactions'] as List;
    expect((txJson.first as Map)['uid'], matches(hex24));

    final db2 = AppDatabase(NativeDatabase.memory());
    await BackupService(
      db2,
      iterations: 1000,
    ).restore(await svc.decrypt(await svc.exportEncrypted('k' * 10), 'k' * 10));
    expect(await uids(db2), await uids(db));
    await db2.close();
  });

  test('restoring a v5 backup (no uids) gives every row a uid, system categories the fixed one', () async {
    await seed(db);
    final data = await BackupService(db, iterations: 1000).exportJson();
    data['schema'] = 5;
    for (final rows in (data['tables'] as Map).values) {
      for (final r in rows as List) {
        (r as Map).remove('uid');
      }
    }
    final db2 = AppDatabase(NativeDatabase.memory());
    await BackupService(db2, iterations: 1000).restore(data);
    final all = <String>[];
    for (final m in (await uids(db2)).values) {
      for (final u in m.values) {
        expect(u, matches(hex24));
        all.add(u!);
      }
    }
    expect(all.toSet(), hasLength(all.length));
    final cats = await db2.select(db2.categories).get();
    for (final c in cats.where((c) => c.isSystem)) {
      expect(c.uid, systemCategoryUid(c.name));
    }
    expect(cats.firstWhere((c) => c.name == 'Pets').uid, isNot(systemCategoryUid('Pets')));
    expect((await db2.select(db2.transactions).get()), hasLength(2), reason: 'data restored');
    await db2.close();
  });

  test('restore writes sync_restored_from = backup exportedAt (ms); it does not change the data hash', () async {
    await seed(db);
    final svc = BackupService(db, iterations: 1000);
    final data = await svc.exportJson();
    final exportedMs = DateTime.parse(data['exportedAt'] as String).millisecondsSinceEpoch;

    final db2 = AppDatabase(NativeDatabase.memory());
    final svc2 = BackupService(db2, iterations: 1000);
    await svc2.restore(data);
    final settings = SettingsRepo(db2);
    expect(await settings.get(SettingKeys.syncRestoredFrom), '$exportedMs');
    expect(SettingKeys.driveKeys, contains(SettingKeys.syncRestoredFrom));

    final hash = await svc2.dataHash();
    expect(hash, await svc.dataHash(), reason: 'same rows and uids as the source');
    await settings.set(SettingKeys.syncRestoredFrom, '1');
    expect(await svc2.dataHash(), hash);
    await settings.remove(SettingKeys.syncRestoredFrom);
    expect(await svc2.dataHash(), hash);
    await db2.close();
  });
}
