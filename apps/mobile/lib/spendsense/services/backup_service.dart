import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;
import 'package:drift/drift.dart';
import 'package:pointycastle/export.dart';

import '../data/db/database.dart';
import '../data/repos/settings_repo.dart';

class BackupException implements Exception {
  final String message;
  BackupException(this.message);
  @override
  String toString() => message;
}

/// Where an encrypted backup blob is stored. Today: a user-chosen local file.
/// A future GoogleDriveBackupTarget can implement the same interface — the
/// blob is already end-to-end encrypted with the user's password.
abstract class BackupTarget {
  Future<void> write(String fileName, Uint8List bytes);
  Future<Uint8List?> read();
}

/// Password-encrypted (PBKDF2-SHA256 + AES-256-GCM) export/import of the
/// whole database. Attachments' image files are not included (paths only).
class BackupService {
  final AppDatabase db;
  final int iterations;
  BackupService(this.db, {this.iterations = 150000});

  static const format = 'spendsense-backup';
  static const version = 1;

  List<TableInfo<Table, dynamic>> get _orderedTables => [
    db.categories,
    db.bankAccounts,
    db.merchants,
    db.merchantAliases,
    db.transactions,
    db.transactionSplits,
    db.khataContacts,
    db.khataEntries,
    db.khataAdjustments,
    db.settlements,
    db.attachments,
    db.budgets,
    db.appSettings,
    db.notificationEvents,
    db.importJobs,
    db.auditLogs,
    db.cardDetails,
    db.balanceSnapshots,
  ];

  Future<Map<String, dynamic>> exportJson() async {
    final tables = <String, dynamic>{};
    for (final t in _orderedTables) {
      final rows = await db.select(t).get();
      tables[t.actualTableName] = rows.map((r) => (r as DataClass).toJson()).toList();
    }
    return {
      'format': format,
      'version': version,
      'schema': kSchemaVersion,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'tables': tables,
    };
  }

  /// Fingerprint of the user's data (row order and this phone's own
  /// settings such as Drive state and app lock are ignored). Two installs
  /// with the same data give the same value; used to tell whether this
  /// phone changed anything since the last sync.
  Future<String> dataHash() async {
    final device = SettingKeys.driveKeys.toSet();
    final sink = StringBuffer();
    for (final t in _orderedTables) {
      final rows = <String>[];
      for (final r in await db.select(t).get()) {
        final j = (r as DataClass).toJson();
        if (t.actualTableName == db.appSettings.actualTableName && device.contains(j['key'])) continue;
        rows.add(jsonEncode(j));
      }
      rows.sort();
      sink
        ..write(t.actualTableName)
        ..write('\n')
        ..writeAll(rows, '\n')
        ..write('\n');
    }
    return crypto.sha256.convert(utf8.encode(sink.toString())).toString();
  }

  Future<Uint8List> exportEncrypted(String password) async {
    if (password.length < 6) throw BackupException('Use a password of at least 6 characters');
    final plain = utf8.encode(jsonEncode(await exportJson()));
    final rnd = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => rnd.nextInt(256)));
    final nonce = Uint8List.fromList(List.generate(12, (_) => rnd.nextInt(256)));
    final key = _deriveKey(password, salt, iterations);
    final cipher = GCMBlockCipher(AESEngine())..init(true, AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)));
    final ct = cipher.process(Uint8List.fromList(plain));
    final envelope = {
      'format': format,
      'version': version,
      'kdf': 'pbkdf2-sha256',
      'iterations': iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(nonce),
      'ciphertext': base64Encode(ct),
    };
    return Uint8List.fromList(utf8.encode(jsonEncode(envelope)));
  }

  Future<Map<String, dynamic>> decrypt(Uint8List bytes, String password) async {
    Map<String, dynamic> env;
    try {
      env = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('Not a SpendSense backup file');
    }
    if (env['format'] != format) throw BackupException('Not a SpendSense backup file');
    final key = _deriveKey(password, base64Decode(env['salt'] as String), env['iterations'] as int);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(false, AEADParameters(KeyParameter(key), 128, base64Decode(env['nonce'] as String), Uint8List(0)));
    try {
      final plain = cipher.process(base64Decode(env['ciphertext'] as String));
      return jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('Wrong password or corrupted backup');
    }
  }

  /// Replaces all local data with the backup, atomically. On any error the
  /// existing data is kept (transaction rollback). Rows from a backup made
  /// before schema v6 get uids; [SettingKeys.syncRestoredFrom] is set to the
  /// backup's exportedAt (epoch ms) so LifeOS sync can tell a restore happened.
  Future<int> restore(Map<String, dynamic> data) async {
    if (data['format'] != format) throw BackupException('Invalid backup');
    if ((data['schema'] as int? ?? 0) > kSchemaVersion) {
      throw BackupException('Backup was made by a newer SpendSense version');
    }
    final tables = data['tables'] as Map<String, dynamic>;
    var count = 0;
    await db.transaction(() async {
      for (final t in _orderedTables.reversed) {
        await db.delete(t).go();
      }
      for (final t in _orderedTables) {
        final rows = (tables[t.actualTableName] as List?) ?? const [];
        for (final r in rows) {
          final row = t.map(_toColumnMap(t, r as Map<String, dynamic>));
          await db.into(t).insert(row as Insertable, mode: InsertMode.insertOrReplace);
          count++;
        }
      }
      await db.ensureUids();
      final exported = DateTime.tryParse(data['exportedAt'] as String? ?? '') ?? DateTime.now();
      await SettingsRepo(db).set(SettingKeys.syncRestoredFrom, '${exported.millisecondsSinceEpoch}');
    });
    return count;
  }

  /// Converts drift's toJson (camelCase keys, DateTime as millis) into a
  /// column map understood by TableInfo.map.
  Map<String, dynamic> _toColumnMap(TableInfo t, Map<String, dynamic> json) {
    final out = <String, dynamic>{};
    for (final c in t.$columns) {
      final camel = _camel(c.name);
      if (c.name == 'uid' && json[camel] == null) {
        // Backup from before schema v6: system categories get their fixed
        // uid now, every other row a new one (db.ensureUids).
        if (t.actualTableName == db.categories.actualTableName && json['isSystem'] == true && json['name'] is String) {
          out[c.name] = systemCategoryUid(json['name'] as String);
        }
        continue;
      }
      if (!json.containsKey(camel)) {
        // Older backup without this column: use the column's default.
        final d = c.defaultValue;
        if (d is Constant) {
          final dv = d.value;
          out[c.name] = dv is bool ? (dv ? 1 : 0) : dv;
        }
        continue;
      }
      var v = json[camel];
      if (v is bool) v = v ? 1 : 0;
      if (c is GeneratedColumn<DateTime> && v is int) {
        v = v ~/ 1000; // drift stores DateTime as unix seconds by default
      }
      out[c.name] = v;
    }
    return out;
  }

  static String _camel(String snake) {
    final parts = snake.split('_');
    return parts.first + parts.skip(1).map((p) => p.isEmpty ? p : p[0].toUpperCase() + p.substring(1)).join();
  }

  static Uint8List _deriveKey(String password, Uint8List salt, int iterations) {
    final kdf = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))..init(Pbkdf2Parameters(salt, iterations, 32));
    return kdf.process(Uint8List.fromList(utf8.encode(password)));
  }
}
