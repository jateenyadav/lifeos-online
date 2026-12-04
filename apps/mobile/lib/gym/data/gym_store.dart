import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'gym_db.dart';
import 'models.dart';

/// Lowercase UUID v4 (the server checks the format).
String newUuid([Random? random]) {
  final r = random ?? Random.secure();
  final b = List<int>.generate(16, (_) => r.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  final h = b.map((v) => v.toRadixString(16).padLeft(2, '0')).join();
  return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-'
      '${h.substring(16, 20)}-${h.substring(20)}';
}

/// All Gym records, held in memory (they are small) and written through to
/// [GymStorage]. Reads are synchronous, so screens never wait. Local edits
/// are marked dirty for sync; remote and backup records merge by
/// last-write-wins on `updatedAt` (docs/GYM.md §4).
class GymStore extends ChangeNotifier {
  GymStore(this.storage, {int Function()? clock})
    : _clock = clock ?? (() => DateTime.now().millisecondsSinceEpoch);

  final GymStorage storage;
  final int Function() _clock;
  final Map<String, Map<String, GymRecord>> _cols = {
    for (final c in Col.all) c: <String, GymRecord>{},
  };
  bool loaded = false;
  bool _disposed = false;

  /// Bumped on every change (local or merged); backups compare it.
  int revision = 0;

  /// Called after each local edit (the controller debounces a sync).
  VoidCallback? onLocalChange;

  Future<void> _writes = Future.value();

  Future<void> load() async {
    final rows = await storage.loadAll();
    for (final m in _cols.values) {
      m.clear();
    }
    for (final r in rows) {
      _cols[r.col]?[r.id] = r;
    }
    loaded = true;
    _notify();
  }

  void _notify() {
    revision++;
    if (!_disposed) notifyListeners();
  }

  void _persist(Iterable<GymRecord> records) {
    final list = records.toList();
    if (list.isEmpty) return;
    _writes = _writes.then((_) => storage.putAll(list)).catchError((_) {});
  }

  /// Waits until every change so far is on disk.
  Future<void> flush() => _writes;

  GymRecord? record(String col, String id) => _cols[col]?[id];

  /// Live (not deleted) records of a collection.
  Iterable<GymRecord> live(String col) =>
      _cols[col]!.values.where((r) => !r.deleted);

  /// Every record, tombstones included (backup, tests).
  Iterable<GymRecord> get everything => _cols.values.expand((m) => m.values);

  int get count => _cols.values.fold(0, (a, m) => a + m.length);

  /// Newest `updatedAt` for a new write: never behind the old value, so an
  /// edit always wins over what it replaces even if the clock went back.
  int _stamp(GymRecord? old) {
    final now = _clock();
    return old != null && old.updatedAt >= now ? old.updatedAt + 1 : now;
  }

  Future<void> put(String col, String id, Map<String, dynamic> data) {
    final old = record(col, id);
    final r = GymRecord(
      col: col,
      id: id,
      updatedAt: _stamp(old),
      data: data,
      dirty: Dirty.pending,
    );
    _cols[col]![id] = r;
    _persist([r]);
    _notify();
    onLocalChange?.call();
    return _writes;
  }

  Future<void> remove(String col, String id) {
    final old = record(col, id);
    if (old == null || old.deleted) return _writes;
    final r = GymRecord(
      col: col,
      id: id,
      updatedAt: _stamp(old),
      deleted: true,
      dirty: Dirty.pending,
    );
    _cols[col]![id] = r;
    _persist([r]);
    _notify();
    onLocalChange?.call();
    return _writes;
  }

  /// Records waiting to go to the server, oldest first.
  List<GymRecord> dirtyRecords() =>
      everything.where((r) => r.dirty == Dirty.pending).toList()
        ..sort((a, b) => a.updatedAt.compareTo(b.updatedAt));

  bool get hasDirty => everything.any((r) => r.dirty == Dirty.pending);

  /// After a successful push: records not edited again since are clean.
  Future<void> markClean(Iterable<GymRecord> pushed) {
    final changed = <GymRecord>[];
    for (final p in pushed) {
      final now = record(p.col, p.id);
      if (now != null &&
          now.updatedAt == p.updatedAt &&
          now.dirty == Dirty.pending) {
        final c = now.copyWith(dirty: Dirty.clean);
        _cols[p.col]![p.id] = c;
        changed.add(c);
      }
    }
    _persist(changed);
    return _writes;
  }

  /// The server refused this record: keep it on the phone, stop retrying
  /// until the user edits it again.
  Future<void> markRejected(GymRecord r) {
    final now = record(r.col, r.id);
    if (now == null || now.updatedAt != r.updatedAt) return _writes;
    final c = now.copyWith(dirty: Dirty.rejected);
    _cols[r.col]![r.id] = c;
    _persist([c]);
    return _writes;
  }

  /// Merges records from the server or a backup by last-write-wins.
  /// A newer incoming record replaces the local one; an older one is
  /// ignored; on a tie the incoming copy wins (the server keeps its stored
  /// copy on a tie, so that is what everyone ends up with). With
  /// [markDirty] (Drive restore) merged records are queued for the server.
  /// Returns how many records changed.
  Future<int> applyRemote(
    Iterable<GymRecord> incoming, {
    bool markDirty = false,
  }) {
    final changed = <GymRecord>[];
    for (final r in incoming) {
      final m = _cols[r.col];
      if (m == null) continue;
      final local = m[r.id];
      final wins = local == null || r.updatedAt >= local.updatedAt;
      if (!wins) continue;
      final same =
          local != null &&
          local.updatedAt == r.updatedAt &&
          local.deleted == r.deleted &&
          mapEquals(local.data, r.data);
      final next = GymRecord(
        col: r.col,
        id: r.id,
        updatedAt: r.updatedAt,
        deleted: r.deleted,
        data: r.deleted ? const {} : r.data,
        dirty: markDirty && !same ? Dirty.pending : Dirty.clean,
      );
      if (same && local.dirty == next.dirty) continue;
      m[r.id] = next;
      changed.add(next);
    }
    if (changed.isNotEmpty) {
      _persist(changed);
      _notify();
    }
    return _writes.then((_) => changed.length);
  }

  /// Drops all local Gym data (used when a different account signs in).
  Future<void> clearAll() async {
    await _writes;
    await storage.clearAll();
    for (final m in _cols.values) {
      m.clear();
    }
    _notify();
  }

  Future<String?> meta(String key) => storage.meta(key);
  Future<void> setMeta(String key, String? value) =>
      storage.setMeta(key, value);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
