import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/tokens.dart';
import '../../widgets/look_fx.dart';
import '../../widgets/motion.dart';
import '../../widgets/ui.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../formulas.dart' as f;
import '../gym_controller.dart';
import '../logic.dart';
import 'exercise_library.dart';
import 'widgets.dart';

/// Live (or past) workout: exercises, sets, rest timer, PRs, finish.
class SessionScreen extends StatefulWidget {
  const SessionScreen({super.key, required this.gym, required this.sessionId});
  final GymController gym;
  final String sessionId;
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  GymController get gym => widget.gym;
  String get id => widget.sessionId;
  Timer? _clock;
  String? _prText;
  Timer? _prTimer;

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      final s = gym.repos.sessions.get(id);
      if (mounted && s != null && s.running) setState(() {});
    });
  }

  @override
  void dispose() {
    _clock?.cancel();
    _prTimer?.cancel();
    super.dispose();
  }

  GymSession? get _s => gym.repos.sessions.get(id);

  Future<void> _update(GymSession Function(GymSession s) change) async {
    final s = _s;
    if (s == null) return;
    await gym.saveSession(id, change(s));
  }

  Future<void> _setSet(int e, int i, GymSet Function(GymSet) change) =>
      _update((s) {
        final entries = [...s.entries];
        final sets = [...entries[e].sets];
        sets[i] = change(sets[i]);
        entries[e] = entries[e].copyWith(sets: sets);
        return s.copyWith(entries: entries);
      });

  Future<void> _toggleDone(int e, int i, [BuildContext? from]) async {
    final s = _s!;
    final set = s.entries[e].sets[i];
    final nowDone = !set.done;
    await _setSet(e, i, (x) => x.copyWith(done: nowDone));
    if (!nowDone) {
      return;
    }
    var pr = false;
    void cheer() {
      if (from == null || !from.mounted) return;
      final arcade = from.lc.arcade;
      celebrate(
        from,
        pr
            ? (arcade ? 'HIGH SCORE!' : 'NEW PR.')
            : (arcade ? '+1 SET' : 'BEAST.'),
      );
    }

    HapticFeedback.lightImpact();
    if (!set.warmup) gym.rest.start(gym.profile.restSeconds);
    // PR check, once per set (§5.3).
    final after = _s!;
    final key = '$id/$e/$i';
    final candidate = setLike(after.entries[e].sets[i]);
    final earlier = earlierSetsFor(gym.repos, id, after, e, i);
    if (!gym.celebrated.contains(key) && f.isPersonalBest(candidate, earlier)) {
      pr = true;
      gym.celebrated.add(key);
      HapticFeedback.heavyImpact();
      final ex = _exercise(after.entries[e].exerciseId);
      final est = f.e1rm(candidate.weightKg, candidate.reps);
      setState(() {
        _prText = est == null
            ? 'New best on ${ex.name}: ${showWeight(candidate.weightKg, gym.profile)} × ${candidate.reps}'
            : 'New best on ${ex.name}: e1RM ${showWeight(est, gym.profile)}';
      });
      _prTimer?.cancel();
      _prTimer = Timer(const Duration(seconds: 4), () {
        if (mounted) setState(() => _prText = null);
      });
    }
    cheer();
  }

  Exercise _exercise(String exId) {
    final cat = gym.catalog;
    if (cat != null) return cat.exercise(exId, gym.repos);
    final c = gym.repos.exercises.get(exId);
    return c == null
        ? Exercise(id: exId, name: exId.replaceAll('_', ' '))
        : Exercise.custom(exId, c);
  }

  Future<void> _addExercise() async {
    final exId = await pickExercise(context, gym);
    if (exId == null) return;
    final ex = _exercise(exId);
    final last = lastTimeSets(gym.repos, exId, excludeSessionId: id);
    final sets =
        last ??
        List.generate(
          3,
          (_) => ex.timed
              ? const GymSet(durationSec: 30)
              : GymSet(reps: 10, weightKg: ex.bodyOnly ? null : 20),
        );
    await _update(
      (s) => s.copyWith(
        entries: [
          ...s.entries,
          SessionEntry(exerciseId: exId, sets: sets),
        ],
      ),
    );
  }

  Future<void> _sameAsLast(int e) async {
    final s = _s!;
    final last = lastTimeSets(
      gym.repos,
      s.entries[e].exerciseId,
      excludeSessionId: id,
    );
    if (last == null) return;
    await _update((s) {
      final entries = [...s.entries];
      final done = entries[e].sets.where((x) => x.done).toList();
      entries[e] = entries[e].copyWith(
        sets: [...done, ...last.skip(done.length)].take(30).toList(),
      );
      return s.copyWith(entries: entries);
    });
  }

  Future<void> _addSet(int e) => _update((s) {
    final entries = [...s.entries];
    final sets = entries[e].sets;
    final base = sets.isEmpty ? const GymSet(reps: 10) : sets.last;
    entries[e] = entries[e].copyWith(
      sets: [
        ...sets,
        base.copyWith(done: false, warmup: false),
      ].take(30).toList(),
    );
    return s.copyWith(entries: entries);
  });

  Future<void> _removeSet(int e, int i) => _update((s) {
    final entries = [...s.entries];
    entries[e] = entries[e].copyWith(sets: [...entries[e].sets]..removeAt(i));
    return s.copyWith(entries: entries);
  });

  Future<void> _removeEntry(int e) =>
      _update((s) => s.copyWith(entries: [...s.entries]..removeAt(e)));

  Future<void> _finish([BuildContext? from]) async {
    final s = await gym.finishSession(id);
    if (!mounted) return;
    HapticFeedback.mediumImpact();
    if (from != null && from.mounted) {
      celebrate(from, from.lc.arcade ? 'QUEST CLEAR!' : 'BEAST.');
    }
    await showGymSheet<void>(
      context,
      (_) => _Summary(gym: gym, session: s, sessionId: id),
    );
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _discard() async {
    final ok = await confirm(
      context,
      title: 'Delete this workout?',
      body: 'Its sets will be removed from your history.',
    );
    if (!ok || !mounted) return;
    gym.rest.stop();
    await gym.deleteSession(id);
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _saveTemplate() async {
    final s = _s!;
    final name = await _askText(context, 'Save as routine', s.title, 60);
    if (name == null || name.trim().isEmpty) return;
    await gym.repos.templates.save(
      GymTemplate(
        name: name.trim(),
        items: [
          for (final e in s.entries.take(30))
            TemplateItem(
              exerciseId: e.exerciseId,
              sets: e.sets.where((x) => !x.warmup).length.clamp(1, 10),
              reps: e.sets.isEmpty ? null : e.sets.last.reps?.clamp(1, 100),
              weightKg: e.sets.isEmpty ? null : e.sets.last.weightKg,
            ),
        ],
      ),
    );
    if (mounted) snack(context, 'Saved "${name.trim()}" to your routines.');
  }

  Future<void> _editDetails() async {
    final s = _s!;
    final r = await showGymSheet<GymSession>(
      context,
      (_) => _DetailsForm(session: s),
    );
    if (r != null) await gym.saveSession(id, r);
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: gym,
    builder: (context, _) {
      final s = _s;
      if (s == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('This workout was deleted.')),
        );
      }
      return _build(context, s);
    },
  );

  String _clockText(GymSession s) {
    final start = s.start;
    if (start == null) return '';
    final end = s.end ?? gym.clock();
    if (s.quick && s.end == null) {
      final left = const Duration(minutes: 10) - end.difference(start);
      if (left.isNegative) return 'Ten minutes done';
      return '${left.inMinutes}:${(left.inSeconds % 60).toString().padLeft(2, '0')} left';
    }
    final d = end.difference(start);
    final h = d.inHours;
    final m = (d.inMinutes % 60).toString().padLeft(h > 0 ? 2 : 1, '0');
    final sec = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$sec' : '$m:$sec';
  }

  Widget _build(BuildContext context, GymSession s) {
    final t = Theme.of(context).textTheme;
    final p = gym.profile;
    final vol = sessionVolume(s);
    final best = f.bestE1rm([
      for (final e in s.entries) ...e.sets.map(setLike),
    ]);
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: GestureDetector(
          onTap: _editDetails,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(s.title, style: t.titleLarge),
              Text(
                s.running
                    ? _clockText(s)
                    : '${niceDate(s.date, today: gym.today)} · ${_clockText(s)}',
                key: const Key('session_clock'),
                style: t.bodySmall?.copyWith(fontFeatures: tabular),
              ),
            ],
          ),
        ),
        actions: [
          PopupMenuButton<String>(
            key: const Key('session_menu'),
            onSelected: (v) => switch (v) {
              'details' => _editDetails(),
              'template' => _saveTemplate(),
              _ => _discard(),
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'details', child: Text('Edit details')),
              PopupMenuItem(value: 'template', child: Text('Save as routine')),
              PopupMenuItem(value: 'delete', child: Text('Delete workout')),
            ],
          ),
        ],
      ),
      body: AuroraBackground(
        intensity: .6,
        child: SafeArea(
          top: false,
          child: Stack(
            children: [
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 180),
                children: [
                  StatGrid(
                    minWidth: 100,
                    children: [
                      StatTile(
                        key: const Key('session_volume'),
                        label: 'Volume',
                        value: showWeight(vol, p),
                        icon: Icons.stacked_bar_chart_rounded,
                        color: gymColor,
                      ),
                      StatTile(
                        label: 'Sets done',
                        value: '${s.doneSets}',
                        icon: Icons.check_circle_outline_rounded,
                        color: LifeColors.today,
                      ),
                      StatTile(
                        key: const Key('session_e1rm'),
                        label: 'Best e1RM',
                        value: best == null ? '—' : showWeight(best, p),
                        icon: Icons.trending_up_rounded,
                        color: LifeColors.workouts,
                      ),
                    ],
                  ),
                  if (s.entries.isEmpty)
                    const EmptyState(
                      title: 'Add your first exercise.',
                      detail: 'Pick from the library or make your own.',
                      icon: Icons.fitness_center_rounded,
                    ),
                  for (var e = 0; e < s.entries.length; e++)
                    _EntryCard(
                      key: ValueKey('entry-$e-${s.entries[e].exerciseId}'),
                      index: e,
                      gym: gym,
                      sessionId: id,
                      entry: s.entries[e],
                      exercise: _exercise(s.entries[e].exerciseId),
                      onToggle: (i, from) => _toggleDone(e, i, from),
                      onSet: (i, change) => _setSet(e, i, change),
                      onAddSet: () => _addSet(e),
                      onRemoveSet: (i) => _removeSet(e, i),
                      onRemove: () => _removeEntry(e),
                      onSame: () => _sameAsLast(e),
                    ),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    key: const Key('session_add_exercise'),
                    onPressed: _addExercise,
                    icon: const Icon(Icons.add_rounded),
                    label: const Text('Add exercise'),
                  ),
                  const SizedBox(height: 12),
                  if (s.running)
                    Builder(
                      builder: (context) => FilledButton.icon(
                        key: const Key('session_finish'),
                        onPressed: () => _finish(context),
                        style: context.lc.classic
                            ? FilledButton.styleFrom(
                                backgroundColor: gymColor,
                                foregroundColor: const Color(0xFF07101F),
                                minimumSize: const Size.fromHeight(56),
                              )
                            : FilledButton.styleFrom(
                                minimumSize: const Size.fromHeight(56),
                              ),
                        icon: const Icon(Icons.flag_rounded),
                        label: Text(context.lc.caps('Finish workout')),
                      ),
                    )
                  else
                    FilledButton.icon(
                      key: const Key('session_done'),
                      onPressed: () => Navigator.of(context).pop(),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(56),
                      ),
                      icon: const Icon(Icons.check_rounded),
                      label: const Text('Done'),
                    ),
                ],
              ),
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: _RestPanel(timer: gym.rest),
              ),
              Positioned(
                left: 16,
                right: 16,
                top: 8,
                child: _PrBanner(text: _prText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({
    super.key,
    required this.index,
    required this.gym,
    required this.sessionId,
    required this.entry,
    required this.exercise,
    required this.onToggle,
    required this.onSet,
    required this.onAddSet,
    required this.onRemoveSet,
    required this.onRemove,
    required this.onSame,
  });
  final int index;
  final GymController gym;
  final String sessionId;
  final SessionEntry entry;
  final Exercise exercise;
  final void Function(int i, BuildContext from) onToggle;
  final void Function(int i, GymSet Function(GymSet) change) onSet;
  final VoidCallback onAddSet;
  final ValueChanged<int> onRemoveSet;
  final VoidCallback onRemove;
  final VoidCallback onSame;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = gym.profile;
    final hasLast =
        lastTimeSets(
          gym.repos,
          entry.exerciseId,
          excludeSessionId: sessionId,
        ) !=
        null;
    final timed = exercise.timed;
    final weighted = !exercise.bodyOnly && !timed;
    final step = p.lb ? 5.0 : 2.5;
    return LCard(
      padding: const EdgeInsets.fromLTRB(14, 14, 8, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              GestureDetector(
                onTap: () => showExerciseDetail(context, gym, exercise),
                child: ExercisePicture(exercise: exercise, size: 52),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exercise.name, style: t.titleMedium),
                    Text(
                      exercise.primaryMuscles.map(titleCase).join(', '),
                      style: t.bodySmall,
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Exercise options',
                onSelected: (v) => v == 'same' ? onSame() : onRemove(),
                itemBuilder: (_) => [
                  if (hasLast)
                    const PopupMenuItem(
                      value: 'same',
                      child: Text('Same as last time'),
                    ),
                  const PopupMenuItem(
                    value: 'remove',
                    child: Text('Remove exercise'),
                  ),
                ],
              ),
            ],
          ),
          if (hasLast && entry.sets.every((s) => !s.done))
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: Key('entry_${index}_same'),
                onPressed: onSame,
                icon: const Icon(Icons.history_rounded, size: 18),
                label: const Text('Same as last time'),
              ),
            ),
          const SizedBox(height: 6),
          for (var i = 0; i < entry.sets.length; i++)
            _SetRow(
              key: ValueKey('set-$index-$i'),
              keyPrefix: 'set_${index}_$i',
              number: i + 1,
              set: entry.sets[i],
              timed: timed,
              weighted: weighted || entry.sets[i].weightKg != null && !timed,
              profile: p,
              step: step,
              onToggle: (from) => onToggle(i, from),
              onChanged: (change) => onSet(i, change),
              onRemove: () => onRemoveSet(i),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              key: Key('entry_${index}_add_set'),
              onPressed: entry.sets.length >= 30 ? null : onAddSet,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add set'),
            ),
          ),
        ],
      ),
    );
  }
}

class _SetRow extends StatelessWidget {
  const _SetRow({
    super.key,
    required this.keyPrefix,
    required this.number,
    required this.set,
    required this.timed,
    required this.weighted,
    required this.profile,
    required this.step,
    required this.onToggle,
    required this.onChanged,
    required this.onRemove,
  });
  final String keyPrefix;
  final int number;
  final GymSet set;
  final bool timed;
  final bool weighted;
  final Profile profile;
  final double step;
  final ValueChanged<BuildContext> onToggle;
  final ValueChanged<GymSet Function(GymSet)> onChanged;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final est = set.warmup ? null : f.e1rm(set.weightKg, set.reps);
    final shown = set.weightKg == null
        ? null
        : (profile.lb ? set.weightKg! * f.kgToLb : set.weightKg!);
    return Dismissible(
      key: ValueKey('dismiss-$keyPrefix'),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        child: Icon(Icons.delete_outline_rounded, color: c.muted),
      ),
      child: AnimatedContainer(
        duration: context.reduceMotion
            ? Duration.zero
            : const Duration(milliseconds: 250),
        margin: const EdgeInsets.only(bottom: 6, right: 6),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: set.done
              ? gymAccent(context).withValues(alpha: .12)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(c.classic ? 16 : c.smallRadius),
        ),
        child: Row(
          children: [
            Semantics(
              button: true,
              label: set.warmup
                  ? 'Warm-up set, tap for working set'
                  : 'Set $number, tap to mark warm-up',
              excludeSemantics: true,
              child: InkWell(
                key: Key('${keyPrefix}_warmup'),
                borderRadius: BorderRadius.circular(12),
                onTap: () => onChanged((s) => s.copyWith(warmup: !s.warmup)),
                child: SizedBox(
                  width: 36,
                  height: 44,
                  child: Center(
                    child: Text(
                      set.warmup ? 'W' : '$number',
                      style: t.titleSmall?.copyWith(
                        color: set.warmup ? LifeColors.routines : c.muted,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  if (timed)
                    GymStepper(
                      keyPrefix: '${keyPrefix}_sec',
                      label: 'seconds',
                      suffix: 'sec',
                      value: (set.durationSec ?? 0).toDouble(),
                      step: 5,
                      max: 86400,
                      onChanged: (v) =>
                          onChanged((s) => s.copyWith(durationSec: v.round())),
                    )
                  else
                    GymStepper(
                      keyPrefix: '${keyPrefix}_reps',
                      label: 'reps',
                      value: (set.reps ?? 0).toDouble(),
                      max: 200,
                      onChanged: (v) =>
                          onChanged((s) => s.copyWith(reps: v.round())),
                    ),
                  if (weighted)
                    GymStepper(
                      keyPrefix: '${keyPrefix}_kg',
                      label: 'weight',
                      suffix: profile.units,
                      value: shown,
                      step: step,
                      decimals: 1,
                      max: profile.lb ? 2204 : 1000,
                      onChanged: (v) => onChanged(
                        (s) => s.copyWith(weightKg: toKg(v, profile)),
                      ),
                    ),
                ],
              ),
            ),
            if (est != null)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: Text(
                  showWeight(est, profile, unit: false),
                  key: Key('${keyPrefix}_e1rm'),
                  style: t.labelSmall?.copyWith(fontFeatures: tabular),
                ),
              ),
            Semantics(
              button: true,
              checked: set.done,
              label: set.done ? 'Set $number done' : 'Tick set $number',
              excludeSemantics: true,
              child: Pressable(
                scale: c.arcade ? 1 : .85,
                child: Builder(
                  builder: (context) => IconButton(
                    key: Key('${keyPrefix}_done'),
                    onPressed: () => onToggle(context),
                    iconSize: 30,
                    icon: Icon(
                      set.done
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: set.done ? gymInk(context) : c.muted,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RestPanel extends StatelessWidget {
  const _RestPanel({required this.timer});
  final RestTimer timer;
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: timer,
    builder: (context, _) {
      final reduce = context.reduceMotion;
      final child = !timer.active
          ? const SizedBox.shrink(key: ValueKey('no-rest'))
          : FrostedPanel(
              key: const ValueKey('rest'),
              radius: 24,
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Row(
                children: [
                  GymRing(
                    value: timer.total == 0 ? 0 : timer.left / timer.total,
                    color: gymColor,
                    size: 52,
                    stroke: 6,
                    child: Text(
                      '${timer.left}',
                      key: const Key('rest_left'),
                      style: Theme.of(
                        context,
                      ).textTheme.titleSmall?.copyWith(fontFeatures: tabular),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Rest',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      onPressed: () => timer.add(15),
                      child: const Text('+15 s'),
                    ),
                  ),
                  Flexible(
                    child: TextButton(
                      key: const Key('rest_skip'),
                      onPressed: timer.stop,
                      child: const Text('Skip'),
                    ),
                  ),
                ],
              ),
            );
      return AnimatedSwitcher(
        duration: reduce ? Duration.zero : Motion.enter,
        reverseDuration: reduce ? Duration.zero : Motion.exit,
        transitionBuilder: (c, a) => SlideTransition(
          position: Tween(
            begin: const Offset(0, 1),
            end: Offset.zero,
          ).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
          child: FadeTransition(opacity: a, child: c),
        ),
        child: child,
      );
    },
  );
}

class _PrBanner extends StatelessWidget {
  const _PrBanner({required this.text});
  final String? text;
  @override
  Widget build(BuildContext context) {
    final reduce = context.reduceMotion;
    final c = context.lc;
    final child = text == null
        ? const SizedBox.shrink(key: ValueKey('no-pr'))
        : Container(
            key: const Key('pr_banner'),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: !c.classic
                // Records use the hot accent: orange (Beast), yellow (Level Up).
                ? BoxDecoration(
                    color: c.hot,
                    borderRadius: BorderRadius.circular(c.smallRadius),
                    border: Border.fromBorderSide(c.fillEdge),
                    boxShadow: c.arcade ? LifeColors.pixelFrame() : null,
                  )
                : BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      colors: [Color(0xFFC6F135), Color(0xFF60A5FA)],
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: gymColor.withValues(alpha: c.dark ? .5 : .3),
                        blurRadius: 26,
                      ),
                    ],
                  ),
            child: Row(
              children: [
                const Icon(
                  Icons.emoji_events_rounded,
                  color: Color(0xFF07101F),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      text!,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: const Color(0xFF07101F),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
    return AnimatedSwitcher(
      duration: reduce ? Duration.zero : const Duration(milliseconds: 600),
      reverseDuration: reduce ? Duration.zero : Motion.exit,
      transitionBuilder: (c, a) => ScaleTransition(
        scale: Tween(
          begin: .6,
          end: 1.0,
        ).animate(CurvedAnimation(parent: a, curve: Curves.elasticOut)),
        child: FadeTransition(opacity: a, child: c),
      ),
      child: child,
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.gym,
    required this.session,
    required this.sessionId,
  });
  final GymController gym;
  final GymSession session;
  final String sessionId;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final p = gym.profile;
    final source = switch (session.kcalSource) {
      'watch' => 'from your watch',
      'hr' => 'from heart rate',
      'manual' => 'entered by you',
      _ =>
        p.weightKg == null
            ? 'estimate (add your weight for better numbers)'
            : 'estimate',
    };
    final prs = gym.celebrated.where((k) => k.startsWith('$sessionId/')).length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            session.quick ? 'Ten minutes. Done.' : 'Workout done',
            key: const Key('summary_title'),
            style: t.headlineMedium,
          ),
          const SizedBox(height: 6),
          Text('It counts. The day is ticked.', style: t.bodyMedium),
          const SizedBox(height: 16),
          StatGrid(
            minWidth: 120,
            children: [
              StatTile(
                label: 'Time',
                value: session.minutes == null
                    ? '—'
                    : '${session.minutes!.round()} min',
                icon: Icons.timer_outlined,
                color: gymColor,
              ),
              StatTile(
                label: 'Volume',
                value: showWeight(sessionVolume(session), p),
                icon: Icons.stacked_bar_chart_rounded,
                color: LifeColors.today,
              ),
              StatTile(
                key: const Key('summary_kcal'),
                label: 'Calories · $source',
                value: session.kcal == null ? '—' : '${session.kcal} kcal',
                icon: Icons.local_fire_department_outlined,
                color: LifeColors.ai,
              ),
              if (prs > 0)
                StatTile(
                  label: 'New bests',
                  value: '$prs',
                  icon: Icons.emoji_events_rounded,
                  color: LifeColors.workouts,
                ),
            ],
          ),
          FilledButton(
            key: const Key('summary_close'),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Nice'),
          ),
        ],
      ),
    );
  }
}

class _DetailsForm extends StatefulWidget {
  const _DetailsForm({required this.session});
  final GymSession session;
  @override
  State<_DetailsForm> createState() => _DetailsFormState();
}

class _DetailsFormState extends State<_DetailsForm> {
  late final _title = TextEditingController(text: widget.session.title);
  late final _note = TextEditingController(text: widget.session.note);
  late final _minutes = TextEditingController(
    text: widget.session.end == null
        ? ''
        : '${widget.session.minutes?.round() ?? ''}',
  );
  late final _kcal = TextEditingController(
    text: widget.session.kcal == null ? '' : '${widget.session.kcal}',
  );
  late String _type = widget.session.type;
  late String _date = widget.session.date;

  @override
  void dispose() {
    _title.dispose();
    _note.dispose();
    _minutes.dispose();
    _kcal.dispose();
    super.dispose();
  }

  void _save() {
    var s = widget.session.copyWith(
      title: _title.text.trim().isEmpty ? 'Workout' : _title.text.trim(),
      note: _note.text,
      type: _type,
      date: _date,
    );
    final mins = int.tryParse(_minutes.text.trim());
    if (mins != null && mins > 0 && s.end != null) {
      s = s.copyWith(
        startedAt: s.end!
            .subtract(Duration(minutes: mins))
            .toUtc()
            .toIso8601String(),
      );
    }
    final kcal = int.tryParse(_kcal.text.trim());
    if (kcal != null && kcal != widget.session.kcal) {
      s = s.copyWith(kcal: kcal.clamp(0, 5000), kcalSource: 'manual');
    }
    Navigator.of(context).pop(s);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Workout details', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        TextField(
          controller: _title,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Title'),
        ),
        DropdownButtonFormField<String>(
          initialValue: _type,
          decoration: const InputDecoration(labelText: 'Type'),
          items: [
            for (final t in sessionTypes)
              DropdownMenuItem(value: t, child: Text(t)),
          ],
          onChanged: (v) => setState(() => _type = v ?? _type),
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: () async {
            final d = await showDatePicker(
              context: context,
              initialDate: parseDate(_date),
              firstDate: DateTime(2015),
              lastDate: DateTime.now(),
            );
            if (d != null) setState(() => _date = dateKey(d));
          },
          icon: const Icon(Icons.event_rounded),
          label: Text(_date),
        ),
        if (widget.session.end != null) ...[
          const SizedBox(height: 10),
          TextField(
            controller: _minutes,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Length (minutes)'),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _kcal,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Calories (your own number)',
              helperText: 'Leave as is to keep the estimate.',
            ),
          ),
        ],
        const SizedBox(height: 10),
        TextField(
          controller: _note,
          maxLength: 2000,
          maxLines: 3,
          decoration: const InputDecoration(labelText: 'Note'),
        ),
        const SizedBox(height: 8),
        FilledButton(onPressed: _save, child: const Text('Save')),
      ],
    ),
  );
}

Future<String?> _askText(
  BuildContext context,
  String title,
  String initial,
  int max,
) async {
  final c = TextEditingController(text: initial);
  final r = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: c,
        autofocus: true,
        maxLength: max,
        onSubmitted: (v) => Navigator.pop(ctx, v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(ctx, c.text),
          child: const Text('Save'),
        ),
      ],
    ),
  );
  c.dispose();
  return r;
}
