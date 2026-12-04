import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart';

import '../../spendsense/data/db/database.dart';

/// Record collections (docs/MONEY_SYNC.md §3).
class MoneyCol {
  static const category = 'category';
  static const account = 'account';
  static const card = 'card';
  static const snapshot = 'snapshot';
  static const merchant = 'merchant';
  static const alias = 'alias';
  static const contact = 'contact';
  static const txn = 'txn';
  static const split = 'split';
  static const entry = 'entry';
  static const adjustment = 'adjustment';
  static const settlement = 'settlement';
  static const attachment = 'attachment';
  static const budget = 'budget';
  static const device = 'device';

  /// Parents first: rows are written in this order, deleted in reverse.
  static const ordered = [
    category,
    account,
    card,
    snapshot,
    merchant,
    alias,
    contact,
    txn,
    split,
    entry,
    adjustment,
    settlement,
    attachment,
    budget,
  ];

  static int rank(String col) {
    final i = ordered.indexOf(col);
    return i < 0 ? ordered.length : i;
  }
}

/// Attachment `ownerType` → the collection its `ownerId` points into.
const attachmentOwners = {
  'transaction': MoneyCol.txn,
  'khata_entry': MoneyCol.entry,
  'khata_contact': MoneyCol.contact,
};

/// Photo types the server accepts.
const photoMimes = {'image/jpeg', 'image/png', 'image/webp'};

/// How one SpendSense table maps to a record collection.
class MoneyTable {
  MoneyTable(
    this.col,
    this.table, {
    this.fks = const {},
    this.omit = const {},
    this.naturalKey = const [],
  }) : columns = {for (final c in table.$columns) camelCase(c.name): c};

  final String col;
  final TableInfo<Table, dynamic> table;

  /// toJson key holding a parent's int id → the parent's collection.
  final Map<String, String> fks;

  /// toJson keys that never travel.
  final Set<String> omit;

  /// Unique columns (toJson keys) other than id/uid: a pulled row that
  /// clashes with a local row on them takes that row over.
  final List<String> naturalKey;

  /// toJson key → column.
  final Map<String, GeneratedColumn> columns;

  bool get hasUpdatedAt => columns.containsKey('updatedAt');
  GeneratedColumn<int> get idColumn => columns['id']! as GeneratedColumn<int>;
  GeneratedColumn<String> get uidColumn =>
      columns['uid']! as GeneratedColumn<String>;
}

/// The 14 synced tables, keyed by collection.
Map<String, MoneyTable> moneyTables(AppDatabase db) => {
  for (final t in [
    MoneyTable(MoneyCol.category, db.categories, naturalKey: const ['name']),
    MoneyTable(MoneyCol.account, db.bankAccounts),
    MoneyTable(
      MoneyCol.card,
      db.cardDetails,
      fks: const {'accountId': MoneyCol.account},
      naturalKey: const ['accountId'],
    ),
    MoneyTable(
      MoneyCol.snapshot,
      db.balanceSnapshots,
      fks: const {'accountId': MoneyCol.account},
    ),
    MoneyTable(
      MoneyCol.merchant,
      db.merchants,
      fks: const {'categoryId': MoneyCol.category},
      omit: const {'txnCount'},
      naturalKey: const ['normalizedKey'],
    ),
    MoneyTable(
      MoneyCol.alias,
      db.merchantAliases,
      fks: const {'merchantId': MoneyCol.merchant},
      naturalKey: const ['alias'],
    ),
    MoneyTable(MoneyCol.contact, db.khataContacts),
    MoneyTable(
      MoneyCol.txn,
      db.transactions,
      fks: const {
        'accountId': MoneyCol.account,
        'merchantId': MoneyCol.merchant,
        'categoryId': MoneyCol.category,
        'refundOfId': MoneyCol.txn,
        'possibleDuplicateOfId': MoneyCol.txn,
        'reimbursedById': MoneyCol.txn,
      },
    ),
    MoneyTable(
      MoneyCol.split,
      db.transactionSplits,
      fks: const {
        'transactionId': MoneyCol.txn,
        'categoryId': MoneyCol.category,
      },
    ),
    MoneyTable(
      MoneyCol.entry,
      db.khataEntries,
      fks: const {
        'contactId': MoneyCol.contact,
        'linkedTransactionId': MoneyCol.txn,
      },
    ),
    MoneyTable(
      MoneyCol.adjustment,
      db.khataAdjustments,
      fks: const {'contactId': MoneyCol.contact, 'entryId': MoneyCol.entry},
    ),
    MoneyTable(
      MoneyCol.settlement,
      db.settlements,
      fks: const {'contactId': MoneyCol.contact, 'entryId': MoneyCol.entry},
    ),
    // ownerId depends on ownerType (see [attachmentOwners]).
    MoneyTable(MoneyCol.attachment, db.attachments, omit: const {'filePath'}),
    MoneyTable(
      MoneyCol.budget,
      db.budgets,
      fks: const {'categoryId': MoneyCol.category},
      naturalKey: const ['categoryId'],
    ),
  ])
    t.col: t,
};

String camelCase(String snake) {
  final parts = snake.split('_');
  return parts.first +
      parts
          .skip(1)
          .map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1))
          .join();
}

/// int id ⇄ uid of every synced row, per collection.
class MoneyIndex {
  final Map<String, Map<int, String>> _uidById = {};
  final Map<String, Map<String, int>> _idByUid = {};

  String? uidOf(String col, int? id) => id == null ? null : _uidById[col]?[id];
  int? idOf(String col, String? uid) =>
      uid == null ? null : _idByUid[col]?[uid];

  void put(String col, int id, String uid) {
    final old = _uidById[col]?[id];
    if (old != null) _idByUid[col]?.remove(old);
    (_uidById[col] ??= {})[id] = uid;
    (_idByUid[col] ??= {})[uid] = id;
  }

  void remove(String col, int id) {
    final uid = _uidById[col]?.remove(id);
    if (uid != null) _idByUid[col]?.remove(uid);
  }

  static Future<MoneyIndex> load(
    AppDatabase db,
    Map<String, MoneyTable> tables,
  ) async {
    final index = MoneyIndex();
    for (final t in tables.values) {
      final rows = await db
          .customSelect(
            'SELECT id, uid FROM "${t.table.actualTableName}" '
            'WHERE uid IS NOT NULL',
            readsFrom: {t.table},
          )
          .get();
      for (final r in rows) {
        index.put(t.col, r.read<int>('id'), r.read<String>('uid'));
      }
    }
    return index;
  }
}

/// Row (drift toJson) → record data: no int id, parents by uid, no
/// device-only keys. [blob] is added to attachments when given.
Map<String, dynamic> encodeRow(
  MoneyTable t,
  Map<String, dynamic> json,
  MoneyIndex index, {
  Map<String, dynamic>? blob,
}) {
  final out = <String, dynamic>{};
  for (final e in json.entries) {
    if (e.key == 'id' || t.omit.contains(e.key)) continue;
    final parent = t.fks[e.key];
    out[e.key] = parent == null
        ? e.value
        : index.uidOf(parent, (e.value as num?)?.toInt());
  }
  if (t.col == MoneyCol.attachment) {
    final owner = attachmentOwners[json['ownerType']];
    out['ownerId'] = owner == null
        ? null
        : index.uidOf(owner, (json['ownerId'] as num?)?.toInt());
    final mime = json['mimeType'];
    out['mimeType'] = photoMimes.contains(mime) ? mime : 'image/jpeg';
    if (blob != null) out['blob'] = blob;
  }
  return out;
}

/// JSON with sorted keys, so equal data always gives the same text.
String stableJson(Object? value) => jsonEncode(_sorted(value));

Object? _sorted(Object? v) {
  if (v is Map) {
    final keys = v.keys.map((k) => '$k').toList()..sort();
    return {for (final k in keys) k: _sorted(v[k])};
  }
  if (v is List) return [for (final x in v) _sorted(x)];
  return v;
}

/// Hash of a record's content (not its updatedAt).
String recordHash(Map<String, dynamic> data) =>
    crypto.sha1.convert(utf8.encode(stableJson(data))).toString();

/// Hash used for a tombstone.
const deletedHash = 'deleted';

/// INSERT of decoded [values]; returns the new row id.
Future<int> insertValues(
  AppDatabase db,
  MoneyTable t,
  Map<String, Variable> values,
) {
  final cols = values.keys.map((c) => '"$c"').join(', ');
  final marks = List.filled(values.length, '?').join(', ');
  return db.customInsert(
    'INSERT INTO "${t.table.actualTableName}" ($cols) VALUES ($marks)',
    variables: values.values.toList(),
    updates: {t.table},
  );
}

/// UPDATE of one row by int id (never REPLACE: that would fire ON DELETE
/// CASCADE on its children).
Future<void> updateValues(
  AppDatabase db,
  MoneyTable t,
  int id,
  Map<String, Variable> values,
) async {
  if (values.isEmpty) return;
  final sets = values.keys.map((c) => '"$c" = ?').join(', ');
  await db.customUpdate(
    'UPDATE "${t.table.actualTableName}" SET $sets WHERE id = ?',
    variables: [...values.values, Variable<int>(id)],
    updates: {t.table},
    updateKind: UpdateKind.update,
  );
}

/// Why a pulled record could not be written yet.
class ApplyWait implements Exception {
  ApplyWait(this.reason);
  final String reason;
  @override
  String toString() => reason;
}

/// Record data → column values for an UPDATE / INSERT. Parent uids become
/// local ids ([ApplyWait] when a parent is not on this phone yet; a
/// nullable link to a parent known to be deleted becomes null). Keys that
/// are not columns, [MoneyTable.omit] keys, `id` and `uid` are skipped.
Map<String, Variable> decodeData(
  MoneyTable t,
  Map<String, dynamic> data,
  MoneyIndex index, {
  bool Function(String col, String uid)? isDeleted,
  Set<String> keep = const {},
}) {
  final out = <String, Variable>{};
  for (final e in data.entries) {
    final key = e.key;
    if (key == 'id' || key == 'uid' || t.omit.contains(key)) continue;
    if (keep.contains(key)) continue;
    final c = t.columns[key];
    if (c == null) continue;
    var v = e.value;
    String? parent = t.fks[key];
    if (t.col == MoneyCol.attachment && key == 'ownerId') {
      parent = attachmentOwners[data['ownerType']];
      if (parent == null) throw FormatException('ownerType');
    }
    if (parent != null && v != null) {
      if (v is! String) throw FormatException(key);
      final id = index.idOf(parent, v);
      if (id == null) {
        if (c.$nullable && (isDeleted?.call(parent, v) ?? false)) {
          v = null;
        } else {
          throw ApplyWait('$key: $parent not on this phone yet');
        }
      } else {
        v = id;
      }
    }
    if (v == null && !c.$nullable) continue;
    out[c.name] = _variable(c, v);
  }
  return out;
}

Variable _variable(GeneratedColumn c, Object? v) {
  int? asInt(Object? x) => x == null
      ? null
      : x is num
      ? x.toInt()
      : x is bool
      ? (x ? 1 : 0)
      : throw FormatException(c.name);
  switch (c.type) {
    case DriftSqlType.int:
      return Variable<int>(asInt(v));
    case DriftSqlType.string:
      if (v != null && v is! String) throw FormatException(c.name);
      return Variable<String>(v as String?);
    case DriftSqlType.bool:
      return Variable<bool>(
        v == null
            ? null
            : v is bool
            ? v
            : v is num
            ? v != 0
            : throw FormatException(c.name),
      );
    case DriftSqlType.dateTime:
      final ms = asInt(v);
      return Variable<DateTime>(
        ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms),
      );
    default:
      throw FormatException(c.name);
  }
}
