import 'dart:convert';

import 'package:drift/drift.dart';

import '../db/database.dart';

/// Writes an audit trail for important financial modifications.
class AuditLogger {
  final AppDatabase db;
  AuditLogger(this.db);

  Future<void> log(
    String entityType,
    int entityId,
    String action, {
    Map<String, dynamic>? before,
    Map<String, dynamic>? after,
  }) async {
    await db
        .into(db.auditLogs)
        .insert(
          AuditLogsCompanion.insert(
            entityType: entityType,
            entityId: entityId,
            action: action,
            beforeJson: Value(before == null ? null : jsonEncode(_clean(before))),
            afterJson: Value(after == null ? null : jsonEncode(_clean(after))),
          ),
        );
  }

  Stream<List<AuditLog>> watchFor(String entityType, int entityId) {
    return (db.select(db.auditLogs)
          ..where((a) => a.entityType.equals(entityType) & a.entityId.equals(entityId))
          ..orderBy([(a) => OrderingTerm.desc(a.at), (a) => OrderingTerm.desc(a.id)]))
        .watch();
  }

  Future<List<AuditLog>> forEntities(String entityType, List<int> ids) {
    if (ids.isEmpty) return Future.value(const []);
    return (db.select(db.auditLogs)
          ..where((a) => a.entityType.equals(entityType) & a.entityId.isIn(ids))
          ..orderBy([(a) => OrderingTerm.desc(a.at), (a) => OrderingTerm.desc(a.id)]))
        .get();
  }

  static Map<String, dynamic> _clean(Map<String, dynamic> m) =>
      m.map((k, v) => MapEntry(k, v is DateTime ? v.toIso8601String() : v));
}
