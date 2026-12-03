import 'package:drift/drift.dart';

import '../../domain/merchant/merchant_matcher.dart';
import '../db/database.dart';
import 'audit.dart';

class MerchantResolution {
  final Merchant merchant;
  final bool created;

  /// Existing merchant that looks similar but was NOT merged automatically.
  final Merchant? suggestion;
  final int suggestionConfidence;
  final int matchConfidence;
  const MerchantResolution(
    this.merchant, {
    this.created = false,
    this.suggestion,
    this.suggestionConfidence = 0,
    this.matchConfidence = 100,
  });
}

class MerchantWithStats {
  final Merchant merchant;
  final List<MerchantAlias> aliases;
  final Category? category;
  const MerchantWithStats(this.merchant, this.aliases, this.category);
}

class MerchantsRepo {
  final AppDatabase db;
  final AuditLogger audit;
  final MerchantMatcher matcher = MerchantMatcher();
  MerchantsRepo(this.db) : audit = AuditLogger(db);

  Future<List<MerchantCandidate>> candidates() async {
    final merchants = await db.select(db.merchants).get();
    final aliases = await db.select(db.merchantAliases).get();
    final byMerchant = <int, List<String>>{};
    for (final a in aliases) {
      byMerchant.putIfAbsent(a.merchantId, () => []).add(a.alias);
    }
    return merchants
        .map(
          (m) => MerchantCandidate(
            merchantId: m.id,
            normalizedKey: m.normalizedKey,
            aliases: byMerchant[m.id] ?? const [],
            upiId: m.upiId,
            categoryId: m.categoryId,
          ),
        )
        .toList();
  }

  Future<Merchant?> byId(int id) => (db.select(db.merchants)..where((m) => m.id.equals(id))).getSingleOrNull();

  /// Resolves a raw merchant string to a merchant record.
  ///  - confidence >= 85: reuse existing merchant (category memory applies)
  ///  - 70..84: create a separate merchant and return a suggestion for the
  ///    user to confirm (never merged silently)
  ///  - otherwise: create a new merchant
  Future<MerchantResolution?> resolve(String? raw, {String? upiId}) async {
    if ((raw == null || raw.trim().isEmpty) && upiId == null) return null;
    final name = (raw == null || raw.trim().isEmpty) ? upiId! : raw;
    final key = MerchantNormalizer.normalize(name);
    if (key.isEmpty) return null;
    final match = matcher.match(name, upiId, await candidates());
    if (match != null && match.autoApply) {
      final m = (await byId(match.candidate.merchantId))!;
      if (match.confidence >= 95 && key != m.normalizedKey && !match.candidate.aliases.contains(key)) {
        await _addAliasIfFree(m.id, key, 'auto');
      }
      if (m.upiId == null && upiId != null) {
        await (db.update(db.merchants)..where((x) => x.id.equals(m.id))).write(MerchantsCompanion(upiId: Value(upiId)));
      }
      return MerchantResolution(m, matchConfidence: match.confidence);
    }
    final created = await _create(name, key, upiId);
    if (match != null) {
      final s = await byId(match.candidate.merchantId);
      return MerchantResolution(
        created,
        created: true,
        suggestion: s,
        suggestionConfidence: match.confidence,
        matchConfidence: 100,
      );
    }
    return MerchantResolution(created, created: true);
  }

  Future<Merchant> _create(String raw, String key, String? upiId) async {
    final existing = await (db.select(db.merchants)..where((m) => m.normalizedKey.equals(key))).getSingleOrNull();
    if (existing != null) return existing;
    final id = await db
        .into(db.merchants)
        .insert(
          MerchantsCompanion.insert(
            displayName: MerchantNormalizer.displayName(raw),
            normalizedKey: key,
            upiId: Value(upiId),
          ),
        );
    return (await byId(id))!;
  }

  Future<void> _addAliasIfFree(int merchantId, String alias, String source) async {
    final exists = await (db.select(db.merchantAliases)..where((a) => a.alias.equals(alias))).getSingleOrNull();
    if (exists != null) return;
    await db
        .into(db.merchantAliases)
        .insert(MerchantAliasesCompanion.insert(merchantId: merchantId, alias: alias, source: Value(source)));
  }

  /// Persistent learning: remembers [categoryId] for the merchant and
  /// back-fills uncategorised transactions of the same merchant.
  Future<int> learnCategory(int merchantId, int? categoryId) async {
    return db.transaction(() async {
      final before = await byId(merchantId);
      await (db.update(db.merchants)..where((m) => m.id.equals(merchantId))).write(
        MerchantsCompanion(categoryId: Value(categoryId), updatedAt: Value(DateTime.now())),
      );
      await audit.log(
        'merchant',
        merchantId,
        'learn_category',
        before: {'categoryId': before?.categoryId},
        after: {'categoryId': categoryId},
      );
      if (categoryId == null) return 0;
      return (db.update(db.transactions)
            ..where((t) => t.merchantId.equals(merchantId) & t.categoryId.isNull() & t.isTransfer.equals(false)))
          .write(TransactionsCompanion(categoryId: Value(categoryId), updatedAt: Value(DateTime.now())));
    });
  }

  /// User-defined alias: future transactions with [rawAlias] map to merchant.
  Future<void> addUserAlias(int merchantId, String rawAlias) async {
    final key = MerchantNormalizer.normalize(rawAlias);
    if (key.isEmpty) return;
    await db.transaction(() async {
      final owner = await (db.select(db.merchantAliases)..where((a) => a.alias.equals(key))).getSingleOrNull();
      if (owner != null) {
        await (db.update(db.merchantAliases)..where((a) => a.id.equals(owner.id))).write(
          MerchantAliasesCompanion(merchantId: Value(merchantId), source: const Value('user')),
        );
      } else {
        await db
            .into(db.merchantAliases)
            .insert(MerchantAliasesCompanion.insert(merchantId: merchantId, alias: key, source: const Value('user')));
      }
      await audit.log('merchant', merchantId, 'add_alias', after: {'alias': key});
    });
  }

  Future<void> removeAlias(int aliasId) => (db.delete(db.merchantAliases)..where((a) => a.id.equals(aliasId))).go();

  /// Merges [fromId] into [intoId] (user confirmed they are the same).
  Future<void> merge({required int fromId, required int intoId}) async {
    if (fromId == intoId) return;
    await db.transaction(() async {
      final from = await byId(fromId);
      final into = await byId(intoId);
      if (from == null || into == null) return;
      await (db.update(
        db.transactions,
      )..where((t) => t.merchantId.equals(fromId))).write(TransactionsCompanion(merchantId: Value(intoId)));
      await (db.update(
        db.merchantAliases,
      )..where((a) => a.merchantId.equals(fromId))).write(MerchantAliasesCompanion(merchantId: Value(intoId)));
      await (db.delete(db.merchants)..where((m) => m.id.equals(fromId))).go();
      await _addAliasIfFree(intoId, from.normalizedKey, 'user');
      if (into.categoryId != null) {
        await (db.update(db.transactions)
              ..where((t) => t.merchantId.equals(intoId) & t.categoryId.isNull() & t.isTransfer.equals(false)))
            .write(TransactionsCompanion(categoryId: Value(into.categoryId)));
      }
      await audit.log('merchant', intoId, 'merge', before: from.toJson(), after: into.toJson());
    });
  }

  Future<void> updateDetails(int id, {String? displayName, String? notes}) async {
    await (db.update(db.merchants)..where((m) => m.id.equals(id))).write(
      MerchantsCompanion(
        displayName: displayName == null ? const Value.absent() : Value(displayName),
        notes: Value(notes),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Stream<List<MerchantWithStats>> watchAll() {
    final q = db.select(db.merchants).join([
      leftOuterJoin(db.categories, db.categories.id.equalsExp(db.merchants.categoryId)),
    ])..orderBy([OrderingTerm.asc(db.merchants.displayName)]);
    return q.watch().asyncMap((rows) async {
      final aliases = await db.select(db.merchantAliases).get();
      return rows.map((r) {
        final m = r.readTable(db.merchants);
        return MerchantWithStats(
          m,
          aliases.where((a) => a.merchantId == m.id).toList(),
          r.readTableOrNull(db.categories),
        );
      }).toList();
    });
  }

  Future<void> incrementCount(int merchantId) =>
      db.customStatement('UPDATE merchants SET txn_count = txn_count + 1 WHERE id = ?', [merchantId]);
}
