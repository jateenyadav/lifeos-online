import 'dart:convert';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/settings_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/services/backup_service.dart';
import 'package:lifeos_mobile/spendsense/services/drive_backup.dart';

import '../support/fake_drive.dart';

class _Auth implements DriveAuth {
  final FakeDriveServer server;
  String current;
  int invalidated = 0;
  int interactive = 0;
  bool signedIn = true;
  _Auth(this.server) : current = server.validToken;

  @override
  Future<String?> accessToken({bool interactive = false, String? email}) async {
    if (interactive) this.interactive++;
    return signedIn ? current : null;
  }

  @override
  Future<void> invalidate(String token) async {
    invalidated++;
    current = server.validToken;
  }

  @override
  Future<String?> chooseAccount() async => chosen;
  String? chosen;

  @override
  Future<void> disconnect() async => signedIn = false;
}

void main() {
  late AppDatabase db;
  late FakeDriveServer server;
  late _Auth auth;
  late MemorySecretStore secrets;
  late DriveBackupService svc;
  var now = DateTime(2026, 11, 16, 10);

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    server = FakeDriveServer();
    auth = _Auth(server);
    secrets = MemorySecretStore();
    now = DateTime(2026, 11, 16, 10);
    svc = DriveBackupService(
      db,
      DriveAppDataClient(auth, server.client),
      secrets,
      clock: () => now,
      kdfIterations: 1000,
    );
  });
  tearDown(() => db.close());

  Future<int> seed() async {
    final acc = await AccountsRepo(db).create(bankName: 'HDFC', nickname: 'HDFC Savings', type: AccountType.savings);
    await TransactionsRepo(db).addManual(
      amountPaise: 45000,
      direction: TxnDirection.debit,
      occurredAt: DateTime(2026, 11, 15),
      accountId: acc,
      merchantName: 'Sharma Store',
    );
    return acc;
  }

  test('connect asks Google interactively and remembers the account', () async {
    final email = await svc.connect();
    expect(email, 'me@example.com');
    expect(auth.interactive, 1);
    final st = await svc.status();
    expect(st.connected, isTrue);
    expect(st.email, 'me@example.com');
    expect(st.hasPassword, isFalse);
  });

  test('backup uploads an encrypted blob into the hidden appDataFolder', () async {
    await seed();
    await svc.connect();
    await svc.setPassword('secret123');
    final f = await svc.backupNow();
    expect(f.name, 'spendsense-20261116-100000.ssbackup');
    final stored = server.files.values.single;
    expect(stored.parents, ['appDataFolder']);
    final text = utf8.decode(stored.bytes);
    expect(text.contains('Sharma'), isFalse, reason: 'merchant names must not be readable in Drive');
    expect(text.contains('HDFC Savings'), isFalse);
    expect(jsonDecode(text)['kdf'], 'pbkdf2-sha256');
    final st = await svc.status();
    expect(st.lastBackupAt, now);
    expect(st.lastBackupBytes, stored.bytes.length);
    expect(st.lastError, isNull);
    // Every Drive call carried the bearer token.
    expect(server.requests.every((r) => r.headers['Authorization'] == 'Bearer test-token'), isTrue);
  });

  test('only the newest 5 backups are kept', () async {
    await seed();
    await svc.connect();
    await svc.setPassword('secret123');
    for (var i = 0; i < 7; i++) {
      now = now.add(const Duration(days: 1));
      await svc.backupNow();
    }
    final list = await svc.listBackups();
    expect(list, hasLength(kDriveKeepBackups));
    expect(list.first.name, DriveBackupService.fileNameFor(now));
  });

  test('restore from Drive brings data back and keeps this phone\'s Drive settings', () async {
    final acc = await seed();
    await svc.connect();
    await svc.setPassword('secret123');
    final f = await svc.backupNow();

    // Lose data after the backup.
    await db.delete(db.transactions).go();
    await TransactionsRepo(
      db,
    ).addManual(amountPaise: 999, direction: TxnDirection.debit, occurredAt: DateTime(2026, 11, 16), accountId: acc);
    now = now.add(const Duration(hours: 3));
    await SettingsRepo(db).set(SettingKeys.driveFrequency, 'daily');

    final n = await svc.restore(f.id, 'secret123');
    expect(n, greaterThan(0));
    final rows = await db.select(db.transactions).get();
    expect(rows.single.amountPaise, 45000);
    final st = await svc.status();
    expect(st.connected, isTrue);
    expect(st.frequency, BackupFrequency.daily, reason: 'device setting survives restore');
    final marker = int.tryParse(await SettingsRepo(db).get(SettingKeys.syncRestoredFrom) ?? '');
    expect(marker, greaterThan(0), reason: 'the restore marker is not put back to the old value');
  });

  test('wrong password does not touch local data', () async {
    await seed();
    await svc.connect();
    await svc.setPassword('secret123');
    final f = await svc.backupNow();
    await expectLater(svc.restore(f.id, 'nope-nope'), throwsA(isA<BackupException>()));
    expect(await db.select(db.transactions).get(), hasLength(1));
  });

  test('expired token is refreshed once and the request retried', () async {
    await svc.connect();
    server.fail401Once = 1;
    expect(await svc.listBackups(), isEmpty);
    expect(auth.invalidated, 1);
  });

  test('backup works without any password (automatic key) and the key is kept in Drive', () async {
    await seed();
    await svc.connect();
    final f = await svc.backupNow();
    expect(f.name, endsWith('.ssbackup'));
    final names = server.files.values.map((x) => x.name).toList();
    expect(names, contains(DriveBackupService.autoKeyFile));
    // The key file is not listed as a backup and the blob is still encrypted.
    expect(await svc.listBackups(), hasLength(1));
    final blob = utf8.decode(server.files[f.id]!.bytes);
    expect(blob, isNot(contains('Sharma')));
    expect((await svc.status()).lastError, isNull);
  });

  /// A second phone: empty database, empty Keystore, same Google account.
  (AppDatabase, DriveBackupService) newPhone() {
    final db2 = AppDatabase(NativeDatabase.memory());
    final svc2 = DriveBackupService(
      db2,
      DriveAppDataClient(_Auth(server), server.client),
      MemorySecretStore(),
      clock: () => now,
      kdfIterations: 1000,
    );
    return (db2, svc2);
  }

  test('new phone: Google sign-in alone restores everything (no password)', () async {
    await seed();
    await svc.connect();
    await svc.backupNow();

    final (db2, svc2) = newPhone();
    addTearDown(db2.close);
    final r = await svc2.signInAndRestore();
    expect(r.restored, greaterThan(0));
    expect(r.needsPassword, isFalse);
    final rows = await db2.select(db2.transactions).get();
    expect(rows.single.amountPaise, 45000);
    final st = await svc2.status();
    expect(st.connected, isTrue);
    expect(st.frequency, BackupFrequency.daily, reason: 'daily backups switched on');
  });

  test('new phone with no backups yet: signs in, nothing restored, backups on', () async {
    final (db2, svc2) = newPhone();
    addTearDown(db2.close);
    final r = await svc2.signInAndRestore();
    expect(r.restored, isNull);
    expect(r.backup, isNull);
    expect((await svc2.status()).frequency, BackupFrequency.daily);
  });

  test('optional extra password: new phone is asked for it, then restores', () async {
    await seed();
    await svc.connect();
    await svc.setPassword('secret123');
    await svc.backupNow();

    final (db2, svc2) = newPhone();
    addTearDown(db2.close);
    final r = await svc2.signInAndRestore();
    expect(r.needsPassword, isTrue);
    expect(await db2.select(db2.transactions).get(), isEmpty, reason: 'nothing replaced without the password');
    await expectLater(svc2.restore(r.backup!.id, 'wrong-one'), throwsA(isA<BackupException>()));
    final n = await svc2.restore(r.backup!.id, 'secret123');
    expect(n, greaterThan(0));
    expect((await db2.select(db2.transactions).get()).single.amountPaise, 45000);
  });

  test('removing the extra password goes back to automatic restore', () async {
    await seed();
    await svc.connect();
    await svc.setPassword('secret123');
    await svc.clearPassword();
    await svc.backupNow();
    final (db2, svc2) = newPhone();
    addTearDown(db2.close);
    expect((await svc2.signInAndRestore()).restored, greaterThan(0));
  });

  test('runIfDue honours connection and frequency (no password needed)', () async {
    await seed();
    expect(await svc.runIfDue(), isFalse, reason: 'not connected');
    await svc.connect();
    await svc.setFrequency(BackupFrequency.daily);
    expect(await svc.runIfDue(), isTrue, reason: 'first backup is due');
    now = now.add(const Duration(hours: 2));
    expect(await svc.runIfDue(), isFalse, reason: 'already backed up today');
    now = now.add(const Duration(hours: 22));
    expect(await svc.runIfDue(), isTrue);
    expect(await svc.listBackups(), hasLength(2));
  });

  test('silent auto-backup never prompts and fails quietly when signed out', () async {
    await seed();
    await svc.connect();
    await svc.setPassword('secret123');
    await svc.setFrequency(BackupFrequency.weekly);
    auth.signedIn = false;
    final before = auth.interactive;
    expect(await svc.runIfDue(), isFalse);
    expect(auth.interactive, before, reason: 'background backups must not open Google UI');
    expect((await svc.status()).lastError, isNotNull);
  });

  test('disconnect clears the saved password and stops auto-backup', () async {
    await svc.connect();
    await svc.setPassword('secret123');
    await svc.setFrequency(BackupFrequency.daily);
    await svc.disconnect();
    final st = await svc.status();
    expect(st.connected, isFalse);
    expect(st.hasPassword, isFalse);
    expect(st.frequency, BackupFrequency.off);
    expect(auth.signedIn, isFalse);
  });

  test('isDue schedule', () {
    final t = DateTime(2026, 11, 16, 9);
    expect(DriveBackupService.isDue(BackupFrequency.off, null, t), isFalse);
    expect(DriveBackupService.isDue(BackupFrequency.daily, null, t), isTrue);
    expect(DriveBackupService.isDue(BackupFrequency.daily, t.subtract(const Duration(hours: 21)), t), isTrue);
    expect(DriveBackupService.isDue(BackupFrequency.daily, t.subtract(const Duration(hours: 5)), t), isFalse);
    expect(DriveBackupService.isDue(BackupFrequency.weekly, t.subtract(const Duration(days: 3)), t), isFalse);
    expect(DriveBackupService.isDue(BackupFrequency.weekly, t.subtract(const Duration(days: 7)), t), isTrue);
  });

  test('Google errors become plain messages', () {
    const unknown = GoogleSignInExceptionCode.unknownError;
    expect(
      GoogleDriveAuth.driveAuthError(
        unknown,
        'SDK reported an exception: 16: [16] Cancelled by user.',
        interactive: true,
      )!.message,
      'Google sign-in was cancelled',
    );
    expect(GoogleDriveAuth.driveAuthError(GoogleSignInExceptionCode.canceled, null, interactive: false), isNull);
    expect(
      GoogleDriveAuth.driveAuthError(
        unknown,
        'SDK reported an exception: 10: DEVELOPER_ERROR',
        interactive: true,
      )!.message,
      contains('not set up'),
    );
    expect(
      GoogleDriveAuth.driveAuthError(unknown, 'network down', interactive: true)!.message,
      contains('network down'),
    );
  });

  test('only the drive.appdata scope is requested', () {
    expect(kDriveScopes, ['https://www.googleapis.com/auth/drive.appdata']);
  });
}
