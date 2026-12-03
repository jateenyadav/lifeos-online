import 'package:drift/drift.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/format.dart';
import 'core/host_app.dart';
import 'data/db/database.dart';
import 'data/repos/accounts_repo.dart';
import 'data/repos/khata_repo.dart';
import 'data/repos/mappers.dart';
import 'data/repos/merchants_repo.dart';
import 'data/repos/money_repo.dart';
import 'data/repos/reimburse_repo.dart';
import 'data/repos/settings_repo.dart';
import 'data/repos/transactions_repo.dart';
import 'domain/khata/khata.dart';
import 'domain/ledger/ledger.dart';
import 'domain/recurring/recurring.dart';
import 'services/app_lock.dart';
import 'services/drive_backup.dart';
import 'services/event_pump.dart';
import 'services/native_bridge.dart';
import 'services/ocr_service.dart';

/// Overridden in main() / tests.
final dbProvider = Provider<AppDatabase>((ref) => throw UnimplementedError('dbProvider must be overridden'));
final nativeBridgeProvider = Provider<NativeBridge>((ref) => MethodChannelNativeBridge());
final ocrServiceProvider = Provider<OcrService>((ref) => MlKitOcrService());
final driveAuthProvider = Provider<DriveAuth>((ref) => GoogleDriveAuth());
final secretStoreProvider = Provider<SecretStore>((ref) => SecureSecretStore());
final driveBackupProvider = Provider<DriveBackupService>(
  (ref) => DriveBackupService(
    ref.watch(dbProvider),
    DriveAppDataClient(ref.watch(driveAuthProvider)),
    ref.watch(secretStoreProvider),
  ),
);

/// Last Drive sync result (Home shows a card for conflicts).
final syncStateProvider = StateProvider<SyncResult?>((ref) => null);

/// Whether this app reads SMS / payment notifications on this phone.
final captureHereProvider = FutureProvider<bool>((ref) async {
  ref.watch(settingsProvider);
  return EventPump.captureHere(ref.watch(settingsRepoProvider), ref.watch(nativeBridgeProvider));
});

/// Whether the partner app (SpendSense / LifeOS) is installed on this phone.
final partnerInstalledProvider = FutureProvider<bool>(
  (ref) => ref.watch(nativeBridgeProvider).isPackageInstalled(HostApp.current.otherPackage),
);

/// Re-read whenever settings change (connection, last backup, errors).
final driveStatusProvider = FutureProvider<DriveBackupStatus>((ref) {
  ref.watch(settingsProvider);
  return ref.watch(driveBackupProvider).status();
});

final accountsRepoProvider = Provider((ref) => AccountsRepo(ref.watch(dbProvider)));
final txnRepoProvider = Provider((ref) => TransactionsRepo(ref.watch(dbProvider)));
final merchantsRepoProvider = Provider((ref) => MerchantsRepo(ref.watch(dbProvider)));
final khataRepoProvider = Provider((ref) => KhataRepo(ref.watch(dbProvider)));
final settingsRepoProvider = Provider((ref) => SettingsRepo(ref.watch(dbProvider)));
final cardsRepoProvider = Provider((ref) => CardsRepo(ref.watch(dbProvider), ref.watch(accountsRepoProvider)));
final balanceRepoProvider = Provider((ref) => BalanceRepo(ref.watch(dbProvider), ref.watch(accountsRepoProvider)));
final peerRepoProvider = Provider((ref) => PeerRepo(ref.watch(dbProvider), ref.watch(khataRepoProvider)));
final insightsRepoProvider = Provider((ref) => InsightsRepo(ref.watch(dbProvider)));
final reimburseRepoProvider = Provider((ref) => ReimburseRepo(ref.watch(dbProvider)));

/// Payments I will get back (office / insurance), waiting ones first.
final reimburseItemsProvider = StreamProvider<List<ReimburseItem>>(
  (ref) => ref.watch(reimburseRepoProvider).watchItems(),
);

/// Credit cards with live limit / bill / due numbers.
final cardsProvider = StreamProvider<List<CardView>>((ref) => ref.watch(cardsRepoProvider).watchCards());

/// Bank-reported balance vs app balance, per bank account.
final balanceChecksProvider = StreamProvider<List<BalanceCheck>>((ref) => ref.watch(balanceRepoProvider).watchChecks());

/// Payments to/from people waiting for "Does X owe you?".
/// Payments the user chose to "just leave" (Khata → Left).
final leftTxnsProvider = StreamProvider<List<TxnRow>>((ref) => ref.watch(peerRepoProvider).watchLeft());

final peerQuestionsProvider = StreamProvider<List<PeerQuestion>>((ref) => ref.watch(peerRepoProvider).watchPending());

/// Subscriptions / repeating bills.
final recurringProvider = StreamProvider<List<RecurringPayment>>(
  (ref) => ref.watch(insightsRepoProvider).watchRecurring(),
);

final eventPumpProvider = Provider<EventPump>((ref) {
  final pump = EventPump(ref.watch(dbProvider), ref.watch(nativeBridgeProvider));
  ref.onDispose(pump.dispose);
  return pump;
});

final settingsProvider = StreamProvider<Map<String, String>>((ref) => ref.watch(settingsRepoProvider).watchAll());

final hideAmountsProvider = Provider<bool>((ref) {
  return ref.watch(settingsProvider).valueOrNull?[SettingKeys.hideAmounts] == 'true';
});

final themeModeProvider = Provider<ThemeMode>((ref) {
  return switch (ref.watch(settingsProvider).valueOrNull?[SettingKeys.themeMode]) {
    'light' => ThemeMode.light,
    'dark' => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

final categoriesProvider = StreamProvider<List<Category>>((ref) {
  final db = ref.watch(dbProvider);
  return (db.select(
    db.categories,
  )..orderBy([(c) => OrderingTerm.asc(c.sortOrder), (c) => OrderingTerm.asc(c.name)])).watch();
});

final categoryMapProvider = Provider<Map<int, Category>>((ref) {
  return {for (final c in ref.watch(categoriesProvider).valueOrNull ?? const <Category>[]) c.id: c};
});

final accountBalancesProvider = StreamProvider<List<AccountBalance>>(
  (ref) => ref.watch(accountsRepoProvider).watchBalancesLive(),
);

final accountsProvider = StreamProvider<List<BankAccount>>((ref) => ref.watch(accountsRepoProvider).watchAll());

final reviewCountProvider = StreamProvider<int>((ref) => ref.watch(txnRepoProvider).watchReviewCount());

final txnFilterProvider = StateProvider<TxnFilter>((ref) => const TxnFilter());

final txnListProvider = StreamProvider<List<TxnView>>((ref) {
  return ref.watch(txnRepoProvider).watch(ref.watch(txnFilterProvider));
});

final recentTxnsProvider = StreamProvider<List<TxnView>>(
  (ref) => ref.watch(txnRepoProvider).watch(const TxnFilter(limit: 6)),
);

final txnProvider = StreamProvider.family<TxnView?, int>((ref, id) => ref.watch(txnRepoProvider).watchOne(id));

final selectedMonthProvider = StateProvider<DateTime>((ref) => startOfMonth(DateTime.now()));

class MonthData {
  final DateTime month;
  final PeriodTotals totals;
  final List<TxnRow> rows;
  final List<TxnSplit> splits;
  const MonthData(this.month, this.totals, this.rows, this.splits);

  /// Category spend for the month (expenses net of refunds; splits honoured).
  Map<int?, int> categorySpend() {
    final out = <int?, int>{};
    final splitsByTxn = <int, List<TxnSplit>>{};
    for (final s in splits) {
      splitsByTxn.putIfAbsent(s.transactionId, () => []).add(s);
    }
    for (final r in rows) {
      if (r.isTransfer || r.stat.name != 'cleared') continue;
      final sign = r.isCredit ? (r.isRefund ? -1 : 0) : 1;
      if (sign == 0) continue;
      final parts = splitsByTxn[r.id];
      if (parts != null && parts.isNotEmpty && !r.isCredit) {
        for (final p in parts) {
          out[p.categoryId] = (out[p.categoryId] ?? 0) + p.amountPaise;
        }
      } else {
        out[r.categoryId] = (out[r.categoryId] ?? 0) + sign * r.ownPaise;
      }
    }
    out.removeWhere((k, v) => v <= 0);
    return out;
  }
}

final monthDataProvider = StreamProvider.family<MonthData, DateTime>((ref, month) {
  final repo = ref.watch(txnRepoProvider);
  final from = startOfMonth(month), to = startOfNextMonth(month);
  return repo.watchRowsBetween(from, to).asyncMap((rows) async {
    final splits = await repo.splitsFor(rows.map((r) => r.id));
    return MonthData(month, PeriodCalculator.totals(rows.map(toLedger)), rows, splits);
  });
});

final khataContactsProvider = StreamProvider<List<ContactBalance>>(
  (ref) => ref.watch(khataRepoProvider).watchContacts(),
);

final khataSummaryProvider = Provider<KhataSummary>((ref) {
  final list = ref.watch(khataContactsProvider).valueOrNull ?? const [];
  return KhataSummary.fromBalances(list.map((c) => c.balance.adjustedPaise));
});

/// Photos kept with a person (screenshots of old khata notes).
final contactPhotosProvider = StreamProvider.family<List<Attachment>, int>(
  (ref, id) => ref.watch(khataRepoProvider).watchPhotos(id),
);

final contactLedgerProvider = StreamProvider.family<ContactLedger?, int>(
  (ref, id) => ref.watch(khataRepoProvider).watchLedger(id),
);

final permissionStatusProvider = FutureProvider<PermissionStatus>(
  (ref) => ref.watch(nativeBridgeProvider).permissionStatus(),
);

final budgetsProvider = StreamProvider<List<Budget>>((ref) {
  final db = ref.watch(dbProvider);
  return db.select(db.budgets).watch();
});

final merchantsProvider = StreamProvider<List<MerchantWithStats>>((ref) => ref.watch(merchantsRepoProvider).watchAll());

class MonthTrend {
  final DateTime month;
  final int incomePaise;
  final int expensePaise;
  const MonthTrend(this.month, this.incomePaise, this.expensePaise);
}

/// Income/expense per month for the last [months] months (transfers excluded).
final monthlyTrendProvider = StreamProvider.family<List<MonthTrend>, int>((ref, months) {
  final repo = ref.watch(txnRepoProvider);
  final now = DateTime.now();
  final from = DateTime(now.year, now.month - (months - 1));
  final to = startOfNextMonth(now);
  return repo.watchRowsBetween(from, to).map((rows) {
    return List.generate(months, (i) {
      final m = DateTime(from.year, from.month + i);
      final inMonth = rows.where((r) => r.occurredAt.year == m.year && r.occurredAt.month == m.month).map(toLedger);
      final t = PeriodCalculator.totals(inMonth);
      return MonthTrend(m, t.incomePaise, t.expensePaise);
    });
  });
});

final deviceAuthProvider = Provider<DeviceAuth>((ref) => LocalDeviceAuth());
