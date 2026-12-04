import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../auth/auth_api.dart' show ApiException;
import '../data/gym_store.dart';
import '../data/models.dart';

/// Sends one `POST /api/gym/sync` body and returns the reply.
typedef GymTransport =
    Future<Map<String, dynamic>> Function(Map<String, dynamic> body);

enum GymSyncStatus { idle, syncing, synced, offline, signedOut, error }

/// Two-way sync with the server (docs/GYM.md §4): push dirty records (at
/// most 500 per call), apply what comes back by last-write-wins, and keep
/// calling while `more` is true. Never throws; [status] says how it went.
class GymSync extends ChangeNotifier {
  GymSync(this.store, this.transport, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final GymStore store;
  final GymTransport transport;
  final DateTime Function() _clock;

  static const batchSize = 500;
  static const cursorKey = 'sync_cursor';
  static const lastSyncKey = 'sync_last_at';
  static const parkedKey = 'sync_parked';

  /// Why the server refused a record ("col/id" → error). Parked records
  /// stay on the phone and are not resent until edited again.
  final Map<String, String> _parked = {};

  /// Errors of records still parked (edited ones are retried).
  Map<String, String> get parked => {
    for (final e in _parked.entries)
      if (_isParked(e.key)) e.key: e.value,
  };

  bool _isParked(String key) {
    final i = key.indexOf('/');
    final r = store.record(key.substring(0, i), key.substring(i + 1));
    return r != null && r.dirty == Dirty.rejected;
  }

  GymSyncStatus status = GymSyncStatus.idle;
  String? message;
  DateTime? lastSyncAt;
  bool _running = false;
  bool _again = false;
  bool _disposed = false;
  Completer<void>? _done;

  bool get running => _running;

  /// Changes on this phone that the server does not have yet.
  bool get pending => store.hasDirty;

  void _set(GymSyncStatus s, [String? m]) {
    status = s;
    message = m;
    if (!_disposed) notifyListeners();
  }

  Future<void> loadState() async {
    lastSyncAt = DateTime.tryParse(await store.meta(lastSyncKey) ?? '');
    try {
      final raw = await store.meta(parkedKey);
      if (raw != null) {
        _parked.addAll(Map<String, String>.from(jsonDecode(raw) as Map));
      }
    } catch (_) {}
  }

  /// Runs one sync. A call while one is running queues one more run.
  Future<void> sync() {
    if (_running) {
      _again = true;
      return _done!.future;
    }
    _running = true;
    _done = Completer<void>();
    final done = _done!;
    _run().whenComplete(() {
      _running = false;
      done.complete();
      if (_again && !_disposed) {
        _again = false;
        sync();
      }
    });
    return done.future;
  }

  Future<void> _run() async {
    _set(GymSyncStatus.syncing);
    try {
      var cursor = int.tryParse(await store.meta(cursorKey) ?? '') ?? 0;
      for (var round = 0; round < 500; round++) {
        final batch = store.dirtyRecords().take(batchSize).toList();
        Map<String, dynamic> reply;
        try {
          reply = await transport({
            'cursor': cursor,
            'changes': [for (final r in batch) r.toEnvelope()],
          });
        } on ApiException catch (e) {
          final index = _badIndex(e);
          if (e.status == 400 && index != null && index < batch.length) {
            // One bad record: keep it on the phone, send the rest.
            final r = batch[index];
            await store.markRejected(r);
            _parked[r.key] = e.message;
            _parked.removeWhere((k, _) => !_isParked(k));
            await store.setMeta(parkedKey, jsonEncode(_parked));
            continue;
          }
          rethrow;
        }
        await store.markClean(batch);
        final changes = [
          for (final raw in reply['changes'] as List? ?? const [])
            ?GymRecord.fromEnvelope(raw),
        ];
        await store.applyRemote(changes);
        final next = reply['cursor'];
        if (next is num) cursor = next.toInt();
        await store.setMeta(cursorKey, '$cursor');
        final more = reply['more'] == true;
        if (!more && !store.hasDirty) break;
        if (!more && batch.isEmpty) break;
      }
      lastSyncAt = _clock();
      await store.setMeta(lastSyncKey, lastSyncAt!.toIso8601String());
      _set(GymSyncStatus.synced);
    } on ApiException catch (e) {
      if (e.status == 401) {
        _set(GymSyncStatus.signedOut, 'Sign in again to sync your gym data.');
      } else if (e.status == 0 || e.status == 404 || e.status >= 500) {
        _set(GymSyncStatus.offline, e.message);
      } else {
        _set(GymSyncStatus.error, e.message);
      }
    } catch (e) {
      _set(GymSyncStatus.offline, '$e');
    }
  }

  static int? _badIndex(ApiException e) {
    final b = e.body;
    if (b == null) return null;
    final i =
        b['index'] ?? (b['details'] is Map ? b['details']['index'] : null);
    return i is num ? i.toInt() : null;
  }

  /// Fresh start (account changed): the next sync pulls everything.
  Future<void> reset() => store.setMeta(cursorKey, null);

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
