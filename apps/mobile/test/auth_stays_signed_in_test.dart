import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'support/auth_fixture.dart';

/// The app must not sign out because the server is asleep or offline
/// (the free server sleeps, so the first open of the day used to land on
/// the sign-in screen).
void main() {
  String remembered() => jsonEncode({...testAccount, 'provider': 'google'});

  test('sign-in remembers the account for the next app start', () async {
    final store = MemoryTokenStore();
    final controller = makeController(
      store: store,
      respond: (_) async =>
          jsonResponse({'token': 'session-token', 'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await controller.login('demo', 'a-password');
    expect(jsonDecode(store.accountJson!)['id'], 'user-1');
  });

  test('a sleeping or unreachable server keeps the person signed in', () async {
    for (final failure in <Future<http.Response> Function()>[
      () async => http.Response('Bad gateway', 502),
      () async => throw http.ClientException('offline'),
    ]) {
      final store = MemoryTokenStore()
        ..token = 'saved-token'
        ..accountJson = remembered();
      final controller = makeController(
        store: store,
        respond: (_) => failure(),
      );
      await controller.restoreSession();
      expect(controller.account?.id, 'user-1');
      expect(controller.account?.provider, 'google');
      expect(controller.initialized, isTrue);
      await pumpEventQueue();
      expect(controller.account?.id, 'user-1');
      expect(controller.error, isNull);
      expect(store.token, 'saved-token');
      controller.dispose();
    }
  });

  test('the app opens before the server answers', () async {
    final store = MemoryTokenStore()
      ..token = 'saved-token'
      ..accountJson = remembered();
    final never = Future<http.Response>.delayed(
      const Duration(days: 1),
      () => http.Response('', 500),
    );
    final controller = makeController(store: store, respond: (_) => never);
    addTearDown(controller.dispose);
    await controller.restoreSession();
    expect(controller.account?.id, 'user-1');
  });

  test('the background check refreshes the name from the server', () async {
    final store = MemoryTokenStore()
      ..token = 'saved-token'
      ..accountJson = remembered();
    final controller = makeController(
      store: store,
      respond: (_) async => jsonResponse({
        'user': {...testAccount, 'name': 'New Name'},
      }),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await pumpEventQueue();
    expect(controller.account?.name, 'New Name');
    expect(jsonDecode(store.accountJson!)['name'], 'New Name');
  });

  test('a session the server ended signs out', () async {
    final store = MemoryTokenStore()
      ..token = 'saved-token'
      ..accountJson = remembered();
    final controller = makeController(
      store: store,
      respond: (_) async => jsonResponse({'message': 'Expired.'}, 401),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await pumpEventQueue();
    expect(controller.account, isNull);
    expect(store.token, isNull);
    expect(store.accountJson, isNull);
    expect(controller.error, contains('sign in again'));
  });

  test(
    'an older install (no remembered account) retries while the server wakes',
    () async {
      final store = MemoryTokenStore()..token = 'saved-token';
      var calls = 0;
      final controller = makeController(
        store: store,
        respond: (_) async => ++calls < 3
            ? http.Response('Waking', 503)
            : jsonResponse({'user': testAccount}),
      );
      addTearDown(controller.dispose);
      await controller.restoreSession(retryDelay: Duration.zero);
      expect(calls, 3);
      expect(controller.account?.id, 'user-1');
      expect(controller.error, isNull);
      expect(controller.wakingServer, isFalse);
      expect(jsonDecode(store.accountJson!)['id'], 'user-1');
    },
  );

  test('signing out forgets the remembered account', () async {
    final store = MemoryTokenStore()
      ..token = 'saved-token'
      ..accountJson = remembered();
    final controller = makeController(
      store: store,
      respond: (request) async => request.url.path.endsWith('/logout')
          ? http.Response('', 204)
          : jsonResponse({'user': testAccount}),
    );
    addTearDown(controller.dispose);
    await controller.restoreSession();
    await controller.logout();
    expect(store.accountJson, isNull);
    expect(controller.account, isNull);
  });
}
