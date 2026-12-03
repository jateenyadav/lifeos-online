import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/spendsense/app.dart';
import 'package:lifeos_mobile/spendsense/data/db/database.dart';
import 'package:lifeos_mobile/spendsense/domain/ocr/screenshot_parser.dart';
import 'package:lifeos_mobile/spendsense/features/import/screenshot_import_screen.dart';
import 'package:lifeos_mobile/spendsense/providers.dart';
import 'package:lifeos_mobile/spendsense/services/app_lock.dart';
import 'package:lifeos_mobile/spendsense/services/drive_backup.dart';
import 'package:lifeos_mobile/spendsense/services/native_bridge.dart';
import 'package:lifeos_mobile/spendsense/services/ocr_service.dart';
import 'package:lifeos_mobile/spendsense/widgets/buddy.dart';
import 'package:lifeos_mobile/spendsense/widgets/photos.dart';

import '../support/fake_drive.dart';

class FakeDriveAuth implements DriveAuth {
  String? token = 'test-token';
  int prompts = 0;

  /// When set, interactive sign-in throws this (e.g. Google setup missing).
  Exception? error;
  @override
  Future<String?> accessToken({bool interactive = false, String? email}) async {
    if (interactive) prompts++;
    if (interactive && error != null) throw error!;
    return token;
  }

  @override
  Future<void> invalidate(String t) async {}
  @override
  Future<String?> chooseAccount() async => chosen;
  String? chosen;

  @override
  Future<void> disconnect() async => token = null;
}

class FakeDeviceAuth implements DeviceAuth {
  bool hasLock = true;
  bool result = true;
  int prompts = 0;
  @override
  Future<bool> available() async => hasLock;
  @override
  Future<bool> authenticate(String reason) async {
    prompts++;
    return result;
  }
}

class TestEnv {
  final AppDatabase db;
  final FakeNativeBridge bridge;
  final FakeDriveAuth driveAuth = FakeDriveAuth();
  final MemorySecretStore secrets = MemorySecretStore();
  final FakeDriveServer drive = FakeDriveServer();
  final FakeDeviceAuth deviceAuth = FakeDeviceAuth();
  TestEnv(this.db, this.bridge);
}

TestEnv newEnv({PermissionStatus status = const PermissionStatus()}) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  WalletBuddy.animationsEnabled = false;
  return TestEnv(AppDatabase(NativeDatabase.memory()), FakeNativeBridge(status: status));
}

Future<void> pumpApp(
  WidgetTester tester,
  TestEnv env, {
  String location = '/home',
  List<OcrLine> ocr = const [],
  bool welcome = false,
}) async {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.6;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(env.db),
        nativeBridgeProvider.overrideWithValue(env.bridge),
        ocrServiceProvider.overrideWithValue(FakeOcrService(ocr)),
        screenshotPickerProvider.overrideWithValue(() async => '/fake/screenshot.png'),
        photoStoreProvider.overrideWithValue((src, prefix) async => '/kept/$prefix.png'),
        driveAuthProvider.overrideWithValue(env.driveAuth),
        deviceAuthProvider.overrideWithValue(env.deviceAuth),
        secretStoreProvider.overrideWithValue(env.secrets),
        driveBackupProvider.overrideWithValue(
          DriveBackupService(
            env.db,
            DriveAppDataClient(env.driveAuth, env.drive.client),
            env.secrets,
            kdfIterations: 1000,
          ),
        ),
      ],
      child: SpendSenseApp(initialLocation: location, showWelcome: welcome),
    ),
  );
  await settle(tester);
}

/// Lets drift streams (real async I/O) deliver, then pumps frames.
Future<void> settle(WidgetTester tester, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 20)));
    await tester.pump(const Duration(milliseconds: 50));
  }
}

Future<T> io<T>(WidgetTester tester, Future<T> Function() f) async => (await tester.runAsync(f)) as T;

Future<void> disposeEnv(WidgetTester tester, TestEnv env) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump(const Duration(seconds: 1));
  final closing = env.db.close();
  for (var i = 0; i < 5; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
  await closing.timeout(const Duration(seconds: 1), onTimeout: () {});
}

String amountText(WidgetTester tester, Key key) {
  final t = tester.widget<Text>(find.descendant(of: find.byKey(key), matching: find.byType(Text)).first);
  return t.data ?? '';
}
