import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

/// In-memory stand-in for the Google Drive v3 REST API (appDataFolder only).
/// Validates what SpendSense sends: bearer token, multipart body, parents.
class FakeDriveServer {
  final files = <String, ({String name, Uint8List bytes, DateTime created, List parents, Map props})>{};
  final requests = <http.Request>[];
  String validToken = 'test-token';
  int fail401Once = 0;
  int _id = 0;
  DateTime clock = DateTime.utc(2026, 11, 16, 9);
  String email = 'me@example.com';

  late final MockClient client = MockClient((req) async {
    requests.add(req);
    if (fail401Once > 0) {
      fail401Once--;
      return http.Response('{"error":"expired"}', 401);
    }
    if (req.headers['Authorization'] != 'Bearer $validToken') return http.Response('{}', 401);
    final u = req.url;
    if (u.path == '/drive/v3/about') {
      return http.Response(
        jsonEncode({
          'user': {'emailAddress': email},
        }),
        200,
      );
    }
    if (u.path == '/upload/drive/v3/files' && req.method == 'POST') {
      final boundary = RegExp(r'boundary=(.+)$').firstMatch(req.headers['Content-Type']!)!.group(1)!;
      final raw = req.bodyBytes;
      final text = latin1.decode(raw);
      final parts = text.split('--$boundary');
      final meta = jsonDecode(parts[1].split('\r\n\r\n')[1].trim()) as Map<String, dynamic>;
      final dataPart = parts[2];
      final body = dataPart.substring(dataPart.indexOf('\r\n\r\n') + 4, dataPart.length - 2);
      final id = 'f${++_id}';
      clock = clock.add(const Duration(minutes: 1));
      files[id] = (
        name: meta['name'] as String,
        bytes: Uint8List.fromList(latin1.encode(body)),
        created: clock,
        parents: meta['parents'] as List,
        props: (meta['appProperties'] as Map?) ?? const {},
      );
      return http.Response(jsonEncode(_json(id)), 200);
    }
    if (u.path == '/drive/v3/files' && req.method == 'GET') {
      if (u.queryParameters['spaces'] != 'appDataFolder') return http.Response('{}', 400);
      final list = files.keys.map(_json).toList()
        ..sort((a, b) => (b['createdTime'] as String).compareTo(a['createdTime'] as String));
      return http.Response(jsonEncode({'files': list}), 200);
    }
    final m = RegExp(r'^/drive/v3/files/([^/]+)$').firstMatch(u.path);
    if (m != null) {
      final f = files[m.group(1)];
      if (f == null) return http.Response('{}', 404);
      if (req.method == 'DELETE') {
        files.remove(m.group(1));
        return http.Response('', 204);
      }
      if (u.queryParameters['alt'] == 'media') return http.Response.bytes(f.bytes, 200);
    }
    return http.Response('{}', 404);
  });

  Map<String, dynamic> _json(String id) {
    final f = files[id]!;
    return {
      'id': id,
      'name': f.name,
      'size': '${f.bytes.length}',
      'createdTime': f.created.toIso8601String(),
      if (f.props.isNotEmpty) 'appProperties': f.props,
    };
  }
}
