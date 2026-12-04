import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Overridden in main.dart with [MoneySyncState.openDefault].
final moneySyncStateProvider = Provider<MoneySyncState>(
  (ref) => throw UnimplementedError('moneySyncStateProvider'),
);

/// What this phone and the server agreed on for one record, plus a change
/// waiting to be sent.
class SyncEntry {
  SyncEntry(this.col, this.uid);
  final String col;
  final String uid;

  /// Hash of the local row as last agreed with the server (null = never).
  String? hash;

  /// updatedAt of the agreed version.
  int at = 0;

  /// The agreed version is a tombstone.
  bool deleted = false;

  /// A detected change not sent yet (hash, updatedAt, tombstone).
  String? pendHash;
  int? pendAt;
  bool pendDeleted = false;

  /// The server refused this version (hash) with [error]; not resent until
  /// the row changes again.
  String? parkedHash;
  String? error;

  String get key => '$col/$uid';
  bool get dirty => pendHash != null;
}

/// A pulled record that could not be written yet (parent missing, ...).
class InboxItem {
  InboxItem(this.envelope, this.reason);
  final Map<String, dynamic> envelope;
  final String reason;
  String get col => envelope['col'] as String;
  String get uid => envelope['id'] as String;
  String get key => '$col/$uid';
}

/// Photo bookkeeping per attachment uid.
class PhotoState {
  PhotoState(this.uid);
  final String uid;

  /// File signature (size + modified time) the prepared bytes belong to.
  String? sig;

  /// sha256 + size of the prepared (shrunk) bytes.
  String? sha;
  int? bytes;

  /// The `blob` of the server's copy of the record (JSON), if any.
  String? known;

  /// sha256 the server has the bytes for.
  String? uploaded;
  String? error;
}

/// `lifeos_money_sync.sqlite`: Money sync bookkeeping. A separate file
/// that is never part of a SpendSense backup (docs/MONEY_SYNC.md §5).
class MoneySyncState extends GeneratedDatabase {
  MoneySyncState(super.e);

  static MoneySyncState openDefault() => MoneySyncState(
    LazyDatabase(() async {
      final dir = await getApplicationSupportDirectory();
      return NativeDatabase.createInBackground(
        File(p.join(dir.path, 'lifeos_money_sync.sqlite')),
      );
    }),
  );

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  int get schemaVersion => 1;

  static const _ddl = [
    'CREATE TABLE IF NOT EXISTS rec (col TEXT NOT NULL, uid TEXT NOT NULL, '
        'hash TEXT, at INTEGER NOT NULL DEFAULT 0, deleted INTEGER NOT NULL DEFAULT 0, '
        'pend_hash TEXT, pend_at INTEGER, pend_deleted INTEGER NOT NULL DEFAULT 0, '
        'parked_hash TEXT, error TEXT, PRIMARY KEY (col, uid))',
    'CREATE TABLE IF NOT EXISTS meta (k TEXT PRIMARY KEY, v TEXT NOT NULL)',
    'CREATE TABLE IF NOT EXISTS inbox (col TEXT NOT NULL, uid TEXT NOT NULL, '
        'env TEXT NOT NULL, reason TEXT, PRIMARY KEY (col, uid))',
    'CREATE TABLE IF NOT EXISTS photo (uid TEXT PRIMARY KEY, sig TEXT, sha TEXT, '
        'bytes INTEGER, known TEXT, uploaded TEXT, error TEXT)',
  ];

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      for (final s in _ddl) {
        await customStatement(s);
      }
    },
    beforeOpen: (_) async {
      for (final s in _ddl) {
        await customStatement(s);
      }
    },
  );

  // ------------------------------------------------------------- meta

  Future<String?> meta(String key) async {
    final r = await customSelect(
      'SELECT v FROM meta WHERE k = ?',
      variables: [Variable<String>(key)],
    ).getSingleOrNull();
    return r?.read<String>('v');
  }

  Future<void> setMeta(String key, String? value) => value == null
      ? customStatement('DELETE FROM meta WHERE k = ?', [key])
      : customStatement(
          'INSERT INTO meta (k, v) VALUES (?, ?) '
          'ON CONFLICT(k) DO UPDATE SET v = excluded.v',
          [key, value],
        );

  // ---------------------------------------------------------- records

  Future<Map<String, SyncEntry>> loadEntries() async {
    final rows = await customSelect('SELECT * FROM rec').get();
    return {
      for (final r in rows)
        '${r.read<String>('col')}/${r.read<String>('uid')}':
            SyncEntry(r.read<String>('col'), r.read<String>('uid'))
              ..hash = r.read<String?>('hash')
              ..at = r.read<int>('at')
              ..deleted = r.read<int>('deleted') == 1
              ..pendHash = r.read<String?>('pend_hash')
              ..pendAt = r.read<int?>('pend_at')
              ..pendDeleted = r.read<int>('pend_deleted') == 1
              ..parkedHash = r.read<String?>('parked_hash')
              ..error = r.read<String?>('error'),
    };
  }

  Future<void> saveEntries(Iterable<SyncEntry> entries) async {
    final list = entries.toList();
    if (list.isEmpty) return;
    await batch((b) {
      for (final e in list) {
        b.customStatement(
          'INSERT OR REPLACE INTO rec (col, uid, hash, at, deleted, pend_hash, '
          'pend_at, pend_deleted, parked_hash, error) '
          'VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)',
          [
            e.col,
            e.uid,
            e.hash,
            e.at,
            e.deleted ? 1 : 0,
            e.pendHash,
            e.pendAt,
            e.pendDeleted ? 1 : 0,
            e.parkedHash,
            e.error,
          ],
        );
      }
    });
  }

  Future<void> deleteEntries(Iterable<SyncEntry> entries) async {
    final list = entries.toList();
    if (list.isEmpty) return;
    await batch((b) {
      for (final e in list) {
        b.customStatement('DELETE FROM rec WHERE col = ? AND uid = ?', [
          e.col,
          e.uid,
        ]);
      }
    });
  }

  // ------------------------------------------------------------ inbox

  Future<List<InboxItem>> loadInbox() async {
    final rows = await customSelect('SELECT env, reason FROM inbox').get();
    return [
      for (final r in rows)
        InboxItem(
          Map<String, dynamic>.from(jsonDecode(r.read<String>('env')) as Map),
          r.read<String?>('reason') ?? '',
        ),
    ];
  }

  Future<void> putInbox(Iterable<InboxItem> items) async {
    final list = items.toList();
    if (list.isEmpty) return;
    await batch((b) {
      for (final i in list) {
        b.customStatement(
          'INSERT OR REPLACE INTO inbox (col, uid, env, reason) VALUES (?, ?, ?, ?)',
          [i.col, i.uid, jsonEncode(i.envelope), i.reason],
        );
      }
    });
  }

  Future<void> removeInbox(Iterable<String> keys) async {
    final list = keys.toList();
    if (list.isEmpty) return;
    await batch((b) {
      for (final k in list) {
        final i = k.indexOf('/');
        b.customStatement('DELETE FROM inbox WHERE col = ? AND uid = ?', [
          k.substring(0, i),
          k.substring(i + 1),
        ]);
      }
    });
  }

  Future<int> inboxCount() async {
    final r = await customSelect('SELECT COUNT(*) AS n FROM inbox').getSingle();
    return r.read<int>('n');
  }

  // ----------------------------------------------------------- photos

  Future<Map<String, PhotoState>> loadPhotos() async {
    final rows = await customSelect('SELECT * FROM photo').get();
    return {
      for (final r in rows)
        r.read<String>('uid'): PhotoState(r.read<String>('uid'))
          ..sig = r.read<String?>('sig')
          ..sha = r.read<String?>('sha')
          ..bytes = r.read<int?>('bytes')
          ..known = r.read<String?>('known')
          ..uploaded = r.read<String?>('uploaded')
          ..error = r.read<String?>('error'),
    };
  }

  Future<void> savePhotos(Iterable<PhotoState> photos) async {
    final list = photos.toList();
    if (list.isEmpty) return;
    await batch((b) {
      for (final s in list) {
        b.customStatement(
          'INSERT OR REPLACE INTO photo (uid, sig, sha, bytes, known, uploaded, error) '
          'VALUES (?, ?, ?, ?, ?, ?, ?)',
          [s.uid, s.sig, s.sha, s.bytes, s.known, s.uploaded, s.error],
        );
      }
    });
  }

  /// Forgets everything about the server (records, inbox, photos, cursor).
  /// [keepSwitches] keeps the on/off and photos switches and the account.
  Future<void> reset({bool keepSwitches = true}) async {
    await transaction(() async {
      await customStatement('DELETE FROM rec');
      await customStatement('DELETE FROM inbox');
      await customStatement('DELETE FROM photo');
      if (keepSwitches) {
        await customStatement(
          "DELETE FROM meta WHERE k NOT IN ('enabled', 'photos', 'user_id')",
        );
      } else {
        await customStatement('DELETE FROM meta');
      }
    });
  }
}
