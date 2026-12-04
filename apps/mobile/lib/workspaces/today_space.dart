import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../gym/gym_controller.dart';
import '../gym/logic.dart' as gym_logic;
import '../gym/ui/widgets.dart' show GymBar, fmtInt;
import '../gym/xp.dart';
import '../widgets/look_fx.dart';
import '../widgets/money_format.dart';
import '../widgets/motion.dart';
import '../theme/tokens.dart';
import '../widgets/avatar.dart';
import '../widgets/lumi.dart';
import '../widgets/ui.dart';
import 'workspace_controller.dart';
import 'utils.dart';

enum TodayAction {
  note,
  routine,
  workout,
  payment,
  ai,
  money,
  notes,
  habits,
  gym,
}

/// What Today shows from the Money space (SpendSense data on this phone).
class MoneySnapshot {
  const MoneySnapshot({
    required this.spentPaise,
    this.reviewCount = 0,
    this.overBudget = false,
  });
  final int spentPaise;
  final int reviewCount;
  final bool overBudget;
}

/// One short, kind tip for Lumi to say.
String lumiTip({
  required DateTime now,
  required int routinesLeft,
  required int reminders,
  required int reviewCount,
  required bool overBudget,
}) {
  if (now.hour >= 23 || now.hour < 5) {
    return 'It is late. The rest can wait for tomorrow.';
  }
  if (overBudget) {
    return 'This month is over budget. One quiet no-spend day helps.';
  }
  if (reviewCount > 0) {
    return '$reviewCount payment${reviewCount == 1 ? '' : 's'} need a quick look in Money.';
  }
  if (reminders > 0) {
    return '$reminders reminder${reminders == 1 ? ' is' : 's are'} due. Pick the smallest one first.';
  }
  if (routinesLeft > 0) {
    return '$routinesLeft little routine${routinesLeft == 1 ? '' : 's'} left today. You have got this.';
  }
  return 'All caught up. Enjoy a calm moment.';
}

class TodaySpace extends StatefulWidget {
  const TodaySpace({
    super.key,
    required this.store,
    required this.money,
    required this.name,
    required this.onAction,
    this.aiAvailable = false,
    this.lumiEnabled = true,
    this.avatarPair,
    this.now,
    this.gym,
  });
  final WorkspaceController store;
  final MoneySnapshot? money;
  final String name;
  final ValueChanged<TodayAction> onAction;
  final bool aiAvailable;
  final bool lumiEnabled;
  final int? avatarPair;
  final DateTime Function()? now;

  /// The Gym space, for its small card (null hides it).
  final GymController? gym;
  @override
  State<TodaySpace> createState() => _TodaySpaceState();
}

class _TodaySpaceState extends State<TodaySpace> {
  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final now = (widget.now ?? DateTime.now)();
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final today = dateKey(now);
    final routines = store.data['routines']!
        .where((entry) => dueOn(entry, today))
        .toList();
    final done = routines.where((entry) => isDone(entry, today)).length;
    final reminders =
        store.data['notes']!
            .where(
              (entry) =>
                  entry['kind'] == 'reminder' &&
                  entry['archived'] != true &&
                  entry['completed'] != true &&
                  (entry['dueDate'] as String? ?? '9').compareTo(today) <= 0,
            )
            .toList()
          ..sort(
            (a, b) =>
                (a['dueDate'] as String).compareTo(b['dueDate'] as String),
          );
    final workouts = store.data['workouts']!
        .where((entry) => recentDays().contains(entry['date']))
        .length;
    final spent = widget.money?.spentPaise ?? 0;
    final overBudget = widget.money?.overBudget ?? false;
    final review = widget.money?.reviewCount ?? 0;
    final mood = lumiMoodFor(
      now: now,
      overBudget: overBudget,
      overdue: reminders.any(
        (r) => (r['dueDate'] as String).compareTo(today) < 0,
      ),
      streakOrBudgetOk: routines.isNotEmpty && done == routines.length,
      loading: store.loading,
    );
    final greeting = now.hour < 12
        ? 'Good morning'
        : now.hour < 17
        ? 'Good afternoon'
        : 'Good evening';
    final look = !c.classic;
    final tip = lumiTip(
      now: now,
      routinesLeft: routines.length - done,
      reminders: reminders.length,
      reviewCount: review,
      overBudget: overBudget,
    );
    return StaggerIn(
      children: [
        if (look)
          _LookHeader(
            gym: widget.gym,
            now: now,
            greeting: '$greeting, ${widget.name.split(' ').first}',
            avatar: GeneratedAvatar(
              name: widget.name,
              pair: widget.avatarPair,
              size: 48,
              statusDot: true,
            ),
          )
        else
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting.toUpperCase(),
                      style: t.labelMedium?.copyWith(
                        color: c.muted,
                        letterSpacing: 1.6,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Semantics(
                      header: true,
                      child: GradientText(
                        widget.name.split(' ').first,
                        style: t.displaySmall?.copyWith(fontSize: 40),
                      ),
                    ),
                  ],
                ),
              ),
              GeneratedAvatar(
                name: widget.name,
                pair: widget.avatarPair,
                size: 48,
                statusDot: true,
              ),
            ],
          ),
        const SizedBox(height: 16),
        if (c.beast)
          _BeastHero(
            lumi: widget.lumiEnabled ? Lumi(mood: mood, size: 64) : null,
            tip: tip,
          )
        else
          LCard(
            key: const Key('today_hero'),
            hero: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (widget.lumiEnabled) ...[
                  Lumi(mood: mood, size: 72),
                  const SizedBox(width: 14),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        c.caps(widget.lumiEnabled ? 'Lumi says' : 'Today'),
                        style: t.labelMedium?.copyWith(
                          color: c.ink(
                            c.arcade ? LifeColors.pixelYellow : c.primary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        lumiTip(
                          now: now,
                          routinesLeft: routines.length - done,
                          reminders: reminders.length,
                          reviewCount: review,
                          overBudget: overBudget,
                        ),
                        key: const Key('lumi_tip'),
                        style: t.titleMedium,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        StatGrid(
          minWidth: 110,
          children: [
            StatTile(
              label: 'Daily usuals',
              value: '$done / ${routines.length}',
              icon: Icons.favorite_border,
              color: LifeColors.routines,
            ),
            StatTile(
              label: 'Sessions · 7 days',
              value: '$workouts',
              icon: Icons.fitness_center_outlined,
              color: LifeColors.workouts,
            ),
            StatTile(
              key: const Key('today_spent'),
              label: 'Spent this month',
              value: widget.money == null ? '—' : Money.format(spent),
              icon: Icons.account_balance_wallet_outlined,
              color: LifeColors.money,
            ),
          ],
        ),
        if (widget.gym != null)
          _GymCard(
            gym: widget.gym!,
            onTap: () => widget.onAction(TodayAction.gym),
          ),
        const SectionTitle('Quick add'),
        GridView.count(
          crossAxisCount: MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? 1
              : 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: MediaQuery.textScalerOf(context).scale(1) > 1.3
              ? 4.2
              : 2.3,
          children: [
            _Quick(
              icon: Icons.edit_note_outlined,
              color: LifeColors.notes,
              title: 'Note',
              onTap: () => widget.onAction(TodayAction.note),
            ),
            _Quick(
              icon: Icons.account_balance_wallet_outlined,
              color: LifeColors.money,
              title: 'Payment',
              onTap: () => widget.onAction(TodayAction.payment),
            ),
            _Quick(
              icon: Icons.favorite_border,
              color: LifeColors.routines,
              title: 'Routine',
              onTap: () => widget.onAction(TodayAction.routine),
            ),
            _Quick(
              icon: Icons.fitness_center_outlined,
              color: LifeColors.workouts,
              title: 'Workout',
              onTap: () => widget.onAction(TodayAction.workout),
            ),
          ],
        ),
        if (widget.aiAvailable) ...[
          const SizedBox(height: 12),
          LCard(
            key: const Key('today_ai'),
            onTap: () => widget.onAction(TodayAction.ai),
            child: Row(
              children: [
                IconTile(Icons.auto_awesome, color: LifeColors.ai),
                const SizedBox(width: 12),
                const Expanded(child: Text('Ask LifeOS AI about your week')),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ],
        const SectionTitle('Your daily usuals'),
        if (routines.isEmpty)
          const EmptyState(
            title: 'A routine you can return to.',
            detail: 'Add medicine, skin care, or any everyday habit.',
          ),
        for (final entry in routines)
          LCard(
            padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
            margin: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Checkbox(
                  value: isDone(entry, today),
                  onChanged: store.saving
                      ? null
                      : (value) => store.check(entry['id'], today, value!),
                ),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry['title'],
                        style: t.titleSmall?.copyWith(
                          decoration: isDone(entry, today)
                              ? TextDecoration.lineThrough
                              : null,
                        ),
                      ),
                      Text(
                        '${entry['time']} · ${entry['category']}',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        const SectionTitle('On your mind'),
        if (reminders.isEmpty)
          const EmptyState(
            title: 'A little less to carry.',
            detail: 'No reminders are due. Capture an idea while it is fresh.',
          ),
        for (final entry in reminders.take(5))
          LCard(
            padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
            margin: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(Icons.notifications_none_outlined, color: c.muted),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry['title'], style: t.titleSmall),
                      Text(
                        '${entry['dueDate']} · ${entry['tag']}',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Complete ${entry['title']}',
                  onPressed: store.saving
                      ? null
                      : () => store.save('notes', {
                          'completed': true,
                        }, id: entry['id']),
                  icon: const Icon(Icons.check),
                ),
              ],
            ),
          ),
        if (reminders.length > 5)
          TextButton(
            onPressed: () => widget.onAction(TodayAction.notes),
            child: Text('See all ${reminders.length} reminders'),
          ),
        const SizedBox(height: 16),
        Text(
          'You do not need a perfect day to make a little progress.',
          textAlign: TextAlign.center,
          style: t.bodySmall,
        ),
      ],
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key});
  final String title;
  @override
  Widget build(BuildContext context) => SectionHeader(title);
}

/// Small Gym card linking to the Gym space (docs/GYM.md §9).
class _GymCard extends StatelessWidget {
  const _GymCard({required this.gym, required this.onTap});
  final GymController gym;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: gym,
    builder: (context, _) {
      final t = Theme.of(context).textTheme;
      final today = gym.today;
      final done = gym.repos.gymDone(today);
      final steps = gym_logic.stepsOn(gym.repos, today);
      return LCard(
        key: const Key('today_gym'),
        onTap: onTap,
        child: Row(
          children: [
            IconTile(
              done ? Icons.check_circle_rounded : Icons.fitness_center_rounded,
              color: LifeColors.gym,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(done ? 'Gym done today' : 'Gym', style: t.titleSmall),
                  Text(
                    done
                        ? '${fmtInt(steps)} steps so far'
                        : gym_logic.nudgeLine(
                            gym.profile.nudge,
                            gym.clock(),
                            doneToday: false,
                          ),
                    style: t.bodySmall,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      );
    },
  );
}

class _Quick extends StatelessWidget {
  const _Quick({
    required this.icon,
    required this.color,
    required this.title,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => LCard(
    margin: EdgeInsets.zero,
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    onTap: onTap,
    child: Row(
      children: [
        IconTile(icon, color: color, size: 38),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Icon(Icons.add, size: 18, color: context.lc.muted),
      ],
    ),
  );
}

/// Beast Mode / Level Up header: "DAY N" (Beast) or "LVL N TITLE" with the
/// XP bar (Level Up), from the Gym records (docs/design/LOOKS.md §3-§4).
class _LookHeader extends StatelessWidget {
  const _LookHeader({
    required this.gym,
    required this.now,
    required this.greeting,
    required this.avatar,
  });
  final GymController? gym;
  final DateTime now;
  final String greeting;
  final Widget avatar;

  @override
  Widget build(BuildContext context) {
    final g = gym;
    if (g == null) return _build(context, 1, const XpLevel(0));
    return AnimatedBuilder(
      animation: g,
      builder: (context, _) =>
          _build(context, dayNumber(g.repos, now), xpOf(g.repos)),
    );
  }

  Widget _build(BuildContext context, int day, XpLevel xp) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final label = Text(
      greeting.toUpperCase(),
      style: t.labelMedium?.copyWith(color: c.muted, letterSpacing: 1.4),
    );
    final Widget main;
    if (c.beast) {
      final display = t.displaySmall!.copyWith(fontSize: 48, height: 1);
      main = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: 4),
          Semantics(
            header: true,
            label: 'Day $day',
            excludeSemantics: true,
            child: Wrap(
              children: [
                Text('DAY ', style: display),
                CountUp(
                  day,
                  textKey: const Key('today_day_number'),
                  style: display.copyWith(color: c.link),
                ),
              ],
            ),
          ),
          Text(
            'LVL ${xp.level} ${xp.title.toUpperCase()} · ${xp.into} / ${xp.span} XP',
            key: const Key('today_level'),
            style: t.labelMedium?.copyWith(color: c.link),
          ),
        ],
      );
    } else {
      final head = t.headlineMedium!.copyWith(fontSize: 15);
      main = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          label,
          const SizedBox(height: 8),
          Semantics(
            header: true,
            label: 'Level ${xp.level} ${xp.title}',
            excludeSemantics: true,
            child: Wrap(
              children: [
                Text('LVL ', style: head),
                CountUp(
                  xp.level,
                  textKey: const Key('today_level'),
                  style: head,
                ),
                Text(' ${xp.title.toUpperCase()}', style: head),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'XP ${xp.into} / ${xp.span}',
            style: t.labelLarge?.copyWith(
              fontSize: 9,
              color: c.ink(LifeColors.pixelGreen),
            ),
          ),
          const SizedBox(height: 4),
          GymBar(value: xp.progress, color: c.xp),
        ],
      );
    }
    final row = Row(
      children: [
        Expanded(child: main),
        const SizedBox(width: 12),
        avatar,
      ],
    );
    if (!c.beast) return row;
    return Stack(
      children: [
        const Positioned.fill(child: BeastMarquee(size: 84)),
        row,
      ],
    );
  }
}

/// Beast Mode Today hero: the skewed lime card with Lumi's tip.
class _BeastHero extends StatelessWidget {
  const _BeastHero({required this.lumi, required this.tip});
  final Widget? lumi;
  final String tip;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const ink = Color(0xFF0B0B0B);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 14),
      child: Transform(
        alignment: Alignment.center,
        transform: Matrix4.skewX(-4 * math.pi / 180),
        child: Container(
          key: const Key('today_hero'),
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: BoxDecoration(
            color: LifeColors.lime,
            borderRadius: BorderRadius.circular(6),
            border: Border.fromBorderSide(context.lc.fillEdge),
          ),
          child: onAccent(
            context,
            ink,
            Row(
              children: [
                if (lumi != null) ...[lumi!, const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        lumi == null ? 'TODAY' : 'LUMI SAYS',
                        style: t.labelMedium?.copyWith(
                          color: ink,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tip,
                        key: const Key('lumi_tip'),
                        style: t.titleMedium?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
