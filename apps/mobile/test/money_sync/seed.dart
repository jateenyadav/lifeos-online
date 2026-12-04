import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:lifeos_mobile/money/sync/money_codec.dart';
import 'package:lifeos_mobile/money/sync/money_photos.dart';
import 'package:lifeos_mobile/money/sync/money_sync.dart';
import 'package:lifeos_mobile/money/sync/money_sync_state.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';

import 'fake_money_server.dart';

/// Ids of the rows [seedAll] made.
class Seeded {
  late int account, card, snapRecent, snapOld, category, merchant, alias;
  late int contact, txn, refund, split, entry, adjustment, settlement;
  late int photoTxn, photoContact, budget;
}

final day0 = DateTime(2026, 11, 1, 10);

/// One row in every synced table (plus an old balance snapshot).
Future<Seeded> seedAll(AppDatabase db, {DateTime? now}) async {
  final s = Seeded();
  final at = now ?? DateTime.now();
  s.account = await db
      .into(db.bankAccounts)
      .insert(
        BankAccountsCompanion.insert(
          bankName: 'HDFC Bank',
          nickname: 'Salary',
          accountType: 'savings',
          suffix: const Value('1234'),
          openingBalancePaise: const Value(500000),
        ),
      );
  s.card = await db
      .into(db.cardDetails)
      .insert(
        CardDetailsCompanion.insert(
          accountId: s.account,
          creditLimitPaise: const Value(10000000),
          statementDay: const Value(5),
          dueDay: const Value(25),
          lastDueDate: Value(day0),
        ),
      );
  s.snapRecent = await db
      .into(db.balanceSnapshots)
      .insert(
        BalanceSnapshotsCompanion.insert(
          accountId: s.account,
          balancePaise: 123400,
          at: at.subtract(const Duration(days: 2)),
        ),
      );
  // Too old to send, and not the latest for its account.
  s.snapOld = await db
      .into(db.balanceSnapshots)
      .insert(
        BalanceSnapshotsCompanion.insert(
          accountId: s.account,
          balancePaise: 1000,
          at: at.subtract(const Duration(days: 300)),
        ),
      );
  s.category = await db
      .into(db.categories)
      .insert(
        CategoriesCompanion.insert(
          name: 'Pets',
          iconCode: 1,
          colorValue: 0xFF00FF00,
        ),
      );
  s.merchant = await db
      .into(db.merchants)
      .insert(
        MerchantsCompanion.insert(
          displayName: 'Zomato',
          normalizedKey: 'zomato',
          categoryId: Value(s.category),
          txnCount: const Value(5),
        ),
      );
  s.alias = await db
      .into(db.merchantAliases)
      .insert(
        MerchantAliasesCompanion.insert(
          merchantId: s.merchant,
          alias: 'ZOMATO LTD',
        ),
      );
  s.contact = await db
      .into(db.khataContacts)
      .insert(KhataContactsCompanion.insert(name: 'Ravi'));
  s.txn = await db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          accountId: Value(s.account),
          amountPaise: 25000,
          direction: 'debit',
          source: 'sms',
          occurredAt: day0,
          merchantId: Value(s.merchant),
          categoryId: Value(s.category),
          note: const Value('dinner'),
          updatedAt: Value(day0),
        ),
      );
  s.refund = await db
      .into(db.transactions)
      .insert(
        TransactionsCompanion.insert(
          accountId: Value(s.account),
          amountPaise: 5000,
          direction: 'credit',
          source: 'manual',
          occurredAt: day0.add(const Duration(days: 1)),
          isRefund: const Value(true),
          refundOfId: Value(s.txn),
          updatedAt: Value(day0),
        ),
      );
  s.split = await db
      .into(db.transactionSplits)
      .insert(
        TransactionSplitsCompanion.insert(
          transactionId: s.txn,
          amountPaise: 10000,
          categoryId: Value(s.category),
        ),
      );
  s.entry = await db
      .into(db.khataEntries)
      .insert(
        KhataEntriesCompanion.insert(
          contactId: s.contact,
          direction: 'gave',
          amountPaise: 20000,
          occurredAt: day0,
          linkedTransactionId: Value(s.txn),
          updatedAt: Value(day0),
        ),
      );
  s.adjustment = await db
      .into(db.khataAdjustments)
      .insert(
        KhataAdjustmentsCompanion.insert(
          contactId: s.contact,
          entryId: Value(s.entry),
          type: 'interest',
          deltaPaise: 300,
          updatedAt: Value(day0),
        ),
      );
  s.settlement = await db
      .into(db.settlements)
      .insert(
        SettlementsCompanion.insert(
          contactId: s.contact,
          entryId: Value(s.entry),
          amountPaise: 20000,
          direction: 'got',
          balanceBeforePaise: 20000,
          balanceAfterPaise: 0,
          settledAt: day0,
        ),
      );
  s.photoTxn = await db
      .into(db.attachments)
      .insert(
        AttachmentsCompanion.insert(
          ownerType: 'transaction',
          ownerId: s.txn,
          filePath: '/nowhere/receipt.jpg',
        ),
      );
  s.photoContact = await db
      .into(db.attachments)
      .insert(
        AttachmentsCompanion.insert(
          ownerType: 'khata_contact',
          ownerId: s.contact,
          filePath: '/nowhere/old-khata.jpg',
        ),
      );
  s.budget = await db
      .into(db.budgets)
      .insert(
        BudgetsCompanion.insert(
          categoryId: Value(s.category),
          monthlyLimitPaise: 500000,
        ),
      );
  return s;
}

Future<String> uidOf(AppDatabase db, TableInfo t, int id) async {
  final r = await db
      .customSelect(
        'SELECT uid FROM "${t.actualTableName}" WHERE id = ?',
        variables: [Variable<int>(id)],
      )
      .getSingle();
  return r.read<String>('uid');
}

/// Every synced row on [db] as record data (attachments without blob),
/// keyed "col/uid".
Future<Map<String, Map<String, dynamic>>> recordsOf(AppDatabase db) async {
  final tables = moneyTables(db);
  final index = await MoneyIndex.load(db, tables);
  final out = <String, Map<String, dynamic>>{};
  for (final t in tables.values) {
    for (final r in await db.select(t.table).get()) {
      final j = (r as DataClass).toJson();
      out['${t.col}/${j['uid']}'] = encodeRow(t, j, index);
    }
  }
  return out;
}

/// A phone: SpendSense database + sync state + engine.
class Phone {
  Phone(
    this.server, {
    AppDatabase? db,
    MoneySyncState? state,
    this.photos,
    int Function()? clock,
  }) : db = db ?? AppDatabase(NativeDatabase.memory()),
       state = state ?? MoneySyncState(NativeDatabase.memory()) {
    sync = MoneySync(
      db: this.db,
      state: this.state,
      api: server,
      photos: photos,
      clock: () => DateTime.fromMillisecondsSinceEpoch(
        (clock ?? () => DateTime.now().millisecondsSinceEpoch)(),
      ),
      timeZone: () => 'Asia/Kolkata',
      retryDelay: Duration.zero,
    );
  }

  final FakeMoneyServer server;
  final AppDatabase db;
  final MoneySyncState state;
  final MoneyPhotos? photos;
  late final MoneySync sync;

  Future<void> enable({String account = 'user-1'}) async {
    await sync.load(accountId: account);
    await sync.setEnabled(true);
  }

  Future<void> close() async {
    sync.dispose();
    await db.close();
    await state.close();
  }
}
