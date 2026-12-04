import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:pointycastle/export.dart';

import '../../spendsense/services/backup_service.dart' show BackupException;
import '../../spendsense/services/drive_backup.dart';
import '../data/gym_store.dart';
import '../data/models.dart';

/// Encrypted Drive backup of every Gym record (docs/GYM.md §1):
/// `lifeos-gym-backup.json` in the hidden Drive app folder, through the
/// same Google sign-in and key as Money (SpendSense). The key is Money's
/// extra backup password if the user set one, else Money's automatic key
/// (`spendsense-key.json`, kept in the same app folder), so a new phone
/// restores without typing. Encryption: PBKDF2-SHA256 + AES-256-GCM, like
/// SpendSense's [BackupService].
class GymBackup {
  GymBackup(
    this.store,
    this.money, {
    this.iterations = 150000,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final GymStore store;

  /// SpendSense's Drive service (Drive client, Google auth, keys).
  final DriveBackupService money;
  final int iterations;
  final DateTime Function() _clock;

  static const fileName = 'lifeos-gym-backup.json';
  static const format = 'lifeos-gym-backup';
  static const lastAtKey = 'backup_last_at';
  static const lastFpKey = 'backup_fingerprint';
  static const lastErrorKey = 'backup_last_error';

  bool _running = false;

  Future<DriveBackupStatus> status() => money.status();

  DriveAppDataClient get _drive => money.drive;

  Future<void> _useAccount() async {
    if (_drive.email != null) return;
    final st = await money.status();
    if (st.email != null && st.email!.isNotEmpty) _drive.email = st.email;
  }

  /// Interactive Google sign-in for Drive (same as Money's "Connect").
  Future<String?> connect() => money.connect();

  /// Changes since the last backup? (count + newest change time).
  String fingerprint() {
    var newest = 0;
    var n = 0;
    for (final r in store.everything) {
      n++;
      if (r.updatedAt > newest) newest = r.updatedAt;
    }
    return '$n:$newest';
  }

  Future<DateTime?> lastBackupAt() async =>
      DateTime.tryParse(await store.meta(lastAtKey) ?? '');

  Future<String?> lastError() async {
    final e = await store.meta(lastErrorKey);
    return e == null || e.isEmpty ? null : e;
  }

  Future<String> _key() async {
    final custom = await money.secrets.read(DriveBackupService.passwordKey);
    if (custom != null && custom.isNotEmpty) return custom;
    final k = await money.autoKey();
    if (k == null || k.isEmpty) {
      throw BackupException('Could not prepare the backup key');
    }
    return k;
  }

  Future<List<String>> _candidateKeys() async {
    final out = <String>[];
    void add(String? k) {
      if (k != null && k.isNotEmpty && !out.contains(k)) out.add(k);
    }

    add(await money.secrets.read(DriveBackupService.passwordKey));
    add(await money.secrets.read(DriveBackupService.autoKeyKey));
    try {
      add(await money.autoKey(create: false));
    } catch (_) {}
    return out;
  }

  // ------------------------------------------------------------ crypto

  static Uint8List _derive(String password, Uint8List salt, int iterations) {
    final kdf = PBKDF2KeyDerivator(HMac(SHA256Digest(), 64))
      ..init(Pbkdf2Parameters(salt, iterations, 32));
    return kdf.process(Uint8List.fromList(utf8.encode(password)));
  }

  Future<Uint8List> _deriveKey(String pw, Uint8List salt, int it) => it > 20000
      ? Isolate.run(() => _derive(pw, salt, it))
      : Future.value(_derive(pw, salt, it));

  Future<Uint8List> encrypt(Map<String, dynamic> json, String password) async {
    final rnd = Random.secure();
    final salt = Uint8List.fromList(List.generate(16, (_) => rnd.nextInt(256)));
    final nonce = Uint8List.fromList(
      List.generate(12, (_) => rnd.nextInt(256)),
    );
    final key = await _deriveKey(password, salt, iterations);
    final cipher = GCMBlockCipher(AESEngine())
      ..init(true, AEADParameters(KeyParameter(key), 128, nonce, Uint8List(0)));
    final ct = cipher.process(
      Uint8List.fromList(utf8.encode(jsonEncode(json))),
    );
    return Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'format': format,
          'version': 1,
          'kdf': 'pbkdf2-sha256',
          'iterations': iterations,
          'salt': base64Encode(salt),
          'nonce': base64Encode(nonce),
          'ciphertext': base64Encode(ct),
        }),
      ),
    );
  }

  Future<Map<String, dynamic>> decrypt(Uint8List bytes, String password) async {
    Map<String, dynamic> env;
    try {
      env = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('Not a Gym backup');
    }
    if (env['format'] != format) throw BackupException('Not a Gym backup');
    final key = await _deriveKey(
      password,
      base64Decode(env['salt'] as String),
      env['iterations'] as int,
    );
    final cipher = GCMBlockCipher(AESEngine())
      ..init(
        false,
        AEADParameters(
          KeyParameter(key),
          128,
          base64Decode(env['nonce'] as String),
          Uint8List(0),
        ),
      );
    try {
      final plain = cipher.process(base64Decode(env['ciphertext'] as String));
      return jsonDecode(utf8.decode(plain)) as Map<String, dynamic>;
    } catch (_) {
      throw BackupException('Wrong key or damaged backup');
    }
  }

  Map<String, dynamic> exportJson() => {
    'format': 'lifeos-gym-records',
    'version': 1,
    'exportedAt': _clock().toUtc().toIso8601String(),
    'records': [for (final r in store.everything) r.toEnvelope()],
  };

  // ------------------------------------------------------------ drive

  Future<List<DriveFile>> _files() async {
    await _useAccount();
    return (await _drive.list()).where((f) => f.name == fileName).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Uploads a fresh backup and removes the older copies.
  Future<DateTime> backupNow() async {
    if (_running) throw DriveException('A Gym backup is already running');
    _running = true;
    try {
      await _useAccount();
      final fp = fingerprint();
      final bytes = await encrypt(exportJson(), await _key());
      final old = await _files();
      await _drive.upload(fileName, bytes, properties: {'app': 'lifeos-gym'});
      for (final f in old) {
        try {
          await _drive.delete(f.id);
        } catch (_) {
          // Retried next time.
        }
      }
      final now = _clock();
      await store.setMeta(lastAtKey, now.toIso8601String());
      await store.setMeta(lastFpKey, fp);
      await store.setMeta(lastErrorKey, null);
      return now;
    } catch (e) {
      await store.setMeta(lastErrorKey, '$e');
      rethrow;
    } finally {
      _running = false;
    }
  }

  /// Quiet backup (app going to the background): only when Drive is
  /// connected and something changed. Never shows Google UI.
  Future<bool> backupIfChanged() async {
    try {
      if (!(await money.status()).connected) return false;
      if (await store.meta(lastFpKey) == fingerprint()) return false;
      await backupNow();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Merges the Drive backup into this phone by last-write-wins. Records
  /// that change here are queued for the server too. Returns how many
  /// changed; null when there is no backup.
  Future<int?> restore() async {
    final files = await _files();
    if (files.isEmpty) return null;
    final bytes = await _drive.download(files.first.id);
    Map<String, dynamic>? data;
    for (final k in await _candidateKeys()) {
      try {
        data = await decrypt(bytes, k);
        break;
      } on BackupException {
        // Next key.
      }
    }
    if (data == null) {
      throw BackupException(
        'This Gym backup was locked with a key this phone does not have. '
        'Restore Money from Drive first, then try again.',
      );
    }
    final records = [
      for (final raw in data['records'] as List? ?? const [])
        ?GymRecord.fromEnvelope(raw),
    ];
    return store.applyRemote(records, markDirty: true);
  }
}
