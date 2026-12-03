import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifeos_mobile/spendsense/core/host_app.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/accounts_repo.dart';
import 'package:lifeos_mobile/spendsense/data/repos/transactions_repo.dart';
import 'package:lifeos_mobile/spendsense/domain/models.dart';
import 'package:lifeos_mobile/spendsense/services/backup_service.dart';
import 'package:lifeos_mobile/spendsense/services/drive_backup.dart';

import '../support/fake_drive.dart';

/// Google accounts on the fake: each e-mail has its own Drive.
class _Accounts {
  final drives = <String, FakeDriveServer>{};
  FakeDriveServer of(String email) => drives.putIfAbsent(
    email,
    () => FakeDriveServer()
      ..email = email
      ..validToken = 'tok-$email',
  );
  late final http.Client client = MockClient((req) async {
    final token = (req.headers['Authorization'] ?? '').replaceFirst('Bearer tok-', '');
    final d = drives[token];
    if (d == null) return http.Response('{}', 401);
    final copy = http.Request(req.method, req.url)
      ..headers.addAll(req.headers)
      ..bodyBytes = req.bodyBytes;
    return d.client.send(copy).then(http.Response.fromStream);
  });
}

class _Auth implements DriveAuth {
  final _Accounts accounts;

  /// The account Google picks when the app doesn't name one.
  String defaultEmail;
  String? chosen;
  final asked = <String?>[];
  _Auth(this.accounts, this.defaultEmail);

  @override
  Future<String?> accessToken({bool interactive = false, String? email}) async {
    asked.add(email);
    final e = email ?? defaultEmail;
    accounts.of(e);
    return 'tok-$e';
  }

  @override
  Future<void> invalidate(String token) async {}
  @override
  Future<void> disconnect() async {}
  @override
  Future<String?> chooseAccount() async => chosen;
}

class _Install {
  final AppDatabase db = AppDatabase(NativeDatabase.memory());
  final MemorySecretStore secrets = MemorySecretStore();
  late final _Auth auth;
  late final DriveBackupService svc;
  _Install(_Accounts accounts, HostApp host, DateTime Function() clock, {String email = 'me@example.com'}) {
    auth = _Auth(accounts, email);
    svc = DriveBackupService(
      db,
      DriveAppDataClient(auth, accounts.client),
      secrets,
      clock: clock,
      kdfIterations: 1000,
      host: host,
    );
  }

  Future<void> addTxn(String merchant, int paise) async {
    final accs = await AccountsRepo(db).watchAll().first;
    final acc = accs.isEmpty
        ? await AccountsRepo(db).create(bankName: 'HDFC', nickname: 'HDFC Savings', type: AccountType.savings)
        : accs.first.id;
    await TransactionsRepo(db).addManual(
      amountPaise: paise,
      direction: TxnDirection.debit,
      occurredAt: DateTime(2026, 12, 1),
      accountId: acc,
      merchantName: merchant,
    );
  }

  Future<List<String>> merchants() async {
    final rows = await db.select(db.transactions).get();
    final out = <String>[];
    for (final r in rows) {
      final m = r.merchantId == null
          ? null
          : await (db.select(db.merchants)..where((x) => x.id.equals(r.merchantId!))).getSingleOrNull();
      out.add(m?.displayName ?? '?');
    }
    return out..sort();
  }
}

void main() {
  late _Accounts accounts;
  late _Install spend; // SpendSense
  late _Install life; // LifeOS
  var now = DateTime(2026, 12, 4, 9);
  DateTime clock() => now = now.add(const Duration(minutes: 1));

  setUp(() {
    accounts = _Accounts();
    spend = _Install(accounts, HostApp.spendSense, clock);
    life = _Install(accounts, HostApp.lifeOs, clock);
  });
  tearDown(() async {
    await spend.db.close();
    await life.db.close();
  });

  test('backups are tagged with the app, the install and a data fingerprint', () async {
    await spend.addTxn('Sharma Store', 45000);
    await spend.svc.connect();
    final f = await spend.svc.backupNow();
    expect(f.app, 'spendsense');
    expect(f.device, await spend.svc.installId());
    expect(f.hash, await BackupService(spend.db).dataHash());
    expect(f.appLabel, 'SpendSense');
  });

  test('same data gives the same fingerprint in both apps; device settings are ignored', () async {
    await spend.addTxn('Sharma Store', 45000);
    await spend.svc.connect();
    await spend.svc.backupNow();
    await life.svc.signInAndRestore();
    expect(await BackupService(life.db).dataHash(), await BackupService(spend.db).dataHash());
  });

  test('LifeOS picks up what SpendSense backed up, and the other way round', () async {
    await spend.svc.connect();
    await life.svc.connect();
    await spend.addTxn('Sharma Store', 45000);
    expect((await spend.svc.syncNow(push: true)).action, SyncAction.pushed);

    final r = await life.svc.syncNow();
    expect(r.action, SyncAction.pulled);
    expect(r.remote?.appLabel, 'SpendSense');
    expect(await life.merchants(), ['Sharma Store']);

    // Nothing new: no second restore.
    expect((await life.svc.syncNow()).action, SyncAction.upToDate);

    await life.addTxn('Chai Point', 2000);
    expect((await life.svc.syncNow(push: true)).action, SyncAction.pushed);
    final back = await spend.svc.syncNow();
    expect(back.action, SyncAction.pulled);
    expect(back.remote?.appLabel, 'LifeOS');
    expect(await spend.merchants(), ['Chai Point', 'Sharma Store']);
    // Its own upload is never pulled back.
    expect((await life.svc.syncNow()).action, SyncAction.upToDate);
  });

  test('both apps changed: nothing is overwritten until the user chooses', () async {
    await spend.svc.connect();
    await life.svc.connect();
    await spend.addTxn('Sharma Store', 45000);
    await spend.svc.syncNow(push: true);
    await life.svc.syncNow();

    await spend.addTxn('Big Bazaar', 90000);
    await spend.svc.syncNow(push: true);
    await life.addTxn('Chai Point', 2000);

    final r = await life.svc.syncNow(push: true);
    expect(r.action, SyncAction.conflict);
    expect(await life.merchants(), ['Chai Point', 'Sharma Store'], reason: 'LifeOS data untouched');

    // "Keep LifeOS's": uploads it; SpendSense (no new changes) takes it.
    await life.svc.keepLocal();
    expect((await spend.svc.syncNow()).action, SyncAction.pulled);
    expect(await spend.merchants(), ['Chai Point', 'Sharma Store']);
    expect((await spend.svc.syncNow()).action, SyncAction.upToDate);
    expect((await life.svc.syncNow()).action, SyncAction.upToDate);
  });

  test('older untagged backups are not auto-restored over local data', () async {
    await spend.svc.connect();
    await spend.addTxn('Sharma Store', 45000);
    // A backup made by the old version: no appProperties.
    final key = await spend.svc.autoKey();
    final bytes = await BackupService(spend.db, iterations: 1000).exportEncrypted(key!);
    await spend.svc.drive.upload(DriveBackupService.fileNameFor(now), bytes);
    await spend.addTxn('Chai Point', 2000);
    expect((await spend.svc.syncNow()).action, SyncAction.upToDate);
    expect(await spend.merchants(), ['Chai Point', 'Sharma Store']);
    // The first push then uploads the current data.
    expect((await spend.svc.syncNow(push: true)).action, SyncAction.pushed);
  });

  test('first sync on a phone that already has data asks instead of overwriting', () async {
    await spend.svc.connect();
    await spend.addTxn('Sharma Store', 45000);
    await spend.svc.syncNow(push: true);
    await life.svc.connect();
    await life.addTxn('Chai Point', 2000);
    final r = await life.svc.syncNow();
    expect(r.action, SyncAction.conflict);
    await life.svc.takeRemote(r.remote!);
    expect(await life.merchants(), ['Sharma Store']);
  });

  test('sync off or not connected does nothing', () async {
    expect((await life.svc.syncNow()).action, SyncAction.off);
    await life.svc.connect();
    await life.svc.setSync(false);
    expect((await life.svc.syncNow(push: true)).action, SyncAction.off);
    expect((await life.svc.status()).sync, isFalse);
  });

  test('a backup made with the other app\'s key still opens here', () async {
    // LifeOS connected first and made its own key, before SpendSense shared the folder.
    await life.svc.connect();
    await life.secrets.write(DriveBackupService.autoKeyKey, 'L' * 43);
    await spend.svc.connect();
    await spend.addTxn('Sharma Store', 45000);
    await spend.svc.syncNow(push: true);
    expect((await life.svc.syncNow()).action, SyncAction.pulled);
    expect(await life.merchants(), ['Sharma Store']);
  });

  group('Change Google account', () {
    test('to an empty account: this phone\'s data and key are uploaded there', () async {
      await spend.addTxn('Sharma Store', 45000);
      await spend.svc.connect();
      await spend.svc.backupNow();
      spend.auth.chosen = 'new@example.com';
      final r = await spend.svc.changeAccount();
      expect(r!.email, 'new@example.com');
      expect(r.uploaded, isTrue);
      expect((await spend.svc.status()).email, 'new@example.com');
      final names = accounts.of('new@example.com').files.values.map((f) => f.name).toList();
      expect(names.where((n) => n.endsWith('.ssbackup')), hasLength(1));
      expect(names, contains(DriveBackupService.autoKeyFile));
      // The old account keeps its backup.
      expect(accounts.of('me@example.com').files.values.where((f) => f.name.endsWith('.ssbackup')), hasLength(1));
      // Every later call asks Google for the new account.
      spend.auth.asked.clear();
      await spend.svc.backupNow();
      expect(spend.auth.asked.toSet(), {'new@example.com'});

      // A new phone signing in to the new account gets everything back.
      final phone = _Install(accounts, HostApp.lifeOs, clock, email: 'new@example.com');
      expect((await phone.svc.signInAndRestore()).restored, greaterThan(0));
      expect(await phone.merchants(), ['Sharma Store']);
      await phone.db.close();
    });

    test('to an account that has backups: nothing is replaced, the UI is told', () async {
      final other = _Install(accounts, HostApp.spendSense, clock, email: 'old@example.com');
      await other.addTxn('Big Bazaar', 90000);
      await other.svc.connect();
      await other.svc.backupNow();

      await spend.addTxn('Sharma Store', 45000);
      await spend.svc.connect();
      spend.auth.chosen = 'old@example.com';
      final r = await spend.svc.changeAccount();
      expect(r!.uploaded, isFalse);
      expect(r.existing, isNotNull);
      expect(await spend.merchants(), ['Sharma Store']);
      await spend.svc.restore(r.existing!.id);
      expect(await spend.merchants(), ['Big Bazaar']);
      await other.db.close();
    });

    test('cancelled picker changes nothing', () async {
      await spend.svc.connect();
      spend.auth.chosen = null;
      expect(await spend.svc.changeAccount(), isNull);
      expect((await spend.svc.status()).email, 'me@example.com');
    });
  });
}
