import 'package:drift/drift.dart';

import '../../domain/khata/bulk_import.dart';
import '../../domain/khata/khata.dart';
import '../../domain/models.dart';
import '../db/database.dart';
import 'audit.dart';

class ContactBalance {
  final KhataContact contact;
  final KhataBalance balance;
  final DateTime? nextDue;
  final DateTime? lastActivity;
  const ContactBalance(this.contact, this.balance, this.nextDue, this.lastActivity);
}

class ContactLedger {
  final KhataContact contact;
  final List<KhataEntry> entries;
  final List<KhataAdjustment> adjustments;
  final List<Settlement> settlements;
  final KhataBalance balance;
  const ContactLedger(this.contact, this.entries, this.adjustments, this.settlements, this.balance);
}

KhataEntryLite _entryLite(KhataEntry e) =>
    KhataEntryLite(enumByName(KhataDirection.values, e.direction, KhataDirection.gave), e.amountPaise);
KhataAdjustmentLite _adjLite(KhataAdjustment a) => KhataAdjustmentLite(
  enumByName(AdjustmentType.values, a.type, AdjustmentType.custom),
  a.deltaPaise,
  active: a.isActive,
);

class KhataRepo {
  final AppDatabase db;
  final AuditLogger audit;
  KhataRepo(this.db) : audit = AuditLogger(db);

  Future<int> addContact(String name, {String? phone, String? note}) async {
    return db.transaction(() async {
      final id = await db
          .into(db.khataContacts)
          .insert(
            KhataContactsCompanion.insert(
              name: name.trim(),
              phone: Value(phone?.trim().isEmpty ?? true ? null : phone!.trim()),
              note: Value(note),
            ),
          );
      await audit.log('khata_contact', id, 'create', after: {'name': name, 'phone': phone});
      return id;
    });
  }

  /// Existing contact with the same name (ignoring case and spaces: "Dada ji" = "dadaji").
  Future<KhataContact?> contactByName(String name) async {
    final key = KhataBulkImport.nameKey(name);
    if (key.isEmpty) return null;
    final all = await db.select(db.khataContacts).get();
    return all.where((c) => KhataBulkImport.nameKey(c.name) == key).firstOrNull;
  }

  /// Flips gave ↔ got on every entry for [contactId] that was typed or
  /// imported (not ones made from a payment). Returns how many changed.
  Future<int> swapDirections(int contactId) async {
    return db.transaction(() async {
      final rows = await (db.select(
        db.khataEntries,
      )..where((e) => e.contactId.equals(contactId) & e.linkedTransactionId.isNull())).get();
      for (final e in rows) {
        final flipped = e.direction == KhataDirection.gave.name ? KhataDirection.got.name : KhataDirection.gave.name;
        await (db.update(
          db.khataEntries,
        )..where((x) => x.id.equals(e.id))).write(KhataEntriesCompanion(direction: Value(flipped)));
      }
      await audit.log('khata_contact', contactId, 'swap_directions', after: {'entries': rows.length});
      return rows.length;
    });
  }

  /// Keeps a photo (e.g. a screenshot of the old khata notes) with a person.
  Future<int> addPhoto(int contactId, String filePath, {String mimeType = 'image/jpeg'}) async {
    return db
        .into(db.attachments)
        .insert(
          AttachmentsCompanion.insert(
            ownerType: 'khata_contact',
            ownerId: contactId,
            filePath: filePath,
            mimeType: Value(mimeType),
          ),
        );
  }

  Stream<List<Attachment>> watchPhotos(int contactId) =>
      (db.select(db.attachments)
            ..where((a) => a.ownerType.equals('khata_contact') & a.ownerId.equals(contactId))
            ..orderBy([(a) => OrderingTerm.asc(a.id)]))
          .watch();

  Future<void> removePhoto(int attachmentId) =>
      (db.delete(db.attachments)..where((a) => a.id.equals(attachmentId))).go();

  /// Marker on payments made by [paidForMe] (so deleting the entry removes them too).
  static const paidForMeRef = 'khata:paid_for_me';

  /// "[contact] paid for something of mine" (their card, their UPI, cash):
  /// I owe them, and it is my own spending, so it shows in the charts.
  Future<int> paidForMe({
    required int contactId,
    required int amountPaise,
    required DateTime occurredAt,
    String? note,
    DateTime? dueDate,
  }) async {
    if (amountPaise <= 0) throw ArgumentError('Amount must be positive');
    return db.transaction(() async {
      final c = await contactById(contactId);
      final txnId = await db
          .into(db.transactions)
          .insert(
            TransactionsCompanion.insert(
              amountPaise: amountPaise,
              direction: TxnDirection.debit.name,
              source: TxnSource.manual.name,
              occurredAt: occurredAt,
              merchantRaw: Value(note ?? 'Paid by ${c?.name ?? 'them'}'),
              note: Value(note),
              reference: const Value(paidForMeRef),
              isVerified: const Value(true),
              peerTag: const Value('owe_owner'),
            ),
          );
      await audit.log('transaction', txnId, 'create', after: {'paid_for_me_by': contactId, 'amount': amountPaise});
      return addEntry(
        contactId: contactId,
        direction: KhataDirection.got,
        amountPaise: amountPaise,
        occurredAt: occurredAt,
        dueDate: dueDate,
        note: note ?? 'Paid for me',
        linkedTransactionId: txnId,
      );
    });
  }

  /// The payment made by [paidForMe] for this entry, if any.
  Future<TxnRow?> _paidForMeTxn(KhataEntry? e) async {
    if (e?.linkedTransactionId == null) return null;
    final t = await (db.select(db.transactions)..where((t) => t.id.equals(e!.linkedTransactionId!))).getSingleOrNull();
    return t?.reference == paidForMeRef ? t : null;
  }

  /// Saves old khata for many people in one go (all or nothing). Existing
  /// people are reused by name. Returns (people, entries) written.
  /// Everything imported is the opening balance: listed before the entries
  /// recorded in the app, whatever their dates. [photoPaths] (screenshots of
  /// the old notes, already copied into the app) are kept with each person.
  Future<(int, int)> importBulk(List<BulkPerson> people, {DateTime? now, List<String> photoPaths = const []}) async {
    final today = now ?? DateTime.now();
    return db.transaction(() async {
      var persons = 0, entries = 0;
      for (final p in people) {
        if (p.choice == BulkChoice.skip || p.name.trim().isEmpty) continue;
        final existing = await contactByName(p.name);
        final id = existing?.id ?? await addContact(p.name, note: p.tag);
        persons++;
        for (final path in photoPaths) {
          await addPhoto(id, path);
        }
        Future<void> put(int notesSigned, DateTime when, String note) async {
          final owed = p.owedToMe(notesSigned);
          if (owed == 0) return;
          await addEntry(
            contactId: id,
            direction: owed > 0 ? KhataDirection.gave : KhataDirection.got,
            amountPaise: owed.abs(),
            occurredAt: when,
            note: note,
            isOpening: true,
          );
          entries++;
        }

        if (p.choice == BulkChoice.totalOnly) {
          await put(p.statedPaise ?? p.linesPaise, today, 'Old khata balance');
          continue;
        }
        // Undated lines take the date of the line before them.
        DateTime? last;
        for (final l in p.lines) {
          last = l.date ?? last;
          await put(l.signedPaise, last ?? today, l.note.isEmpty ? 'Old khata' : 'Old khata · ${l.note}');
        }
        if (p.choice == BulkChoice.linesAndFix && p.fixPaise != 0) {
          await put(p.fixPaise, today, 'Old khata · correction to match my total');
        }
      }
      return (persons, entries);
    });
  }

  Future<void> updateContact(KhataContact c) async {
    await db.transaction(() async {
      final before = await contactById(c.id);
      await db.update(db.khataContacts).replace(c);
      await audit.log('khata_contact', c.id, 'update', before: before?.toJson(), after: c.toJson());
    });
  }

  Future<void> deleteContact(int id) async {
    await db.transaction(() async {
      final before = await contactById(id);
      await (db.delete(db.attachments)..where((a) => a.ownerType.equals('khata_contact') & a.ownerId.equals(id))).go();
      await (db.delete(db.khataContacts)..where((c) => c.id.equals(id))).go();
      await audit.log('khata_contact', id, 'delete', before: before?.toJson());
    });
  }

  Future<KhataContact?> contactById(int id) =>
      (db.select(db.khataContacts)..where((c) => c.id.equals(id))).getSingleOrNull();

  Future<KhataBalance> balanceFor(int contactId) async {
    final entries = await (db.select(db.khataEntries)..where((e) => e.contactId.equals(contactId))).get();
    final adjs = await (db.select(db.khataAdjustments)..where((a) => a.contactId.equals(contactId))).get();
    return KhataCalculator.balance(entries.map(_entryLite).toList(), adjs.map(_adjLite).toList());
  }

  Stream<List<ContactBalance>> watchContacts({bool includeArchived = false}) {
    return db
        .customSelect('SELECT 1', readsFrom: {db.khataContacts, db.khataEntries, db.khataAdjustments})
        .watch()
        .asyncMap((_) => contactBalances(includeArchived: includeArchived));
  }

  Future<List<ContactBalance>> contactBalances({bool includeArchived = false}) async {
    final q = db.select(db.khataContacts)..orderBy([(c) => OrderingTerm.asc(c.name)]);
    if (!includeArchived) q.where((c) => c.isArchived.equals(false));
    final contacts = await q.get();
    final entries = await db.select(db.khataEntries).get();
    final adjs = await db.select(db.khataAdjustments).get();
    final now = DateTime.now();
    return contacts.map((c) {
      final es = entries.where((e) => e.contactId == c.id).toList();
      final as = adjs.where((a) => a.contactId == c.id).toList();
      final bal = KhataCalculator.balance(es.map(_entryLite).toList(), as.map(_adjLite).toList());
      DateTime? due;
      if (!bal.isSettled) {
        for (final e in es) {
          if (e.dueDate != null && (due == null || e.dueDate!.isBefore(due))) {
            if (e.dueDate!.isAfter(now.subtract(const Duration(days: 365)))) due = e.dueDate;
          }
        }
      }
      DateTime? last;
      for (final e in es) {
        if (last == null || e.occurredAt.isAfter(last)) last = e.occurredAt;
      }
      return ContactBalance(c, bal, due, last);
    }).toList();
  }

  Stream<ContactLedger?> watchLedger(int contactId) {
    return db
        .customSelect('SELECT 1', readsFrom: {db.khataContacts, db.khataEntries, db.khataAdjustments, db.settlements})
        .watch()
        .asyncMap((_) => ledger(contactId));
  }

  Future<ContactLedger?> ledger(int contactId) async {
    final c = await contactById(contactId);
    if (c == null) return null;
    final entries =
        await (db.select(db.khataEntries)
              ..where((e) => e.contactId.equals(contactId))
              // Newest first; the old khata (opening balance) always at the bottom.
              ..orderBy([
                (e) => OrderingTerm.asc(e.isOpening),
                (e) => OrderingTerm.desc(e.occurredAt),
                (e) => OrderingTerm.desc(e.id),
              ]))
            .get();
    final adjs =
        await (db.select(db.khataAdjustments)
              ..where((a) => a.contactId.equals(contactId))
              ..orderBy([(a) => OrderingTerm.desc(a.createdAt), (a) => OrderingTerm.desc(a.id)]))
            .get();
    final settlements =
        await (db.select(db.settlements)
              ..where((s) => s.contactId.equals(contactId))
              ..orderBy([(s) => OrderingTerm.desc(s.settledAt)]))
            .get();
    final bal = KhataCalculator.balance(entries.map(_entryLite).toList(), adjs.map(_adjLite).toList());
    return ContactLedger(c, entries, adjs, settlements, bal);
  }

  Future<int> addEntry({
    required int contactId,
    required KhataDirection direction,
    required int amountPaise,
    required DateTime occurredAt,
    DateTime? dueDate,
    String? note,
    int? linkedTransactionId,
    bool isOpening = false,
  }) async {
    if (amountPaise <= 0) throw ArgumentError('Amount must be positive');
    return db.transaction(() async {
      final id = await db
          .into(db.khataEntries)
          .insert(
            KhataEntriesCompanion.insert(
              contactId: contactId,
              direction: direction.name,
              amountPaise: amountPaise,
              occurredAt: occurredAt,
              dueDate: Value(dueDate),
              note: Value(note),
              linkedTransactionId: Value(linkedTransactionId),
              isOpening: Value(isOpening),
            ),
          );
      final row = await (db.select(db.khataEntries)..where((e) => e.id.equals(id))).getSingle();
      await audit.log('khata_entry', id, 'create', after: row.toJson());
      return id;
    });
  }

  Future<void> updateEntry(KhataEntry e) async {
    if (e.amountPaise <= 0) throw ArgumentError('Amount must be positive');
    await db.transaction(() async {
      final before = await (db.select(db.khataEntries)..where((x) => x.id.equals(e.id))).getSingleOrNull();
      await db.update(db.khataEntries).replace(e.copyWith(updatedAt: DateTime.now()));
      // Keep a "paid for me" payment in step with its entry.
      final t = await _paidForMeTxn(before);
      if (t != null) {
        await (db.update(db.transactions)..where((x) => x.id.equals(t.id))).write(
          TransactionsCompanion(
            amountPaise: Value(e.amountPaise),
            occurredAt: Value(e.occurredAt),
            note: Value(e.note),
            updatedAt: Value(DateTime.now()),
          ),
        );
      }
      await audit.log('khata_entry', e.id, 'update', before: before?.toJson(), after: e.toJson());
    });
  }

  Future<void> deleteEntry(int id) async {
    await db.transaction(() async {
      final before = await (db.select(db.khataEntries)..where((x) => x.id.equals(id))).getSingleOrNull();
      await (db.delete(db.attachments)..where((a) => a.ownerType.equals('khata_entry') & a.ownerId.equals(id))).go();
      await (db.delete(db.khataEntries)..where((x) => x.id.equals(id))).go();
      if (before?.linkedTransactionId != null) {
        final txnId = before!.linkedTransactionId!;
        if (await _paidForMeTxn(before) != null) {
          // Made together with this entry: goes with it.
          await (db.delete(
            db.attachments,
          )..where((a) => a.ownerType.equals('transaction') & a.ownerId.equals(txnId))).go();
          await (db.delete(db.transactionSplits)..where((s) => s.transactionId.equals(txnId))).go();
          await (db.delete(db.transactions)..where((t) => t.id.equals(txnId))).go();
        } else {
          // A bank payment: it counts normally again (and can be answered again).
          final left = await (db.select(db.khataEntries)..where((x) => x.linkedTransactionId.equals(txnId))).get();
          if (left.isEmpty) {
            await (db.update(db.transactions)..where((t) => t.id.equals(txnId))).write(
              TransactionsCompanion(
                peerTag: const Value(null),
                peerSharePaise: const Value(0),
                updatedAt: Value(DateTime.now()),
              ),
            );
          }
        }
      }
      await audit.log('khata_entry', id, 'delete', before: before?.toJson());
    });
  }

  /// Creates an adjustment without touching actual entries. [reduce] moves
  /// the balance toward zero (waived, on me...); otherwise it increases it.
  Future<int> addAdjustment({
    required int contactId,
    required AdjustmentType type,
    required int amountPaise,
    bool? reduce,
    String? label,
    String? note,
    int? entryId,
  }) async {
    if (amountPaise <= 0) throw ArgumentError('Amount must be positive');
    return db.transaction(() async {
      final bal = await balanceFor(contactId);
      final delta = KhataCalculator.deltaFor(
        currentBalancePaise: bal.adjustedPaise == 0 ? bal.actualPaise : bal.adjustedPaise,
        amountPaise: amountPaise,
        reduce: reduce ?? type.reducesByDefault,
      );
      final id = await db
          .into(db.khataAdjustments)
          .insert(
            KhataAdjustmentsCompanion.insert(
              contactId: contactId,
              type: type.name,
              label: Value(label),
              deltaPaise: delta,
              note: Value(note),
              entryId: Value(entryId),
            ),
          );
      final row = await (db.select(db.khataAdjustments)..where((a) => a.id.equals(id))).getSingle();
      await audit.log('khata_adjustment', id, 'create', after: row.toJson());
      return id;
    });
  }

  /// Edits an adjustment amount/note, keeping its direction. Audited.
  Future<void> editAdjustment(int id, {int? amountPaise, String? note, String? label}) async {
    await db.transaction(() async {
      final before = await (db.select(db.khataAdjustments)..where((a) => a.id.equals(id))).getSingle();
      final sign = before.deltaPaise < 0 ? -1 : 1;
      final updated = before.copyWith(
        deltaPaise: amountPaise == null ? before.deltaPaise : sign * amountPaise,
        note: Value(note ?? before.note),
        label: Value(label ?? before.label),
        updatedAt: DateTime.now(),
      );
      await db.update(db.khataAdjustments).replace(updated);
      await audit.log('khata_adjustment', id, 'edit', before: before.toJson(), after: updated.toJson());
    });
  }

  Future<void> reverseAdjustment(int id) async {
    await db.transaction(() async {
      final before = await (db.select(db.khataAdjustments)..where((a) => a.id.equals(id))).getSingle();
      final updated = before.copyWith(isActive: false, reversedAt: Value(DateTime.now()), updatedAt: DateTime.now());
      await db.update(db.khataAdjustments).replace(updated);
      await audit.log('khata_adjustment', id, 'reverse', before: before.toJson(), after: updated.toJson());
    });
  }

  Future<void> restoreAdjustment(int id) async {
    await db.transaction(() async {
      final before = await (db.select(db.khataAdjustments)..where((a) => a.id.equals(id))).getSingle();
      final updated = before.copyWith(isActive: true, reversedAt: const Value(null), updatedAt: DateTime.now());
      await db.update(db.khataAdjustments).replace(updated);
      await audit.log('khata_adjustment', id, 'restore', before: before.toJson(), after: updated.toJson());
    });
  }

  /// Records a (partial) settlement payment: creates the actual money entry
  /// plus a settlement record with balances before/after, atomically.
  Future<int> settle({required int contactId, int? amountPaise, DateTime? at, String? note}) async {
    return db.transaction(() async {
      final bal = await balanceFor(contactId);
      final outstanding = bal.adjustedPaise;
      if (outstanding == 0) throw StateError('Already settled');
      final amount = amountPaise ?? outstanding.abs();
      if (amount <= 0) throw ArgumentError('Amount must be positive');
      // They owe me -> they pay me (got). I owe them -> I pay them (gave).
      final dir = outstanding > 0 ? KhataDirection.got : KhataDirection.gave;
      final when = at ?? DateTime.now();
      final entryId = await addEntry(
        contactId: contactId,
        direction: dir,
        amountPaise: amount,
        occurredAt: when,
        note: note ?? 'Settlement',
      );
      final after = await balanceFor(contactId);
      final sid = await db
          .into(db.settlements)
          .insert(
            SettlementsCompanion.insert(
              contactId: contactId,
              entryId: Value(entryId),
              amountPaise: amount,
              direction: dir.name,
              balanceBeforePaise: outstanding,
              balanceAfterPaise: after.adjustedPaise,
              settledAt: when,
              note: Value(note),
            ),
          );
      await audit.log(
        'settlement',
        sid,
        'create',
        after: {'contactId': contactId, 'amountPaise': amount, 'before': outstanding, 'after': after.adjustedPaise},
      );
      return sid;
    });
  }

  Future<List<AuditLog>> auditFor(int contactId) async {
    final entries = await (db.select(db.khataEntries)..where((e) => e.contactId.equals(contactId))).get();
    final adjs = await (db.select(db.khataAdjustments)..where((a) => a.contactId.equals(contactId))).get();
    final logs = <AuditLog>[
      ...await audit.forEntities('khata_contact', [contactId]),
      ...await audit.forEntities('khata_entry', entries.map((e) => e.id).toList()),
      ...await audit.forEntities('khata_adjustment', adjs.map((a) => a.id).toList()),
    ];
    logs.sort((a, b) => b.at.compareTo(a.at) != 0 ? b.at.compareTo(a.at) : b.id.compareTo(a.id));
    return logs;
  }
}
