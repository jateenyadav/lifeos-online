import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:google_sign_in_platform_interface/google_sign_in_platform_interface.dart';
import 'package:http/http.dart' as http;

import '../core/host_app.dart';
import '../data/db/database.dart';
import '../data/repos/settings_repo.dart';
import 'backup_service.dart';

/// Google Drive backup into the hidden per-app "appDataFolder" (the same
/// mechanism WhatsApp uses). Only the `drive.appdata` scope is requested, so
/// SpendSense can never see the user's other Drive files, and other apps can
/// never see SpendSense's backups. Every blob is encrypted on the phone
/// (PBKDF2 + AES-256-GCM, see [BackupService]) before it leaves the device.
const kDriveScopes = ['https://www.googleapis.com/auth/drive.appdata'];
const kDriveKeepBackups = 5;

class DriveAuthException implements Exception {
  final String message;

  /// Google rejected the app itself (no Android OAuth client for this package + SHA-1).
  final bool isSetupMissing;
  DriveAuthException(this.message, {this.isSetupMissing = false});
  @override
  String toString() => message;
}

class DriveException implements Exception {
  final String message;
  DriveException(this.message);
  @override
  String toString() => message;
}

/// Supplies OAuth access tokens for the Drive appdata scope.
abstract class DriveAuth {
  /// Returns a token. When [interactive] is false, returns null instead of
  /// showing any Google UI. With [email], the token is for that Google
  /// account; without it Google picks (or asks for) the account.
  Future<String?> accessToken({bool interactive = false, String? email});

  /// Drops a token the server rejected so the next call fetches a fresh one.
  Future<void> invalidate(String token);

  /// Revokes the app's Drive access.
  Future<void> disconnect();

  /// Shows the phone's list of Google accounts (with "Add account") and
  /// returns the e-mail picked, or null if cancelled / not available.
  Future<String?> chooseAccount();
}

class GoogleDriveAuth implements DriveAuth {
  /// The Google plugin may be initialised only once per app. A host that
  /// also uses Google sign-in (LifeOS) points this at its own initialiser.
  static Future<void> Function() initializer = () => GoogleSignIn.instance.initialize();
  static Future<void>? _init;
  Future<void> _ensureInit() => _init ??= initializer();

  static const _native = MethodChannel('spendsense/native');

  @override
  Future<String?> accessToken({bool interactive = false, String? email}) async {
    await _ensureInit();
    try {
      if (email != null && email.isNotEmpty) {
        // Ask for this exact account (used after "Change Google account").
        final t = await GoogleSignInPlatform.instance.clientAuthorizationTokensForScopes(
          ClientAuthorizationTokensForScopesParameters(
            request: AuthorizationRequestDetails(
              scopes: kDriveScopes,
              userId: null,
              email: email,
              promptIfUnauthorized: interactive,
            ),
          ),
        );
        return t?.accessToken;
      }
      final client = GoogleSignIn.instance.authorizationClient;
      final authz = interactive
          ? await client.authorizeScopes(kDriveScopes)
          : await client.authorizationForScopes(kDriveScopes);
      return authz?.accessToken;
    } on GoogleSignInException catch (e) {
      final err = driveAuthError(e.code, e.description, interactive: interactive);
      if (err == null) return null;
      throw err;
    }
  }

  /// Maps Google's errors to plain messages; null means "silently not signed in".
  static DriveAuthException? driveAuthError(GoogleSignInExceptionCode code, String? desc, {required bool interactive}) {
    final d = (desc ?? '').toLowerCase();
    final cancelled = code == GoogleSignInExceptionCode.canceled || d.contains('cancel') || d.contains(': 16');
    final misconfigured =
        code == GoogleSignInExceptionCode.clientConfigurationError ||
        d.contains('developer_error') ||
        d.contains(': 10:');
    if (misconfigured) {
      return DriveAuthException(
        'Google Drive is not set up for this build yet (OAuth client missing). See README → Google Drive backup.',
        isSetupMissing: true,
      );
    }
    if (cancelled) return interactive ? DriveAuthException('Google sign-in was cancelled') : null;
    return DriveAuthException('Google sign-in failed: ${desc ?? code.name}');
  }

  @override
  Future<void> invalidate(String token) async {
    await _ensureInit();
    await GoogleSignIn.instance.authorizationClient.clearAuthorizationToken(accessToken: token);
  }

  @override
  Future<void> disconnect() async {
    await _ensureInit();
    await GoogleSignIn.instance.disconnect();
  }

  @override
  Future<String?> chooseAccount() async {
    try {
      final email = await _native.invokeMethod<String>('chooseGoogleAccount');
      return (email == null || email.isEmpty) ? null : email;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

class DriveFile {
  final String id;
  final String name;
  final int size;
  final DateTime createdAt;

  /// Which app made it ('spendsense' / 'lifeos'); null for older backups.
  final String? app;

  /// Random id of the install that made it; null for older backups.
  final String? device;

  /// Fingerprint of the data inside (see [BackupService.dataHash]).
  final String? hash;
  const DriveFile({
    required this.id,
    required this.name,
    required this.size,
    required this.createdAt,
    this.app,
    this.device,
    this.hash,
  });

  factory DriveFile.fromJson(Map<String, dynamic> j) {
    final p = (j['appProperties'] as Map?)?.cast<String, dynamic>() ?? const {};
    return DriveFile(
      id: j['id'] as String,
      name: j['name'] as String? ?? '',
      size: int.tryParse('${j['size'] ?? 0}') ?? 0,
      createdAt: DateTime.tryParse('${j['createdTime'] ?? ''}')?.toLocal() ?? DateTime.fromMillisecondsSinceEpoch(0),
      app: p['app'] as String?,
      device: p['device'] as String?,
      hash: p['hash'] as String?,
    );
  }

  /// "SpendSense" / "LifeOS".
  String get appLabel => HostApp.labelFor(app);
}

/// Minimal Drive v3 REST client for the appDataFolder space.
class DriveAppDataClient {
  final DriveAuth auth;
  final http.Client http_;

  /// Google account to use; null lets Google pick (first connect).
  String? email;
  DriveAppDataClient(this.auth, [http.Client? client]) : http_ = client ?? http.Client();

  static const _api = 'https://www.googleapis.com/drive/v3';
  static const _upload = 'https://www.googleapis.com/upload/drive/v3';

  /// Runs [send] with a bearer token; on 401 drops the token and retries once.
  Future<http.Response> _authed(
    Future<http.Response> Function(Map<String, String> headers) send, {
    bool interactive = false,
  }) async {
    for (var attempt = 0; attempt < 2; attempt++) {
      final token = await auth.accessToken(interactive: interactive, email: email);
      if (token == null) throw DriveAuthException('Connect your Google account again');
      final res = await send({'Authorization': 'Bearer $token'});
      if (res.statusCode == 401 && attempt == 0) {
        await auth.invalidate(token);
        continue;
      }
      if (res.statusCode == 401 || res.statusCode == 403) {
        throw DriveAuthException('Google Drive refused access (${res.statusCode})');
      }
      if (res.statusCode >= 400) {
        throw DriveException('Google Drive error ${res.statusCode}');
      }
      return res;
    }
    throw DriveAuthException('Connect your Google account again');
  }

  /// Signed-in account's e-mail, shown in settings.
  Future<String?> accountEmail({bool interactive = false}) async {
    final res = await _authed(
      (h) => http_.get(Uri.parse('$_api/about?fields=user(emailAddress)'), headers: h),
      interactive: interactive,
    );
    final j = jsonDecode(res.body) as Map<String, dynamic>;
    return (j['user'] as Map<String, dynamic>?)?['emailAddress'] as String?;
  }

  Future<List<DriveFile>> list() async {
    final uri = Uri.parse('$_api/files').replace(
      queryParameters: {
        'spaces': 'appDataFolder',
        'fields': 'files(id,name,size,createdTime,appProperties)',
        'orderBy': 'createdTime desc',
        'pageSize': '100',
      },
    );
    final res = await _authed((h) => http_.get(uri, headers: h));
    final files = (jsonDecode(res.body) as Map<String, dynamic>)['files'] as List? ?? const [];
    return files.map((f) => DriveFile.fromJson(f as Map<String, dynamic>)).toList();
  }

  Future<DriveFile> upload(String name, Uint8List bytes, {Map<String, String>? properties}) async {
    const boundary = 'spendsense-backup-boundary';
    final meta = jsonEncode({
      'name': name,
      'parents': ['appDataFolder'],
      'mimeType': 'application/octet-stream',
      'appProperties': ?properties,
    });
    final body = BytesBuilder()
      ..add(utf8.encode('--$boundary\r\nContent-Type: application/json; charset=UTF-8\r\n\r\n$meta\r\n'))
      ..add(utf8.encode('--$boundary\r\nContent-Type: application/octet-stream\r\n\r\n'))
      ..add(bytes)
      ..add(utf8.encode('\r\n--$boundary--'));
    final payload = body.toBytes();
    final res = await _authed(
      (h) => http_.post(
        Uri.parse('$_upload/files?uploadType=multipart&fields=id,name,size,createdTime,appProperties'),
        headers: {...h, 'Content-Type': 'multipart/related; boundary=$boundary'},
        body: payload,
      ),
    );
    return DriveFile.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
  }

  Future<Uint8List> download(String id) async {
    final res = await _authed((h) => http_.get(Uri.parse('$_api/files/$id?alt=media'), headers: h));
    return res.bodyBytes;
  }

  Future<void> delete(String id) async {
    await _authed((h) => http_.delete(Uri.parse('$_api/files/$id'), headers: h));
  }
}

/// Keeps the auto-backup password in Android Keystore-backed storage so
/// scheduled backups can run without asking. It never leaves the phone.
abstract class SecretStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SecureSecretStore implements SecretStore {
  static const _s = FlutterSecureStorage();
  @override
  Future<String?> read(String key) => _s.read(key: key);
  @override
  Future<void> write(String key, String value) => _s.write(key: key, value: value);
  @override
  Future<void> delete(String key) => _s.delete(key: key);
}

class MemorySecretStore implements SecretStore {
  final Map<String, String> data = {};
  @override
  Future<String?> read(String key) async => data[key];
  @override
  Future<void> write(String key, String value) async => data[key] = value;
  @override
  Future<void> delete(String key) async => data.remove(key);
}

enum BackupFrequency { off, daily, weekly }

/// The backup was locked with an extra password that this phone doesn't know.
class BackupPasswordNeeded extends BackupException {
  BackupPasswordNeeded() : super('This backup has an extra password. Enter it to restore.');
}

class FirstRunResult {
  final String? email;

  /// Rows restored, or null when nothing was restored.
  final int? restored;
  final DriveFile? backup;
  final bool needsPassword;
  const FirstRunResult(this.email, this.restored, this.backup, this.needsPassword);
}

class DriveBackupStatus {
  final bool connected;
  final String? email;
  final BackupFrequency frequency;
  final DateTime? lastBackupAt;
  final int? lastBackupBytes;
  final String? lastError;
  final bool hasPassword;

  /// Keep in step with the other app / phone through the same backups.
  final bool sync;
  final DateTime? lastSyncAt;
  const DriveBackupStatus({
    required this.connected,
    this.email,
    this.frequency = BackupFrequency.off,
    this.lastBackupAt,
    this.lastBackupBytes,
    this.lastError,
    this.hasPassword = false,
    this.sync = true,
    this.lastSyncAt,
  });
}

/// What [DriveBackupService.syncNow] did.
enum SyncAction { off, upToDate, pulled, pushed, conflict, needsPassword, failed }

class SyncResult {
  final SyncAction action;

  /// The other side's backup (for pulled / conflict / needsPassword).
  final DriveFile? remote;
  final String? error;
  const SyncResult(this.action, {this.remote, this.error});
}

/// After "Change Google account".
class AccountSwitchResult {
  final String email;

  /// Newest backup already in the new account (the user can restore it).
  final DriveFile? existing;

  /// This phone's data was uploaded to the new account.
  final bool uploaded;
  const AccountSwitchResult(this.email, {this.existing, this.uploaded = false});
}

class DriveBackupService {
  final AppDatabase db;
  final DriveAppDataClient drive;
  final SecretStore secrets;
  final DateTime Function() clock;
  final int kdfIterations;
  final HostApp host;
  DriveBackupService(
    this.db,
    this.drive,
    this.secrets, {
    DateTime Function()? clock,
    this.kdfIterations = 150000,
    HostApp? host,
  }) : clock = clock ?? DateTime.now,
       host = host ?? HostApp.current;

  /// Optional extra password chosen by the user.
  static const passwordKey = 'drive_backup_password';

  /// Random key used when no password is set. A copy lives in the same
  /// hidden Drive app folder, so a new phone signed in to the same Google
  /// account restores without typing anything.
  static const autoKeyKey = 'drive_auto_key';
  static const autoKeyFile = 'spendsense-key.json';

  /// Random id of this install, written on every backup so this install can
  /// tell its own backups from the other app's / phone's.
  static const installIdKey = 'drive_install_id';
  bool _running = false;
  bool _syncing = false;

  SettingsRepo get _settings => SettingsRepo(db);

  static bool isDue(BackupFrequency f, DateTime? last, DateTime now) {
    if (f == BackupFrequency.off) return false;
    if (last == null) return true;
    final gap = f == BackupFrequency.daily ? const Duration(hours: 20) : const Duration(days: 6, hours: 20);
    return now.difference(last) >= gap;
  }

  static String fileNameFor(DateTime t) {
    String two(int v) => v.toString().padLeft(2, '0');
    return 'spendsense-${t.year}${two(t.month)}${two(t.day)}-${two(t.hour)}${two(t.minute)}${two(t.second)}.ssbackup';
  }

  Future<String> installId() async {
    final v = await secrets.read(installIdKey);
    if (v != null && v.isNotEmpty) return v;
    final rnd = Random.secure();
    final id = base64UrlEncode(List.generate(12, (_) => rnd.nextInt(256)));
    await secrets.write(installIdKey, id);
    return id;
  }

  /// Points the Drive client at the saved account (if any).
  Future<void> _useSavedAccount() async {
    if (drive.email != null) return;
    final e = await _settings.get(SettingKeys.driveEmail);
    if (e != null && e.isNotEmpty) drive.email = e;
  }

  Future<DriveBackupStatus> status() async {
    final s = await _settings.getAll();
    return DriveBackupStatus(
      connected: s[SettingKeys.driveConnected] == 'true',
      email: s[SettingKeys.driveEmail],
      frequency: BackupFrequency.values.asNameMap()[s[SettingKeys.driveFrequency]] ?? BackupFrequency.off,
      lastBackupAt: DateTime.tryParse(s[SettingKeys.driveLastBackupAt] ?? ''),
      lastBackupBytes: int.tryParse(s[SettingKeys.driveLastBackupBytes] ?? ''),
      lastError: (s[SettingKeys.driveLastError]?.isNotEmpty ?? false) ? s[SettingKeys.driveLastError] : null,
      hasPassword: (await secrets.read(passwordKey))?.isNotEmpty ?? false,
      sync: s[SettingKeys.driveSync] != 'false',
      lastSyncAt: DateTime.tryParse(s[SettingKeys.driveLastSyncAt] ?? ''),
    );
  }

  /// Interactive: shows Google's account + consent screen.
  Future<String?> connect() async {
    await _useSavedAccount();
    final email = await drive.accountEmail(interactive: true);
    // From now on always ask Google for this same account.
    if (email != null && email.isNotEmpty) drive.email = email;
    await _settings.set(SettingKeys.driveConnected, 'true');
    await _settings.set(SettingKeys.driveEmail, email ?? '');
    await _settings.set(SettingKeys.driveLastError, '');
    return email;
  }

  /// "Change Google account": pick another account on this phone (or add
  /// one), then keep backing up there. If that account has no backup yet,
  /// this phone's data is uploaded to it right away. If it already has
  /// backups, nothing is replaced; [AccountSwitchResult.existing] lets the
  /// UI offer "Restore it" or "Keep this phone's data".
  /// Returns null when the user cancelled.
  Future<AccountSwitchResult?> changeAccount({String? email}) async {
    final picked = email ?? await drive.auth.chooseAccount();
    if (picked == null || picked.isEmpty) return null;
    final old = drive.email;
    drive.email = picked;
    String? confirmed;
    try {
      confirmed = await drive.accountEmail(interactive: true);
    } catch (_) {
      drive.email = old;
      rethrow;
    }
    final now = (confirmed == null || confirmed.isEmpty) ? picked : confirmed;
    drive.email = now;
    await _settings.set(SettingKeys.driveConnected, 'true');
    await _settings.set(SettingKeys.driveEmail, now);
    await _settings.set(SettingKeys.driveLastError, '');
    // Backups in the new account are a fresh start for syncing.
    await _settings.remove(SettingKeys.driveSyncSeen);
    await _settings.remove(SettingKeys.driveSyncBase);
    await _settings.remove(SettingKeys.driveLastBackupAt);
    await _settings.remove(SettingKeys.driveLastBackupBytes);
    if ((await status()).frequency == BackupFrequency.off) await setFrequency(BackupFrequency.daily);
    final backups = await listBackups();
    if (backups.isNotEmpty) return AccountSwitchResult(now, existing: backups.first);
    await backupNow();
    return AccountSwitchResult(now, uploaded: true);
  }

  Future<void> disconnect() async {
    try {
      await drive.auth.disconnect();
    } catch (_) {
      // Revocation is best effort; local state is cleared regardless.
    }
    drive.email = null;
    await _settings.set(SettingKeys.driveConnected, 'false');
    await _settings.set(SettingKeys.driveEmail, '');
    await _settings.set(SettingKeys.driveFrequency, BackupFrequency.off.name);
    await _settings.remove(SettingKeys.driveSyncSeen);
    await _settings.remove(SettingKeys.driveSyncBase);
    await secrets.delete(passwordKey);
  }

  Future<void> setPassword(String password) async {
    if (password.length < 6) throw BackupException('Use a password of at least 6 characters');
    await secrets.write(passwordKey, password);
  }

  /// Removes the extra password; backups go back to the automatic key.
  Future<void> clearPassword() => secrets.delete(passwordKey);

  /// The automatic key: from this phone, else from Drive, else a new one
  /// (uploaded so other phones can use it). Null if none exists and [create] is false.
  /// The key file is also uploaded when this phone has a key but the Drive
  /// account doesn't (e.g. right after changing the Google account).
  Future<String?> autoKey({bool create = true}) async {
    final local = await secrets.read(autoKeyKey);
    final files = (await drive.list()).where((f) => f.name == autoKeyFile).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    if (local != null && local.isNotEmpty) {
      if (files.isEmpty && create) await _uploadKey(local);
      return local;
    }
    if (files.isNotEmpty) {
      try {
        final j = jsonDecode(utf8.decode(await drive.download(files.first.id))) as Map<String, dynamic>;
        final k = j['key'] as String?;
        if (k != null && k.length >= 32) {
          await secrets.write(autoKeyKey, k);
          return k;
        }
      } catch (_) {
        // Unreadable key file: fall through and make a new one.
      }
    }
    if (!create) return null;
    final rnd = Random.secure();
    final k = base64UrlEncode(List.generate(32, (_) => rnd.nextInt(256)));
    await _uploadKey(k);
    await secrets.write(autoKeyKey, k);
    return k;
  }

  Future<void> _uploadKey(String k) =>
      drive.upload(autoKeyFile, Uint8List.fromList(utf8.encode(jsonEncode({'v': 1, 'key': k}))));

  /// Keys that may open a backup from Drive: this phone's extra password,
  /// this phone's automatic key, and the automatic key stored in Drive
  /// (different when the backup came from the other app).
  Future<List<String>> _candidateKeys() async {
    final out = <String>[];
    void add(String? k) {
      if (k != null && k.isNotEmpty && !out.contains(k)) out.add(k);
    }

    add(await secrets.read(passwordKey));
    add(await secrets.read(autoKeyKey));
    try {
      final files = (await drive.list()).where((f) => f.name == autoKeyFile).toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      for (final f in files.take(3)) {
        final j = jsonDecode(utf8.decode(await drive.download(f.id))) as Map<String, dynamic>;
        add(j['key'] as String?);
      }
    } catch (_) {
      // Use what we have.
    }
    return out;
  }

  /// One tap for a new phone / first open: sign in, then restore the newest
  /// backup automatically (no password unless the user set an extra one),
  /// and turn on daily backups.
  Future<FirstRunResult> signInAndRestore() async {
    final email = await connect();
    final st = await status();
    if (st.frequency == BackupFrequency.off) await setFrequency(BackupFrequency.daily);
    final backups = await listBackups();
    if (backups.isEmpty) return FirstRunResult(email, null, null, false);
    try {
      final n = await restore(backups.first.id);
      return FirstRunResult(email, n, backups.first, false);
    } on BackupPasswordNeeded {
      return FirstRunResult(email, null, backups.first, true);
    }
  }

  Future<void> setFrequency(BackupFrequency f) => _settings.set(SettingKeys.driveFrequency, f.name);

  Future<void> setSync(bool on) => _settings.set(SettingKeys.driveSync, on.toString());

  /// Encrypts the whole database and uploads it; keeps the newest
  /// [kDriveKeepBackups] copies.
  Future<DriveFile> backupNow({String? password}) async {
    if (_running) throw DriveException('A backup is already running');
    _running = true;
    try {
      await _useSavedAccount();
      final custom = await secrets.read(passwordKey);
      final pw = password ?? (custom != null && custom.isNotEmpty ? custom : await autoKey());
      if (pw == null || pw.isEmpty) throw BackupException('Could not prepare the backup key');
      final svc = BackupService(db, iterations: kdfIterations);
      final hash = await svc.dataHash();
      final bytes = await svc.exportEncrypted(pw);
      final now = clock();
      final file = await drive.upload(
        fileNameFor(now),
        bytes,
        properties: {'app': host.id, 'device': await installId(), 'hash': hash},
      );
      await _settings.set(SettingKeys.driveLastBackupAt, now.toIso8601String());
      await _settings.set(SettingKeys.driveLastBackupBytes, '${bytes.length}');
      await _settings.set(SettingKeys.driveLastError, '');
      // What is in Drive now matches this phone.
      await _settings.set(SettingKeys.driveSyncBase, hash);
      await _settings.set(SettingKeys.driveSyncSeen, file.id);
      await _prune();
      return file;
    } catch (e) {
      await _settings.set(SettingKeys.driveLastError, e.toString());
      rethrow;
    } finally {
      _running = false;
    }
  }

  Future<void> _prune() async {
    final files = (await drive.list()).where((f) => f.name.endsWith('.ssbackup')).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    for (final f in files.skip(kDriveKeepBackups)) {
      try {
        await drive.delete(f.id);
      } catch (_) {
        // An old copy that can't be deleted now is retried on the next backup.
      }
    }
  }

  Future<List<DriveFile>> listBackups() async {
    await _useSavedAccount();
    // Key file is not a backup.
    return (await drive.list()).where((f) => f.name.endsWith('.ssbackup')).toList()
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  /// Downloads, decrypts and atomically restores a backup. Drive connection
  /// settings on this phone are kept even though the backup replaces them.
  /// Without [password] it tries this phone's extra password, then the
  /// automatic key from Drive; throws [BackupPasswordNeeded] if neither opens it.
  Future<int> restore(String fileId, [String? password]) async {
    await _useSavedAccount();
    final keep = await _settings.getAll();
    final bytes = await drive.download(fileId);
    final svc = BackupService(db, iterations: kdfIterations);
    Map<String, dynamic>? data;
    if (password != null) {
      data = await svc.decrypt(bytes, password);
    } else {
      for (final c in await _candidateKeys()) {
        try {
          data = await svc.decrypt(bytes, c);
          break;
        } on BackupException {
          // Try the next key.
        }
      }
      if (data == null) throw BackupPasswordNeeded();
    }
    final n = await svc.restore(data);
    for (final k in SettingKeys.driveKeys) {
      // Just written by the restore itself.
      if (k == SettingKeys.syncRestoredFrom) continue;
      final v = keep[k];
      if (v != null) {
        await _settings.set(k, v);
      } else {
        await _settings.remove(k);
      }
    }
    // This phone now holds exactly that backup.
    await _settings.set(SettingKeys.driveSyncBase, await svc.dataHash());
    await _settings.set(SettingKeys.driveSyncSeen, fileId);
    return n;
  }

  /// Called on app start/resume. Never shows UI; failures are recorded.
  Future<bool> runIfDue() async {
    final st = await status();
    if (!st.connected) return false;
    if (!isDue(st.frequency, st.lastBackupAt, clock())) return false;
    try {
      await backupNow();
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Keeps this app in step with the other app (SpendSense ↔ LifeOS) or
  /// another phone that backs up to the same Google account:
  ///
  /// * a newer backup made somewhere else is restored here, if this phone
  ///   has no changes of its own since the last sync;
  /// * if both sides changed, nothing is touched and [SyncAction.conflict]
  ///   is returned so the user can choose;
  /// * with [push], this phone's own changes are uploaded.
  ///
  /// Never shows Google UI.
  Future<SyncResult> syncNow({bool push = false}) async {
    if (_syncing || _running) return const SyncResult(SyncAction.upToDate);
    final st = await status();
    if (!st.connected || !st.sync) return const SyncResult(SyncAction.off);
    _syncing = true;
    try {
      final me = await installId();
      final svc = BackupService(db, iterations: kdfIterations);
      final local = await svc.dataHash();
      final base = await _settings.get(SettingKeys.driveSyncBase);
      final seen = await _settings.get(SettingKeys.driveSyncSeen);
      final files = await listBackups();
      final newest = files.isEmpty ? null : files.first;
      final fromElsewhere =
          newest != null && newest.id != seen && newest.device != null && newest.device != me && newest.hash != local;
      if (fromElsewhere) {
        // Unknown base (first sync on this phone): only an empty phone is
        // safe to overwrite without asking.
        final mineChanged = base != null ? local != base : !(await _isBlank());
        if (mineChanged) return SyncResult(SyncAction.conflict, remote: newest);
        try {
          await restore(newest.id);
        } on BackupPasswordNeeded {
          return SyncResult(SyncAction.needsPassword, remote: newest);
        }
        await _settings.set(SettingKeys.driveLastSyncAt, clock().toIso8601String());
        return SyncResult(SyncAction.pulled, remote: newest);
      }
      if (newest != null && newest.id != seen) {
        // Ours, an older-style backup, or identical data: nothing to pull.
        await _settings.set(SettingKeys.driveSyncSeen, newest.id);
        if (newest.hash == local) {
          await _settings.set(SettingKeys.driveSyncBase, local);
        } else if (base == null) {
          // Older backup without a fingerprint: treat this phone as changed
          // so its data is uploaded on the next push.
          await _settings.set(SettingKeys.driveSyncBase, '');
        }
      }
      final latestBase = await _settings.get(SettingKeys.driveSyncBase);
      if (push && latestBase != local) {
        _syncing = false;
        await backupNow();
        await _settings.set(SettingKeys.driveLastSyncAt, clock().toIso8601String());
        return const SyncResult(SyncAction.pushed);
      }
      await _settings.set(SettingKeys.driveLastSyncAt, clock().toIso8601String());
      return const SyncResult(SyncAction.upToDate);
    } on DriveAuthException catch (e) {
      return SyncResult(SyncAction.failed, error: e.message);
    } catch (e) {
      return SyncResult(SyncAction.failed, error: '$e');
    } finally {
      _syncing = false;
    }
  }

  /// No money data yet (fresh install): accounts, payments and khata are empty.
  Future<bool> _isBlank() async {
    final n = await db
        .customSelect(
          'SELECT (SELECT COUNT(*) FROM transactions) + (SELECT COUNT(*) FROM bank_accounts) + '
          '(SELECT COUNT(*) FROM khata_contacts) AS n',
          readsFrom: {db.transactions, db.bankAccounts, db.khataContacts},
        )
        .getSingle();
    return n.read<int>('n') == 0;
  }

  /// Conflict answer "Use the other app's data".
  Future<int> takeRemote(DriveFile remote, [String? password]) async {
    final n = await restore(remote.id, password);
    await _settings.set(SettingKeys.driveLastSyncAt, clock().toIso8601String());
    return n;
  }

  /// Conflict answer "Keep this phone's data": upload it so the other side
  /// picks it up next time.
  Future<DriveFile> keepLocal() async {
    final f = await backupNow();
    await _settings.set(SettingKeys.driveLastSyncAt, clock().toIso8601String());
    return f;
  }
}
