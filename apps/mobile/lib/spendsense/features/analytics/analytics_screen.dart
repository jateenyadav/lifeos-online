import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/db/database.dart';
import '../../data/repos/mappers.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import 'spending_screen.dart';

/// Month-end net worth for the last 12 months: opening balances plus all
/// cleared transactions up to each month end (transfers net to zero).
final netWorthTrendProvider = StreamProvider<List<(DateTime, int)>>((ref) {
  final db = ref.watch(dbProvider);
  return db
      .customSelect('SELECT COUNT(*) FROM transactions', readsFrom: {db.transactions, db.bankAccounts})
      .watch()
      .asyncMap((_) async {
        final accounts = await db.select(db.bankAccounts).get();
        final rows = await db.select(db.transactions).get();
        final opening = accounts.fold<int>(0, (a, b) => a + b.openingBalancePaise);
        final owned = accounts.map((a) => a.id).toSet();
        final now = DateTime.now();
        return List.generate(12, (i) {
          final monthEnd = DateTime(now.year, now.month - 10 + i);
          final entries = rows
              .where((r) => r.accountId != null && owned.contains(r.accountId) && r.occurredAt.isBefore(monthEnd))
              .map(toLedger);
          return (DateTime(monthEnd.year, monthEnd.month - 1), BalanceCalculator.balance(opening, entries));
        });
      });
});

class AnalyticsScreen extends ConsumerWidget {
  const AnalyticsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final month = ref.watch(selectedMonthProvider);
    final data = ref.watch(monthDataProvider(month));
    // Narrow screen or very large text: the month switcher gets its own row.
    final roomy = MediaQuery.sizeOf(context).width >= MediaQuery.textScalerOf(context).scale(360);
    return Scaffold(
      appBar: AppBar(title: const Text('Analytics'), actions: roomy ? const [MonthSwitcher()] : null),
      body: AsyncBody(
        value: data,
        builder: (d) => ListView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
          children: [
            if (!roomy) const Center(child: MonthSwitcher()),
            _Summary(d: d),
            const SizedBox(height: 12),
            _SpendingEntry(month: month),
            const SizedBox(height: 12),
            _DailyChart(d: d),
            const SizedBox(height: 12),
            _CategoryBudget(d: d),
            const SizedBox(height: 12),
            _MerchantCard(d: d),
            const SizedBox(height: 12),
            _AccountSpend(d: d),
            const SizedBox(height: 12),
            const _CashFlowTrend(),
            const SizedBox(height: 12),
            const _NetWorthTrend(),
            const SizedBox(height: 12),
            const _KhataCard(),
          ],
        ),
      ),
    );
  }
}

/// Opens the Spending screen: by category, for any month, year or all time.
class _SpendingEntry extends ConsumerWidget {
  final DateTime month;
  const _SpendingEntry({required this.month});
  @override
  Widget build(BuildContext context, WidgetRef ref) => SectionCard(
    padding: EdgeInsets.zero,
    child: ListTile(
      key: const Key('open_spending'),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(Icons.donut_large_rounded, color: Theme.of(context).colorScheme.primary),
      title: const Text('Spending by category', style: TextStyle(fontWeight: FontWeight.w700)),
      subtitle: const Text('Any month, any year or all time'),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => openSpending(context, ref, month),
    ),
  );
}

class _Summary extends StatelessWidget {
  final MonthData d;
  const _Summary({required this.d});
  @override
  Widget build(BuildContext context) {
    final t = d.totals;
    final savingsRate = t.incomePaise == 0 ? null : ((t.incomePaise - t.expensePaise) * 100 / t.incomePaise).round();
    Widget stat(String label, int v, Color? c, {bool signed = false}) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          AmountText(
            v,
            signed: signed,
            colorize: c == null,
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: c),
          ),
        ],
      ),
    );
    return SectionCard(
      title: 'Cash flow · ${Fmt.month(d.month)}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              stat('Income', t.incomePaise, AppTheme.income),
              stat('Expenses', t.expensePaise, AppTheme.expense),
              stat('Net', t.netPaise, null, signed: true),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            [
              if (savingsRate != null) 'Savings rate $savingsRate%',
              if (t.refundPaise > 0) 'Refunds ${Money.format(t.refundPaise)} deducted from expenses',
              if (t.transferPaise > 0) 'Self-transfers ${Money.format(t.transferPaise)} excluded',
            ].join(' · '),
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _DailyChart extends ConsumerWidget {
  final MonthData d;
  const _DailyChart({required this.d});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final days = DateTime(d.month.year, d.month.month + 1, 0).day;
    final perDay = List<int>.filled(days, 0);
    for (final r in d.rows) {
      if (r.isTransfer || r.isCredit || r.stat != TxnStatus.cleared) continue;
      perDay[r.occurredAt.day - 1] += r.ownPaise;
    }
    final maxV = perDay.fold<int>(0, (a, b) => a > b ? a : b);
    final hide = ref.watch(hideAmountsProvider);
    return SectionCard(
      title: 'Daily spending',
      child: SizedBox(
        height: 150,
        child: BarChart(
          BarChartData(
            maxY: maxV == 0 ? 1 : maxV * 1.1,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barTouchData: BarTouchData(
              enabled: !hide,
              touchTooltipData: BarTouchTooltipData(
                getTooltipItem: (g, _, rod, _) => BarTooltipItem(
                  '${g.x + 1}: ${Money.compact(rod.toY.round())}',
                  const TextStyle(color: Colors.white),
                ),
              ),
            ),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (v, _) {
                    final day = v.toInt() + 1;
                    return day == 1 || day % 5 == 0
                        ? Text('$day', style: const TextStyle(fontSize: 10))
                        : const SizedBox();
                  },
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < days; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: perDay[i].toDouble(),
                      width: 6,
                      color: Theme.of(context).colorScheme.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryBudget extends ConsumerWidget {
  final MonthData d;
  const _CategoryBudget({required this.d});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cats = ref.watch(categoryMapProvider);
    final budgets = ref.watch(budgetsProvider).valueOrNull ?? const <Budget>[];
    final spend = d.categorySpend();
    final entries = spend.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (a, e) => a + e.value);
    final overall = budgets.where((b) => b.categoryId == null && b.isActive).firstOrNull;
    return SectionCard(
      title: 'Categories & budgets',
      action: TextButton(onPressed: () => context.push('/settings/budgets'), child: const Text('Budgets')),
      child: Column(
        children: [
          if (overall != null) _progress(context, 'Overall budget', d.totals.expensePaise, overall.monthlyLimitPaise),
          if (entries.isEmpty) const Align(alignment: Alignment.centerLeft, child: Text('No spending this month.')),
          for (final e in entries) ...[
            () {
              final b = budgets.where((b) => b.categoryId == e.key && b.isActive).firstOrNull;
              final name = cats[e.key]?.name ?? 'Uncategorised';
              if (b != null) {
                return _progress(
                  context,
                  name,
                  e.value,
                  b.monthlyLimitPaise,
                  color: Color(cats[e.key]?.colorValue ?? 0xFF9E9E9E),
                );
              }
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(name)),
                        Text('${(e.value * 100 / total).round()}%  ', style: Theme.of(context).textTheme.bodySmall),
                        AmountText(e.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: total == 0 ? 0 : e.value / total,
                      minHeight: 6,
                      borderRadius: BorderRadius.circular(3),
                      color: Color(cats[e.key]?.colorValue ?? 0xFF9E9E9E),
                    ),
                  ],
                ),
              );
            }(),
          ],
        ],
      ),
    );
  }

  Widget _progress(BuildContext context, String name, int spent, int limit, {Color? color}) {
    final ratio = limit == 0 ? 0.0 : spent / limit;
    final over = spent > limit;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
              AmountText(
                spent,
                style: TextStyle(fontWeight: FontWeight.w600, color: over ? AppTheme.expense : null),
              ),
              const Text(' / '),
              AmountText(limit, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: ratio.clamp(0, 1).toDouble(),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            color: over ? AppTheme.expense : (ratio > 0.8 ? Colors.orange : (color ?? AppTheme.income)),
          ),
          if (over) Text('Over budget', style: TextStyle(color: AppTheme.expense, fontSize: 12)),
        ],
      ),
    );
  }
}

class _MerchantCard extends ConsumerWidget {
  final MonthData d;
  const _MerchantCard({required this.d});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final totals = <String, int>{};
    final merchants = {
      for (final m in ref.watch(merchantsProvider).valueOrNull ?? const []) m.merchant.id: m.merchant.displayName,
    };
    for (final r in d.rows) {
      if (r.isTransfer || r.isCredit || r.stat != TxnStatus.cleared) continue;
      final name = merchants[r.merchantId] ?? r.merchantRaw ?? 'Unknown';
      totals[name] = (totals[name] ?? 0) + r.ownPaise;
    }
    final list = totals.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    return SectionCard(
      title: 'Top merchants',
      child: list.isEmpty
          ? const Text('No merchant spending this month.')
          : Column(
              children: [
                for (final (i, e) in list.take(8).indexed)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        SizedBox(width: 24, child: Text('${i + 1}.', style: Theme.of(context).textTheme.bodySmall)),
                        Expanded(child: Text(e.key, maxLines: 1, overflow: TextOverflow.ellipsis)),
                        AmountText(e.value, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _AccountSpend extends ConsumerWidget {
  final MonthData d;
  const _AccountSpend({required this.d});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final accounts = {for (final a in ref.watch(accountsProvider).valueOrNull ?? const <BankAccount>[]) a.id: a};
    final spend = <int?, int>{};
    final income = <int?, int>{};
    for (final r in d.rows) {
      if (r.isTransfer || r.stat != TxnStatus.cleared) continue;
      if (r.isCredit && !r.isRefund) {
        income[r.accountId] = (income[r.accountId] ?? 0) + r.ownPaise;
      } else if (!r.isCredit) {
        spend[r.accountId] = (spend[r.accountId] ?? 0) + r.ownPaise;
      }
    }
    final keys = {...spend.keys, ...income.keys}.toList();
    return SectionCard(
      title: 'By bank / account',
      child: keys.isEmpty
          ? const Text('No account activity this month.')
          : Column(
              children: [
                for (final k in keys)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Expanded(child: Text(k == null ? 'Unassigned' : (accounts[k]?.nickname ?? 'Account'))),
                        AmountText(
                          income[k] ?? 0,
                          style: TextStyle(color: AppTheme.income, fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(width: 12),
                        AmountText(
                          -(spend[k] ?? 0),
                          style: TextStyle(color: AppTheme.expense, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
    );
  }
}

class _CashFlowTrend extends ConsumerWidget {
  const _CashFlowTrend();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(monthlyTrendProvider(12)).valueOrNull ?? const [];
    return SectionCard(
      title: 'Spending trend (12 months)',
      child: SizedBox(
        height: 170,
        child: trend.isEmpty
            ? const SizedBox()
            : LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(enabled: !ref.watch(hideAmountsProvider)),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 2,
                        getTitlesWidget: (v, _) =>
                            Text(Fmt.monthShort(trend[v.toInt()].month), style: const TextStyle(fontSize: 10)),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [for (var i = 0; i < trend.length; i++) FlSpot(i.toDouble(), trend[i].incomePaise / 100)],
                      color: AppTheme.income,
                      isCurved: true,
                      dotData: const FlDotData(show: false),
                      barWidth: 3,
                    ),
                    LineChartBarData(
                      spots: [for (var i = 0; i < trend.length; i++) FlSpot(i.toDouble(), trend[i].expensePaise / 100)],
                      color: AppTheme.expense,
                      isCurved: true,
                      dotData: const FlDotData(show: false),
                      barWidth: 3,
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _NetWorthTrend extends ConsumerWidget {
  const _NetWorthTrend();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(netWorthTrendProvider).valueOrNull ?? const [];
    return SectionCard(
      title: 'Net worth trend',
      child: SizedBox(
        height: 150,
        child: trend.isEmpty
            ? const SizedBox()
            : LineChart(
                LineChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  lineTouchData: LineTouchData(enabled: !ref.watch(hideAmountsProvider)),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: 3,
                        getTitlesWidget: (v, _) =>
                            Text(Fmt.monthShort(trend[v.toInt()].$1), style: const TextStyle(fontSize: 10)),
                      ),
                    ),
                  ),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [for (var i = 0; i < trend.length; i++) FlSpot(i.toDouble(), trend[i].$2 / 100)],
                      color: Theme.of(context).colorScheme.primary,
                      isCurved: true,
                      barWidth: 3,
                      dotData: const FlDotData(show: false),
                      belowBarData: BarAreaData(
                        show: true,
                        color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _KhataCard extends ConsumerWidget {
  const _KhataCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(khataSummaryProvider);
    return SectionCard(
      title: 'Khata',
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Receivable', style: Theme.of(context).textTheme.bodySmall),
                AmountText(
                  s.receivablePaise,
                  style: TextStyle(color: AppTheme.income, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Payable', style: Theme.of(context).textTheme.bodySmall),
                AmountText(
                  s.payablePaise,
                  style: TextStyle(color: AppTheme.expense, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Net position', style: Theme.of(context).textTheme.bodySmall),
                AmountText(
                  s.netPaise,
                  signed: true,
                  colorize: true,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
