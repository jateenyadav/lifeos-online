import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart' as crypto;

/// Stable row ids (schema v6). Int ids change on every restore; `uid` travels
/// inside backups and is what LifeOS sync uses as the record id.
///
/// Shape: 24 lowercase hex chars (96 bits), the same as a Mongo ObjectId.
final Random _rnd = Random.secure();

/// A new random uid: 12 random bytes as 24 lowercase hex chars.
String newUid() {
  final sb = StringBuffer();
  for (var i = 0; i < 12; i++) {
    sb.write(_rnd.nextInt(256).toRadixString(16).padLeft(2, '0'));
  }
  return sb.toString();
}

/// Fixed uid of a system category, the same on every install:
/// first 24 hex chars of sha1('sys:' + name) (name as UTF-8).
String systemCategoryUid(String name) => crypto.sha1.convert(utf8.encode('sys:$name')).toString().substring(0, 24);
