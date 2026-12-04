import 'package:drift/drift.dart';

import 'uid.dart';

// Money columns are integer paise. Enum columns store Enum.name.

@DataClassName('BankAccount')
@TableIndex(name: 'ux_bank_accounts_uid', columns: {#uid}, unique: true)
class BankAccounts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get bankName => text().withLength(min: 1, max: 80)();
  TextColumn get nickname => text().withLength(min: 1, max: 80)();
  TextColumn get suffix => text().nullable().withLength(max: 6)();
  TextColumn get accountType => text()();
  IntColumn get openingBalancePaise => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  IntColumn get colorValue => integer().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  // Added in schema v4.
  /// Found automatically from a bank message; the user has not confirmed it yet.
  BoolColumn get needsConfirm => boolean().withDefault(const Constant(false))();

  /// Add-on / someone else's card or account: spends on it are owed to this person.
  TextColumn get ownerName => text().nullable()();

  /// Keep the app balance equal to the balance in the bank's SMS.
  BoolColumn get followBankBalance => boolean().withDefault(const Constant(true))();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('Category')
@TableIndex(name: 'ux_categories_uid', columns: {#uid}, unique: true)
class Categories extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().unique()();
  IntColumn get iconCode => integer()();
  IntColumn get colorValue => integer()();
  TextColumn get kind => text().withDefault(const Constant('expense'))(); // expense|income
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();
  IntColumn get sortOrder => integer().withDefault(const Constant(0))();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('Merchant')
@TableIndex(name: 'ux_merchants_uid', columns: {#uid}, unique: true)
class Merchants extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get displayName => text()();
  TextColumn get normalizedKey => text().unique()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id, onDelete: KeyAction.setNull)();
  TextColumn get upiId => text().nullable()();
  // Added in schema v2.
  TextColumn get notes => text().nullable()();
  IntColumn get txnCount => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('MerchantAlias')
@TableIndex(name: 'ux_merchant_aliases_uid', columns: {#uid}, unique: true)
class MerchantAliases extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get merchantId => integer().references(Merchants, #id, onDelete: KeyAction.cascade)();
  TextColumn get alias => text().unique()();
  TextColumn get source => text().withDefault(const Constant('auto'))(); // auto|user

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('TxnRow')
@TableIndex(name: 'idx_txn_occurred', columns: {#occurredAt})
@TableIndex(name: 'idx_txn_account', columns: {#accountId})
@TableIndex(name: 'idx_txn_reference', columns: {#reference})
@TableIndex(name: 'idx_txn_merchant', columns: {#merchantId})
@TableIndex(name: 'idx_txn_category', columns: {#categoryId})
@TableIndex(name: 'ux_transactions_uid', columns: {#uid}, unique: true)
class Transactions extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().nullable().references(BankAccounts, #id, onDelete: KeyAction.restrict)();
  IntColumn get amountPaise => integer().check(amountPaise.isBiggerThanValue(0))();
  TextColumn get direction => text()();
  TextColumn get channel => text().withDefault(const Constant('other'))();
  TextColumn get status => text().withDefault(const Constant('cleared'))();
  TextColumn get source => text()();
  DateTimeColumn get occurredAt => dateTime()();
  IntColumn get merchantId => integer().nullable().references(Merchants, #id, onDelete: KeyAction.setNull)();
  TextColumn get merchantRaw => text().nullable()();
  IntColumn get categoryId => integer().nullable().references(Categories, #id, onDelete: KeyAction.setNull)();
  TextColumn get upiId => text().nullable()();
  TextColumn get reference => text().nullable()();
  TextColumn get accountSuffix => text().nullable()();
  TextColumn get counterpartySuffix => text().nullable()();
  TextColumn get bankName => text().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get confidence => integer().withDefault(const Constant(100))();
  BoolColumn get needsReview => boolean().withDefault(const Constant(false))();
  TextColumn get reviewReason => text().nullable()();
  BoolColumn get isVerified => boolean().withDefault(const Constant(false))();
  BoolColumn get isTransfer => boolean().withDefault(const Constant(false))();
  TextColumn get transferGroupId => text().nullable()();
  BoolColumn get isRefund => boolean().withDefault(const Constant(false))();
  IntColumn get refundOfId => integer().nullable()();
  IntColumn get possibleDuplicateOfId => integer().nullable()();
  BoolColumn get hasSmsSource => boolean().withDefault(const Constant(false))();
  BoolColumn get hasNotificationSource => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  // Added in schema v3: money sent to / received from a person.
  // peerTag: lent|repaid|split|borrowed|got_back|personal (null = not answered yet).
  TextColumn get peerTag => text().nullable()();

  /// Part of the amount that belongs to someone else (lent, split share,
  /// repayment). Excluded from income/expense totals.
  IntColumn get peerSharePaise => integer().withDefault(const Constant(0))();

  // Added in schema v5: money I will get back (office, insurance...).
  // reimburseTag: claim (I paid, will get it back) | received (the money that came back).
  TextColumn get reimburseTag => text().nullable()();

  /// claim: part still expected or covered; received: part that paid claims.
  /// Excluded from income/expense totals (the extra over the claims stays income).
  IntColumn get reimbursePaise => integer().withDefault(const Constant(0))();

  /// claim: id of the incoming payment that paid it back (null = still waiting).
  IntColumn get reimbursedById => integer().nullable()();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

/// Added in schema v3. Credit-card settings + latest bill, one row per card account.
@DataClassName('CardDetail')
@TableIndex(name: 'ux_card_details_uid', columns: {#uid}, unique: true)
class CardDetails extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().unique().references(BankAccounts, #id, onDelete: KeyAction.cascade)();
  IntColumn get creditLimitPaise => integer().nullable()();
  IntColumn get statementDay => integer().nullable()(); // 1..28
  IntColumn get dueDay => integer().nullable()(); // 1..31
  IntColumn get lastStatementPaise => integer().nullable()();
  IntColumn get lastMinDuePaise => integer().nullable()();
  DateTimeColumn get lastStatementAt => dateTime().nullable()();
  DateTimeColumn get lastDueDate => dateTime().nullable()();
  DateTimeColumn get billPaidAt => dateTime().nullable()();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

/// Added in schema v3. Balances reported by the bank (SMS "Avl Bal" / "Avl Lmt").
@DataClassName('BalanceSnapshot')
@TableIndex(name: 'idx_balance_snapshot_account', columns: {#accountId, #at})
@TableIndex(name: 'ux_balance_snapshots_uid', columns: {#uid}, unique: true)
class BalanceSnapshots extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get accountId => integer().references(BankAccounts, #id, onDelete: KeyAction.cascade)();
  IntColumn get balancePaise => integer()();
  TextColumn get kind => text().withDefault(const Constant('balance'))(); // balance|available_limit
  DateTimeColumn get at => dateTime()();
  TextColumn get source => text().withDefault(const Constant('sms'))();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

/// Added in schema v2. Category breakdown of a single transaction.
@DataClassName('TxnSplit')
@TableIndex(name: 'ux_transaction_splits_uid', columns: {#uid}, unique: true)
class TransactionSplits extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get transactionId => integer().references(Transactions, #id, onDelete: KeyAction.cascade)();
  IntColumn get categoryId => integer().nullable().references(Categories, #id, onDelete: KeyAction.setNull)();
  IntColumn get amountPaise => integer().check(amountPaise.isBiggerThanValue(0))();
  TextColumn get note => text().nullable()();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('KhataContact')
@TableIndex(name: 'ux_khata_contacts_uid', columns: {#uid}, unique: true)
class KhataContacts extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get name => text().withLength(min: 1, max: 80)();
  TextColumn get phone => text().nullable()();
  TextColumn get note => text().nullable()();
  BoolColumn get isArchived => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('KhataEntry')
@TableIndex(name: 'idx_khata_entry_contact', columns: {#contactId})
@TableIndex(name: 'ux_khata_entries_uid', columns: {#uid}, unique: true)
class KhataEntries extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contactId => integer().references(KhataContacts, #id, onDelete: KeyAction.cascade)();
  TextColumn get direction => text()(); // gave|got
  IntColumn get amountPaise => integer().check(amountPaise.isBiggerThanValue(0))();
  DateTimeColumn get occurredAt => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();
  TextColumn get note => text().nullable()();
  IntColumn get linkedTransactionId =>
      integer().nullable().references(Transactions, #id, onDelete: KeyAction.setNull)();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  /// Added in schema v5: old khata brought in at the start (opening balance).
  /// Always listed before everything recorded in the app, whatever its date.
  BoolColumn get isOpening => boolean().withDefault(const Constant(false))();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('KhataAdjustment')
@TableIndex(name: 'idx_khata_adj_contact', columns: {#contactId})
@TableIndex(name: 'ux_khata_adjustments_uid', columns: {#uid}, unique: true)
class KhataAdjustments extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contactId => integer().references(KhataContacts, #id, onDelete: KeyAction.cascade)();
  IntColumn get entryId => integer().nullable().references(KhataEntries, #id, onDelete: KeyAction.setNull)();
  TextColumn get type => text()();
  TextColumn get label => text().nullable()();
  IntColumn get deltaPaise => integer()();
  TextColumn get note => text().nullable()();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get reversedAt => dateTime().nullable()();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('Settlement')
@TableIndex(name: 'ux_settlements_uid', columns: {#uid}, unique: true)
class Settlements extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get contactId => integer().references(KhataContacts, #id, onDelete: KeyAction.cascade)();
  IntColumn get entryId => integer().nullable().references(KhataEntries, #id, onDelete: KeyAction.setNull)();
  IntColumn get amountPaise => integer()();
  TextColumn get direction => text()();
  IntColumn get balanceBeforePaise => integer()();
  IntColumn get balanceAfterPaise => integer()();
  DateTimeColumn get settledAt => dateTime()();
  TextColumn get note => text().nullable()();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('Attachment')
@TableIndex(name: 'idx_attachment_owner', columns: {#ownerType, #ownerId})
@TableIndex(name: 'ux_attachments_uid', columns: {#uid}, unique: true)
class Attachments extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get ownerType => text()(); // transaction|khata_entry
  IntColumn get ownerId => integer()();
  TextColumn get filePath => text()();
  TextColumn get mimeType => text().withDefault(const Constant('image/jpeg'))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('Budget')
@TableIndex(name: 'ux_budgets_uid', columns: {#uid}, unique: true)
class Budgets extends Table {
  IntColumn get id => integer().autoIncrement()();
  IntColumn get categoryId => integer().nullable().unique().references(Categories, #id, onDelete: KeyAction.cascade)();
  IntColumn get monthlyLimitPaise => integer().check(monthlyLimitPaise.isBiggerThanValue(0))();
  BoolColumn get isActive => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();

  /// Added in schema v6: stable id that survives restores (see uid.dart).
  TextColumn get uid => text().nullable().clientDefault(newUid)();
}

@DataClassName('AppSetting')
class AppSettings extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();
  @override
  Set<Column> get primaryKey => {key};
}

@DataClassName('NotificationEvent')
class NotificationEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get source => text()(); // sms|notification
  TextColumn get sender => text()();
  DateTimeColumn get receivedAt => dateTime()();
  TextColumn get contentHash => text().unique()();
  TextColumn get status => text()(); // imported|merged|duplicate|ignored|review|failed
  IntColumn get transactionId => integer().nullable().references(Transactions, #id, onDelete: KeyAction.setNull)();
  TextColumn get reason => text().nullable()();
  // Body is kept on-device only for unparsed/review items so the user can
  // inspect them; it is never logged or transmitted.
  TextColumn get body => text().nullable()();
}

@DataClassName('ImportJob')
class ImportJobs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get type => text()(); // sms_history|screenshot|statement|backup
  TextColumn get status => text()(); // running|done|failed
  DateTimeColumn get startedAt => dateTime()();
  DateTimeColumn get finishedAt => dateTime().nullable()();
  IntColumn get totalItems => integer().withDefault(const Constant(0))();
  IntColumn get imported => integer().withDefault(const Constant(0))();
  IntColumn get duplicates => integer().withDefault(const Constant(0))();
  IntColumn get ignored => integer().withDefault(const Constant(0))();
  IntColumn get failed => integer().withDefault(const Constant(0))();
  TextColumn get error => text().nullable()();
}

@DataClassName('AuditLog')
@TableIndex(name: 'idx_audit_entity', columns: {#entityType, #entityId})
class AuditLogs extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get entityType => text()();
  IntColumn get entityId => integer()();
  TextColumn get action => text()();
  TextColumn get beforeJson => text().nullable()();
  TextColumn get afterJson => text().nullable()();
  DateTimeColumn get at => dateTime().withDefault(currentDateAndTime)();
}
