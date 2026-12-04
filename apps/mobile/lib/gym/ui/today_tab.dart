import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'dart:math' as math;

import '../../theme/tokens.dart';
import '../../widgets/look_fx.dart';
import '../../widgets/motion.dart';
import '../../widgets/ui.dart';
import '../data/models.dart';
import '../gym_controller.dart';
import '../health/gym_health.dart' show stepSourceName;
import '../logic.dart';
import 'connect_watch_screen.dart';
import 'session_screen.dart';
import 'widgets.dart';

/// Gym → Today (§7.1): gym tick, steps ring, food vs target, calories
/// burned, a note for the day, a nudge and the Quick session button.
class GymTodayTab extends StatelessWidget {
  const GymTodayTab({super.key, required this.gym, required this.onTab});
  final GymController gym;
  final ValueChanged<int> onTab;

  Future<void> _quick(BuildContext context) async {
    HapticFeedback.mediumImpact();
    final id = await gym.startSession(quick: true);
    if (!context.mounted) return;
    await openSession(context, gym, id);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final now = gym.clock();
    final today = dateKey(now);
    final repos = gym.repos;
    final p = gym.profile;
    final targets = gym.targets;
    final done = repos.gymDone(today);
    final day = repos.day(today);
    final steps = stepsOn(repos, today);
    final eaten = totalsOf(repos.mealsOn(today).map((m) => m.value));
    final burned = burnedOn(repos, today, now: now);
    final running = repos.running;
    final sessionsToday = repos.sessionsOn(today);
    final lowNote = lowIntakeNote(
      date: today,
      now: now,
      eaten: eaten,
      bmr: targets.bmr,
    );
    final overNote = overTargetNote(eaten: eaten, target: targets.kcal);
    final look = !c.classic;
    final streak = look
        ? weekStreak(gymDates(repos), p.gymDaysPerWeek, now)
        : 0;

    return StaggerIn(
      children: [
        if (look)
          _GoCard(
            done: done,
            locked: sessionsToday.isNotEmpty,
            onChanged: (v) => gym.setGymTick(today, v),
          )
        else
          LCard(
            key: const Key('gym_today_hero'),
            hero: true,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        done ? 'GYM DONE TODAY' : 'TODAY',
                        style: t.labelMedium?.copyWith(
                          color: gymInk(context),
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        nudgeLine(p.nudge, now, doneToday: done),
                        key: const Key('gym_nudge'),
                        style: t.titleLarge,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _GymTick(
                  done: done,
                  locked: sessionsToday.isNotEmpty,
                  onChanged: (v) => gym.setGymTick(today, v),
                ),
              ],
            ),
          ),
        if (running != null)
          LCard(
            key: const Key('gym_continue'),
            onTap: () => openSession(context, gym, running.id),
            child: Row(
              children: [
                const IconTile(Icons.play_arrow_rounded, color: gymColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Continue: ${running.value.title}',
                        style: t.titleSmall,
                      ),
                      Text(
                        '${running.value.doneSets} sets done',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: look
                ? _LookQuick(onTap: () => _quick(context))
                : _QuickButton(onTap: () => _quick(context)),
          ),
        if (look)
          _LookSteps(
            steps: steps,
            goal: p.stepGoal,
            streak: streak,
            source: _HealthSource(gym: gym, date: today),
          )
        else
          LCard(
            child: Row(
              children: [
                GymRing(
                  key: const Key('gym_steps_ring'),
                  value: steps / p.stepGoal,
                  color: LifeColors.today,
                  size: 104,
                  stroke: 11,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        fmtInt(steps),
                        key: const Key('gym_steps'),
                        style: t.titleMedium?.copyWith(fontFeatures: tabular),
                      ),
                      Text('steps', style: t.labelSmall),
                    ],
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Steps', style: t.titleMedium),
                      const SizedBox(height: 4),
                      Text(
                        steps >= p.stepGoal
                            ? 'Goal reached. Nice walking.'
                            : '${fmtInt(p.stepGoal - steps)} to your goal of ${fmtInt(p.stepGoal)}',
                        style: t.bodySmall,
                      ),
                      const SizedBox(height: 8),
                      _HealthSource(gym: gym, date: today),
                    ],
                  ),
                ),
              ],
            ),
          ),
        LCard(
          key: const Key('gym_today_food'),
          onTap: () => onTab(2),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardTitle(
                c.arcade ? 'Fuel' : 'Food',
                icon: Icons.restaurant_rounded,
                trailing: Icon(Icons.chevron_right_rounded, color: c.muted),
              ),
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  CountUp(
                    eaten.kcal.round(),
                    format: fmtInt,
                    textKey: const Key('gym_today_kcal'),
                    style: t.headlineMedium?.copyWith(fontFeatures: tabular),
                  ),
                  const SizedBox(width: 6),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 3),
                    child: Text(
                      targets.kcal == null
                          ? 'kcal eaten'
                          : 'of ${fmtInt(targets.kcal!)} kcal',
                      style: t.bodySmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              if (targets.kcal != null)
                GymBar(
                  value: eaten.kcal / targets.kcal!,
                  color: overNote != null ? c.muted : LifeColors.money,
                ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Flexible(child: Text('Protein', style: t.labelMedium)),
                  const SizedBox(width: 8),
                  Expanded(
                    flex: 3,
                    child: Text(
                      targets.proteinG == null
                          ? '${fmt1(eaten.proteinG)} g'
                          : '${fmt1(eaten.proteinG)} of ${fmtInt(targets.proteinG!)} g',
                      textAlign: TextAlign.end,
                      style: t.labelMedium?.copyWith(fontFeatures: tabular),
                    ),
                  ),
                ],
              ),
              if (targets.proteinG != null) ...[
                const SizedBox(height: 6),
                GymBar(
                  value: eaten.proteinG / targets.proteinG!,
                  color: LifeColors.notes,
                ),
              ],
              if (overNote != null || lowNote != null) ...[
                const SizedBox(height: 10),
                Text(lowNote ?? overNote!, style: t.bodyMedium),
              ],
              if (!targets.complete) ...[
                const SizedBox(height: 10),
                Text(
                  'Add your details in Gym settings for a daily target.',
                  style: t.bodySmall,
                ),
              ],
            ],
          ),
        ),
        StatGrid(
          minWidth: 140,
          children: [
            StatTile(
              key: const Key('gym_burned'),
              label: burned.estimate
                  ? 'Burned today · estimate'
                  : 'Burned today',
              value: burned.total == null
                  ? '${fmtInt(burned.active)} active'
                  : '${fmtInt(burned.total!)} kcal',
              icon: Icons.local_fire_department_outlined,
              color: LifeColors.ai,
            ),
            StatTile(
              label: 'Sessions today',
              value: '${sessionsToday.length}',
              icon: Icons.fitness_center_rounded,
              color: gymColor,
            ),
          ],
        ),
        _DayNote(
          key: ValueKey('note-$today'),
          initial: day.note,
          onSave: (v) => gym.setDayNote(today, v),
        ),
      ],
    );
  }
}

Future<void> openSession(BuildContext context, GymController gym, String id) =>
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SessionScreen(gym: gym, sessionId: id),
      ),
    );

class _GymTick extends StatelessWidget {
  const _GymTick({
    required this.done,
    required this.locked,
    required this.onChanged,
  });
  final bool done;
  final bool locked;
  final ValueChanged<bool> onChanged;
  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final reduce = context.reduceMotion;
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Gym done today' : 'Tick gym done today',
      excludeSemantics: true,
      child: Pressable(
        scale: .9,
        child: GestureDetector(
          key: const Key('gym_tick'),
          onTap: locked
              ? null
              : () {
                  HapticFeedback.mediumImpact();
                  onChanged(!done);
                },
          child: AnimatedContainer(
            duration: reduce
                ? Duration.zero
                : const Duration(milliseconds: 380),
            curve: Curves.easeOutBack,
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: done ? gymColor : Colors.transparent,
              border: Border.all(color: done ? gymColor : c.border, width: 2),
              boxShadow: done && c.dark
                  ? [
                      BoxShadow(
                        color: gymColor.withValues(alpha: .5),
                        blurRadius: 20,
                      ),
                    ]
                  : null,
            ),
            child: AnimatedScale(
              scale: done ? 1 : .7,
              duration: reduce
                  ? Duration.zero
                  : const Duration(milliseconds: 500),
              curve: Curves.elasticOut,
              child: Icon(
                Icons.check_rounded,
                size: 34,
                color: done ? const Color(0xFF07101F) : c.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickButton extends StatelessWidget {
  const _QuickButton({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    return Semantics(
      button: true,
      label: 'Quick session, 10 minutes',
      excludeSemantics: true,
      child: Pressable(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: const Key('gym_quick'),
            borderRadius: BorderRadius.circular(24),
            onTap: onTap,
            child: Ink(
              height: 76,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: c.dark
                      ? const [Color(0xFF60A5FA), Color(0xFF22D3EE)]
                      : const [Color(0xFF2563EB), Color(0xFF0E7490)],
                ),
                boxShadow: [
                  BoxShadow(
                    color: gymColor.withValues(alpha: c.dark ? .45 : .25),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 30,
                    color: c.dark ? const Color(0xFF07101F) : Colors.white,
                  ),
                  const SizedBox(width: 10),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        'Quick session (10 min)',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: c.dark
                              ? const Color(0xFF07101F)
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HealthSource extends StatelessWidget {
  const _HealthSource({required this.gym, required this.date});
  final GymController gym;
  final String date;
  @override
  Widget build(BuildContext context) {
    final h = gym.repos.healthOn(date);
    final label = h == null
        ? 'No step data yet'
        : h.source == 'health_connect'
        ? gym.stepSource == null
              ? 'From Health Connect'
              : 'From ${stepSourceName(gym.stepSource!)}'
        : 'From this phone';
    final connected = gym.hcGranted || gym.phoneStepsAllowed;
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        if (!connected)
          TextButton.icon(
            key: const Key('gym_connect_watch'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => ConnectWatchScreen(gym: gym)),
            ),
            icon: const Icon(Icons.watch_rounded, size: 18),
            label: const Text('Connect your watch'),
          ),
      ],
    );
  }
}

class _DayNote extends StatefulWidget {
  const _DayNote({super.key, required this.initial, required this.onSave});
  final String initial;
  final ValueChanged<String> onSave;
  @override
  State<_DayNote> createState() => _DayNoteState();
}

class _DayNoteState extends State<_DayNote> {
  late final _c = TextEditingController(text: widget.initial);
  Timer? _t;

  @override
  void dispose() {
    if (_t?.isActive ?? false) {
      _t!.cancel();
      widget.onSave(_c.text);
    }
    _c.dispose();
    super.dispose();
  }

  void _changed(String v) {
    _t?.cancel();
    _t = Timer(const Duration(milliseconds: 900), () => widget.onSave(v));
  }

  @override
  Widget build(BuildContext context) => LCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const CardTitle('Note for today', icon: Icons.edit_note_rounded),
        TextField(
          key: const Key('gym_day_note'),
          controller: _c,
          maxLength: 2000,
          minLines: 1,
          maxLines: 4,
          onChanged: _changed,
          decoration: const InputDecoration(
            hintText: 'How did it feel? Anything to remember?',
            counterText: '',
          ),
        ),
      ],
    ),
  );
}

/// Beast: the skewed lime "Go" card. Level Up: the pink quest card.
class _GoCard extends StatelessWidget {
  const _GoCard({
    required this.done,
    required this.locked,
    required this.onChanged,
  });
  final bool done;
  final bool locked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    const ink = Color(0xFF000000);
    final label = c.arcade
        ? (done ? 'QUEST CLEAR!' : "TODAY'S QUEST:")
        : (done ? 'DONE TODAY' : 'TODAY');
    final headline = c.arcade
        ? (done ? 'SHOWED UP. +XP' : 'SHOW UP')
        : (done ? 'YOU SAID YOU WOULD. YOU DID.' : 'YOU SAID YOU WOULD.');
    final content = Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: c.arcade
                    ? t.bodyMedium?.copyWith(color: ink)
                    : t.labelMedium?.copyWith(color: ink, letterSpacing: 1.2),
              ),
              const SizedBox(height: 4),
              Text(
                headline,
                key: const Key('gym_nudge'),
                style: c.arcade
                    ? t.titleLarge?.copyWith(color: ink, fontSize: 11)
                    : t.headlineMedium?.copyWith(
                        color: ink,
                        fontSize: 26,
                        height: .98,
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        _LookTick(done: done, locked: locked, onChanged: onChanged),
      ],
    );
    final card = Container(
      key: const Key('gym_today_hero'),
      margin: EdgeInsets.fromLTRB(c.arcade ? 3 : 4, 3, c.arcade ? 3 : 4, 15),
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
      decoration: BoxDecoration(
        color: c.arcade ? LifeColors.pixelPink : LifeColors.lime,
        borderRadius: BorderRadius.circular(c.radius),
        border: Border.fromBorderSide(c.fillEdge),
        boxShadow: c.arcade ? LifeColors.pixelFrame() : null,
      ),
      child: onAccent(context, ink, content),
    );
    if (!c.beast) return card;
    // CSS skew(-4deg): the whole card leans like italic type.
    return Transform(
      alignment: Alignment.center,
      transform: Matrix4.skewX(-4 * math.pi / 180),
      child: card,
    );
  }
}

/// Square tick: Beast black with a lime check (orange when done); Level Up
/// black with a cyan check (yellow when done).
class _LookTick extends StatelessWidget {
  const _LookTick({
    required this.done,
    required this.locked,
    required this.onChanged,
  });
  final bool done;
  final bool locked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final reduce = context.reduceMotion;
    final bg = done
        ? (c.arcade ? LifeColors.pixelYellow : LifeColors.hotOrange)
        : const Color(0xFF000000);
    final fg = done
        ? (c.arcade ? const Color(0xFF000000) : const Color(0xFFFFFFFF))
        : (c.arcade ? LifeColors.pixelCyan : LifeColors.lime);
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Gym done today' : 'Tick gym done today',
      excludeSemantics: true,
      child: Pressable(
        scale: c.arcade ? 1 : .9,
        child: Builder(
          builder: (context) => GestureDetector(
            key: const Key('gym_tick'),
            onTap: locked
                ? null
                : () {
                    HapticFeedback.mediumImpact();
                    if (!done) {
                      celebrate(context, c.arcade ? '+50 XP' : 'BEAST.');
                    }
                    onChanged(!done);
                  },
            child: AnimatedScale(
              scale: done ? 1.08 : 1,
              duration: reduce || c.arcade
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(c.smallRadius),
                ),
                child: Icon(Icons.check_rounded, size: 30, color: fg),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Steps ring + week streak, with a celebration when the goal is reached.
class _LookSteps extends StatefulWidget {
  const _LookSteps({
    required this.steps,
    required this.goal,
    required this.streak,
    required this.source,
  });
  final int steps;
  final int goal;
  final int streak;
  final Widget source;
  @override
  State<_LookSteps> createState() => _LookStepsState();
}

class _LookStepsState extends State<_LookSteps> {
  final _ring = GlobalKey();

  @override
  void didUpdateWidget(_LookSteps old) {
    super.didUpdateWidget(old);
    if (old.steps < widget.goal && widget.steps >= widget.goal) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final ctx = _ring.currentContext;
        if (ctx != null && ctx.mounted) {
          celebrate(ctx, ctx.lc.arcade ? '+40 XP' : 'GOAL. BEAST.');
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final steps = widget.steps, goal = widget.goal;
    final streakStyle = c.arcade
        ? t.headlineMedium?.copyWith(color: c.heading)
        : t.headlineMedium?.copyWith(color: c.ink(c.hot), fontSize: 32);
    return LCard(
      child: Wrap(
        spacing: 16,
        runSpacing: 12,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          GymRing(
            key: const Key('gym_steps_ring'),
            value: steps / goal,
            color: gymColor,
            size: 104,
            stroke: 10,
            child: Column(
              key: _ring,
              mainAxisSize: MainAxisSize.min,
              children: [
                CountUp(
                  steps,
                  format: fmtInt,
                  textKey: const Key('gym_steps'),
                  style: c.arcade
                      ? t.labelLarge?.copyWith(fontFeatures: tabular)
                      : t.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                          fontFeatures: tabular,
                        ),
                ),
                Text('STEPS', style: t.labelSmall),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: c.arcade
                      ? '${widget.streak} week combo'
                      : '${widget.streak} week streak',
                  excludeSemantics: true,
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      if (c.arcade) Text('×', style: streakStyle),
                      CountUp(
                        widget.streak,
                        textKey: const Key('gym_streak'),
                        style: streakStyle,
                      ),
                      if (c.beast) Text(' WK', style: streakStyle),
                    ],
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  c.arcade ? 'WEEK COMBO' : "STREAK. DON'T BREAK IT.",
                  style: c.arcade ? t.titleMedium : t.labelMedium,
                ),
                const SizedBox(height: 6),
                Text(
                  steps >= goal
                      ? 'Step goal reached. Nice walking.'
                      : '${fmtInt(goal - steps)} to your goal of ${fmtInt(goal)}',
                  style: t.bodySmall,
                ),
                const SizedBox(height: 6),
                widget.source,
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick session as a workout card (Beast) or a quest row (Level Up).
class _LookQuick extends StatelessWidget {
  const _LookQuick({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: 'Quick session, 10 minutes',
      excludeSemantics: true,
      child: LCard(
        key: const Key('gym_quick'),
        margin: EdgeInsets.zero,
        onTap: onTap,
        child: Row(
          children: [
            if (c.arcade) ...[
              Icon(
                Icons.play_arrow_rounded,
                color: c.ink(LifeColors.pixelCyan),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.arcade ? 'QUICK QUEST · 10 MIN' : 'QUICK SESSION',
                    style: c.arcade
                        ? t.titleMedium
                        : t.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                            fontSize: 18,
                          ),
                  ),
                  Text(
                    c.arcade
                        ? 'Finish it for the day\'s quest.'
                        : '10 min. Ten minutes counts.',
                    style: t.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            if (c.arcade)
              Text(
                '+100 XP',
                style: t.labelLarge?.copyWith(
                  fontSize: 9,
                  color: c.ink(LifeColors.pixelGreen),
                ),
              )
            else
              Icon(Icons.play_arrow_rounded, size: 40, color: c.text),
          ],
        ),
      ),
    );
  }
}
