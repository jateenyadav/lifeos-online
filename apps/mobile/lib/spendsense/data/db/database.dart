import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart' show Icons, Colors, Color;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'tables.dart';

export 'tables.dart';

part 'database.g.dart';

const int kSchemaVersion = 5;

@DriftDatabase(
  tables: [
    BankAccounts,
    Categories,
    Merchants,
    MerchantAliases,
    Transactions,
    TransactionSplits,
    KhataContacts,
    KhataEntries,
    KhataAdjustments,
    Settlements,
    Attachments,
    Budgets,
    AppSettings,
    NotificationEvents,
    ImportJobs,
    AuditLogs,
    CardDetails,
    BalanceSnapshots,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Opens the on-device database file (documents/spendsense.sqlite).
  static AppDatabase openDefault() {
    return AppDatabase(
      LazyDatabase(() async {
        final dir = await getApplicationDocumentsDirectory();
        final file = File(p.join(dir.path, 'spendsense.sqlite'));
        return NativeDatabase.createInBackground(file);
      }),
    );
  }

  @override
  int get schemaVersion => kSchemaVersion;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await m.createAll();
      await seedDefaults();
    },
    onUpgrade: (m, from, to) async {
      // v1 -> v2: transaction splits table + merchant notes column.
      if (from < 2) {
        await m.createTable(transactionSplits);
        await m.addColumn(merchants, merchants.notes);
      }
      // v2 -> v3: credit-card details, bank balance snapshots, friend payments.
      if (from < 3) {
        await m.addColumn(transactions, transactions.peerTag);
        await m.addColumn(transactions, transactions.peerSharePaise);
        await m.createTable(cardDetails);
        await m.createTable(balanceSnapshots);
        await m.createIndex(idxBalanceSnapshotAccount);
      }
      // v3 -> v4: new-account confirmation, add-on card owner, auto balance.
      if (from < 4) {
        await m.addColumn(bankAccounts, bankAccounts.needsConfirm);
        await m.addColumn(bankAccounts, bankAccounts.ownerName);
        await m.addColumn(bankAccounts, bankAccounts.followBankBalance);
      }
      // v4 -> v5: opening balance (old khata) and reimbursements.
      if (from < 5) {
        await m.addColumn(khataEntries, khataEntries.isOpening);
        await m.addColumn(transactions, transactions.reimburseTag);
        await m.addColumn(transactions, transactions.reimbursePaise);
        await m.addColumn(transactions, transactions.reimbursedById);
        // Old khata already imported (1.5/1.6) becomes the opening balance, so
        // payments recorded in the app list above it.
        await markOldKhataAsOpening();
      }
    },
    beforeOpen: (details) async {
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );

  /// Old khata imported by 1.5 / 1.6 becomes the opening balance.
  Future<void> markOldKhataAsOpening() => customStatement(
    "UPDATE khata_entries SET is_opening = 1 WHERE note LIKE 'Old khata%' AND linked_transaction_id IS NULL",
  );

  Future<void> seedDefaults() async {
    final existing = await (select(categories)..limit(1)).get();
    if (existing.isNotEmpty) return;
    var order = 0;
    await batch((b) {
      for (final c in defaultCategories) {
        b.insert(
          categories,
          CategoriesCompanion.insert(
            name: c.$1,
            iconCode: c.$2,
            colorValue: c.$3,
            kind: Value(c.$4),
            isSystem: const Value(true),
            sortOrder: Value(order++),
          ),
        );
      }
    });
  }
}

int _c(Color color) => color.toARGB32();

final List<(String, int, int, String)> defaultCategories = [
  ('Groceries', Icons.local_grocery_store.codePoint, _c(Colors.green), 'expense'),
  ('Food & Dining', Icons.restaurant.codePoint, _c(Colors.deepOrange), 'expense'),
  ('Shopping', Icons.shopping_bag.codePoint, _c(Colors.pink), 'expense'),
  ('Transport', Icons.directions_car.codePoint, _c(Colors.blue), 'expense'),
  ('Fuel', Icons.local_gas_station.codePoint, _c(Colors.brown), 'expense'),
  ('Bills & Utilities', Icons.receipt_long.codePoint, _c(Colors.indigo), 'expense'),
  ('Rent', Icons.home.codePoint, _c(Colors.teal), 'expense'),
  ('Health', Icons.local_hospital.codePoint, _c(Colors.red), 'expense'),
  ('Entertainment', Icons.movie.codePoint, _c(Colors.purple), 'expense'),
  ('Travel', Icons.flight.codePoint, _c(Colors.cyan), 'expense'),
  ('Education', Icons.school.codePoint, _c(Colors.amber), 'expense'),
  ('Personal Care', Icons.spa.codePoint, _c(Colors.lime), 'expense'),
  ('EMI & Loans', Icons.account_balance.codePoint, _c(Colors.blueGrey), 'expense'),
  ('Investments', Icons.trending_up.codePoint, _c(Colors.lightGreen), 'expense'),
  ('Gifts & Donations', Icons.card_giftcard.codePoint, _c(Colors.deepPurple), 'expense'),
  ('Fees & Charges', Icons.request_quote.codePoint, _c(Colors.grey), 'expense'),
  ('Other', Icons.category.codePoint, _c(Colors.blueGrey), 'expense'),
  ('Salary', Icons.work.codePoint, _c(Colors.green), 'income'),
  ('Business', Icons.storefront.codePoint, _c(Colors.teal), 'income'),
  ('Interest', Icons.savings.codePoint, _c(Colors.lightBlue), 'income'),
  ('Cashback', Icons.redeem.codePoint, _c(Colors.orange), 'income'),
  ('Other Income', Icons.attach_money.codePoint, _c(Colors.green), 'income'),
];
