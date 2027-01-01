import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'auth_api.dart';
import 'google_identity.dart';
import 'token_store.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required this.api,
    required this.tokenStore,
    required this.google,
  });
  final AuthApi api;
  final TokenStore tokenStore;
  final GoogleIdentity google;
  Account? account;
  String? error;
  bool busy = false;
  bool initialized = false;
  bool wakingServer = false;
  bool _disposed = false;
  String? _token;
  Timer? _wakeTimer;
  int _waits = 0;

  /// Bumped when the person signs in, registers or signs out, so a slow
  /// saved-session check that finishes later never overwrites their choice.
  int _authVersion = 0;

  void _publish() {
    if (!_disposed) notifyListeners();
  }

  Future<Result> _withServerWait<Result>(
    Future<Result> Function() request,
  ) async {
    _waits += 1;
    _wakeTimer ??= Timer(const Duration(seconds: 5), () {
      if (_waits > 0) {
        wakingServer = true;
        _publish();
      }
    });
    try {
      return await request();
    } finally {
      _waits -= 1;
      if (_waits == 0) {
        _wakeTimer?.cancel();
        _wakeTimer = null;
        wakingServer = false;
      }
      _publish();
    }
  }

  /// Opens the saved session. With a remembered account the app opens
  /// signed in at once and checks with the server in the background; only a
  /// server "session ended" (401) signs the person out. A sleeping server, a
  /// slow network or no internet never does.
  ///
  /// The sign-in buttons stay usable meanwhile: if the person signs in
  /// first, this check's result is ignored.
  Future<void> restoreSession({
    Duration retryDelay = const Duration(seconds: 10),
    int retries = 12,
  }) async {
    final version = _authVersion;
    bool superseded() => version != _authVersion;
    try {
      final saved = await tokenStore.read();
      if (superseded()) return;
      _token = saved;
      if (saved == null) return;
      final remembered = await _rememberedAccount();
      if (superseded()) return;
      if (remembered != null) {
        account = remembered;
        initialized = true;
        _publish();
        unawaited(_check(saved, superseded));
        return;
      }
      // An older install saved no account: wait for the server, retrying
      // while it wakes up, before showing the app.
      for (var attempt = 0; ; attempt++) {
        try {
          final restored = await _withServerWait(() => api.me(saved));
          if (!superseded()) {
            account = restored;
            await _remember(restored);
          }
          return;
        } on ApiException catch (failure) {
          if (failure.status == 401 || attempt >= retries || superseded()) {
            rethrow;
          }
          wakingServer = true;
          _publish();
          await Future<void>.delayed(retryDelay);
          if (superseded()) return;
        }
      }
    } on ApiException catch (failure) {
      if (superseded()) return;
      if (failure.status == 401) {
        await _forget();
      } else {
        error = failure.message;
      }
    } catch (_) {
      if (!superseded()) {
        error = 'Unable to restore your secure session. Please sign in again.';
      }
    } finally {
      if (!superseded()) {
        initialized = true;
        wakingServer = false;
        _publish();
      }
    }
  }

  /// Background check of a remembered session.
  Future<void> _check(String token, bool Function() superseded) async {
    try {
      final fresh = await api.me(token);
      if (superseded() || token != _token) return;
      account = fresh;
      await _remember(fresh);
      _publish();
    } on ApiException catch (failure) {
      if (failure.status != 401 || superseded() || token != _token) return;
      await _forget();
      error = 'Your session ended. Please sign in again.';
      _publish();
    } catch (_) {}
  }

  Future<Account?> _rememberedAccount() async {
    try {
      final saved = await tokenStore.readAccount();
      if (saved == null) return null;
      return Account.fromJson(jsonDecode(saved) as Map<String, dynamic>);
    } catch (_) {
      return null;
    }
  }

  Future<void> _remember(Account value) async {
    try {
      await tokenStore.writeAccount(jsonEncode(value.toJson()));
    } catch (_) {}
  }

  Future<void> _forget() async {
    _token = null;
    account = null;
    try {
      await tokenStore.delete();
    } catch (_) {
      error =
          'Your session expired, but secure storage could not be cleared. Please sign in again.';
    }
  }

  Future<void> _save(AuthSession session) async {
    try {
      await tokenStore.write(session.token);
    } catch (_) {
      try {
        await api.logout(session.token);
      } catch (_) {}
      throw const ApiException(
        'This device could not securely save your session. Please try again.',
      );
    }
    _token = session.token;
    account = session.account;
    await _remember(session.account);
  }

  Future<void> _perform(Future<void> Function() action) async {
    if (busy) return;
    _authVersion += 1;
    initialized = true;
    busy = true;
    error = null;
    _publish();
    try {
      await action();
    } on ApiException catch (failure) {
      error = failure.message;
    } catch (_) {
      error = 'Something went wrong. Please try again.';
    } finally {
      busy = false;
      _publish();
    }
  }

  Future<void> login(String identifier, String password) => _perform(() async {
    await _save(
      await _withServerWait(
        () => api.login(identifier, password, token: _token),
      ),
    );
  });
  Future<void> register(
    String name,
    String email,
    String password,
    String confirmPassword,
  ) => _perform(() async {
    await _save(
      await _withServerWait(
        () =>
            api.register(name, email, password, confirmPassword, token: _token),
      ),
    );
  });
  void clearError() {
    error = null;
    _publish();
  }

  Future<void> googleLogin() => _perform(() async {
    final idToken = await google.signIn();
    if (idToken != null) {
      await _save(
        await _withServerWait(() => api.googleLogin(idToken, token: _token)),
      );
    }
  });
  Future<void> logout() => _perform(() async {
    if (_token != null) await api.logout(_token!);
    await tokenStore.delete();
    _token = null;
    account = null;
    try {
      await google.signOut();
    } catch (_) {
      error =
          'Signed out of LifeOS. Google could not clear its account picker.';
    }
  });

  Future<void> deleteAccount({String? password}) => _perform(() async {
    final token = _token;
    final currentAccount = account;
    if (token == null || currentAccount == null) {
      throw const ApiException('Please sign in again.', status: 401);
    }
    String? idToken;
    if (currentAccount.provider == 'google') {
      idToken = await google.signIn();
      if (idToken == null) return;
    }
    await _withServerWait(
      () => api.deleteAccount(
        token,
        password: currentAccount.provider == 'google' ? null : password,
        idToken: idToken,
      ),
    );
    _token = null;
    account = null;
    var cleanupFailed = false;
    for (final cleanup in <Future<void> Function()>[
      tokenStore.delete,
      google.signOut,
    ]) {
      try {
        await cleanup();
      } catch (_) {
        cleanupFailed = true;
      }
    }
    if (cleanupFailed) {
      error =
          'Your LifeOS account was deleted, but this phone could not clear all local settings. Clear LifeOS app data in your phone settings.';
    }
  });

  Future<Map<String, dynamic>> workspaceRequest(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) => _authenticatedRequest(
    (token) => api.workspace(path, token, method: method, body: body),
  );

  Future<Map<String, dynamic>> moneyRequest(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) => _authenticatedRequest(
    (token) => api.money(path, token, method: method, body: body),
  );

  Future<Uint8List> moneyBytes(String path) async {
    final token = _token;
    if (token == null) {
      throw const ApiException('Please sign in again.', status: 401);
    }
    return api.moneyBytes(path, token);
  }

  /// Signed in (a session token exists).
  bool get hasSession => _token != null;

  Future<Map<String, dynamic>> gymRequest(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) => _authenticatedRequest(
    (token) => api.gym(path, token, method: method, body: body),
  );

  /// Money sync (docs/MONEY_SYNC.md §4), phone-only routes.
  Future<Map<String, dynamic>> moneySyncRequest(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) => _authenticatedRequest(
    (token) => api.moneySync(path, token, method: method, body: body),
  );

  Future<void> moneySyncPut(String path, Uint8List bytes, String mime) =>
      _authenticated((token) => api.moneySyncPut(path, token, bytes, mime));

  Future<Uint8List?> moneySyncBytes(String path) =>
      _authenticated((token) => api.moneySyncBytes(path, token));

  Future<Map<String, dynamic>> aiRequest(
    String path, {
    String method = 'GET',
    Map<String, dynamic>? body,
  }) => _authenticatedRequest(
    (token) => api.ai(path, token, method: method, body: body),
  );

  Future<Map<String, dynamic>> _authenticatedRequest(
    Future<Map<String, dynamic>> Function(String token) send,
  ) => _authenticated(send);

  Future<T> _authenticated<T>(Future<T> Function(String token) send) async {
    if (_token == null) {
      throw const ApiException('Please sign in again.', status: 401);
    }
    if (busy) {
      throw const ApiException(
        'Please wait for your account request to finish.',
      );
    }
    final token = _token!;
    try {
      return await send(token);
    } on ApiException catch (failure) {
      if (failure.status == 401 && token == _token) {
        _token = null;
        account = null;
        error = failure.message;
        try {
          await tokenStore.delete();
        } catch (_) {}
        _publish();
      }
      rethrow;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _wakeTimer?.cancel();
    api.close();
    super.dispose();
  }
}
