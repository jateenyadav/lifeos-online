import 'dart:typed_data';

import 'package:crypto/crypto.dart' as crypto;
import 'package:lifeos_mobile/auth/auth_api.dart';
import 'package:lifeos_mobile/money/sync/money_sync_api.dart';

/// In-memory LifeOS server with the MONEY_SYNC.md §4 rules: last write wins
/// on updatedAt (a tie keeps the stored copy), a per-user seq cursor,
/// paging with `more`, one bad change → 400 {error, index} and nothing
/// saved, link / unlink, photo blobs.
class FakeMoneyServer implements MoneySyncApi {
  final Map<String, Map<String, dynamic>> rows = {};
  final Map<String, Uint8List> blobs = {};
  final List<String> log = [];
  final List<Map<String, dynamic>> calls = [];
  int seq = 0;
  int pageSize = 1000;
  bool linked = false;
  bool offline = false;
  int linkCalls = 0;

  /// Refuses a change (400 with its index) while this returns a message.
  String? Function(Map<String, dynamic> change)? reject;

  static final _uid = RegExp(r'^[0-9a-f]{24}$');

  Map<String, dynamic>? record(String col, String id) => rows['$col/$id'];

  /// A website edit: saved with the next seq.
  void webPut(
    String col,
    String id,
    Map<String, dynamic> data, {
    required int at,
    bool deleted = false,
  }) {
    rows['$col/$id'] = {
      'col': col,
      'id': id,
      'updatedAt': at,
      'deleted': deleted,
      'data': deleted ? <String, dynamic>{} : data,
      'seq': ++seq,
    };
  }

  void _online() {
    if (offline) throw const ApiException('Cannot reach the server.');
  }

  @override
  Future<Map<String, dynamic>> sync(Map<String, dynamic> body) async {
    _online();
    log.add('sync');
    calls.add(body);
    if (!linked) {
      throw const ApiException(
        'not linked',
        status: 409,
        body: {
          'message': 'Money sync is not turned on.',
          'code': 'not_linked',
          'error': 'Money sync is not turned on.',
        },
      );
    }
    final changes = (body['changes'] as List).cast<Map<String, dynamic>>();
    if (changes.length > 500) throw StateError('more than 500 changes');
    for (var i = 0; i < changes.length; i++) {
      final c = changes[i];
      final id = c['id'] as String;
      final bad = c['col'] == 'device' ? id != 'me' : !_uid.hasMatch(id);
      final msg = bad ? 'id: bad uid' : reject?.call(c);
      if (msg != null) {
        throw ApiException(
          msg,
          status: 400,
          body: {'message': msg, 'error': 'bad_change', 'index': i},
        );
      }
    }
    for (final c in changes) {
      final key = '${c['col']}/${c['id']}';
      final old = rows[key];
      if (old != null && (old['updatedAt'] as int) >= (c['updatedAt'] as int)) {
        continue;
      }
      rows[key] = {
        'col': c['col'],
        'id': c['id'],
        'updatedAt': c['updatedAt'],
        'deleted': c['deleted'] == true,
        'data': c['deleted'] == true
            ? <String, dynamic>{}
            : Map<String, dynamic>.from(c['data'] as Map),
        'seq': ++seq,
      };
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

  @override
  Future<Map<String, dynamic>> link() async {
    _online();
    log.add('link');
    linkCalls++;
    if (!linked) {
      rows.clear();
      blobs.clear();
      linked = true;
    }
    return {'linked': true, 'lastPhoneSyncAt': null, 'seq': seq, 'removed': 0};
  }

  @override
  Future<void> unlink() async {
    _online();
    log.add('unlink');
    rows.clear();
    blobs.clear();
    linked = false;
  }

  @override
  Future<Map<String, dynamic>> status() async {
    _online();
    return {'linked': linked, 'lastPhoneSyncAt': null, 'seq': seq};
  }

  @override
  Future<void> putBlob(String id, Uint8List bytes, String mime) async {
    _online();
    log.add('blob:$id');
    final rec = rows['attachment/$id'];
    if (rec == null || rec['deleted'] == true) {
      throw const ApiException(
        'no record',
        status: 404,
        body: {
          'message': 'No such photo record.',
          'code': 'no_record',
          'error': 'No such photo record.',
        },
      );
    }
    final sha = crypto.sha256.convert(bytes).toString();
    final want = (rec['data']['blob'] as Map?)?['sha256'];
    if (want != null && want != sha) {
      throw const ApiException(
        'mismatch',
        status: 409,
        body: {
          'message': 'Photo does not match.',
          'code': 'hash_mismatch',
          'error': 'Photo does not match.',
        },
      );
    }
    blobs[id] = bytes;
  }

  @override
  Future<Uint8List?> photo(String id) async {
    _online();
    log.add('photo:$id');
    return blobs[id];
  }

  /// Live (not deleted) records of a collection.
  List<Map<String, dynamic>> live(String col) => [
    for (final r in rows.values)
      if (r['col'] == col && r['deleted'] != true) r,
  ];
}
