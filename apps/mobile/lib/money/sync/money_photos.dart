import 'dart:io';

import 'package:crypto/crypto.dart' as crypto;
import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Photo files for Money sync: the shrunk copy that is uploaded and the
/// folder web photos are downloaded into.
class MoneyPhotos {
  MoneyPhotos({required this.folder});

  /// Where downloaded photos go (the same "attachments" folder SpendSense
  /// uses).
  final Future<Directory> Function() folder;

  static MoneyPhotos device() => MoneyPhotos(
    folder: () async => Directory(
      p.join((await getApplicationDocumentsDirectory()).path, 'attachments'),
    ),
  );

  static const maxSide = 1280;
  static const targetBytes = 400 * 1024;
  static const maxBytes = 1536 * 1024;

  /// Size + modified time, or null when the file is missing.
  Future<String?> signature(String path) async {
    if (path.isEmpty) return null;
    try {
      final st = await File(path).stat();
      if (st.type != FileSystemEntityType.file) return null;
      return '${st.size}:${st.modified.millisecondsSinceEpoch}';
    } catch (_) {
      return null;
    }
  }

  /// The bytes to upload for [path]: a JPEG shrunk to [maxSide] px
  /// (quality ~70, at most [targetBytes] when possible); PNG / WebP are
  /// sent as they are. Null when the file is missing, unreadable or still
  /// over [maxBytes].
  Future<Uint8List?> prepare(String path, String mime) async {
    Uint8List raw;
    try {
      raw = await File(path).readAsBytes();
    } catch (_) {
      return null;
    }
    if (mime != 'image/jpeg') return raw.length <= maxBytes ? raw : null;
    final out = await compute(shrinkJpeg, raw);
    if (out == null || out.length > maxBytes) return null;
    return out;
  }

  /// Planned local path for a photo that comes from the server.
  Future<String> pathFor(String uid, String mime) async {
    final dir = await folder();
    final ext = switch (mime) {
      'image/png' => 'png',
      'image/webp' => 'webp',
      _ => 'jpg',
    };
    return p.join(dir.path, 'sync_$uid.$ext');
  }

  Future<void> write(String path, Uint8List bytes) async {
    final f = File(path);
    await f.parent.create(recursive: true);
    await f.writeAsBytes(bytes, flush: true);
  }
}

String sha256Hex(List<int> bytes) => crypto.sha256.convert(bytes).toString();

/// Decodes any picture, fits it in 1280 px and encodes a JPEG (q70, lower
/// when needed to reach ~400 KB). Same input → same bytes. Null when it
/// cannot be decoded.
Uint8List? shrinkJpeg(Uint8List raw) {
  img.Image? image;
  try {
    image = img.decodeImage(raw);
  } catch (_) {
    return null;
  }
  if (image == null) return null;
  image = img.bakeOrientation(image);
  final side = image.width > image.height ? image.width : image.height;
  if (side > MoneyPhotos.maxSide) {
    image = image.width >= image.height
        ? img.copyResize(image, width: MoneyPhotos.maxSide)
        : img.copyResize(image, height: MoneyPhotos.maxSide);
  }
  var out = Uint8List(0);
  for (final q in const [70, 55, 40]) {
    out = img.encodeJpg(image, quality: q);
    if (out.length <= MoneyPhotos.targetBytes) return out;
  }
  // Still big (a very detailed picture): smaller size as a last step.
  if (out.length > MoneyPhotos.maxBytes) {
    final small = image.width >= image.height
        ? img.copyResize(image, width: 960)
        : img.copyResize(image, height: 960);
    out = img.encodeJpg(small, quality: 50);
  }
  return out;
}
