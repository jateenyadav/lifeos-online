import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../data/db/database.dart';
import '../../data/repos/mappers.dart';
import '../../domain/models.dart';
import '../../providers.dart';

/// Which stretch of time the Spending screen adds up.
enum SpendPeriod { month, year, all }

/// Spending per month and category, for every month with any payment.
///
/// Same rules as a month's category spend: cleared payments only, self
/// transfers left out, refunds take money back off their category, split
/// payments count each part in its own category. A category whose refunds
/// outweigh its spending in a month counts as zero that month.
class SpendingData {
  /// Month start → category id (null = uncategorised) → paise spent.
  final Map<DateTime, Map<int?, int>> byMonth;

  /// Month start → category id → number of payments.
  final Map<DateTime, Map<int?, int>> countByMonth;
  const SpendingData(this.byMonth, this.countByMonth);

  static const empty = SpendingData({}, {});

  factory SpendingData.from(Iterable<TxnRow> rows, Iterable<TxnSplit> splits) {
    final splitsByTxn = <int, List<TxnSplit>>{};
    for (final s in splits) {
      splitsByTxn.putIfAbsent(s.transactionId, () => []).add(s);
    }
    final spend = <DateTime, Map<int?, int>>{};
    final count = <DateTime, Map<int?, int>>{};
    void add(DateTime month, int? cat, int paise) {
      final m = spend.putIfAbsent(month, () => {});
      m[cat] = (m[cat] ?? 0) + paise;
    }

    void counted(DateTime month, int? cat) {
      final m = count.putIfAbsent(month, () => {});
      m[cat] = (m[cat] ?? 0) + 1;
    }

    for (final r in rows) {
      if (r.isTransfer || r.stat != TxnStatus.cleared) continue;
      final sign = r.isCredit ? (r.isRefund ? -1 : 0) : 1;
      if (sign == 0) continue;
      final month = startOfMonth(r.occurredAt);
      final parts = splitsByTxn[r.id];
      if (parts != null && parts.isNotEmpty && !r.isCredit) {
        for (final p in parts) {
          add(month, p.categoryId, p.amountPaise);
          counted(month, p.categoryId);
        }
      } else {
        add(month, r.categoryId, sign * r.ownPaise);
        if (sign > 0) counted(month, r.categoryId);
      }
    }
    for (final m in spend.values) {
      m.removeWhere((_, v) => v <= 0);
    }
    spend.removeWhere((_, m) => m.isEmpty);
    return SpendingData(spend, count);
  }

  /// Months that belong to [period] around [anchor] (all months for [SpendPeriod.all]).
  bool _inPeriod(DateTime month, SpendPeriod period, DateTime anchor) => switch (period) {
    SpendPeriod.month => month.year == anchor.year && month.month == anchor.month,
    SpendPeriod.year => month.year == anchor.year,
    SpendPeriod.all => true,
  };

  /// Category → paise for the period.
  Map<int?, int> categories(SpendPeriod period, DateTime anchor) {
    final out = <int?, int>{};
    for (final e in byMonth.entries) {
      if (!_inPeriod(e.key, period, anchor)) continue;
      for (final c in e.value.entries) {
        out[c.key] = (out[c.key] ?? 0) + c.value;
      }
    }
    return out;
  }

  /// Category → number of payments for the period.
  Map<int?, int> counts(SpendPeriod period, DateTime anchor) {
    final out = <int?, int>{};
    for (final e in countByMonth.entries) {
      if (!_inPeriod(e.key, period, anchor)) continue;
      for (final c in e.value.entries) {
        out[c.key] = (out[c.key] ?? 0) + c.value;
      }
    }
    return out;
  }

  int total(SpendPeriod period, DateTime anchor) => categories(period, anchor).values.fold(0, (a, b) => a + b);

  /// One category's spend in [period] around [anchor].
  int categoryTotal(int? category, SpendPeriod period, DateTime anchor) {
    var sum = 0;
    for (final e in byMonth.entries) {
      if (_inPeriod(e.key, period, anchor)) sum += e.value[category] ?? 0;
    }
    return sum;
  }

  /// Every month in which [category] had spending, newest first.
  List<(DateTime, int)> monthsOf(int? category) {
    final out = [
      for (final e in byMonth.entries)
        if ((e.value[category] ?? 0) > 0) (e.key, e.value[category]!),
    ]..sort((a, b) => b.$1.compareTo(a.$1));
    return out;
  }

  /// [category]'s spend for the [count] months ending with [last], oldest first.
  List<(DateTime, int)> lastMonths(int? category, DateTime last, int count) => [
    for (var i = count - 1; i >= 0; i--)
      () {
        final m = DateTime(last.year, last.month - i);
        return (m, byMonth[m]?[category] ?? 0);
      }(),
  ];

  /// The first month with any spending (null when there is none).
  DateTime? get firstMonth => byMonth.keys.isEmpty ? null : byMonth.keys.reduce((a, b) => a.isBefore(b) ? a : b);
}

/// All spending, kept up to date as payments, refunds and splits change.
final spendingProvider = StreamProvider<SpendingData>((ref) {
  final db = ref.watch(dbProvider);
  return db
      .customSelect('SELECT COUNT(*) FROM transactions', readsFrom: {db.transactions, db.transactionSplits})
      .watch()
      .asyncMap((_) async {
        final rows = await db.select(db.transactions).get();
        final splits = await db.select(db.transactionSplits).get();
        return SpendingData.from(rows, splits);
      });
});
