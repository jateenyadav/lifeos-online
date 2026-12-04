import '../db/database.dart';

class SettingKeys {
  static const themeMode = 'theme_mode'; // system|light|dark
  static const hideAmounts = 'hide_amounts';
  static const bannerEnabled = 'banner_enabled';
  static const bannerDurationSec = 'banner_duration_sec';
  static const bannerRespectDnd = 'banner_respect_dnd';
  static const autoCreateAccounts = 'auto_create_accounts';
  static const userName = 'user_name';
  static const onboarded = 'onboarded';
  static const lastSmsImport = 'last_sms_import';
  static const notificationDefaultAccount = 'notification_default_account';
  static const transferWindowMin = 'transfer_window_min';
  static const buddyEnabled = 'buddy_enabled';
  static const driveConnected = 'drive_connected';
  static const driveEmail = 'drive_email';
  static const driveFrequency = 'drive_frequency'; // off|daily|weekly
  static const driveLastBackupAt = 'drive_last_backup_at';
  static const driveLastBackupBytes = 'drive_last_backup_bytes';
  static const driveLastError = 'drive_last_error';
  static const appLock = 'app_lock';
  static const appLockAfterSec = 'app_lock_after_sec';

  /// Keep in step with the other app / phone through Drive (default on).
  static const driveSync = 'drive_sync';

  /// Fingerprint of the data last known to be in Drive (this phone's base).
  static const driveSyncBase = 'drive_sync_base';

  /// Newest Drive backup already looked at.
  static const driveSyncSeen = 'drive_sync_seen';
  static const driveLastSyncAt = 'drive_last_sync_at';

  /// Read SMS / payment notifications on this phone ('false' = the other
  /// app on this phone reads them and sync brings them here).
  static const captureHere = 'capture_here';

  /// exportedAt (epoch ms) of the backup last restored on this phone; set by
  /// every restore. LifeOS sync uses it to notice that int ids changed.
  static const syncRestoredFrom = 'sync_restored_from';

  /// Device-specific Drive state that a restore must not overwrite.
  static const driveKeys = [
    driveConnected,
    driveEmail,
    driveFrequency,
    driveLastBackupAt,
    driveLastBackupBytes,
    driveLastError,
    // The lock belongs to this phone (a new phone may have no screen lock yet).
    appLock,
    appLockAfterSec,
    driveSync,
    driveSyncBase,
    driveSyncSeen,
    driveLastSyncAt,
    captureHere,
    syncRestoredFrom,
  ];
}

class SettingsRepo {
  final AppDatabase db;
  SettingsRepo(this.db);

  Future<String?> get(String key) async =>
      (await (db.select(db.appSettings)..where((s) => s.key.equals(key))).getSingleOrNull())?.value;

  Future<void> set(String key, String value) =>
      db.into(db.appSettings).insertOnConflictUpdate(AppSettingsCompanion.insert(key: key, value: value));

  Future<void> remove(String key) => (db.delete(db.appSettings)..where((s) => s.key.equals(key))).go();

  Future<bool> getBool(String key, {bool fallback = false}) async {
    final v = await get(key);
    return v == null ? fallback : v == 'true';
  }

  Future<int> getInt(String key, {int fallback = 0}) async => int.tryParse(await get(key) ?? '') ?? fallback;

  Future<void> setBool(String key, bool v) => set(key, v.toString());
  Future<void> setInt(String key, int v) => set(key, v.toString());

  Future<Map<String, String>> getAll() async => {for (final r in await db.select(db.appSettings).get()) r.key: r.value};

  Stream<Map<String, String>> watchAll() =>
      db.select(db.appSettings).watch().map((rows) => {for (final r in rows) r.key: r.value});
}
