import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/auth/auth_api.dart';
import 'package:lifeos_mobile/gym/data/gym_db.dart';
import 'package:lifeos_mobile/gym/data/gym_store.dart';
import 'package:lifeos_mobile/gym/data/models.dart';
import 'package:lifeos_mobile/gym/sync/gym_sync.dart';

/// A tiny in-memory server with the §4 rules (LWW, seq, paging).
class FakeGymServer {
  final Map<String, Map<String, dynamic>> rows = {};
  int seq = 0;
  int pageSize = 1000;
  final List<Map<String, dynamic>> calls = [];
  int? rejectIndex;
  bool offline = false;

  Future<Map<String, dynamic>> call(Map<String, dynamic> body) async {
    calls.add(body);
    if (offline) throw const ApiException('Cannot reach the server.');
    final changes = (body['changes'] as List).cast<Map<String, dynamic>>();
    expect(changes.length, lessThanOrEqualTo(500));
    if (rejectIndex != null && rejectIndex! < changes.length) {
      final i = rejectIndex!;
      rejectIndex = null;
      throw ApiException(
        'bad',
        status: 400,
        body: {'error': 'bad', 'index': i},
      );
    }
    for (final c in changes) {
      final key = '${c['col']}/${c['id']}';
      final old = rows[key];
      if (old != null && (old['updatedAt'] as int) > (c['updatedAt'] as int)) {
        continue;
      }
      rows[key] = {...c, 'seq': ++seq};
    }
    final cursor = body['cursor'] as int;
    final after = rows.values.where((r) => (r['seq'] as int) > cursor).toList()
      ..sort((a, b) => (a['seq'] as int).compareTo(b['seq'] as int));
    final page = after.take(pageSize).toList();
    return {
      'cursor': page.isEmpty ? cursor : page.last['seq'],
      'more': after.length > page.length,
      'changes': [
        for (final r in page)
          {
            for (final k in ['col', 'id', 'updatedAt', 'deleted', 'data'])
              k: r[k],
          },
      ],
    };
  }
}

void main() {
  late GymStore store;
  late FakeGymServer server;
  late GymSync sync;
  var now = 1000;

  setUp(() async {
    now = 1000;
    store = GymStore(MemoryGymStorage(), clock: () => now);
    await store.load();
    server = FakeGymServer();
    sync = GymSync(store, server.call);
  });

  test('local edits are dirty until pushed, then clean', () async {
    await store.put(Col.day, '2026-12-01', const GymDay(gym: true).toJson());
    expect(store.hasDirty, isTrue);
    await sync.sync();
    expect(store.hasDirty, isFalse);
    expect(server.rows['day/2026-12-01']!['data']['gym'], true);
    expect(sync.status, GymSyncStatus.synced);
    expect(await store.meta(GymSync.cursorKey), '1');
  });

  test('last write wins in both directions', () async {
    await store.put(Col.day, 'd', const GymDay(note: 'phone').toJson());
    // The server has a newer copy from the website.
    server.rows['day/d'] = {
      'col': 'day',
      'id': 'd',
      'updatedAt': 5000,
      'deleted': false,
      'data': const GymDay(note: 'web').toJson(),
      'seq': ++server.seq,
    };
    await sync.sync();
    expect(store.record(Col.day, 'd')!.data['note'], 'web');
    expect(server.rows['day/d']!['data']['note'], 'web');

    // An older remote change does not replace a newer local one.
    now = 9000;
    await store.put(Col.day, 'd', const GymDay(note: 'newest').toJson());
    await store.applyRemote([
      GymRecord(
        col: Col.day,
        id: 'd',
        updatedAt: 6000,
        data: const GymDay(note: 'old').toJson(),
      ),
    ]);
    expect(store.record(Col.day, 'd')!.data['note'], 'newest');
    expect(store.record(Col.day, 'd')!.dirty, Dirty.pending);
  });

  test('an edit during a push stays dirty', () async {
    await store.put(Col.day, 'd', const GymDay(note: 'a').toJson());
    final pushed = store.dirtyRecords();
    now = 2000;
    await store.put(Col.day, 'd', const GymDay(note: 'b').toJson());
    await store.markClean(pushed);
    expect(store.record(Col.day, 'd')!.dirty, Dirty.pending);
  });

  test(
    'edits always move updatedAt forward even if the clock goes back',
    () async {
      now = 5000;
      await store.put(Col.day, 'd', const GymDay().toJson());
      now = 100;
      await store.put(Col.day, 'd', const GymDay(gym: true).toJson());
      expect(store.record(Col.day, 'd')!.updatedAt, 5001);
    },
  );

  test('pushes at most 500 per call and pages while more', () async {
    for (var i = 0; i < 1203; i++) {
      await store.put(Col.meal, newUuid(), Meal.fromJson(const {}).toJson());
    }
    server.pageSize = 400;
    await sync.sync();
    expect(store.hasDirty, isFalse);
    expect(server.rows.length, 1203);
    expect(server.calls.map((c) => (c['changes'] as List).length).take(3), [
      500,
      500,
      203,
    ]);
    expect(server.calls.last['changes'], isEmpty);
    expect(await store.meta(GymSync.cursorKey), '1203');
  });

  test('pulls everything from a fresh phone with paging', () async {
    for (var i = 0; i < 25; i++) {
      server.rows['day/$i'] = {
        'col': 'day',
        'id': '$i',
        'updatedAt': 10 + i,
        'deleted': false,
        'data': const GymDay(gym: true).toJson(),
        'seq': ++server.seq,
      };
    }
    server.pageSize = 10;
    await sync.sync();
    expect(store.live(Col.day).length, 25);
    expect(server.calls.length, 3);
    expect(store.hasDirty, isFalse);
  });

  test('tombstones sync both ways', () async {
    await store.put(Col.meal, 'm', Meal.fromJson(const {}).toJson());
    await sync.sync();
    now = 3000;
    await store.remove(Col.meal, 'm');
    await sync.sync();
    expect(server.rows['meal/m']!['deleted'], true);
    expect(store.live(Col.meal), isEmpty);
  });

  test(
    'a rejected record is kept but not retried; the rest go through',
    () async {
      await store.put(Col.day, 'a', const GymDay().toJson());
      now = 1001;
      await store.put(Col.day, 'b', const GymDay().toJson());
      server.rejectIndex = 0;
      await sync.sync();
      expect(store.record(Col.day, 'a')!.dirty, Dirty.rejected);
      expect(sync.parked, {'day/a': 'bad'});
      expect(server.rows.containsKey('day/b'), isTrue);
      expect(server.rows.containsKey('day/a'), isFalse);
      expect(store.hasDirty, isFalse);
    },
  );

  test('offline keeps changes on the phone', () async {
    server.offline = true;
    await store.put(Col.day, 'd', const GymDay(gym: true).toJson());
    await sync.sync();
    expect(sync.status, GymSyncStatus.offline);
    expect(sync.pending, isTrue);
    server.offline = false;
    await sync.sync();
    expect(sync.pending, isFalse);
  });

  test('expired session reports signed out', () async {
    final s = GymSync(
      store,
      (_) async => throw const ApiException('expired', status: 401),
    );
    await store.put(Col.day, 'd', const GymDay().toJson());
    await s.sync();
    expect(s.status, GymSyncStatus.signedOut);
    expect(store.hasDirty, isTrue);
  });

  test('a tie on updatedAt takes the server copy', () async {
    await store.put(Col.day, 't', const GymDay(note: 'mine').toJson());
    final at = store.record(Col.day, 't')!.updatedAt;
    await store.applyRemote([
      GymRecord(
        col: Col.day,
        id: 't',
        updatedAt: at,
        data: const GymDay(note: 'server').toJson(),
      ),
    ]);
    expect(store.record(Col.day, 't')!.data['note'], 'server');
    expect(store.record(Col.day, 't')!.dirty, Dirty.clean);
  });

  test('restore-style merge marks changed records dirty', () async {
    final n = await store.applyRemote([
      GymRecord(
        col: Col.day,
        id: 'x',
        updatedAt: 50,
        data: const GymDay(gym: true).toJson(),
      ),
    ], markDirty: true);
    expect(n, 1);
    expect(store.record(Col.day, 'x')!.dirty, Dirty.pending);
  });

  test('UUIDs are lowercase v4', () {
    final re = RegExp(
      r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    );
    for (var i = 0; i < 50; i++) {
      expect(re.hasMatch(newUuid()), isTrue);
    }
  });
}
