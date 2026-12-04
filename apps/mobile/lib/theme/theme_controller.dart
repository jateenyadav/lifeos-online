import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'tokens.dart';

/// Small on-device preferences (theme, mascot, avatar colours).
abstract class PreferenceStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
}

class SecurePreferenceStore implements PreferenceStore {
  SecurePreferenceStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();
  final FlutterSecureStorage _storage;
  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: 'pref.$key');
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    try {
      await _storage.write(key: 'pref.$key', value: value);
    } catch (_) {}
  }
}

class MemoryPreferenceStore implements PreferenceStore {
  final Map<String, String> values = {};
  @override
  Future<String?> read(String key) async => values[key];
  @override
  Future<void> write(String key, String value) async => values[key] = value;
}

class ThemeController extends ChangeNotifier {
  ThemeController(this.store, {Look? look}) : look = look ?? defaultLook;
  final PreferenceStore store;
  ThemeMode mode = ThemeMode.system;

  /// The look used when nothing is saved yet. Beast Mode in the app; the
  /// widget tests that describe the Classic look pin it in
  /// test/flutter_test_config.dart.
  static Look defaultLook = Look.beast;

  /// Beast Mode (default), Level Up or Classic (docs/design/LOOKS.md).
  Look look;

  /// The mode actually used: Beast Mode and Level Up are dark-only.
  ThemeMode get effectiveMode => look.darkOnly ? ThemeMode.dark : mode;
  bool lumiEnabled = true;

  /// Index into the 8 avatar colour pairs, or null for the name-based pick.
  int? avatarPair;

  Future<void> load() async {
    mode = switch (await store.read('theme')) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
    final savedLook = await store.read('look');
    look = savedLook == null ? defaultLook : Look.fromId(savedLook);
    lumiEnabled = await store.read('lumi') != 'off';
    avatarPair = int.tryParse(await store.read('avatar') ?? '');
    notifyListeners();
  }

  Future<void> setMode(ThemeMode value) async {
    mode = value;
    notifyListeners();
    await store.write('theme', value.name);
  }

  Future<void> setLook(Look value) async {
    look = value;
    notifyListeners();
    await store.write('look', value.id);
  }

  Future<void> setLumi(bool value) async {
    lumiEnabled = value;
    notifyListeners();
    await store.write('lumi', value ? 'on' : 'off');
  }

  Future<void> setAvatarPair(int? value) async {
    avatarPair = value;
    notifyListeners();
    await store.write('avatar', value?.toString() ?? '');
  }
}
