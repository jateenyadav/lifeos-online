import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../../auth/auth_api.dart' show ApiException;
import '../../spendsense/data/db/database.dart';
import '../../spendsense/data/repos/settings_repo.dart' show SettingKeys;
import 'device_zone.dart';
import 'money_codec.dart';
import 'money_photos.dart';
import 'money_sync_api.dart';
import 'money_sync_state.dart';

enum MoneySyncStatus { idle, syncing, synced, offline, signedOut, error }

/// One synced row as a record.
class _Built {
  _Built(this.col, this.uid, this.data, this.own) : hash = recordHash(data);
  final String col;
  final String uid;
  final Map<String, dynamic> data;
  final String hash;

  /// The row's own updatedAt column (ms), when it has one.
  final int? own;
  String get key => '$col/$uid';
}

/// Everything on the phone right now, as records.
class _Local {
  final Map<String, _Built> records = {};

  /// Every synced row on the phone (also snapshots too old to send).
  final Set<String> present = {};

  /// Attachment uid → local file path.
  final Map<String, String> paths = {};
}

/// The server said this phone is not linked (sync stopped on the website).
class _NotLinked implements Exception {}

/// Two-way sync of the Money space (SpendSense rows) with the LifeOS server
/// (docs/MONEY_SYNC.md §5). Changes are found by diffing the SpendSense
/// tables against what was last agreed with the server; pulled records are
/// written straight into the SpendSense database by uid. Never throws;
/// [status] says how it went.
class MoneySync extends ChangeNotifier {
  MoneySync({
    required this.db,
    required this.state,
    required this.api,
    this.photos,
    DateTime Function()? clock,
    String Function()? timeZone,
    this.retryDelay = const Duration(seconds: 3),
    this.snapshotDays = 120,
  }) : _clock = clock ?? DateTime.now,
       _timeZone = timeZone ?? deviceTimeZone,
       tables = moneyTables(db);

  final AppDatabase db;
  final MoneySyncState state;
  final MoneySyncApi api;
  final MoneyPhotos? photos;
  final DateTime Function() _clock;
  final String Function() _timeZone;
  final Duration retryDelay;
  final int snapshotDays;
  final Map<String, MoneyTable> tables;

  static const batchSize = 500;
  static const maxBodyBytes = 1800 * 1024;
  static const downloadsPerRun = 30;
  static const _noFile = 'nofile:';

  // State keys.
  static const kEnabled = 'enabled';
  static const kPhotos = 'photos';
  static const kUser = 'user_id';
  static const kLinked = 'linked';
  static const kCursor = 'cursor';
  static const kPulled = 'pulled';
  static const kRestoreSeen = 'restore_seen';
  static const kLastSync = 'last_sync_at';

  MoneySyncStatus status = MoneySyncStatus.idle;
  String? message;

  /// Photos could not all be sent (e.g. the server's 500-photo limit).
  String? photoMessage;
  DateTime? lastSyncAt;
  bool enabled = false;
  bool photosOn = true;
  bool linked = false;
  int parkedCount = 0;
  int inboxCount = 0;

  bool _running = false;
  bool _again = false;
  bool _againLocal = true;
  bool _disposed = false;
  Completer<int>? _done;

  Map<String, SyncEntry> _entries = {};
  final Set<String> _touched = {};
  final Set<SyncEntry> _dropped = {};
  Map<String, PhotoState> _photos = {};
  final Set<String> _photosTouched = {};
  int? _restoreAt;

  bool get running => _running;

  void _set(MoneySyncStatus s, [String? m]) {
    status = s;
    message = m;
    _notify();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  /// Reads the switches. A different LifeOS account than last time starts
  /// over with sync off.
  Future<void> load({String? accountId}) async {
    final owner = await state.meta(kUser);
    if (accountId != null && owner != null && owner != accountId) {
      await state.reset(keepSwitches: false);
    }
    if (accountId != null) await state.setMeta(kUser, accountId);
    enabled = await state.meta(kEnabled) == '1';
    photosOn = await state.meta(kPhotos) != '0';
    linked = await state.meta(kLinked) == '1';
    lastSyncAt = DateTime.tryParse(await state.meta(kLastSync) ?? '');
    await _counts();
    _notify();
  }

  Future<void> _counts() async {
    final entries = await state.loadEntries();
    parkedCount = entries.values.where((e) => e.parkedHash != null).length;
    inboxCount = await state.inboxCount();
  }

  Future<void> setEnabled(bool on) async {
    enabled = on;
    await state.setMeta(kEnabled, on ? '1' : '0');
    if (!on) _set(MoneySyncStatus.idle);
    _notify();
  }

  Future<void> setPhotos(bool on) async {
    photosOn = on;
    await state.setMeta(kPhotos, on ? '1' : '0');
    _notify();
  }

  /// "Stop syncing and delete from server": the server deletes its copy,
  /// the phone keeps its data and forgets the sync state. Throws
  /// [ApiException] when the server cannot be reached.
  Future<void> stopAndDelete() async {
    while (_running) {
      await _done?.future;
    }
    await api.unlink();
    await state.reset();
    await state.setMeta(kEnabled, '0');
    enabled = false;
    linked = false;
    lastSyncAt = null;
    parkedCount = 0;
    inboxCount = 0;
    photoMessage = null;
    _set(MoneySyncStatus.idle);
  }

  /// Runs one sync; returns how many Money rows on the phone pulls changed.
  /// With [localOnly] (after a local edit) the server is called only when
  /// there is something to send. A call while one runs queues one more.
  Future<int> sync({bool localOnly = false}) {
    if (_running) {
      _again = true;
      _againLocal = _againLocal && localOnly;
      return _done!.future;
    }
    _running = true;
    _done = Completer<int>();
    final done = _done!;
    _run(localOnly).then(
      (n) {
        _running = false;
        done.complete(n);
        if (_again && !_disposed) {
          _again = false;
          final local = _againLocal;
          _againLocal = true;
          sync(localOnly: local);
        }
      },
      onError: (Object e) {
        _running = false;
        done.complete(0);
      },
    );
    return done.future;
  }

  Future<int> _run(bool localOnly) async {
    if (!enabled) return 0;
    var changed = 0;
    try {
      _entries = await state.loadEntries();
      _photos = await state.loadPhotos();
      _touched.clear();
      _dropped.clear();
      _photosTouched.clear();
      final restoreRaw = await _restoreValue();
      final seen = await state.meta(kRestoreSeen);
      _restoreAt = restoreRaw != null && restoreRaw != seen
          ? int.tryParse(restoreRaw)
          : null;
      var cursor = int.tryParse(await state.meta(kCursor) ?? '') ?? 0;
      var pulled = await state.meta(kPulled) == '1';
      linked = await state.meta(kLinked) == '1';
      if (!linked) {
        if (localOnly) return 0;
        _set(MoneySyncStatus.syncing);
        // First sync: the server drops old website-only money data.
        await api.link();
        await state.reset();
        await state.setMeta(kLinked, '1');
        linked = true;
        _entries = {};
        _photos = {};
        cursor = 0;
        pulled = false;
      }
      if (_restoreAt != null && _entries.isNotEmpty) {
        // A restore changed the rows: read the server's copy of everything
        // again so newer web edits win over the restored data.
        cursor = 0;
        pulled = false;
      }
      if (!pulled) {
        _set(MoneySyncStatus.syncing);
        // Pull everything before sending anything (first sync / restore).
        var more = true;
        while (more) {
          final reply = await _call({'cursor': cursor, 'changes': const []});
          changed += await _apply(reply['changes']);
          final next = reply['cursor'];
          if (next is num) cursor = next.toInt();
          await state.setMeta(kCursor, '$cursor');
          more = reply['more'] == true;
        }
        await state.setMeta(kPulled, '1');
      }
      var local = await _readLocal();
      _diff(local);
      await _save();
      if (restoreRaw != null) await state.setMeta(kRestoreSeen, restoreRaw);
      if (localOnly && !_hasPending) {
        await _counts();
        _notify();
        return changed;
      }
      _set(MoneySyncStatus.syncing);
      // Pulls can change rows here (a clash takes a row over, a delete
      // cascades): one more diff sends those at once.
      for (var pass = 0; pass < 2; pass++) {
        final before = changed;
        if (pass > 0) {
          local = await _readLocal();
          _diff(local);
          await _save();
          if (!_hasPending) break;
        }
        for (var round = 0; round < 10000; round++) {
          final batch = _nextBatch(local);
          Map<String, dynamic> reply;
          try {
            reply = await _call({
              'cursor': cursor,
              'changes': [for (final b in batch) b.$2],
            });
          } on ApiException catch (e) {
            final index = _badIndex(e);
            if ((e.status == 400 || e.status == 422) &&
                index != null &&
                index >= 0 &&
                index < batch.length) {
              // Nothing from this call was saved: park the bad change and
              // send the rest again.
              final p = batch[index].$1;
              p
                ..parkedHash = p.pendHash
                ..error = e.message
                ..pendHash = null
                ..pendAt = null
                ..pendDeleted = false;
              _touched.add(p.key);
              await _save();
              continue;
            }
            rethrow;
          }
          for (final (e, change) in batch) {
            if (e.col == MoneyCol.attachment && !e.pendDeleted) {
              final blob = (change['data'] as Map)['blob'];
              _photo(e.uid).known = blob == null ? null : jsonEncode(blob);
              _photosTouched.add(e.uid);
            }
            e
              ..hash = e.pendHash
              ..at = e.pendAt ?? e.at
              ..deleted = e.pendDeleted
              ..pendHash = null
              ..pendAt = null
              ..pendDeleted = false
              ..error = null;
            _touched.add(e.key);
          }
          await _save();
          final n = await _apply(reply['changes']);
          changed += n;
          final next = reply['cursor'];
          if (next is num) cursor = next.toInt();
          await state.setMeta(kCursor, '$cursor');
          final more = reply['more'] == true;
          if (!more && (batch.isEmpty || !_hasPending)) break;
        }
        if (changed == before) break;
      }
      if (photos != null && photosOn) {
        if (changed > 0) local = await _readLocal();
        await _photoStage(local);
      }
      lastSyncAt = _clock();
      await state.setMeta(kLastSync, lastSyncAt!.toIso8601String());
      await _counts();
      _set(MoneySyncStatus.synced);
    } on _NotLinked {
      await state.reset();
      await state.setMeta(kEnabled, '0');
      enabled = false;
      linked = false;
      await _counts();
      _set(
        MoneySyncStatus.error,
        'Money sync was stopped on the website. Turn it on again to sync.',
      );
    } on ApiException catch (e) {
      await _saveQuietly();
      if (e.status == 401) {
        _set(MoneySyncStatus.signedOut, 'Sign in again to sync your money.');
      } else if (e.status == 0 ||
          e.status == 404 ||
          e.status == 429 ||
          e.status >= 500) {
        _set(MoneySyncStatus.offline, e.message);
      } else {
        _set(MoneySyncStatus.error, e.message);
      }
    } catch (e) {
      await _saveQuietly();
      // Never log record contents: only the kind of failure.
      _set(
        MoneySyncStatus.error,
        'Money sync hit a problem (${e.runtimeType}). It will try again.',
      );
    }
    return changed;
  }

  Future<void> _saveQuietly() async {
    try {
      await _save();
    } catch (_) {}
  }

  Future<void> _save() async {
    await state.saveEntries([for (final k in _touched) ?_entries[k]]);
    _touched.clear();
    await state.deleteEntries(_dropped);
    _dropped.clear();
    await state.savePhotos([for (final u in _photosTouched) ?_photos[u]]);
    _photosTouched.clear();
  }

  bool get _hasPending => _entries.values.any((e) => e.pendHash != null);

  Future<Map<String, dynamic>> _call(Map<String, dynamic> body) async {
    for (var attempt = 0; ; attempt++) {
      try {
        return await api.sync(body);
      } on ApiException catch (e) {
        if (e.status == 429 && attempt < 2) {
          await Future<void>.delayed(retryDelay * (attempt + 1));
          continue;
        }
        if (e.status == 409 && _code(e) == 'not_linked') throw _NotLinked();
        rethrow;
      }
    }
  }

  static String? _code(ApiException e) {
    final b = e.body;
    if (b == null) return null;
    final c = b['code'] ?? b['error'];
    return c is String ? c : null;
  }

  static int? _badIndex(ApiException e) {
    final b = e.body;
    if (b == null) return null;
    final i =
        b['index'] ?? (b['details'] is Map ? b['details']['index'] : null);
    return i is num ? i.toInt() : null;
  }

  Future<String?> _restoreValue() async {
    final row =
        await (db.select(db.appSettings)
              ..where((s) => s.key.equals(SettingKeys.syncRestoredFrom)))
            .getSingleOrNull();
    return row?.value;
  }

  PhotoState _photo(String uid) => _photos[uid] ??= PhotoState(uid);

  // ------------------------------------------------------------ local

  Future<_Local> _readLocal() async {
    final local = _Local();
    final index = await MoneyIndex.load(db, tables);
    final cutoff = _clock()
        .subtract(Duration(days: snapshotDays))
        .millisecondsSinceEpoch;
    for (final t in tables.values) {
      final rows = [
        for (final r in await db.select(t.table).get())
          (r as DataClass).toJson(),
      ];
      final latest = <Object?, Map<String, dynamic>>{};
      if (t.col == MoneyCol.snapshot) {
        for (final j in rows) {
          final best = latest[j['accountId']];
          if (best == null ||
              (j['at'] as int) > (best['at'] as int) ||
              (j['at'] == best['at'] &&
                  (j['id'] as int) > (best['id'] as int))) {
            latest[j['accountId']] = j;
          }
        }
      }
      for (final j in rows) {
        final uid = j['uid'] as String?;
        if (uid == null) continue;
        local.present.add('${t.col}/$uid');
        if (t.col == MoneyCol.snapshot &&
            (j['at'] as int) < cutoff &&
            !identical(latest[j['accountId']], j)) {
          continue;
        }
        Map<String, dynamic>? blob;
        if (t.col == MoneyCol.attachment) {
          local.paths[uid] = j['filePath'] as String? ?? '';
          blob = await _blobFor(uid, j);
        }
        final data = encodeRow(t, j, index, blob: blob);
        final b = _Built(
          t.col,
          uid,
          data,
          t.hasUpdatedAt ? (j['updatedAt'] as num?)?.toInt() : null,
        );
        local.records[b.key] = b;
      }
    }
    final device = _Built(MoneyCol.device, 'me', {'tz': _timeZone()}, null);
    local.records[device.key] = device;
    local.present.add(device.key);
    return local;
  }

  Map<String, dynamic>? _known(String uid) {
    final k = _photos[uid]?.known;
    if (k == null) return null;
    try {
      final v = jsonDecode(k);
      return v is Map ? Map<String, dynamic>.from(v) : null;
    } catch (_) {
      return null;
    }
  }

  /// The `blob` of an attachment record: the prepared (shrunk) photo, or
  /// what the server has when the file is not here or photos are off.
  Future<Map<String, dynamic>?> _blobFor(
    String uid,
    Map<String, dynamic> json,
  ) async {
    final known = _known(uid);
    final ph = photos;
    if (ph == null || !photosOn) return known;
    final path = json['filePath'] as String? ?? '';
    final sig = await ph.signature(path);
    if (sig == null) return known;
    final ps = _photo(uid);
    if (ps.sig == sig) {
      if (ps.sha != null) return {'bytes': ps.bytes, 'sha256': ps.sha};
      return known;
    }
    final mime = photoMimes.contains(json['mimeType'])
        ? json['mimeType'] as String
        : 'image/jpeg';
    final bytes = await ph.prepare(path, mime);
    ps.sig = sig;
    _photosTouched.add(uid);
    if (bytes == null) {
      ps
        ..sha = null
        ..bytes = null
        ..error = 'This photo could not be made small enough to send.';
      return known;
    }
    ps
      ..sha = sha256Hex(bytes)
      ..bytes = bytes.length
      ..error = null;
    return {'bytes': ps.bytes, 'sha256': ps.sha};
  }

  /// Blob for an attachment while applying pulls (no new shrinking).
  Map<String, dynamic>? _blobNow(String uid) {
    final ps = _photos[uid];
    if (photos != null && photosOn && ps?.sha != null) {
      return {'bytes': ps!.bytes, 'sha256': ps.sha};
    }
    return _known(uid);
  }

  // ------------------------------------------------------------- diff

  void _diff(_Local local) {
    final now = _clock().millisecondsSinceEpoch;
    for (final r in local.records.values) {
      final e = _entries[r.key] ??= SyncEntry(r.col, r.uid);
      if (e.hash == r.hash && !e.deleted) {
        if (e.pendHash != null || e.parkedHash != null) {
          e
            ..pendHash = null
            ..pendAt = null
            ..pendDeleted = false
            ..parkedHash = null
            ..error = null;
          _touched.add(e.key);
        }
        continue;
      }
      if (e.parkedHash == r.hash) continue;
      if (e.pendHash == r.hash && !e.pendDeleted) continue;
      e
        ..pendHash = r.hash
        ..pendAt = _stamp(e, r.own, now)
        ..pendDeleted = false
        ..parkedHash = null
        ..error = null;
      _touched.add(e.key);
    }
    for (final e in _entries.values.toList()) {
      if (local.present.contains(e.key) || e.col == MoneyCol.device) continue;
      if (e.deleted && e.pendHash == null) continue;
      if (e.hash == null && !e.deleted) {
        // Made and removed on this phone before it was ever sent.
        _entries.remove(e.key);
        _touched.remove(e.key);
        _dropped.add(e);
        continue;
      }
      if (e.pendDeleted || e.parkedHash == deletedHash) continue;
      e
        ..pendHash = deletedHash
        ..pendAt = _stamp(e, null, now)
        ..pendDeleted = true
        ..parkedHash = null
        ..error = null;
      _touched.add(e.key);
    }
  }

  /// updatedAt of a detected change (docs/MONEY_SYNC.md §5).
  int _stamp(SyncEntry e, int? own, int now) {
    final base = e.hash == null ? 0 : e.at;
    if (own != null && own > base) return own;
    final restored = _restoreAt;
    if (restored != null) return restored;
    return now > base ? now : base + 1;
  }

  List<(SyncEntry, Map<String, dynamic>)> _nextBatch(_Local local) {
    final pending = _entries.values.where((e) => e.pendHash != null).toList()
      ..sort((a, b) {
        final r = MoneyCol.rank(a.col).compareTo(MoneyCol.rank(b.col));
        return a.pendDeleted ? -r : r;
      });
    final out = <(SyncEntry, Map<String, dynamic>)>[];
    var size = 0;
    for (final e in pending) {
      Map<String, dynamic> change;
      if (e.pendDeleted) {
        change = {
          'col': e.col,
          'id': e.uid,
          'updatedAt': e.pendAt,
          'deleted': true,
          'data': const <String, dynamic>{},
        };
      } else {
        final r = local.records[e.key];
        if (r == null || r.hash != e.pendHash) continue;
        change = {
          'col': e.col,
          'id': e.uid,
          'updatedAt': e.pendAt,
          'deleted': false,
          'data': r.data,
        };
      }
      final bytes = jsonEncode(change).length;
      if (out.isNotEmpty && size + bytes > maxBodyBytes) break;
      size += bytes;
      out.add((e, change));
      if (out.length >= batchSize) break;
    }
    return out;
  }

  // ------------------------------------------------------------ apply

  /// Writes pulled records (and the inbox) into the SpendSense database
  /// in one transaction. Returns how many rows changed.
  Future<int> _apply(Object? raw) async {
    final incoming = <String, Map<String, dynamic>>{};
    for (final x in raw is List ? raw : const []) {
      if (x is! Map) continue;
      final env = Map<String, dynamic>.from(x);
      if (env['col'] is! String ||
          env['id'] is! String ||
          env['updatedAt'] is! num) {
        continue;
      }
      final key = '${env['col']}/${env['id']}';
      final old = incoming[key];
      if (old == null ||
          (old['updatedAt'] as num) <= (env['updatedAt'] as num)) {
        incoming[key] = env;
      }
    }
    final inbox = await state.loadInbox();
    for (final i in inbox) {
      incoming.putIfAbsent(i.key, () => i.envelope);
    }
    if (incoming.isEmpty) return 0;
    var changed = 0;
    final waiting = <String, InboxItem>{};
    final records = <Map<String, dynamic>>[];
    for (final env in incoming.values) {
      final col = env['col'] as String;
      if (col == MoneyCol.device) {
        _applyDevice(env);
      } else if (tables.containsKey(col)) {
        records.add(env);
      }
    }
    try {
      await db.transaction(() async {
        final index = await MoneyIndex.load(db, tables);
        final ups = records.where((e) => e['deleted'] != true).toList()
          ..sort(
            (a, b) => MoneyCol.rank(
              a['col'] as String,
            ).compareTo(MoneyCol.rank(b['col'] as String)),
          );
        final dels = records.where((e) => e['deleted'] == true).toList()
          ..sort(
            (a, b) => MoneyCol.rank(
              b['col'] as String,
            ).compareTo(MoneyCol.rank(a['col'] as String)),
          );
        var queue = ups;
        while (queue.isNotEmpty) {
          final next = <Map<String, dynamic>>[];
          var progress = false;
          for (final env in queue) {
            final key = '${env['col']}/${env['id']}';
            try {
              if (await _upsert(env, index)) changed++;
              waiting.remove(key);
              progress = true;
            } on ApplyWait catch (w) {
              next.add(env);
              waiting[key] = InboxItem(env, w.reason);
            } catch (e) {
              waiting[key] = InboxItem(env, _reason(e));
            }
          }
          if (!progress) break;
          queue = next;
        }
        for (final env in dels) {
          final key = '${env['col']}/${env['id']}';
          try {
            if (await _remove(env, index)) changed++;
            waiting.remove(key);
          } catch (e) {
            waiting[key] = InboxItem(env, _reason(e));
          }
        }
      });
    } catch (_) {
      // Rolled back: forget what this attempt decided.
      _entries = await state.loadEntries();
      _photos = await state.loadPhotos();
      _touched.clear();
      _photosTouched.clear();
      rethrow;
    }
    await state.removeInbox(
      incoming.keys.where((k) => !waiting.containsKey(k)),
    );
    await state.putInbox(waiting.values);
    await _save();
    return changed;
  }

  static String _reason(Object e) {
    final s = '$e';
    if (s.contains('UNIQUE')) return 'Clashes with a row on this phone.';
    if (s.contains('FOREIGN KEY')) return 'Still used by other rows.';
    if (s.contains('CHECK')) return 'A value is out of range.';
    return 'Could not be saved on this phone (${e.runtimeType}).';
  }

  void _applyDevice(Map<String, dynamic> env) {
    final at = (env['updatedAt'] as num).toInt();
    final e = _entries['${MoneyCol.device}/me'] ??= SyncEntry(
      MoneyCol.device,
      'me',
    );
    final deleted = env['deleted'] == true;
    e
      ..hash = deleted
          ? deletedHash
          : recordHash(Map<String, dynamic>.from(env['data'] as Map? ?? {}))
      ..at = at
      ..deleted = deleted;
    // The phone owns its time zone: a newer local value is sent again.
    if (e.pendAt != null && e.pendAt! <= at) {
      e
        ..pendHash = null
        ..pendAt = null;
    }
    _touched.add(e.key);
  }

  Future<Map<String, dynamic>?> _rowWhere(
    MoneyTable t,
    Expression<bool> Function() where,
  ) async {
    final r = await (db.select(
      t.table,
    )..where((_) => where())).getSingleOrNull();
    return r == null ? null : (r as DataClass).toJson();
  }

  Map<String, dynamic> _encode(
    MoneyTable t,
    Map<String, dynamic> json,
    MoneyIndex index,
  ) => encodeRow(
    t,
    json,
    index,
    blob: t.col == MoneyCol.attachment ? _blobNow(json['uid'] as String) : null,
  );

  /// When the local copy was last changed, for a conflict with a pull.
  int _localAt(
    MoneyTable t,
    SyncEntry? e,
    Map<String, dynamic> data,
    String h,
  ) {
    if (e != null && e.pendHash == h && e.pendAt != null) return e.pendAt!;
    final own = t.hasUpdatedAt ? (data['updatedAt'] as num?)?.toInt() : null;
    final base = e?.hash == null ? 0 : e!.at;
    if (own != null && own > base) return own;
    final restored = _restoreAt;
    if (restored != null) return restored;
    if (e == null) return 0;
    return _clock().millisecondsSinceEpoch;
  }

  SyncEntry _entry(String col, String uid) =>
      _entries['$col/$uid'] ??= SyncEntry(col, uid);

  void _agree(String col, String uid, String hash, int at, bool deleted) {
    final e = _entry(col, uid)
      ..hash = hash
      ..at = at
      ..deleted = deleted
      ..pendHash = null
      ..pendAt = null
      ..pendDeleted = false
      ..parkedHash = null
      ..error = null;
    _touched.add(e.key);
  }

  /// The local copy is newer: remember the server's version so the next
  /// diff sends ours.
  void _keepLocal(String col, String uid, int at, bool deleted) {
    final e = _entry(col, uid)
      ..hash = 'server:$at'
      ..at = at
      ..deleted = deleted;
    _touched.add(e.key);
  }

  bool _isDeleted(String col, String uid) {
    final e = _entries['$col/$uid'];
    return e != null && (e.deleted || e.pendDeleted);
  }

  Future<bool> _upsert(Map<String, dynamic> env, MoneyIndex index) async {
    final col = env['col'] as String;
    final uid = env['id'] as String;
    final at = (env['updatedAt'] as num).toInt();
    final data = Map<String, dynamic>.from(env['data'] as Map? ?? const {});
    final t = tables[col]!;
    final e = _entries['$col/$uid'];
    // (After a restore the row may differ from what was agreed: check it.)
    if (_restoreAt == null &&
        e != null &&
        e.pendHash == null &&
        e.hash != null &&
        !e.deleted &&
        e.at == at) {
      return false; // Our own change coming back, or already applied.
    }
    final row = await _rowWhere(t, () => t.uidColumn.equals(uid));
    if (row != null) {
      final id = row['id'] as int;
      final mine = _encode(t, row, index);
      final h = recordHash(mine);
      final dirty = e == null || e.pendHash != null || e.hash != h || e.deleted;
      if (dirty && _localAt(t, e, mine, h) > at) {
        _keepLocal(col, uid, at, false);
        return false;
      }
      final values = decodeData(
        t,
        data,
        index,
        isDeleted: _isDeleted,
        keep: col == MoneyCol.attachment ? const {'mimeType'} : const {},
      );
      await updateValues(db, t, id, values);
      _afterWrite(col, uid, data);
      final after = await _rowWhere(t, () => t.idColumn.equals(id));
      final h2 = recordHash(_encode(t, after!, index));
      _agree(col, uid, h2, at, false);
      return h2 != h;
    }
    if (e != null && e.hash != null && !e.deleted) {
      // Deleted on this phone since the last agreement.
      final la = e.pendDeleted && e.pendAt != null
          ? e.pendAt!
          : (_restoreAt ?? _clock().millisecondsSinceEpoch);
      if (la > at) {
        _keepLocal(col, uid, at, false);
        return false;
      }
    }
    final values = decodeData(t, data, index, isDeleted: _isDeleted);
    values['uid'] = Variable<String>(uid);
    if (col == MoneyCol.attachment) {
      final mime = photoMimes.contains(data['mimeType'])
          ? data['mimeType'] as String
          : 'image/jpeg';
      values['file_path'] = Variable<String>(
        await photos?.pathFor(uid, mime) ?? '',
      );
    }
    int id;
    try {
      id = await insertValues(db, t, values);
    } catch (err) {
      if (t.naturalKey.isEmpty || !'$err'.contains('UNIQUE')) rethrow;
      // Same name / key as a row already here: that row becomes this record
      // (its old uid is sent as deleted by the next diff).
      final other = await _rowWhere(t, () {
        Expression<bool>? cond;
        for (final k in t.naturalKey) {
          final c = t.columns[k]!;
          final v = values[c.name];
          final part = v == null ? c.isNull() : c.equalsExp(v);
          cond = cond == null ? part : cond & part;
        }
        return cond!;
      });
      if (other == null) rethrow;
      id = other['id'] as int;
      await updateValues(db, t, id, values);
      index.remove(col, id);
    }
    index.put(col, id, uid);
    _afterWrite(col, uid, data);
    final after = await _rowWhere(t, () => t.idColumn.equals(id));
    _agree(col, uid, recordHash(_encode(t, after!, index)), at, false);
    return true;
  }

  void _afterWrite(String col, String uid, Map<String, dynamic> data) {
    if (col != MoneyCol.attachment) return;
    final blob = data['blob'];
    final ps = _photo(uid)..known = blob is Map ? jsonEncode(blob) : null;
    if (ps.error?.startsWith(_noFile) ?? false) ps.error = null;
    _photosTouched.add(uid);
  }

  Future<bool> _remove(Map<String, dynamic> env, MoneyIndex index) async {
    final col = env['col'] as String;
    final uid = env['id'] as String;
    final at = (env['updatedAt'] as num).toInt();
    final t = tables[col]!;
    final e = _entries['$col/$uid'];
    final row = await _rowWhere(t, () => t.uidColumn.equals(uid));
    if (row == null) {
      _agree(col, uid, deletedHash, at, true);
      return false;
    }
    final mine = _encode(t, row, index);
    final h = recordHash(mine);
    final dirty = e == null || e.pendHash != null || e.hash != h || e.deleted;
    if (dirty && _localAt(t, e, mine, h) > at) {
      _keepLocal(col, uid, at, true);
      return false;
    }
    final id = row['id'] as int;
    await (db.delete(t.table)..where((_) => t.idColumn.equals(id))).go();
    index.remove(col, id);
    _agree(col, uid, deletedHash, at, true);
    return true;
  }

  // ----------------------------------------------------------- photos

  /// Uploads photos whose record the server accepted, then downloads a few
  /// photos added on the website.
  Future<void> _photoStage(_Local local) async {
    final ph = photos!;
    photoMessage = null;
    for (final r in local.records.values) {
      if (r.col != MoneyCol.attachment) continue;
      final blob = r.data['blob'];
      final sha = blob is Map ? blob['sha256'] : null;
      if (sha is! String) continue;
      final e = _entries[r.key];
      if (e == null || e.hash != r.hash || e.deleted) continue;
      final ps = _photo(r.uid);
      if (ps.uploaded == sha || ps.uploaded == 'failed:$sha') continue;
      final path = local.paths[r.uid] ?? '';
      final mime = r.data['mimeType'] as String;
      final bytes = await ph.prepare(path, mime);
      if (bytes == null) continue;
      if (sha256Hex(bytes) != sha) {
        ps.sig = null; // Changed since: prepare again next time.
        _photosTouched.add(r.uid);
        continue;
      }
      try {
        await api.putBlob(r.uid, bytes, mime);
        ps
          ..uploaded = sha
          ..error = null;
        _photosTouched.add(r.uid);
      } on ApiException catch (e) {
        final code = _code(e);
        if (e.status == 404) continue; // Record not there yet.
        if (e.status == 409) {
          ps.sig = null;
          _photosTouched.add(r.uid);
          continue;
        }
        if (code == 'photo_limit') {
          photoMessage = e.message;
          break;
        }
        if (e.status == 400 || e.status == 413) {
          ps
            ..uploaded = 'failed:$sha'
            ..error = e.message;
          _photosTouched.add(r.uid);
          continue;
        }
        break; // Offline / busy: next run.
      }
    }
    var downloads = 0;
    final now = _clock().millisecondsSinceEpoch;
    for (final r in local.records.values) {
      if (downloads >= downloadsPerRun) break;
      if (r.col != MoneyCol.attachment) continue;
      final path = local.paths[r.uid] ?? '';
      if (await ph.signature(path) != null) continue;
      // The server may not have the bytes (yet): ask again after a day or
      // when the record changes.
      final ps = _photo(r.uid);
      final tried = ps.error != null && ps.error!.startsWith(_noFile)
          ? int.tryParse(ps.error!.substring(_noFile.length))
          : null;
      if (tried != null &&
          now - tried < const Duration(days: 1).inMilliseconds) {
        continue;
      }
      Uint8List? bytes;
      try {
        bytes = await api.photo(r.uid);
      } on ApiException {
        break;
      }
      downloads++;
      if (bytes == null) {
        ps.error = '$_noFile$now';
        _photosTouched.add(r.uid);
        continue;
      }
      final dest = await ph.pathFor(r.uid, r.data['mimeType'] as String);
      await ph.write(dest, bytes);
      if (dest != path) {
        await (db.update(db.attachments)..where((a) => a.uid.equals(r.uid)))
            .write(AttachmentsCompanion(filePath: Value(dest)));
      }
      final sha = sha256Hex(bytes);
      _photo(r.uid)
        ..sig = await ph.signature(dest)
        ..sha = sha
        ..bytes = bytes.length
        ..uploaded = sha
        ..error = null;
      _photosTouched.add(r.uid);
    }
    await _save();
  }

  /// Fresh start: the next sync links and pulls everything again.
  Future<void> reset() async {
    await state.reset();
    linked = false;
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}
