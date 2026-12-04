import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:lifeos_mobile/money/sync/device_zone.dart';
import 'package:lifeos_mobile/money/sync/money_photos.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';

import 'fake_money_server.dart';
import 'seed.dart';

/// A photo-like picture (smooth colours, a little grain), 2400 x 1600.
Uint8List bigJpeg({bool noise = false}) {
  final rnd = Random(7);
  final image = img.Image(width: 2400, height: 1600);
  for (final p in image) {
    final g = noise ? 255 : rnd.nextInt(12);
    p
      ..r = (p.x * 255 ~/ 2400 + (noise ? rnd.nextInt(g) : g)) % 256
      ..g = (p.y * 255 ~/ 1600 + (noise ? rnd.nextInt(g) : g)) % 256
      ..b = ((p.x + p.y) % 256);
  }
  return img.encodeJpg(image, quality: 98);
}

void main() {
  late Directory dir;
  late FakeMoneyServer server;
  late Phone phone;
  late MoneyPhotos photos;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('money_photos');
    photos = MoneyPhotos(
      folder: () async => Directory('${dir.path}/attachments'),
    );
    server = FakeMoneyServer();
    phone = Phone(server, photos: photos);
  });
  tearDown(() async {
    await phone.close();
    await dir.delete(recursive: true);
  });

  Future<(int, String)> addPhoto() async {
    final db = phone.db;
    final file = File('${dir.path}/receipt.jpg');
    await file.writeAsBytes(bigJpeg());
    final txn = await db
        .into(db.transactions)
        .insert(
          TransactionsCompanion.insert(
            amountPaise: 100,
            direction: 'debit',
            source: 'manual',
            occurredAt: day0,
          ),
        );
    final id = await db
        .into(db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            ownerType: 'transaction',
            ownerId: txn,
            filePath: file.path,
          ),
        );
    return (id, await uidOf(db, db.attachments, id));
  }

  test('shrink: at most 1280 px, about 400 KB, same bytes every time', () {
    final raw = bigJpeg();
    expect(raw.length, greaterThan(MoneyPhotos.targetBytes));
    final out = shrinkJpeg(raw)!;
    final back = img.decodeJpg(out)!;
    expect(back.width, 1280);
    expect(back.height, 853);
    expect(out.length, lessThanOrEqualTo(MoneyPhotos.targetBytes));
    expect(sha256Hex(shrinkJpeg(raw)!), sha256Hex(out));
    expect(shrinkJpeg(Uint8List.fromList([1, 2, 3])), isNull);
    // Pure noise does not compress: still under the 1.5 MB cap.
    final noisy = shrinkJpeg(bigJpeg(noise: true))!;
    expect(noisy.length, lessThanOrEqualTo(MoneyPhotos.maxBytes));
    expect(img.decodeJpg(noisy)!.width, lessThanOrEqualTo(1280));
  });

  test('the photo is uploaded after its record was accepted', () async {
    final (_, uid) = await addPhoto();
    await phone.enable();
    await phone.sync.sync();
    final rec = server.record('attachment', uid)!;
    final blob = rec['data']['blob'] as Map;
    final sent = server.blobs[uid]!;
    expect(blob['sha256'], sha256Hex(sent));
    expect(blob['bytes'], sent.length);
    expect(img.decodeJpg(sent)!.width, 1280);
    // Record first (inside a sync call), then the bytes.
    final syncWithRecord = server.calls.indexWhere(
      (c) => (c['changes'] as List).any((x) => x['id'] == uid),
    );
    final syncLog = [
      for (var i = 0; i < server.log.length; i++)
        if (server.log[i] == 'sync') i,
    ];
    expect(
      server.log.indexOf('blob:$uid'),
      greaterThan(syncLog[syncWithRecord]),
    );
    // Not sent again.
    server.log.clear();
    await phone.sync.sync();
    expect(server.log.where((l) => l.startsWith('blob:')), isEmpty);
  });

  test('photos off: the record goes without its photo', () async {
    final (_, uid) = await addPhoto();
    await phone.enable();
    await phone.sync.setPhotos(false);
    await phone.sync.sync();
    expect(
      server.record('attachment', uid)!['data'].containsKey('blob'),
      false,
    );
    expect(server.blobs, isEmpty);
  });

  test('a photo added on the website is downloaded', () async {
    final db = phone.db;
    await phone.enable();
    await phone.sync.sync();
    final txn = newUid();
    final photo = newUid();
    final at = DateTime.now().millisecondsSinceEpoch;
    final bytes = shrinkJpeg(bigJpeg())!;
    server.webPut('txn', txn, {
      'uid': txn,
      'amountPaise': 100,
      'direction': 'debit',
      'source': 'manual',
      'occurredAt': at,
    }, at: at);
    server.webPut('attachment', photo, {
      'uid': photo,
      'ownerType': 'transaction',
      'ownerId': txn,
      'mimeType': 'image/jpeg',
      'createdAt': at,
      'blob': {'bytes': bytes.length, 'sha256': sha256Hex(bytes)},
    }, at: at);
    server.blobs[photo] = bytes;
    final seq = server.seq;
    await phone.sync.sync();
    final a = await db.select(db.attachments).getSingle();
    expect(a.uid, photo);
    expect(a.filePath, '${dir.path}/attachments/sync_$photo.jpg');
    expect(await File(a.filePath).readAsBytes(), bytes);
    expect(server.log.where((l) => l.startsWith('blob:')), isEmpty);
    // Nothing to send back.
    await phone.sync.sync();
    expect(server.seq, seq);
  });

  test(
    'a web photo without bytes on the server is asked for once a day',
    () async {
      final db = phone.db;
      await phone.enable();
      await phone.sync.sync();
      final txn = newUid();
      final photo = newUid();
      final at = DateTime.now().millisecondsSinceEpoch;
      server.webPut('txn', txn, {
        'uid': txn,
        'amountPaise': 100,
        'direction': 'debit',
        'source': 'manual',
        'occurredAt': at,
      }, at: at);
      server.webPut('attachment', photo, {
        'uid': photo,
        'ownerType': 'transaction',
        'ownerId': txn,
        'mimeType': 'image/jpeg',
        'blob': null,
      }, at: at);
      await phone.sync.sync();
      expect(server.log.where((l) => l == 'photo:$photo'), hasLength(1));
      await phone.sync.sync();
      expect(server.log.where((l) => l == 'photo:$photo'), hasLength(1));
      expect(await db.select(db.attachments).get(), hasLength(1));
    },
  );

  test('device time zone', () {
    expect(
      zoneFor('IST', const Duration(hours: 5, minutes: 30)),
      'Asia/Kolkata',
    );
    expect(
      zoneFor('GMT+05:30', const Duration(hours: 5, minutes: 30)),
      'Asia/Kolkata',
    );
    expect(zoneFor('Europe/Berlin', const Duration(hours: 1)), 'Europe/Berlin');
    expect(zoneFor('GST', const Duration(hours: 4)), 'Etc/GMT-4');
    expect(zoneFor('EST', const Duration(hours: -5)), 'Etc/GMT+5');
    expect(zoneFor('UTC', Duration.zero), 'UTC');
    expect(
      zoneFor('???', const Duration(hours: 5, minutes: 10)),
      'Asia/Kolkata',
    );
  });
}
