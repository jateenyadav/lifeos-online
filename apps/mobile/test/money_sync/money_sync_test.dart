import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/money/sync/money_codec.dart';
import 'package:lifeos_mobile/money/sync/money_sync.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/data/repos/settings_repo.dart';
import 'package:lifeos_mobile/spendsense/services/backup_service.dart';

import 'fake_money_server.dart';
import 'seed.dart';

void main() {
  late FakeMoneyServer server;
  late Phone phone;

  setUp(() {
    server = FakeMoneyServer();
    phone = Phone(server);
  });
  tearDown(() => phone.close());

  AppDatabase db() => phone.db;

  group('codecs', () {
    test('row → record: no int id, parents by uid, ms dates, no txnCount '
        'or filePath', () async {
      final s = await seedAll(db());
      final recs = await recordsOf(db());
      final accountUid = await uidOf(db(), db().bankAccounts, s.account);
      final catUid = await uidOf(db(), db().categories, s.category);
      final merchantUid = await uidOf(db(), db().merchants, s.merchant);
      final txnUid = await uidOf(db(), db().transactions, s.txn);
      final txn = recs['txn/$txnUid']!;
      expect(txn.containsKey('id'), isFalse);
      expect(txn['uid'], txnUid);
      expect(txn['accountId'], accountUid);
      expect(txn['merchantId'], merchantUid);
      expect(txn['categoryId'], catUid);
      expect(txn['occurredAt'], day0.millisecondsSinceEpoch);
      final refund =
          recs['txn/${await uidOf(db(), db().transactions, s.refund)}']!;
      expect(refund['refundOfId'], txnUid);
      final merchant = recs['merchant/$merchantUid']!;
      expect(merchant.containsKey('txnCount'), isFalse);
      expect(merchant['categoryId'], catUid);
      final photo =
          recs['attachment/${await uidOf(db(), db().attachments, s.photoTxn)}']!;
      expect(photo.containsKey('filePath'), isFalse);
      expect(photo['ownerId'], txnUid);
      final contactPhoto =
          recs['attachment/${await uidOf(db(), db().attachments, s.photoContact)}']!;
      expect(
        contactPhoto['ownerId'],
        await uidOf(db(), db().khataContacts, s.contact),
      );
      final entryUid = await uidOf(db(), db().khataEntries, s.entry);
      expect(
        recs['adjustment/${await uidOf(db(), db().khataAdjustments, s.adjustment)}']!['entryId'],
        entryUid,
      );
      expect(
        recs['settlement/${await uidOf(db(), db().settlements, s.settlement)}']!['entryId'],
        entryUid,
      );
      expect(recs['entry/$entryUid']!['linkedTransactionId'], txnUid);
      expect(
        recs['budget/${await uidOf(db(), db().budgets, s.budget)}']!['categoryId'],
        catUid,
      );
      expect(
        recs['card/${await uidOf(db(), db().cardDetails, s.card)}']!['accountId'],
        accountUid,
      );
    });

    test('every collection survives phone → server → blank phone', () async {
      await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      expect(phone.sync.status, MoneySyncStatus.synced);
      final other = Phone(server);
      addTearDown(other.close);
      await other.enable();
      await other.sync.sync();
      expect(other.sync.status, MoneySyncStatus.synced);
      expect(other.sync.inboxCount, 0);
      final mine = await recordsOf(db());
      final theirs = await recordsOf(other.db);
      final oldSnap = await uidOf(db(), db().balanceSnapshots, 2);
      mine.remove('snapshot/$oldSnap'); // too old to send
      expect(theirs.keys.toSet(), mine.keys.toSet());
      for (final k in mine.keys) {
        expect(theirs[k], mine[k], reason: k);
      }
      // Device-only columns keep their local defaults.
      final m = await other.db.select(other.db.merchants).getSingle();
      expect(m.txnCount, 0);
      // Synced phones send nothing more.
      final before = server.seq;
      await other.sync.sync();
      await phone.sync.sync();
      expect(server.seq, before);
    });
  });

  group('first sync', () {
    test('phone data + empty server: link, then upload everything', () async {
      await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      expect(server.log.first, 'link');
      expect(server.live('txn'), hasLength(2));
      expect(server.live('category').length, greaterThanOrEqualTo(23));
      // Latest snapshot per account + last 120 days only.
      expect(server.live('snapshot'), hasLength(1));
      expect(server.record('device', 'me')!['data'], {'tz': 'Asia/Kolkata'});
      expect(phone.sync.linked, isTrue);
      // Linked once.
      await phone.sync.sync();
      expect(server.linkCalls, 1);
    });

    test('blank phone + server data: pull, nothing pushed back', () async {
      final a = Phone(server);
      addTearDown(a.close);
      await seedAll(a.db);
      await a.enable();
      await a.sync.sync();
      final txnAt = {
        for (final r in server.live('txn')) r['id']: r['updatedAt'],
      };
      final seq = server.seq;
      await phone.enable();
      await phone.sync.sync();
      expect(await db().select(db().transactions).get(), hasLength(2));
      expect(await db().select(db().khataEntries).get(), hasLength(1));
      expect(server.linkCalls, 2); // idempotent on the server
      for (final r in server.live('txn')) {
        expect(r['updatedAt'], txnAt[r['id']]);
      }
      expect(server.seq, seq);
    });

    test('both have data: server copy of a shared row wins, local-only rows '
        'are uploaded', () async {
      final a = Phone(server);
      addTearDown(a.close);
      final s = await seedAll(a.db);
      await a.enable();
      await a.sync.sync();
      final txnUid = await uidOf(a.db, a.db.transactions, s.txn);
      // The website edited the payment later.
      final rec = server.record('txn', txnUid)!;
      server.webPut('txn', txnUid, {
        ...rec['data'] as Map<String, dynamic>,
        'note': 'web note',
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      }, at: DateTime.now().millisecondsSinceEpoch);
      // This phone holds an old copy of the same data (e.g. a Drive
      // restore) plus a contact of its own.
      final exported = await BackupService(a.db).exportJson();
      await BackupService(db()).restore(exported);
      await db()
          .into(db().khataContacts)
          .insert(KhataContactsCompanion.insert(name: 'Only here'));
      await (db().update(db().transactions)..where((t) => t.uid.equals(txnUid)))
          .write(const TransactionsCompanion(note: Value('old phone note')));
      await phone.enable();
      await phone.sync.sync();
      final t = await (db().select(
        db().transactions,
      )..where((x) => x.uid.equals(txnUid))).getSingle();
      expect(t.note, 'web note');
      expect(server.record('txn', txnUid)!['data']['note'], 'web note');
      expect(
        server.live('contact').map((r) => r['data']['name']),
        containsAll(['Ravi', 'Only here']),
      );
    });
  });

  group('diff', () {
    test(
      'insert, update and delete become create, update and tombstone',
      () async {
        final s = await seedAll(db());
        await phone.enable();
        await phone.sync.sync();
        final txnUid = await uidOf(db(), db().transactions, s.txn);
        final splitUid = await uidOf(db(), db().transactionSplits, s.split);
        final before = server.record('txn', txnUid)!['updatedAt'] as int;
        await (db().update(db().transactions)..where((t) => t.id.equals(s.txn)))
            .write(const TransactionsCompanion(note: Value('lunch')));
        await (db().delete(
          db().transactionSplits,
        )..where((t) => t.id.equals(s.split))).go();
        await db()
            .into(db().khataContacts)
            .insert(KhataContactsCompanion.insert(name: 'Asha'));
        server.calls.clear();
        await phone.sync.sync();
        final sent = (server.calls.first['changes'] as List)
            .cast<Map<String, dynamic>>();
        expect(sent, hasLength(3));
        final txn = sent.firstWhere((c) => c['col'] == 'txn');
        expect(txn['data']['note'], 'lunch');
        expect(txn['updatedAt'], greaterThan(before));
        final split = sent.firstWhere((c) => c['col'] == 'split');
        expect(split['id'], splitUid);
        expect(split['deleted'], isTrue);
        expect(split['data'], isEmpty);
        expect(
          sent.firstWhere((c) => c['col'] == 'contact')['data']['name'],
          'Asha',
        );
        expect(server.record('split', splitUid)!['deleted'], isTrue);
      },
    );

    test('txnCount and filePath changes are not sent', () async {
      final s = await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      await (db().update(db().merchants)..where((m) => m.id.equals(s.merchant)))
          .write(const MerchantsCompanion(txnCount: Value(99)));
      await (db().update(db().attachments)
            ..where((m) => m.id.equals(s.photoTxn)))
          .write(const AttachmentsCompanion(filePath: Value('/other.jpg')));
      server.calls.clear();
      await phone.sync.sync(localOnly: true);
      expect(server.calls, isEmpty);
      await phone.sync.sync();
      expect(server.calls.single['changes'], isEmpty);
    });

    test('a row\'s own updatedAt is used when it moved forward', () async {
      final s = await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      final later = DateTime(2026, 11, 20, 9);
      await (db().update(
        db().transactions,
      )..where((t) => t.id.equals(s.txn))).write(
        TransactionsCompanion(note: const Value('x'), updatedAt: Value(later)),
      );
      await phone.sync.sync();
      final uid = await uidOf(db(), db().transactions, s.txn);
      expect(
        server.record('txn', uid)!['updatedAt'],
        later.millisecondsSinceEpoch,
      );
    });
  });

  group('restore', () {
    test('uses sync_restored_from as updatedAt and never overwrites a newer '
        'web edit', () async {
      final s = await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      final txnUid = await uidOf(db(), db().transactions, s.txn);
      final contactUid = await uidOf(db(), db().khataContacts, s.contact);
      // A backup made now; it also holds an edit this server never saw.
      final backup = await BackupService(db()).exportJson();
      final exportedAt = DateTime.parse(
        backup['exportedAt'] as String,
      ).millisecondsSinceEpoch;
      final contacts = (backup['tables'] as Map)['khata_contacts'] as List;
      (contacts.single as Map)['note'] = 'from the backup';
      // Later the website edits the payment.
      final webAt = exportedAt + 60000;
      final rec = server.record('txn', txnUid)!;
      server.webPut('txn', txnUid, {
        ...rec['data'] as Map<String, dynamic>,
        'note': 'web edit',
        'updatedAt': webAt,
      }, at: webAt);
      await phone.sync.sync();
      expect(
        (await (db().select(
          db().transactions,
        )..where((t) => t.uid.equals(txnUid))).getSingle()).note,
        'web edit',
      );
      // Then the old backup is restored (ids and rows go back in time).
      await BackupService(db()).restore(backup);
      expect(
        await SettingsRepo(db()).get(SettingKeys.syncRestoredFrom),
        '$exportedAt',
      );
      await phone.sync.sync();
      expect(phone.sync.status, MoneySyncStatus.synced);
      // The newer web edit wins on both sides.
      expect(server.record('txn', txnUid)!['data']['note'], 'web edit');
      expect(server.record('txn', txnUid)!['updatedAt'], webAt);
      expect(
        (await (db().select(
          db().transactions,
        )..where((t) => t.uid.equals(txnUid))).getSingle()).note,
        'web edit',
      );
      // The backup's own edit is sent, stamped with the backup time.
      final contact = server.record('contact', contactUid)!;
      expect(contact['data']['note'], 'from the backup');
      expect(contact['updatedAt'], exportedAt);
      // Nothing else was re-sent.
      final again = server.seq;
      await phone.sync.sync();
      expect(server.seq, again);
    });
  });

  group('pulls', () {
    test('updating a contact keeps its khata entries (no cascade)', () async {
      final s = await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      final uid = await uidOf(db(), db().khataContacts, s.contact);
      final rec = server.record('contact', uid)!;
      final at = DateTime.now().millisecondsSinceEpoch + 1000;
      server.webPut('contact', uid, {
        ...rec['data'] as Map<String, dynamic>,
        'name': 'Ravi Kumar',
      }, at: at);
      final changed = await phone.sync.sync();
      expect(changed, 1);
      final c = await db().select(db().khataContacts).getSingle();
      expect(c.name, 'Ravi Kumar');
      expect(c.id, s.contact);
      expect(await db().select(db().khataEntries).get(), hasLength(1));
      expect(await db().select(db().khataAdjustments).get(), hasLength(1));
      expect(await db().select(db().settlements).get(), hasLength(1));
      expect(await db().select(db().attachments).get(), hasLength(2));
      // Not echoed back.
      expect(server.record('contact', uid)!['updatedAt'], at);
    });

    test('a child whose parent is missing waits in the inbox', () async {
      await phone.enable();
      await phone.sync.sync();
      final seq = server.seq;
      final contact = newUid();
      final entry = newUid();
      final at = DateTime.now().millisecondsSinceEpoch;
      server.webPut('entry', entry, {
        'uid': entry,
        'contactId': contact,
        'direction': 'gave',
        'amountPaise': 5000,
        'occurredAt': at,
        'createdAt': at,
        'updatedAt': at,
        'isOpening': false,
      }, at: at);
      await phone.sync.sync();
      expect(await db().select(db().khataEntries).get(), isEmpty);
      expect(phone.sync.inboxCount, 1);
      server.webPut('contact', contact, {
        'uid': contact,
        'name': 'Meera',
        'isArchived': false,
        'createdAt': at,
      }, at: at);
      await phone.sync.sync();
      final e = await db().select(db().khataEntries).getSingle();
      final c = await db().select(db().khataContacts).getSingle();
      expect(e.contactId, c.id);
      expect(phone.sync.inboxCount, 0);
      expect(server.seq, seq + 2); // nothing sent back
    });

    test('a refund that arrives before its payment is linked', () async {
      await phone.enable();
      await phone.sync.sync();
      final pay = newUid();
      final refund = newUid();
      final at = DateTime.now().millisecondsSinceEpoch;
      Map<String, dynamic> txn(String uid, String dir, {String? of}) => {
        'uid': uid,
        'amountPaise': 100,
        'direction': dir,
        'source': 'manual',
        'occurredAt': at,
        'createdAt': at,
        'updatedAt': at,
        'refundOfId': of,
      };
      server.webPut('txn', refund, txn(refund, 'credit', of: pay), at: at);
      server.webPut('txn', pay, txn(pay, 'debit'), at: at);
      await phone.sync.sync();
      final rows = await db().select(db().transactions).get();
      final p = rows.firstWhere((r) => r.uid == pay);
      expect(rows.firstWhere((r) => r.uid == refund).refundOfId, p.id);
      expect(phone.sync.inboxCount, 0);
    });

    test('a tombstone deletes by uid, children first', () async {
      final s = await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      final at = DateTime.now().millisecondsSinceEpoch + 1000;
      final refund = await uidOf(db(), db().transactions, s.refund);
      server.webPut('txn', refund, const {}, at: at, deleted: true);
      final changed = await phone.sync.sync();
      expect(changed, 1);
      expect(await db().select(db().transactions).get(), hasLength(1));
    });

    test('a newer local edit beats an older pulled copy', () async {
      final s = await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      final uid = await uidOf(db(), db().transactions, s.txn);
      final rec = server.record('txn', uid)!;
      final webAt = (rec['updatedAt'] as int) + 10;
      server.webPut('txn', uid, {
        ...rec['data'] as Map<String, dynamic>,
        'note': 'web',
        'updatedAt': webAt,
      }, at: webAt);
      final mine = DateTime.fromMillisecondsSinceEpoch(webAt + 50000);
      await (db().update(
        db().transactions,
      )..where((t) => t.id.equals(s.txn))).write(
        TransactionsCompanion(
          note: const Value('phone'),
          updatedAt: Value(mine),
        ),
      );
      await phone.sync.sync();
      expect(server.record('txn', uid)!['data']['note'], 'phone');
      final t = await (db().select(
        db().transactions,
      )..where((x) => x.id.equals(s.txn))).getSingle();
      expect(t.note, 'phone');
    });

    test('a web category with a local name takes that row over', () async {
      await db()
          .into(db().categories)
          .insert(
            CategoriesCompanion.insert(
              name: 'Pets',
              iconCode: 1,
              colorValue: 1,
            ),
          );
      await phone.enable();
      await phone.sync.sync();
      final local = await (db().select(
        db().categories,
      )..where((c) => c.name.equals('Pets'))).getSingle();
      final web = newUid();
      final at = DateTime.now().millisecondsSinceEpoch + 1000;
      server.webPut('category', web, {
        'uid': web,
        'name': 'Pets',
        'iconCode': 2,
        'colorValue': 2,
        'kind': 'expense',
      }, at: at);
      await phone.sync.sync();
      final now = await (db().select(
        db().categories,
      )..where((c) => c.name.equals('Pets'))).getSingle();
      expect(now.id, local.id);
      expect(now.uid, web);
      expect(server.record('category', local.uid!)!['deleted'], isTrue);
    });
  });

  group('protocol', () {
    test('a refused change is parked, the rest go through', () async {
      final s = await seedAll(db());
      final bad = await uidOf(db(), db().khataContacts, s.contact);
      server.reject = (c) => c['id'] == bad ? 'name: too long' : null;
      await phone.enable();
      await phone.sync.sync();
      expect(phone.sync.status, MoneySyncStatus.synced);
      expect(phone.sync.parkedCount, 1);
      expect(server.record('contact', bad), isNull);
      expect(server.live('txn'), hasLength(2));
      // Not resent until edited.
      server.calls.clear();
      await phone.sync.sync();
      expect(server.calls.single['changes'], isEmpty);
      server.reject = null;
      await (db().update(db().khataContacts)
            ..where((c) => c.id.equals(s.contact)))
          .write(const KhataContactsCompanion(name: Value('R')));
      await phone.sync.sync();
      expect(server.record('contact', bad)!['data']['name'], 'R');
      expect(phone.sync.parkedCount, 0);
    });

    test('pushes at most 500 per call and pulls page by page', () async {
      final a = await db()
          .into(db().bankAccounts)
          .insert(
            BankAccountsCompanion.insert(
              bankName: 'SBI',
              nickname: 'Main',
              accountType: 'savings',
            ),
          );
      await db().batch((b) {
        for (var i = 0; i < 1203; i++) {
          b.insert(
            db().transactions,
            TransactionsCompanion.insert(
              accountId: Value(a),
              amountPaise: 100 + i,
              direction: 'debit',
              source: 'manual',
              occurredAt: day0,
            ),
          );
        }
      });
      await phone.enable();
      await phone.sync.sync();
      final sizes = [
        for (final c in server.calls) (c['changes'] as List).length,
      ];
      expect(sizes.where((n) => n > 0).take(2), [500, 500]);
      expect(sizes.every((n) => n <= 500), isTrue);
      expect(sizes.fold<int>(0, (a, b) => a + b), 1203 + 22 + 1 + 1);
      expect(server.live('txn'), hasLength(1203));
      final other = Phone(server);
      addTearDown(other.close);
      server.pageSize = 400;
      server.calls.clear();
      await other.enable();
      await other.sync.sync();
      expect(
        await other.db.select(other.db.transactions).get(),
        hasLength(1203),
      );
      expect(server.calls.length, greaterThanOrEqualTo(4));
    });

    test('offline keeps changes; signed out is reported', () async {
      await seedAll(db());
      await phone.enable();
      server.offline = true;
      await phone.sync.sync();
      expect(phone.sync.status, MoneySyncStatus.offline);
      server.offline = false;
      await phone.sync.sync();
      expect(phone.sync.status, MoneySyncStatus.synced);
      expect(server.live('txn'), hasLength(2));
    });

    test('stopped on the website: sync turns itself off', () async {
      await phone.enable();
      await phone.sync.sync();
      server.linked = false;
      await phone.sync.sync();
      expect(phone.sync.enabled, isFalse);
      expect(phone.sync.linked, isFalse);
      expect(phone.sync.status, MoneySyncStatus.error);
    });

    test('stop and delete: server copy gone, phone keeps its data', () async {
      await seedAll(db());
      await phone.enable();
      await phone.sync.sync();
      await phone.sync.stopAndDelete();
      expect(server.rows, isEmpty);
      expect(phone.sync.enabled, isFalse);
      expect(await db().select(db().transactions).get(), hasLength(2));
      expect(await phone.state.loadEntries(), isEmpty);
      // Turning on again links and uploads everything.
      await phone.sync.setEnabled(true);
      await phone.sync.sync();
      expect(server.live('txn'), hasLength(2));
    });

    test('another LifeOS account starts over with sync off', () async {
      await seedAll(db());
      await phone.enable(account: 'a');
      await phone.sync.sync();
      expect(await phone.state.loadEntries(), isNotEmpty);
      await phone.sync.load(accountId: 'b');
      expect(phone.sync.enabled, isFalse);
      expect(phone.sync.linked, isFalse);
      expect(await phone.state.loadEntries(), isEmpty);
      expect(await phone.state.meta(MoneySync.kCursor), isNull);
    });

    test('off: nothing is sent', () async {
      await seedAll(db());
      await phone.sync.load(accountId: 'a');
      await phone.sync.sync();
      expect(server.log, isEmpty);
    });
  });

  test('record ids are 24 lowercase hex', () {
    for (var i = 0; i < 20; i++) {
      expect(RegExp(r'^[0-9a-f]{24}$').hasMatch(newUid()), isTrue);
    }
    expect(
      stableJson({
        'b': 1,
        'a': {'d': 2, 'c': 3},
      }),
      '{"a":{"c":3,"d":2},"b":1}',
    );
  });
}
