import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/money.dart';
import '../../core/theme.dart';
import '../../data/repos/money_repo.dart';
import '../../domain/peer/peer.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../widgets/glass.dart';

/// "You sent ₹500 to Rahul: what was it?" Returns true when answered.
Future<bool> showPeerSheet(
  BuildContext context,
  WidgetRef ref, {
  required int txnId,
  required int amountPaise,
  required bool outgoing,
  required String name,
}) async {
  final answered = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (ctx) => _PeerSheet(txnId: txnId, amountPaise: amountPaise, outgoing: outgoing, name: name),
  );
  return answered == true;
}

class _PeerSheet extends ConsumerStatefulWidget {
  final int txnId;
  final int amountPaise;
  final bool outgoing;
  final String name;
  const _PeerSheet({required this.txnId, required this.amountPaise, required this.outgoing, required this.name});
  @override
  ConsumerState<_PeerSheet> createState() => _PeerSheetState();
}

class _PeerSheetState extends ConsumerState<_PeerSheet> {
  late final TextEditingController _name = TextEditingController(text: widget.name)..addListener(() => setState(() {}));
  int _people = 2;
  bool _busy = false;

  String get _who {
    final n = _name.text.trim();
    return n.isEmpty ? 'them' : PeerRules.contactName(n);
  }

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _answer(PeerAnswer a) async {
    setState(() => _busy = true);
    try {
      await ref.read(peerRepoProvider).answer(widget.txnId, a, contactName: _name.text, people: _people);
      if (!mounted) return;
      final who = PeerRules.contactName(_name.text);
      final o = PeerRules.outcome(a, widget.amountPaise, people: _people);
      final msg = switch (a) {
        PeerAnswer.lent || PeerAnswer.split => '$who owes you ${Money.format(o.khataPaise)}. Added to Khata.',
        PeerAnswer.repaid => 'Marked as paid back to $who.',
        PeerAnswer.borrowed => 'You owe $who ${Money.format(o.khataPaise)}. Added to Khata.',
        PeerAnswer.gotBack => '$who paid you back. Khata updated.',
        PeerAnswer.personal => 'Saved as a normal payment.',
        PeerAnswer.owedToOwner => 'You owe $who ${Money.format(o.khataPaise)}. Added to Khata.',
        PeerAnswer.left => 'Left for later. Find it in Khata → Left.',
      };
      showSnack(context, msg);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) showSnack(context, 'Could not save: $e');
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final amount = Money.format(widget.amountPaise);
    final t = Theme.of(context).textTheme;
    final half = PeerRules.outcome(PeerAnswer.split, widget.amountPaise, people: _people).khataPaise;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.outgoing ? 'You sent $amount to ${widget.name}' : 'You got $amount from ${widget.name}',
              style: t.titleMedium,
            ),
            const SizedBox(height: 4),
            Text('Pick one. Type the person in "Name in Khata" if it is not them.', style: t.bodyMedium),
            const SizedBox(height: 12),
            TextField(
              key: const Key('peer_name'),
              controller: _name,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name in Khata', prefixIcon: Icon(Icons.person_outline)),
            ),
            const SizedBox(height: 12),
            Text('Who owes whom?', style: t.labelLarge),
            const SizedBox(height: 6),
            if (widget.outgoing) ...[
              _Option(
                key: const Key('peer_lent'),
                icon: Icons.call_made,
                color: AppTheme.income,
                title: '$_who owes me $amount',
                subtitle: 'I lent it or paid for them',
                onTap: _busy ? null : () => _answer(PeerAnswer.lent),
              ),
              GlassCard(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.call_split),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'Split bill: $_who owes ${Money.format(half)}',
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      children: [
                        for (final n in [2, 3, 4, 5, 6])
                          ChoiceChip(
                            label: Text(n == 2 ? '2 people' : '$n'),
                            selected: _people == n,
                            onSelected: (_) => setState(() => _people = n),
                          ),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: FilledButton.tonal(
                        key: const Key('peer_split'),
                        onPressed: _busy ? null : () => _answer(PeerAnswer.split),
                        child: Text('Split with $_people'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              _Option(
                key: const Key('peer_owe_owner'),
                icon: Icons.call_received,
                color: AppTheme.expense,
                title: 'I owe $_who $amount',
                subtitle: "Paid with $_who's card or money (e.g. add-on card on your brother's card)",
                onTap: _busy ? null : () => _answer(PeerAnswer.owedToOwner),
              ),
              _Option(
                key: const Key('peer_repaid'),
                icon: Icons.replay,
                title: 'I was paying $_who back',
                subtitle: 'Reduces what I owe them',
                onTap: _busy ? null : () => _answer(PeerAnswer.repaid),
              ),
            ] else ...[
              _Option(
                key: const Key('peer_borrowed'),
                icon: Icons.call_received,
                color: AppTheme.expense,
                title: 'I owe $_who $amount',
                subtitle: 'I borrowed it or am keeping it for them',
                onTap: _busy ? null : () => _answer(PeerAnswer.borrowed),
              ),
              _Option(
                key: const Key('peer_got_back'),
                icon: Icons.call_made,
                color: AppTheme.income,
                title: '$_who paid me back',
                subtitle: 'Reduces what $_who owes me',
                onTap: _busy ? null : () => _answer(PeerAnswer.gotBack),
              ),
            ],
            const SizedBox(height: 4),
            Text('Nobody owes anything', style: t.labelLarge),
            const SizedBox(height: 6),
            _Option(
              key: const Key('peer_personal'),
              icon: Icons.check_circle_outline,
              title: widget.outgoing ? 'Just mine: normal payment / gift' : 'Just mine: gift / income',
              subtitle: widget.outgoing ? 'Counts as my spending' : 'Counts as my income',
              onTap: _busy ? null : () => _answer(PeerAnswer.personal),
            ),
            _Option(
              key: const Key('peer_left'),
              icon: Icons.inventory_2_outlined,
              title: 'Just leave it',
              subtitle: 'Kept in a separate "Left" list in Khata · decide any time later',
              onTap: _busy ? null : () => _answer(PeerAnswer.left),
            ),
          ],
        ),
      ),
    );
  }
}

class _Option extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? color;
  final VoidCallback? onTap;
  const _Option({super.key, required this.icon, required this.title, required this.subtitle, this.color, this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: GlassCard(
      onTap: onTap,
      padding: EdgeInsets.zero,
      child: ListTile(
        leading: Icon(icon, color: color),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
      ),
    ),
  );
}

/// Home card: payments to/from people that need an answer.
class PeerQuestionsCard extends ConsumerWidget {
  const PeerQuestionsCard({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(peerQuestionsProvider).valueOrNull ?? const <PeerQuestion>[];
    if (list.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: SectionCard(
        key: const Key('peer_questions'),
        title: 'Money with friends',
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
        child: Column(
          children: [
            for (final q in list.take(3))
              ListTile(
                key: Key('peer_q_${q.txn.id}'),
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(child: Text(q.name.characters.first.toUpperCase())),
                title: Text(q.isOutgoing ? 'Sent to ${q.name}' : 'Got from ${q.name}'),
                subtitle: Text(q.isOutgoing ? 'Does ${q.name} owe you?' : 'Paying you back?'),
                trailing: AmountText(
                  q.txn.amountPaise,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: q.isOutgoing ? AppTheme.expense : AppTheme.income,
                  ),
                ),
                onTap: () => showPeerSheet(
                  context,
                  ref,
                  txnId: q.txn.id,
                  amountPaise: q.txn.amountPaise,
                  outgoing: q.isOutgoing,
                  name: q.name,
                ),
              ),
            if (list.length > 3)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text('+${list.length - 3} more', style: Theme.of(context).textTheme.bodySmall),
              ),
          ],
        ),
      ),
    );
  }
}
