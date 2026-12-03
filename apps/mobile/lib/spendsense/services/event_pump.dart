import 'dart:async';

import 'package:drift/drift.dart';

import '../core/host_app.dart';
import '../data/db/database.dart';
import '../data/repos/settings_repo.dart';
import '../domain/merchant/merchant_matcher.dart';
import 'ingestion_service.dart';
import 'native_bridge.dart';

/// Moves events captured by the native layer (SMS receiver, notification
/// listener, banner category taps) into the database. Runs when the app
/// starts/resumes and whenever the native side signals new events.
class EventPump {
  final AppDatabase db;
  final NativeBridge bridge;
  final IngestionService ingestion;
  StreamSubscription<void>? _sub;
  bool _running = false;
  bool _again = false;
  final _results = StreamController<IngestStats>.broadcast();

  EventPump(this.db, this.bridge) : ingestion = IngestionService(db);

  Stream<IngestStats> get results => _results.stream;

  void start() {
    _sub ??= bridge.eventsAvailable.listen((_) => pump());
    pump();
    syncNativeConfig();
  }

  Future<void> dispose() async {
    await _sub?.cancel();
    await _results.close();
  }

  Future<IngestStats> pump() async {
    if (_running) {
      _again = true;
      return IngestStats();
    }
    _running = true;
    final stats = IngestStats();
    try {
      do {
        _again = false;
        final events = await bridge.drainEvents();
        final hints = <String, int>{};
        for (final e in events) {
          try {
            switch (e.type) {
              case 'sms':
                stats.add(
                  await ingestion.ingestSms(
                    sender: e.data['sender'] as String? ?? '',
                    body: e.data['body'] as String? ?? '',
                    receivedAt: DateTime.fromMillisecondsSinceEpoch((e.data['timestamp'] as num?)?.toInt() ?? 0),
                    hash: e.data['hash'] as String?,
                  ),
                );
              case 'notification':
                stats.add(
                  await ingestion.ingestNotification(
                    packageName: e.data['package'] as String? ?? '',
                    title: e.data['title'] as String? ?? '',
                    text: e.data['text'] as String? ?? '',
                    postedAt: DateTime.fromMillisecondsSinceEpoch((e.data['timestamp'] as num?)?.toInt() ?? 0),
                    hash: e.data['hash'] as String?,
                  ),
                );
              case 'category_hint':
                final h = e.data['hash'] as String?;
                final c = (e.data['categoryId'] as num?)?.toInt();
                if (h != null && c != null) hints[h] = c;
            }
          } catch (_) {
            stats.failed++;
          }
        }
        for (final h in hints.entries) {
          await ingestion.applyCategoryHint(h.key, h.value);
        }
      } while (_again);
    } finally {
      _running = false;
    }
    if (!_results.isClosed) _results.add(stats);
    return stats;
  }

  /// Imports historical SMS from the inbox (user-initiated).
  Future<IngestStats> importSmsHistory({int? sinceMillis}) async {
    final jobId = await db
        .into(db.importJobs)
        .insert(ImportJobsCompanion.insert(type: 'sms_history', status: 'running', startedAt: DateTime.now()));
    final stats = IngestStats();
    try {
      final msgs = await bridge.readSmsInbox(sinceMillis: sinceMillis);
      // Oldest first so transfers/refunds can link to earlier rows.
      msgs.sort((a, b) => ((a['timestamp'] as num?) ?? 0).compareTo((b['timestamp'] as num?) ?? 0));
      for (final m in msgs) {
        try {
          stats.add(
            await ingestion.ingestSms(
              sender: m['sender'] as String? ?? '',
              body: m['body'] as String? ?? '',
              receivedAt: DateTime.fromMillisecondsSinceEpoch((m['timestamp'] as num?)?.toInt() ?? 0),
              hash: m['hash'] as String?,
            ),
          );
        } catch (_) {
          stats.failed++;
        }
      }
      await (db.update(db.importJobs)..where((j) => j.id.equals(jobId))).write(
        ImportJobsCompanion(
          status: const Value('done'),
          finishedAt: Value(DateTime.now()),
          totalItems: Value(msgs.length),
          imported: Value(stats.imported + stats.merged),
          duplicates: Value(stats.duplicates + stats.already),
          ignored: Value(stats.ignored),
          failed: Value(stats.failed),
        ),
      );
      await SettingsRepo(db).set(SettingKeys.lastSmsImport, DateTime.now().millisecondsSinceEpoch.toString());
    } catch (e) {
      await (db.update(db.importJobs)..where((j) => j.id.equals(jobId))).write(
        ImportJobsCompanion(
          status: const Value('failed'),
          finishedAt: Value(DateTime.now()),
          error: Value(e.toString()),
        ),
      );
      rethrow;
    }
    return stats;
  }

  /// Pushes banner preferences, categories and merchant->category memory to
  /// the native layer so the floating banner can work without Flutter.
  Future<void> syncNativeConfig() async {
    final s = SettingsRepo(db);
    final cats =
        await (db.select(db.categories)
              ..where((c) => c.kind.equals('expense'))
              ..orderBy([(c) => OrderingTerm.asc(c.sortOrder)]))
            .get();
    // Most-used categories first for the quick chips.
    final usage = await db
        .customSelect(
          'SELECT category_id AS c, COUNT(*) AS n FROM transactions WHERE category_id IS NOT NULL GROUP BY category_id ORDER BY n DESC LIMIT 6',
          readsFrom: {db.transactions},
        )
        .get();
    final ordered = <Category>[];
    for (final u in usage) {
      final id = u.read<int>('c');
      final c = cats.where((x) => x.id == id).firstOrNull;
      if (c != null) ordered.add(c);
    }
    for (final c in cats) {
      if (!ordered.contains(c)) ordered.add(c);
    }
    await bridge.setBannerConfig({
      'enabled': await s.getBool(SettingKeys.bannerEnabled, fallback: true),
      'durationMs': (await s.getInt(SettingKeys.bannerDurationSec, fallback: 8)) * 1000,
      'respectDnd': await s.getBool(SettingKeys.bannerRespectDnd, fallback: true),
      'hideAmounts': await s.getBool(SettingKeys.hideAmounts),
      'categories': ordered.take(4).map((c) => {'id': c.id, 'name': c.name}).toList(),
    });
    final merchantRows = await (db.select(db.merchants).join([
      innerJoin(db.categories, db.categories.id.equalsExp(db.merchants.categoryId)),
    ])..limit(1000)).get();
    final map = <String, String>{};
    for (final r in merchantRows) {
      final m = r.readTable(db.merchants);
      final c = r.readTable(db.categories);
      map[simpleKey(m.displayName)] = c.name;
      if (m.upiId != null) map[simpleKey(m.upiId!)] = c.name;
      map[simpleKey(m.normalizedKey)] = c.name;
    }
    await bridge.syncMerchantCategories(map);
    await bridge.setCaptureEnabled(await captureHere(s, bridge));
  }

  /// Whether this app reads SMS / payment notifications. SpendSense: on
  /// unless turned off. LifeOS: off while SpendSense is installed (it reads
  /// them and Drive sync brings them here), unless the user chose.
  static Future<bool> captureHere(SettingsRepo s, NativeBridge bridge) async {
    final v = await s.get(SettingKeys.captureHere);
    if (v != null) return v == 'true';
    if (HostApp.current.id == HostApp.spendSense.id) return true;
    return !(await bridge.isPackageInstalled(HostApp.current.otherPackage));
  }

  /// Must match SimpleKey in Kotlin (uppercase alphanumerics, single spaces).
  static String simpleKey(String s) {
    final n = MerchantNormalizer.normalize(s);
    return n.replaceAll(RegExp(r'[^A-Z0-9 ]'), '').replaceAll(RegExp(r'\s+'), ' ').trim();
  }
}
