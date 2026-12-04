import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'models.dart';

/// Where Gym records live on the phone. [DriftGymStorage] in the app,
/// [MemoryGymStorage] in widget tests.
abstract class GymStorage {
  Future<List<GymRecord>> loadAll();
  Future<void> putAll(Iterable<GymRecord> records);
  Future<String?> meta(String key);
  Future<void> setMeta(String key, String? value);

  /// Removes every record and setting (another account signed in).
  Future<void> clearAll();
  Future<void> close();
}

/// drift database `lifeos_gym.sqlite` (docs/GYM.md §1). One generic
/// `records` table holds every collection; typed models parse `data`.
/// Plain SQL, so no code generation is needed.
class GymDatabase extends GeneratedDatabase {
  GymDatabase(super.executor);

  static const fileName = 'lifeos_gym.sqlite';

  /// Opens the file in the app's documents folder (lazily, off the UI thread).
  factory GymDatabase.openDefault() => GymDatabase(
    LazyDatabase(() async {
      final dir = await getApplicationDocumentsDirectory();
      return NativeDatabase.createInBackground(
        File(p.join(dir.path, fileName)),
      );
    }),
  );

  @override
  Iterable<TableInfo<Table, Object?>> get allTables => const [];

  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => const [];

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) async {
      await customStatement('''
        CREATE TABLE IF NOT EXISTS records (
          col TEXT NOT NULL,
          id TEXT NOT NULL,
          updated_at INTEGER NOT NULL,
          deleted INTEGER NOT NULL DEFAULT 0,
          data TEXT NOT NULL DEFAULT '{}',
          dirty INTEGER NOT NULL DEFAULT 0,
          PRIMARY KEY (col, id)
        )''');
      await customStatement(
        'CREATE INDEX IF NOT EXISTS records_dirty ON records (dirty)',
      );
      await customStatement('''
        CREATE TABLE IF NOT EXISTS meta (
          key TEXT NOT NULL PRIMARY KEY,
          value TEXT NOT NULL
        )''');
    },
  );
}

class DriftGymStorage implements GymStorage {
  DriftGymStorage(this.db);
  final GymDatabase db;

  @override
  Future<List<GymRecord>> loadAll() async {
    final rows = await db
        .customSelect(
          'SELECT col, id, updated_at, deleted, data, dirty FROM records',
        )
        .get();
    final out = <GymRecord>[];
    for (final r in rows) {
      Map<String, dynamic> data;
      try {
        data = Map<String, dynamic>.from(
          jsonDecode(r.read<String>('data')) as Map,
        );
      } catch (_) {
        data = const {};
      }
      out.add(
        GymRecord(
          col: r.read<String>('col'),
          id: r.read<String>('id'),
          updatedAt: r.read<int>('updated_at'),
          deleted: r.read<int>('deleted') == 1,
          data: data,
          dirty: r.read<int>('dirty'),
        ),
      );
    }
    return out;
  }

  @override
  Future<void> putAll(Iterable<GymRecord> records) async {
    final list = records.toList();
    if (list.isEmpty) return;
    await db.transaction(() async {
      for (final r in list) {
        await db.customStatement(
          'INSERT OR REPLACE INTO records (col, id, updated_at, deleted, data, dirty) '
          'VALUES (?, ?, ?, ?, ?, ?)',
          [
            r.col,
            r.id,
            r.updatedAt,
            r.deleted ? 1 : 0,
            jsonEncode(r.deleted ? const {} : r.data),
            r.dirty,
          ],
        );
      }
    });
  }

  @override
  Future<String?> meta(String key) async {
    final rows = await db
        .customSelect(
          'SELECT value FROM meta WHERE key = ?',
          variables: [Variable.withString(key)],
        )
        .get();
    return rows.isEmpty ? null : rows.first.read<String>('value');
  }

  @override
  Future<void> setMeta(String key, String? value) async {
    if (value == null) {
      await db.customStatement('DELETE FROM meta WHERE key = ?', [key]);
    } else {
      await db.customStatement(
        'INSERT OR REPLACE INTO meta (key, value) VALUES (?, ?)',
        [key, value],
      );
    }
  }

  @override
  Future<void> clearAll() async {
    await db.customStatement('DELETE FROM records');
    await db.customStatement('DELETE FROM meta');
  }

  @override
  Future<void> close() => db.close();
}

/// In-memory storage for tests (no real I/O).
class MemoryGymStorage implements GymStorage {
  final Map<String, GymRecord> rows = {};
  final Map<String, String> metaValues = {};

  @override
  Future<List<GymRecord>> loadAll() async => rows.values.toList();

  @override
  Future<void> putAll(Iterable<GymRecord> records) async {
    for (final r in records) {
      rows[r.key] = r;
    }
  }

  @override
  Future<String?> meta(String key) async => metaValues[key];

  @override
  Future<void> setMeta(String key, String? value) async {
    if (value == null) {
      metaValues.remove(key);
    } else {
      metaValues[key] = value;
    }
  }

  @override
  Future<void> clearAll() async {
    rows.clear();
    metaValues.clear();
  }

  @override
  Future<void> close() async {}
}
