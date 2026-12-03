import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/category_icons.dart';
import '../core/format.dart';
import '../core/money.dart';
import '../core/theme.dart';
import '../data/db/database.dart';
import '../data/repos/mappers.dart';
import '../data/repos/transactions_repo.dart';
import '../domain/models.dart';
import '../providers.dart';
import 'buddy.dart';
import 'glass.dart';

/// Displays an INR amount; masks it when "Hide amounts" is on.
class AmountText extends ConsumerWidget {
  final int paise;
  final TextStyle? style;
  final bool colorize;
  final bool signed;
  final bool compact;
  const AmountText(
    this.paise, {
    super.key,
    this.style,
    this.colorize = false,
    this.signed = false,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hide = ref.watch(hideAmountsProvider);
    final text = hide
        ? '₹ ••••'
        : compact
        ? Money.compact(paise)
        : Money.format(paise, signed: signed);
    Color? color;
    if (colorize && !hide) {
      color = paise > 0 ? AppTheme.income : (paise < 0 ? AppTheme.expense : null);
    }
    return Text(
      text,
      style: (style ?? DefaultTextStyle.of(context).style).copyWith(
        color: color,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
      semanticsLabel: hide ? 'Amount hidden' : Money.format(paise),
    );
  }
}

class SectionCard extends StatelessWidget {
  final String? title;
  final Widget child;
  final Widget? action;
  final EdgeInsetsGeometry padding;
  const SectionCard({super.key, this.title, required this.child, this.action, this.padding = const EdgeInsets.all(16)});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  Expanded(child: Text(title!, style: Theme.of(context).textTheme.titleMedium)),
                  ?action,
                ],
              ),
            ),
          child,
        ],
      ),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;
  final Widget? action;
  final BuddyMood mood;
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.mood = BuddyMood.sleepy,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Center(
      // Scrolls when the space is short (big text, small screens).
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                WalletBuddy(mood: mood, size: 120),
                Positioned(
                  right: -6,
                  bottom: 8,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: cs.primary,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                    ),
                    child: Icon(icon, size: 18, color: cs.onPrimary),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(
              message,
              style: TextStyle(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

class AsyncBody<T> extends StatelessWidget {
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  const AsyncBody({super.key, required this.value, required this.builder});

  @override
  Widget build(BuildContext context) {
    return value.when(
      data: builder,
      loading: () => const Center(
        child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()),
      ),
      error: (e, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Something went wrong: $e', textAlign: TextAlign.center),
        ),
      ),
    );
  }
}

class CategoryAvatar extends StatelessWidget {
  final Category? category;
  final bool isTransfer;
  final bool isCredit;
  final double size;
  const CategoryAvatar({super.key, this.category, this.isTransfer = false, this.isCredit = false, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    Color color;
    IconData icon;
    if (isTransfer) {
      color = AppTheme.transfer;
      icon = Icons.swap_horiz;
    } else if (category != null) {
      color = Color(category!.colorValue);
      icon = categoryIcon(category!.iconCode);
    } else {
      color = isCredit ? AppTheme.income : cs.outline;
      icon = isCredit ? Icons.south_west : Icons.help_outline;
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.12)],
        ),
        border: Border.all(color: color.withValues(alpha: 0.25)),
        borderRadius: BorderRadius.circular(size / 2.8),
      ),
      child: Icon(icon, color: color, size: size * 0.52),
    );
  }
}

class TxnTile extends StatelessWidget {
  final TxnView view;
  final bool showDate;
  const TxnTile(this.view, {super.key, this.showDate = true});

  @override
  Widget build(BuildContext context) {
    final r = view.row;
    final cs = Theme.of(context).colorScheme;
    final subtitle = <String>[
      // "What was it for" comes first when the user wrote one.
      if (r.note != null && r.note!.trim().isNotEmpty && !r.note!.startsWith('Imported from')) r.note!.trim(),
      if (r.isTransfer)
        'Self-transfer'
      else if (r.isRefund)
        'Refund${view.category != null ? ' · ${view.category!.name}' : ''}'
      else
        (view.category?.name ?? (r.isCredit ? 'Income' : 'Uncategorised')),
      if (view.account != null) view.account!.nickname,
      if (showDate) Fmt.relativeDay(r.occurredAt),
    ].join(' · ');
    return ListTile(
      onTap: () => context.push('/txn/${r.id}'),
      leading: CategoryAvatar(category: view.category, isTransfer: r.isTransfer, isCredit: r.isCredit),
      title: Row(
        children: [
          Flexible(child: Text(view.title, maxLines: 1, overflow: TextOverflow.ellipsis)),
          if (r.needsReview) ...[
            const SizedBox(width: 6),
            Icon(Icons.error_outline, size: 16, color: cs.tertiary, semanticLabel: 'Needs review'),
          ],
        ],
      ),
      subtitle: Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis),
      trailing: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          AmountText(
            r.signedPaise,
            signed: true,
            colorize: !r.isTransfer,
            style: Theme.of(context).textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
              decoration: r.stat == TxnStatus.failed || r.stat == TxnStatus.reversed
                  ? TextDecoration.lineThrough
                  : null,
            ),
          ),
          if (r.stat != TxnStatus.cleared)
            Text(r.stat.name, style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant)),
        ],
      ),
    );
  }
}

/// Month selector used by Home and Analytics.
class MonthSwitcher extends ConsumerWidget {
  const MonthSwitcher({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final m = ref.watch(selectedMonthProvider);
    final now = startOfMonth(DateTime.now());
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          tooltip: 'Previous month',
          icon: const Icon(Icons.chevron_left),
          onPressed: () => ref.read(selectedMonthProvider.notifier).state = DateTime(m.year, m.month - 1),
        ),
        Flexible(
          child: Text(
            Fmt.month(m),
            style: Theme.of(context).textTheme.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        IconButton(
          tooltip: 'Next month',
          icon: const Icon(Icons.chevron_right),
          onPressed: m.isBefore(now)
              ? () => ref.read(selectedMonthProvider.notifier).state = DateTime(m.year, m.month + 1)
              : null,
        ),
      ],
    );
  }
}

Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String message, {
  String confirm = 'Delete',
  bool destructive = true,
}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
        FilledButton(
          style: destructive ? FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error) : null,
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(confirm),
        ),
      ],
    ),
  );
  return res ?? false;
}

void showSnack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}

/// Asks, then deletes the transaction (and Khata lines made from it).
Future<bool> confirmDeleteTxn(BuildContext context, WidgetRef ref, int id) async {
  if (!await confirmDialog(
    context,
    'Delete transaction?',
    'This removes it, updates balances and removes any Khata line made from it.',
  )) {
    return false;
  }
  await ref.read(txnRepoProvider).delete(id);
  if (context.mounted) showSnack(context, 'Transaction deleted');
  return true;
}

/// Swipe left on a transaction to delete it.
class SwipeToDeleteTxn extends ConsumerWidget {
  final TxnView view;
  final Widget child;
  const SwipeToDeleteTxn({super.key, required this.view, required this.child});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Dismissible(
    key: ValueKey('swipe_txn_${view.row.id}'),
    direction: DismissDirection.endToStart,
    background: Container(
      color: Theme.of(context).colorScheme.error,
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(Icons.delete_outline, color: Theme.of(context).colorScheme.onError),
    ),
    confirmDismiss: (_) => confirmDeleteTxn(context, ref, view.row.id),
    child: child,
  );
}
