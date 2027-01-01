import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/repos/settings_repo.dart';
import '../../domain/ledger/ledger.dart';
import '../../domain/models.dart' show AccountTypeLabel;
import '../../providers.dart';
import '../analytics/spending_screen.dart';
import '../../data/repos/mappers.dart';
import '../../widgets/buddy.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';
import '../../widgets/sync_card.dart';
import '../cards/card_widgets.dart';
import '../accounts/account_setup.dart';
import '../peer/peer_sheet.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hide = ref.watch(hideAmountsProvider);
    final month = startOfMonth(DateTime.now());
    final perms = ref.watch(permissionStatusProvider).valueOrNull;
    final captureHere = ref.watch(captureHereProvider).valueOrNull ?? true;
    final reviewCount = ref.watch(reviewCountProvider).valueOrNull ?? 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Row(
          children: [
            WalletBuddy(size: 34, animate: false),
            SizedBox(width: 8),
            Flexible(child: Text('SpendSense', overflow: TextOverflow.ellipsis)),
          ],
        ),
        automaticallyImplyLeading: false,
        actions: [
          IconButton(
            tooltip: hide ? 'Show amounts' : 'Hide amounts',
            icon: Icon(hide ? Icons.visibility_off : Icons.visibility),
            onPressed: () => ref.read(settingsRepoProvider).setBool(SettingKeys.hideAmounts, !hide),
          ),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      floatingActionButton: _GradientFab(onPressed: () => context.push('/txn/new')),
      body: RefreshIndicator(
        onRefresh: () async {
          await ref.read(eventPumpProvider).pump();
          ref.invalidate(permissionStatusProvider);
          final r = await ref.read(driveBackupProvider).syncNow();
          ref.read(syncStateProvider.notifier).state = r;
        },
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
          children: [
            const _BuddyCard(),
            const SyncConflictCard(),
            if (captureHere && perms != null && (!perms.sms || !perms.notificationListener))
              _InfoBanner(
                icon: Icons.bolt,
                title: 'Turn on automatic tracking',
                message: 'Allow SMS and notification access to capture payments without typing.',
                onTap: () => context.push('/settings/permissions'),
              ),
            if (captureHere && perms != null && perms.notificationListener && !perms.listenerRunning)
              _InfoBanner(
                key: const Key('listener_stopped_banner'),
                icon: Icons.notifications_paused_outlined,
                title: 'Payment-app reading is paused',
                message: 'Android stopped the notification reader. Tap to fix it.',
                onTap: () => context.push('/settings/permissions'),
              ),
            if (reviewCount > 0)
              _InfoBanner(
                icon: Icons.fact_check_outlined,
                title: '$reviewCount transaction${reviewCount == 1 ? '' : 's'} to review',
                message: 'Confirm accounts, duplicates, transfers or low-confidence captures.',
                onTap: () => context.push('/review'),
                tone: Theme.of(context).colorScheme.tertiaryContainer,
              ),
            const NewAccountsCard(),
            const PeerQuestionsCard(),
            _BalanceHero(month: month),
            const SizedBox(height: 14),
            const _QuickActions(),
            const SizedBox(height: 14),
            const ComingUpCard(),
            const _KhataRow(),
            const SizedBox(height: 12),
            const _AccountsStrip(),
            const SizedBox(height: 12),
            _CategoryCard(month: month),
            const SizedBox(height: 12),
            const _TrendCard(),
            const SizedBox(height: 12),
            const _PendingKhata(),
            const SizedBox(height: 12),
            const _RecentCard(),
          ],
        ),
      ),
    );
  }
}

class _InfoBanner extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final VoidCallback onTap;
  final Color? tone;
  const _InfoBanner({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.onTap,
    this.tone,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        onTap: onTap,
        radius: 20,
        padding: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(color: tone ?? cs.primary, borderRadius: BorderRadius.circular(14)),
                child: Icon(icon, color: tone == null ? cs.onPrimary : cs.onTertiaryContainer, size: 20),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 2),
                    Text(message, style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalanceHero extends ConsumerWidget {
  final DateTime month;
  const _BalanceHero({required this.month});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final balances = ref.watch(accountBalancesProvider).valueOrNull ?? const [];
    final active = balances.where((b) => b.account.isActive);
    // Add-on / someone else's cards are their money; what I owe them is in Khata.
    final total = BalanceCalculator.netWorth(
      active.where((b) => b.account.ownerName == null).map((b) => b.balancePaise),
    );
    final data = ref.watch(monthDataProvider(month)).valueOrNull;
    const onHero = Colors.white;
    return GradientGlass(
      child: DefaultTextStyle(
        style: TextStyle(color: onHero, fontFamily: AppTheme.fontFamily),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Total balance',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: onHero.withValues(alpha: 0.85), fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                GlassPill(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  child: Text(
                    '${active.length} account${active.length == 1 ? '' : 's'}',
                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            AmountText(
              total,
              key: const Key('total_balance'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: onHero, fontSize: 34),
            ),
            Text(
              'Transfers between your accounts are never double-counted',
              style: TextStyle(fontSize: 11.5, color: onHero.withValues(alpha: 0.75)),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _HeroStat(
                    label: 'Income · ${Fmt.monthShort(month)}',
                    paise: data?.totals.incomePaise ?? 0,
                    icon: Icons.south_west,
                    statKey: 'month_income',
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _HeroStat(
                    label: 'Expenses · ${Fmt.monthShort(month)}',
                    paise: data?.totals.expensePaise ?? 0,
                    icon: Icons.north_east,
                    statKey: 'month_expense',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final String label;
  final int paise;
  final IconData icon;
  final String statKey;
  const _HeroStat({required this.label, required this.paise, required this.icon, required this.statKey});

  @override
  Widget build(BuildContext context) {
    const on = Colors.white;
    return GlassPill(
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: on.withValues(alpha: 0.2), shape: BoxShape.circle),
            child: Icon(icon, size: 16, color: on),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: on.withValues(alpha: 0.85)),
                ),
                AmountText(
                  paise,
                  key: Key(statKey),
                  style: const TextStyle(fontWeight: FontWeight.w800, color: on),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KhataRow extends ConsumerWidget {
  const _KhataRow();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(khataSummaryProvider);
    Widget tile(String label, int paise, Color color, IconData icon, String k) => Expanded(
      child: GlassCard(
        onTap: () => context.go('/khata'),
        padding: EdgeInsets.zero,
        radius: 20,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(color: color.withValues(alpha: 0.15), shape: BoxShape.circle),
                child: Icon(icon, color: color, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label, style: Theme.of(context).textTheme.bodySmall),
                    AmountText(
                      paise,
                      key: Key(k),
                      style: TextStyle(fontWeight: FontWeight.w700, color: color),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    return Row(
      children: [
        tile('To receive', s.receivablePaise, AppTheme.income, Icons.call_received, 'receivable'),
        const SizedBox(width: 12),
        tile('To pay', s.payablePaise, AppTheme.expense, Icons.call_made, 'payable'),
      ],
    );
  }
}

class _AccountsStrip extends ConsumerWidget {
  const _AccountsStrip();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = (ref.watch(accountBalancesProvider).valueOrNull ?? const []).where((b) => b.account.isActive).toList();
    return SectionCard(
      title: 'Accounts',
      action: TextButton(onPressed: () => context.go('/accounts'), child: const Text('Manage')),
      child: list.isEmpty
          ? Row(
              children: [
                const Expanded(child: Text('Add your bank accounts, cards, cash and wallets to track balances.')),
                FilledButton.tonal(onPressed: () => context.push('/accounts/new'), child: const Text('Add')),
              ],
            )
          : SizedBox(
              height: 104,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: list.length,
                separatorBuilder: (_, _) => const SizedBox(width: 10),
                itemBuilder: (context, i) {
                  final b = list[i];
                  return InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: () => context.push('/accounts/${b.account.id}'),
                    child: Container(
                      width: 150,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [_accountColor(i).withValues(alpha: 0.22), _accountColor(i).withValues(alpha: 0.08)],
                        ),
                        border: Border.all(color: _accountColor(i).withValues(alpha: 0.3)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            b.account.nickname,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          Text(
                            '${b.type.label}${b.account.suffix != null ? ' ••${b.account.suffix}' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: 4),
                          AmountText(b.balancePaise, style: const TextStyle(fontWeight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

Color _accountColor(int i) =>
    [AppTheme.violet, AppTheme.sky, AppTheme.mint, AppTheme.pink, AppTheme.gold, AppTheme.indigo][i % 6];

class _CategoryCard extends ConsumerWidget {
  final DateTime month;
  const _CategoryCard({required this.month});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(monthDataProvider(month)).valueOrNull;
    final cats = ref.watch(categoryMapProvider);
    final spend = data?.categorySpend() ?? {};
    final entries = spend.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final total = entries.fold<int>(0, (a, e) => a + e.value);
    return SectionCard(
      title: 'Spending by category · ${Fmt.monthShort(month)}',
      action: TextButton(
        key: const Key('home_spending_all'),
        onPressed: () => openSpending(context, ref, month),
        child: const Text('See all'),
      ),
      child: entries.isEmpty
          ? const Text('No spending recorded this month yet.')
          : Row(
              children: [
                SizedBox(
                  width: 110,
                  height: 110,
                  child: PieChart(
                    PieChartData(
                      sectionsSpace: 2,
                      centerSpaceRadius: 30,
                      sections: [
                        for (final e in entries.take(6))
                          PieChartSectionData(
                            value: e.value.toDouble(),
                            color: e.key == null ? Colors.grey : Color(cats[e.key]?.colorValue ?? 0xFF9E9E9E),
                            radius: 22,
                            showTitle: false,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: [
                      for (final e in entries.take(5))
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            children: [
                              Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: e.key == null ? Colors.grey : Color(cats[e.key]?.colorValue ?? 0xFF9E9E9E),
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  cats[e.key]?.name ?? 'Uncategorised',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              Text(
                                '${(e.value * 100 / total).round()}%  ',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                              AmountText(e.value, compact: true, style: const TextStyle(fontWeight: FontWeight.w600)),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}

class _TrendCard extends ConsumerWidget {
  const _TrendCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final trend = ref.watch(monthlyTrendProvider(6)).valueOrNull ?? const [];
    final hide = ref.watch(hideAmountsProvider);
    final maxV = trend.fold<int>(0, (a, t) => [a, t.expensePaise, t.incomePaise].reduce((x, y) => x > y ? x : y));
    return SectionCard(
      title: 'Monthly spending',
      child: SizedBox(
        height: 160,
        child: trend.isEmpty
            ? const SizedBox()
            : BarChart(
                BarChartData(
                  maxY: maxV == 0 ? 1 : maxV * 1.15,
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  barTouchData: BarTouchData(
                    enabled: !hide,
                    touchTooltipData: BarTouchTooltipData(
                      getTooltipItem: (g, _, rod, _) =>
                          BarTooltipItem(Money.compact(rod.toY.round()), const TextStyle(color: Colors.white)),
                    ),
                  ),
                  titlesData: FlTitlesData(
                    leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (v, _) => Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(Fmt.monthShort(trend[v.toInt()].month), style: const TextStyle(fontSize: 11)),
                        ),
                      ),
                    ),
                  ),
                  barGroups: [
                    for (var i = 0; i < trend.length; i++)
                      BarChartGroupData(
                        x: i,
                        barsSpace: 3,
                        barRods: [
                          BarChartRodData(
                            toY: trend[i].incomePaise.toDouble(),
                            color: AppTheme.income,
                            width: 9,
                            borderRadius: BorderRadius.circular(3),
                          ),
                          BarChartRodData(
                            toY: trend[i].expensePaise.toDouble(),
                            color: AppTheme.expense,
                            width: 9,
                            borderRadius: BorderRadius.circular(3),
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

class _PendingKhata extends ConsumerWidget {
  const _PendingKhata();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = (ref.watch(khataContactsProvider).valueOrNull ?? const []).where((c) => !c.balance.isSettled).toList()
      ..sort((a, b) => b.balance.adjustedPaise.abs().compareTo(a.balance.adjustedPaise.abs()));
    if (list.isEmpty) return const SizedBox.shrink();
    return SectionCard(
      title: 'Pending Khata settlements',
      action: TextButton(onPressed: () => context.go('/khata'), child: const Text('All')),
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
      child: Column(
        children: [
          for (final c in list.take(3))
            ListTile(
              onTap: () => context.push('/khata/${c.contact.id}'),
              leading: CircleAvatar(child: Text(c.contact.name.characters.first.toUpperCase())),
              title: Text(c.contact.name),
              subtitle: Text(c.balance.theyOweMe ? 'Owes you' : 'You owe'),
              trailing: AmountText(
                c.balance.adjustedPaise.abs(),
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: c.balance.theyOweMe ? AppTheme.income : AppTheme.expense,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _RecentCard extends ConsumerWidget {
  const _RecentCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recent = ref.watch(recentTxnsProvider);
    return SectionCard(
      title: 'Recent transactions',
      action: TextButton(onPressed: () => context.go('/transactions'), child: const Text('See all')),
      padding: const EdgeInsets.fromLTRB(0, 16, 0, 8),
      child: AsyncBody(
        value: recent,
        builder: (list) => list.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'No transactions yet. They appear here automatically from bank SMS and payment apps, or add one manually.',
                ),
              )
            : Column(children: [for (final t in list) TxnTile(t)]),
      ),
    );
  }
}

class _BuddyCard extends ConsumerWidget {
  const _BuddyCard();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).valueOrNull;
    if (settings?[SettingKeys.buddyEnabled] == 'false') return const SizedBox.shrink();
    final now = DateTime.now();
    final perms = ref.watch(permissionStatusProvider).valueOrNull;
    final captureHere = ref.watch(captureHereProvider).valueOrNull ?? true;
    final month = ref.watch(monthDataProvider(startOfMonth(now))).valueOrNull;
    final recent = ref.watch(recentTxnsProvider).valueOrNull ?? const [];
    final review = ref.watch(reviewCountProvider).valueOrNull ?? 0;
    final today = (month?.rows ?? const []).where(
      (r) => r.occurredAt.year == now.year && r.occurredAt.month == now.month && r.occurredAt.day == now.day,
    );
    final todayTotals = PeriodCalculator.totals(today.map(toLedger));
    final advice = buddyAdvice(
      BuddyInputs(
        now: now,
        trackingOn: !captureHere || perms == null || (perms.sms || perms.notificationListener),
        hasTransactions: recent.isNotEmpty,
        reviewCount: review,
        monthIncomePaise: month?.totals.incomePaise ?? 0,
        monthExpensePaise: month?.totals.expensePaise ?? 0,
        todayIncomePaise: todayTotals.incomePaise,
        todayExpensePaise: todayTotals.expensePaise,
        hideAmounts: ref.watch(hideAmountsProvider),
      ),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: BuddySays(mood: advice.mood, message: advice.message),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();
  @override
  Widget build(BuildContext context) {
    Widget action(String label, IconData icon, Color color, VoidCallback onTap) => Expanded(
      child: Column(
        children: [
          GlassCard(
            onTap: onTap,
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Icon(icon, color: color, semanticLabel: label),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600), maxLines: 1),
        ],
      ),
    );
    return Row(
      children: [
        action('Expense', Icons.remove_circle_outline, AppTheme.expense, () => context.push('/txn/new')),
        const SizedBox(width: 12),
        action('Scan', Icons.document_scanner_outlined, AppTheme.violet, () => context.push('/import/screenshot')),
        const SizedBox(width: 12),
        action('Khata', Icons.menu_book_outlined, AppTheme.mint, () => context.go('/khata')),
        const SizedBox(width: 12),
        action('Insights', Icons.insights_outlined, AppTheme.sky, () => context.go('/analytics')),
      ],
    );
  }
}

class _GradientFab extends StatelessWidget {
  final VoidCallback onPressed;
  const _GradientFab({required this.onPressed});
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(colors: [AppTheme.violet, AppTheme.indigo]),
        boxShadow: [
          BoxShadow(color: AppTheme.violet.withValues(alpha: 0.4), blurRadius: 18, offset: const Offset(0, 8)),
        ],
      ),
      child: FloatingActionButton.extended(
        heroTag: 'home_fab',
        onPressed: onPressed,
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        icon: const Icon(Icons.add),
        label: const Text('Add', style: TextStyle(fontWeight: FontWeight.w800)),
      ),
    );
  }
}
