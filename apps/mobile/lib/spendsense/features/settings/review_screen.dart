import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/repos/mappers.dart';
import '../../data/repos/transactions_repo.dart';
import '../../providers.dart';
import '../../widgets/common.dart';

final _reviewProvider = StreamProvider<List<TxnView>>(
  (ref) => ref.watch(txnRepoProvider).watch(const TxnFilter(needsReviewOnly: true)),
);
final _uncategorisedProvider = StreamProvider<List<TxnView>>(
  (ref) => ref.watch(txnRepoProvider).watch(const TxnFilter(uncategorizedOnly: true, limit: 50)),
);

class ReviewScreen extends ConsumerWidget {
  const ReviewScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final review = ref.watch(_reviewProvider);
    final uncategorised = (ref.watch(_uncategorisedProvider).valueOrNull ?? const [])
        .where((t) => !t.row.isCredit)
        .toList();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Review'),
          bottom: TabBar(
            tabs: [
              Tab(text: 'Needs review (${review.valueOrNull?.length ?? 0})'),
              Tab(text: 'Uncategorised (${uncategorised.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            AsyncBody(
              value: review,
              builder: (list) => list.isEmpty
                  ? const EmptyState(
                      icon: Icons.task_alt,
                      title: 'All clear',
                      message: 'Nothing needs your attention right now.',
                    )
                  : ListView(children: [for (final t in list) TxnTile(t)]),
            ),
            uncategorised.isEmpty
                ? const EmptyState(
                    icon: Icons.category,
                    title: 'All categorised',
                    message: 'Categories you pick are remembered per merchant.',
                  )
                : ListView(children: [for (final t in uncategorised) TxnTile(t)]),
          ],
        ),
      ),
    );
  }
}
