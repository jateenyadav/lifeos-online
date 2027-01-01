import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos_mobile/main.dart' show configureMoney;
import 'package:lifeos_mobile/spendsense/providers.dart';
import 'package:lifeos_mobile/widgets/motion.dart';
import 'package:lifeos_mobile/spendsense/services/drive_backup.dart';
import 'package:lifeos_mobile/spendsense/services/ocr_service.dart';
import '../spendsense/widget/helpers.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lifeos_mobile/auth/auth_api.dart';
import 'package:lifeos_mobile/auth/auth_controller.dart';
import 'package:lifeos_mobile/auth/google_identity.dart';
import 'package:lifeos_mobile/auth/token_store.dart';

const testAccount = {
  'id': 'user-1',
  'name': 'LifeOS Learner',
  'email': 'demo@lifeos.local',
};

class MemoryTokenStore implements TokenStore {
  String? token;
  bool failWrites = false;
  @override
  Future<String?> read() async => token;
  @override
  Future<void> write(String value) async {
    if (failWrites) throw StateError('Unavailable');
    token = value;
  }

  @override
  Future<void> delete() async {
    token = null;
    accountJson = null;
  }

  String? accountJson;
  @override
  Future<String?> readAccount() async => accountJson;
  @override
  Future<void> writeAccount(String value) async {
    if (failWrites) throw StateError('Unavailable');
    accountJson = value;
  }
}

class FakeGoogleIdentity implements GoogleIdentity {
  @override
  bool configured = true;
  String? idToken = 'verified-google-token';
  int signInCalls = 0;
  String? signInError;
  @override
  Future<String?> signIn() async {
    signInCalls++;
    if (signInError != null) throw ApiException(signInError!);
    return idToken;
  }

  @override
  Future<void> signOut() async {}
}

http.Response jsonResponse(Map<String, dynamic> body, [int status = 200]) =>
    http.Response(
      jsonEncode(body),
      status,
      headers: {'content-type': 'application/json'},
    );

/// Default money API: an empty month and empty lists.
Future<http.Response> emptyMoney(http.Request request) async => jsonResponse({
  'items': [],
  'contacts': [],
  'left': [],
  'month': '2026-11',
  'spentMinor': 0,
  'incomeMinor': 0,
  'netMinor': 0,
  'owedToMeMinor': 0,
  'iOweMinor': 0,
});

/// Default AI: LifeOS AI not set up, so AI stays hidden.
Future<http.Response> aiNotSetUp(http.Request request) async =>
    request.url.path == '/api/ai/status'
    ? jsonResponse({
        'lifeos': {'available': false, 'message': 'Not set up'},
      })
    : jsonResponse({'message': 'Not found'}, 404);

AuthController makeController({
  required Future<http.Response> Function(http.Request) respond,
  Future<http.Response> Function(http.Request)? workspaceRespond,
  Future<http.Response> Function(http.Request)? moneyRespond,
  Future<http.Response> Function(http.Request)? aiRespond,
  MemoryTokenStore? store,
  FakeGoogleIdentity? google,
}) => AuthController(
  api: AuthApi(
    baseUrl: 'http://localhost:4000/api',
    client: MockClient((request) {
      if (request.url.path.startsWith('/api/workspaces')) {
        return workspaceRespond != null
            ? workspaceRespond(request)
            : Future.value(
                jsonResponse({
                  'notes': [],
                  'workouts': [],
                  'routines': [],
                  'expenses': [],
                  'budgets': [],
                }),
              );
      }
      if (request.url.path.startsWith('/api/money')) {
        return (moneyRespond ?? emptyMoney)(request);
      }
      if (request.url.path.startsWith('/api/ai')) {
        return (aiRespond ?? aiNotSetUp)(request);
      }
      return respond(request);
    }),
  ),
  tokenStore: store ?? MemoryTokenStore(),
  google: google ?? FakeGoogleIdentity(),
);

/// LifeOS with its Money space (SpendSense) on an in-memory database and
/// fake phone / Google layers. Call [endMoney] at the end of the test.
Widget withMoney(Widget app) {
  final env = newEnv();
  _moneyEnv = env;
  AuroraBackground.animate = false;
  configureMoney();
  return ProviderScope(
    overrides: [
      dbProvider.overrideWithValue(env.db),
      nativeBridgeProvider.overrideWithValue(env.bridge),
      ocrServiceProvider.overrideWithValue(FakeOcrService(const [])),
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
    child: app,
  );
}

TestEnv? _moneyEnv;
TestEnv get moneyEnv => _moneyEnv!;

/// Unmounts the app and closes the Money database (drift needs real time).
Future<void> endMoney(WidgetTester tester) async {
  final env = _moneyEnv;
  if (env != null) await disposeEnv(tester, env);
  _moneyEnv = null;
}

/// testWidgets that always closes the Money database at the end.
void lifeTest(String description, WidgetTesterCallback body, {bool? skip}) =>
    testWidgets(description, (tester) async {
      await body(tester);
      await endMoney(tester);
    }, skip: skip);

/// First Money visit shows SpendSense's Google sign-in; skip it.
Future<void> skipMoneyWelcome(WidgetTester tester) async {
  if (find.text('Welcome to SpendSense').evaluate().isEmpty) return;
  await tester.scrollUntilVisible(
    find.text('Skip for now'),
    200,
    scrollable: find.byType(Scrollable).last,
  );
  await tester.tap(find.text('Skip for now'));
  await settle(tester, rounds: 10);
}
