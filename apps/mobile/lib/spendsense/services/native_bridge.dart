import 'dart:async';

import 'package:flutter/services.dart';

class PermissionStatus {
  final bool sms;
  final bool notificationListener;
  final bool overlay;
  final bool postNotifications;
  final bool batteryUnrestricted;
  final int sdkInt;

  /// Access granted AND Android currently has the listener running.
  final bool listenerRunning;

  /// When a payment-app notification was last seen / last captured (no content).
  final DateTime? lastPaymentNotificationAt;
  final DateTime? lastCapturedAt;
  const PermissionStatus({
    this.listenerRunning = true,
    this.lastPaymentNotificationAt,
    this.lastCapturedAt,
    this.sms = false,
    this.notificationListener = false,
    this.overlay = false,
    this.postNotifications = false,
    this.batteryUnrestricted = false,
    this.sdkInt = 0,
  });

  factory PermissionStatus.fromMap(Map m) => PermissionStatus(
    sms: m['sms'] == true,
    notificationListener: m['notificationListener'] == true,
    overlay: m['overlay'] == true,
    postNotifications: m['postNotifications'] == true,
    batteryUnrestricted: m['batteryUnrestricted'] == true,
    sdkInt: (m['sdkInt'] as int?) ?? 0,
    listenerRunning: m['notificationListenerConnected'] != false,
    lastPaymentNotificationAt: _ts((m['diagnostics'] as Map?)?['last_payment_notif_at']),
    lastCapturedAt: _ts((m['diagnostics'] as Map?)?['last_captured_at']),
  );

  static DateTime? _ts(Object? v) => v is int && v > 0 ? DateTime.fromMillisecondsSinceEpoch(v) : null;
}

class NativeEvent {
  final String type; // sms | notification | category_hint
  final Map<String, dynamic> data;
  const NativeEvent(this.type, this.data);
}

/// Abstraction over the Kotlin side so UI/service code can be tested with a
/// fake implementation.
abstract class NativeBridge {
  Future<PermissionStatus> permissionStatus();
  Future<bool> requestSmsPermission();
  Future<bool> requestPostNotifications();
  Future<void> openNotificationListenerSettings();
  Future<void> openOverlaySettings();
  Future<void> openBatterySettings();
  Future<void> openAppInfo();
  Future<void> rebindNotificationListener();
  Future<List<Map<String, dynamic>>> readSmsInbox({int? sinceMillis, int limit = 5000});
  Future<List<NativeEvent>> drainEvents();
  Future<void> setBannerConfig(Map<String, dynamic> config);
  Future<void> syncMerchantCategories(Map<String, String> keyToCategory);
  Future<bool> requestAddTile();
  Future<void> showTestBanner();

  /// Turns reading SMS / payment notifications on this phone on or off.
  Future<void> setCaptureEnabled(bool enabled);

  /// Whether another app (e.g. the partner app) is installed.
  Future<bool> isPackageInstalled(String package);
  Stream<void> get eventsAvailable;

  /// Screenshots shared into the app ("Share → SpendSense"), as local file paths. Clears the queue.
  Future<List<String>> takeSharedImages();

  /// Fires when new shared screenshots are waiting.
  Stream<void> get sharedImagesAvailable;
}

class MethodChannelNativeBridge implements NativeBridge {
  static const _ch = MethodChannel('spendsense/native');
  static const _events = EventChannel('spendsense/events');

  Stream<void>? _stream;
  StreamController<void>? _shared;

  @override
  Future<List<String>> takeSharedImages() async =>
      ((await _call<List>('takeSharedImages')) ?? const []).map((e) => '$e').toList();

  @override
  Stream<void> get sharedImagesAvailable {
    if (_shared == null) {
      _shared = StreamController<void>.broadcast();
      _ch.setMethodCallHandler((call) async {
        if (call.method == 'sharedImagesAvailable') _shared!.add(null);
        return null;
      });
    }
    return _shared!.stream;
  }

  Future<T?> _call<T>(String m, [Object? args]) async {
    try {
      return await _ch.invokeMethod<T>(m, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  @override
  Future<PermissionStatus> permissionStatus() async {
    final m = await _call<Map>('permissionStatus');
    return m == null ? const PermissionStatus() : PermissionStatus.fromMap(m);
  }

  @override
  Future<bool> requestSmsPermission() async => (await _call<bool>('requestSmsPermission')) ?? false;
  @override
  Future<bool> requestPostNotifications() async => (await _call<bool>('requestPostNotifications')) ?? false;
  @override
  Future<void> openNotificationListenerSettings() => _call('openNotificationListenerSettings');
  @override
  Future<void> openOverlaySettings() => _call('openOverlaySettings');
  @override
  Future<void> openBatterySettings() => _call('openBatterySettings');
  @override
  Future<void> openAppInfo() => _call('openAppInfo');
  @override
  Future<void> rebindNotificationListener() => _call('rebindNotificationListener');

  @override
  Future<List<Map<String, dynamic>>> readSmsInbox({int? sinceMillis, int limit = 5000}) async {
    final list = await _call<List>('readSmsInbox', {'sinceMillis': sinceMillis, 'limit': limit});
    return (list ?? const []).map((e) => Map<String, dynamic>.from(e as Map)).toList();
  }

  @override
  Future<List<NativeEvent>> drainEvents() async {
    final list = await _call<List>('drainEvents');
    return (list ?? const []).map((e) {
      final m = Map<String, dynamic>.from(e as Map);
      return NativeEvent(m['type'] as String? ?? 'unknown', m);
    }).toList();
  }

  @override
  Future<void> setBannerConfig(Map<String, dynamic> config) => _call('setBannerConfig', config);
  @override
  Future<void> syncMerchantCategories(Map<String, String> keyToCategory) =>
      _call('syncMerchantCategories', {'map': keyToCategory});
  @override
  Future<bool> requestAddTile() async => (await _call<bool>('requestAddTile')) ?? false;
  @override
  Future<void> showTestBanner() => _call('showTestBanner');
  @override
  Future<void> setCaptureEnabled(bool enabled) => _call('setCaptureEnabled', {'enabled': enabled});
  @override
  Future<bool> isPackageInstalled(String package) async =>
      (await _call<bool>('isPackageInstalled', {'package': package})) ?? false;

  @override
  Stream<void> get eventsAvailable {
    return _stream ??= _events.receiveBroadcastStream().map((_) {}).handleError((_) {}).asBroadcastStream();
  }
}

/// No-op bridge for tests / unsupported platforms.
class FakeNativeBridge implements NativeBridge {
  PermissionStatus status;
  final List<NativeEvent> queued = [];
  final List<Map<String, dynamic>> inbox = [];
  final StreamController<void> _ctrl = StreamController.broadcast();
  Map<String, dynamic>? lastBannerConfig;
  final List<String> sharedQueue = [];
  final StreamController<void> _sharedCtrl = StreamController.broadcast();
  FakeNativeBridge({this.status = const PermissionStatus()});

  /// Simulates "Share → SpendSense".
  void share(List<String> paths) {
    sharedQueue.addAll(paths);
    _sharedCtrl.add(null);
  }

  @override
  Future<List<String>> takeSharedImages() async {
    final out = List<String>.from(sharedQueue);
    sharedQueue.clear();
    return out;
  }

  @override
  Stream<void> get sharedImagesAvailable => _sharedCtrl.stream;

  void push(NativeEvent e) {
    queued.add(e);
    _ctrl.add(null);
  }

  @override
  Future<PermissionStatus> permissionStatus() async => status;
  @override
  Future<bool> requestSmsPermission() async => status.sms;
  @override
  Future<bool> requestPostNotifications() async => status.postNotifications;
  @override
  Future<void> openNotificationListenerSettings() async {}
  @override
  Future<void> openOverlaySettings() async {}
  @override
  Future<void> openBatterySettings() async {}
  int rebindCalls = 0;
  @override
  Future<void> openAppInfo() async {}
  @override
  Future<void> rebindNotificationListener() async => rebindCalls++;
  @override
  Future<List<Map<String, dynamic>>> readSmsInbox({int? sinceMillis, int limit = 5000}) async => inbox;
  @override
  Future<List<NativeEvent>> drainEvents() async {
    final out = List<NativeEvent>.from(queued);
    queued.clear();
    return out;
  }

  @override
  Future<void> setBannerConfig(Map<String, dynamic> config) async => lastBannerConfig = config;
  @override
  Future<void> syncMerchantCategories(Map<String, String> keyToCategory) async {}
  @override
  Future<bool> requestAddTile() async => false;
  @override
  Future<void> showTestBanner() async {}
  bool? captureEnabled;
  final Set<String> installed = {};
  @override
  Future<void> setCaptureEnabled(bool enabled) async => captureEnabled = enabled;
  @override
  Future<bool> isPackageInstalled(String package) async => installed.contains(package);
  @override
  Stream<void> get eventsAvailable => _ctrl.stream;
}
