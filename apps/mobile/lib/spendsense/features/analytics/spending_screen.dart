import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../data/db/database.dart';
import '../../data/repos/mappers.dart';
import '../../data/repos/transactions_repo.dart';
import '../../domain/models.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import 'spending_data.dart';

/// The period picked on the Spending screen (kept while moving between screens).
final spendPeriodProvider = StateProvider<SpendPeriod>((ref) => SpendPeriod.month);
final spendAnchorProvider = StateProvider<DateTime>((ref) => startOfMonth(DateTime.now()));

/// Route id for a category: its number, or "none" for uncategorised.
String categoryRouteId(int? id) => id?.toString() ?? 'none';
int? categoryFromRouteId(String? id) => id == null || id == 'none' ? null : int.tryParse(id);

/// Opens Spending on [month] (Month view).
void openSpending(BuildContext context, WidgetRef ref, DateTime month) {
  ref.read(spendPeriodProvider.notifier).state = SpendPeriod.month;
  ref.read(spendAnchorProvider.notifier).state = startOfMonth(month);
  context.push('/spending');
}

String periodLabel(SpendPeriod p, DateTime anchor, DateTime? first) => switch (p) {
  SpendPeriod.month => Fmt.month(anchor),
  SpendPeriod.year => '${anchor.year}',
  SpendPeriod.all => first == null ? 'All time' : 'Since ${Fmt.month(first)}',
};

/// "Where did my money go": spending by category for a month, a year or all time.
class SpendingScreen extends ConsumerWidget {
  const SpendingScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(spendPeriodProvider);
    final anchor = ref.watch(spendAnchorProvider);
    final data = ref.watch(spendingProvider);
    final cats = ref.watch(categoryMapProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Spending')),
      body: AsyncBody(
        value: data,
        builder: (d) {
          final spend = d.categories(period, anchor);
          final counts = d.counts(period, anchor);
          final entries = spend.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
          final total = entries.fold<int>(0, (a, e) => a + e.value);
          final payments = counts.values.fold<int>(0, (a, b) => a + b);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              const PeriodPicker(),
              const SizedBox(height: 12),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Spent · ${periodLabel(period, anchor, d.firstMonth)}',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    AmountText(
                      total,
                      key: const Key('spending_total'),
                      style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      payments == 1 ? '1 payment' : '$payments payments',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'By category',
                child: entries.isEmpty
                    ? const Text('No spending in this period.')
                    : Column(
                        children: [
                          for (final e in entries)
                            _CategoryRow(
                              category: cats[e.key],
                              id: e.key,
                              paise: e.value,
                              share: total == 0 ? 0 : e.value / total,
                              count: counts[e.key] ?? 0,
                            ),
                        ],
                      ),
              ),
              const SizedBox(height: 8),
              Text(
                'Tap a category to see it month by month.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Month · Year · All time, with arrows for the month or year.
class PeriodPicker extends ConsumerWidget {
  const PeriodPicker({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final period = ref.watch(spendPeriodProvider);
    final anchor = ref.watch(spendAnchorProvider);
    final first = ref.watch(spendingProvider).valueOrNull?.firstMonth;
    final now = startOfMonth(DateTime.now());
    void move(int step) {
      ref.read(spendAnchorProvider.notifier).state = period == SpendPeriod.year
          ? DateTime(anchor.year + step, anchor.month)
          : DateTime(anchor.year, anchor.month + step);
    }

    final atEnd = period == SpendPeriod.year ? anchor.year >= now.year : !anchor.isBefore(now);
    final atStart = first != null && (period == SpendPeriod.year ? anchor.year <= first.year : !anchor.isAfter(first));
    return Column(
      children: [
        SegmentedButton<SpendPeriod>(
          key: const Key('spend_period'),
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(value: SpendPeriod.month, label: Text('Month')),
            ButtonSegment(value: SpendPeriod.year, label: Text('Year')),
            ButtonSegment(value: SpendPeriod.all, label: Text('All time')),
          ],
          selected: {period},
          onSelectionChanged: (s) => ref.read(spendPeriodProvider.notifier).state = s.first,
        ),
        if (period != SpendPeriod.all)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              IconButton(
                key: const Key('spend_prev'),
                tooltip: period == SpendPeriod.year ? 'Previous year' : 'Previous month',
                icon: const Icon(Icons.chevron_left),
                onPressed: atStart ? null : () => move(-1),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(minWidth: 140),
                child: Text(
                  periodLabel(period, anchor, first),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              IconButton(
                key: const Key('spend_next'),
                tooltip: period == SpendPeriod.year ? 'Next year' : 'Next month',
                icon: const Icon(Icons.chevron_right),
                onPressed: atEnd ? null : () => move(1),
              ),
            ],
          ),
      ],
    );
  }
}

class _CategoryRow extends StatelessWidget {
  final Category? category;
  final int? id;
  final int paise;
  final double share;
  final int count;
  const _CategoryRow({
    required this.category,
    required this.id,
    required this.paise,
    required this.share,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final color = Color(category?.colorValue ?? 0xFF9E9E9E);
    final name = category?.name ?? 'Uncategorised';
    return InkWell(
      key: Key('spend_cat_${categoryRouteId(id)}'),
      borderRadius: BorderRadius.circular(12),
      onTap: () => context.push('/spending/category/${categoryRouteId(id)}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            CategoryAvatar(category: category, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                      AmountText(paise, style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  LinearProgressIndicator(
                    value: share,
                    minHeight: 6,
                    borderRadius: BorderRadius.circular(3),
                    color: color,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${(share * 100).round()}% · ${count == 1 ? '1 payment' : '$count payments'}',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 20),
          ],
        ),
      ),
    );
  }
}

/// One category: this month, this year, all time, and every month.
class CategorySpendScreen extends ConsumerStatefulWidget {
  final int? categoryId;
  const CategorySpendScreen({super.key, required this.categoryId});
  @override
  ConsumerState<CategorySpendScreen> createState() => _CategorySpendScreenState();
}

class _CategorySpendScreenState extends ConsumerState<CategorySpendScreen> {
  /// The month whose payments are listed (starts at the picked period's month).
  DateTime? _month;

  @override
  Widget build(BuildContext context) {
    final id = widget.categoryId;
    final category = ref.watch(categoryMapProvider)[id];
    final data = ref.watch(spendingProvider);
    final now = startOfMonth(DateTime.now());
    final picked = ref.watch(spendAnchorProvider);
    final color = Color(category?.colorValue ?? 0xFF9E9E9E);
    return Scaffold(
      appBar: AppBar(title: Text(category?.name ?? 'Uncategorised')),
      body: AsyncBody(
        value: data,
        builder: (d) {
          final months = d.monthsOf(id);
          final allTime = d.categoryTotal(id, SpendPeriod.all, now);
          final average = months.isEmpty ? 0 : allTime ~/ _monthsSince(d.firstMonth ?? now, now);
          final month = _month ?? (picked.isAfter(now) ? now : picked);
          final chart = d.lastMonths(id, now, 12);
          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            children: [
              Row(
                children: [
                  _Tile(label: 'This month', paise: d.categoryTotal(id, SpendPeriod.month, now)),
                  const SizedBox(width: 8),
                  _Tile(label: 'This year', paise: d.categoryTotal(id, SpendPeriod.year, now)),
                  const SizedBox(width: 8),
                  _Tile(label: 'All time', paise: allTime, keyName: 'cat_all_time'),
                ],
              ),
              const SizedBox(height: 8),
              if (months.isNotEmpty)
                Text(
                  'About ${Money.format(average)} a month on average',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              const SizedBox(height: 12),
              SectionCard(
                title: 'Last 12 months',
                child: _MonthBars(bars: chart, color: color, selected: month, onTap: (m) => setState(() => _month = m)),
              ),
              const SizedBox(height: 12),
              _MonthPayments(categoryId: id, month: month),
              const SizedBox(height: 12),
              SectionCard(
                title: 'Every month',
                child: months.isEmpty
                    ? const Text('No spending in this category yet.')
                    : Column(
                        children: [
                          for (final (m, paise) in months)
                            ListTile(
                              key: Key('cat_month_${m.year}_${m.month}'),
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              selected: m == month,
                              title: Text(Fmt.month(m)),
                              trailing: AmountText(paise, style: const TextStyle(fontWeight: FontWeight.w700)),
                              onTap: () => setState(() => _month = m),
                            ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  static int _monthsSince(DateTime first, DateTime now) =>
      ((now.year - first.year) * 12 + now.month - first.month + 1).clamp(1, 100000);
}

class _Tile extends StatelessWidget {
  final String label;
  final int paise;
  final String? keyName;
  const _Tile({required this.label, required this.paise, this.keyName});
  @override
  Widget build(BuildContext context) => Expanded(
    child: SectionCard(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: AmountText(
              paise,
              key: keyName == null ? null : Key(keyName!),
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
            ),
          ),
        ],
      ),
    ),
  );
}

class _MonthBars extends ConsumerWidget {
  final List<(DateTime, int)> bars;
  final Color color;
  final DateTime selected;
  final ValueChanged<DateTime> onTap;
  const _MonthBars({required this.bars, required this.color, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final maxV = bars.fold<int>(0, (a, b) => a > b.$2 ? a : b.$2);
    final hide = ref.watch(hideAmountsProvider);
    return SizedBox(
      height: 160,
      child: BarChart(
        BarChartData(
          maxY: maxV == 0 ? 1 : maxV * 1.15,
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          barTouchData: BarTouchData(
            enabled: true,
            handleBuiltInTouches: !hide,
            touchCallback: (event, response) {
              final i = response?.spot?.touchedBarGroupIndex;
              if (event is FlTapUpEvent && i != null && i >= 0 && i < bars.length) onTap(bars[i].$1);
            },
            touchTooltipData: BarTouchTooltipData(
              getTooltipItem: (g, _, rod, _) => BarTooltipItem(
                '${Fmt.monthShort(bars[g.x].$1)}: ${Money.compact(rod.toY.round())}',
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
                  final i = v.toInt();
                  if (i % 2 != 1 && i != bars.length - 1) return const SizedBox();
                  return Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(Fmt.monthShort(bars[i].$1), style: const TextStyle(fontSize: 10)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < bars.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: bars[i].$2.toDouble(),
                    width: 14,
                    color: bars[i].$1 == selected ? color : color.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

/// The category's payments in one month.
final _categoryMonthProvider = StreamProvider.family<List<TxnView>, (int?, DateTime)>((ref, key) {
  final (cat, month) = key;
  return ref
      .watch(txnRepoProvider)
      .watch(
        TxnFilter(
          from: startOfMonth(month),
          to: startOfNextMonth(month),
          categoryId: cat,
          uncategorizedOnly: cat == null,
        ),
      )
      .map(
        (list) => [
          for (final v in list)
            if (!v.row.isTransfer && v.row.stat == TxnStatus.cleared && (!v.row.isCredit || v.row.isRefund)) v,
        ],
      );
});

class _MonthPayments extends ConsumerWidget {
  final int? categoryId;
  final DateTime month;
  const _MonthPayments({required this.categoryId, required this.month});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(_categoryMonthProvider((categoryId, month))).valueOrNull ?? const <TxnView>[];
    return SectionCard(
      title: 'Payments · ${Fmt.month(month)}',
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: list.isEmpty
          ? const Text('No payments this month.')
          : ListTileTheme(
              contentPadding: EdgeInsets.zero,
              child: Column(children: [for (final v in list) TxnTile(v)]),
            ),
    );
  }
}
