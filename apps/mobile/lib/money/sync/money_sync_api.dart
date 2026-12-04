import 'dart:typed_data';

import '../../auth/auth_controller.dart';

/// The server's Money sync routes (docs/MONEY_SYNC.md §4). Failures throw
/// [ApiException] (status 0 = offline).
abstract class MoneySyncApi {
  /// `POST /api/money/sync` {cursor, changes} → {cursor, more, changes}.
  Future<Map<String, dynamic>> sync(Map<String, dynamic> body);

  /// `POST /api/money/link`: first sync (idempotent).
  Future<Map<String, dynamic>> link();

  /// `DELETE /api/money/link`: stop syncing, the server deletes its copy.
  Future<void> unlink();

  /// `GET /api/money/sync/status` → {linked, lastPhoneSyncAt, seq}.
  Future<Map<String, dynamic>> status();

  /// `PUT /api/money/sync/blobs/:id` with the photo bytes.
  Future<void> putBlob(String id, Uint8List bytes, String mime);

  /// `GET /api/money/photos/:id`; null when the server has no bytes (404).
  Future<Uint8List?> photo(String id);
}

/// [MoneySyncApi] over the signed-in LifeOS session.
class HttpMoneySyncApi implements MoneySyncApi {
  HttpMoneySyncApi(this.auth);
  final AuthController auth;

  @override
  Future<Map<String, dynamic>> sync(Map<String, dynamic> body) =>
      auth.moneySyncRequest('/sync', method: 'POST', body: body);

  @override
  Future<Map<String, dynamic>> link() =>
      auth.moneySyncRequest('/link', method: 'POST', body: const {});

  @override
  Future<void> unlink() => auth.moneySyncRequest('/link', method: 'DELETE');

  @override
  Future<Map<String, dynamic>> status() =>
      auth.moneySyncRequest('/sync/status');

  @override
  Future<void> putBlob(String id, Uint8List bytes, String mime) =>
      auth.moneySyncPut('/sync/blobs/$id', bytes, mime);

  @override
  Future<Uint8List?> photo(String id) => auth.moneySyncBytes('/photos/$id');
}
