import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../features/import/screenshot_import_screen.dart' show screenshotPickerProvider;

/// Copies a picked image into the app's own folder (documents/attachments),
/// so it stays even if the original is deleted from the gallery. Returns the new path.
final photoStoreProvider = Provider<Future<String> Function(String srcPath, String prefix)>(
  (ref) => (src, prefix) async {
    final dir = Directory(p.join((await getApplicationDocumentsDirectory()).path, 'attachments'));
    await dir.create(recursive: true);
    final ext = p.extension(src).isEmpty ? '.jpg' : p.extension(src);
    final dest = p.join(dir.path, '${prefix}_${DateTime.now().microsecondsSinceEpoch}$ext');
    await File(src).copy(dest);
    return dest;
  },
);

/// Lets the user choose an image and keeps a copy in the app. Null = cancelled.
Future<String?> pickAndKeepPhoto(WidgetRef ref, String prefix) async {
  final src = await ref.read(screenshotPickerProvider)();
  if (src == null) return null;
  return ref.read(photoStoreProvider)(src, prefix);
}

/// Image from a file, with a plain placeholder if the file is gone.
Widget photoFile(String path, {double? width, double? height, BoxFit fit = BoxFit.cover}) => Image.file(
  File(path),
  width: width,
  height: height,
  fit: fit,
  errorBuilder: (_, _, _) => Container(
    width: width,
    height: height,
    color: Colors.black26,
    alignment: Alignment.center,
    child: const Icon(Icons.broken_image_outlined),
  ),
);

/// Full-screen photo with pinch zoom. [onDelete] adds a "Remove" button.
Future<void> showPhotoViewer(BuildContext context, String path, {Future<void> Function()? onDelete}) {
  return Navigator.of(context).push(
    MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (ctx) => Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          foregroundColor: Colors.white,
          actions: [
            if (onDelete != null)
              IconButton(
                key: const Key('photo_remove'),
                tooltip: 'Remove photo',
                icon: const Icon(Icons.delete_outline),
                onPressed: () async {
                  await onDelete();
                  if (ctx.mounted) Navigator.pop(ctx);
                },
              ),
          ],
        ),
        body: InteractiveViewer(
          maxScale: 6,
          child: Center(child: photoFile(path, fit: BoxFit.contain)),
        ),
      ),
    ),
  );
}
