import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/ui.dart';
import '../data/models.dart';
import '../data/repos.dart';
import '../gym_controller.dart';
import '../logic.dart';
import 'exercise_library.dart';
import 'today_tab.dart' show openSession;
import 'watch_import_screen.dart';
import 'widgets.dart';

/// Gym → Workout: start (empty, quick, routine), routines, past sessions,
/// the exercise library and offline pictures.
class GymWorkoutTab extends StatelessWidget {
  const GymWorkoutTab({super.key, required this.gym});
  final GymController gym;

  Future<void> _start(
    BuildContext context, {
    GymTemplate? template,
    bool quick = false,
  }) async {
    final running = gym.repos.running;
    if (running != null) {
      await openSession(context, gym, running.id);
      return;
    }
    final id = await gym.startSession(template: template, quick: quick);
    if (context.mounted) await openSession(context, gym, id);
  }

  Future<void> _newTemplate(
    BuildContext context, {
    Entry<GymTemplate>? edit,
  }) async {
    final r = await showGymSheet<GymTemplate>(
      context,
      (_) => _TemplateForm(gym: gym, initial: edit?.value),
      full: true,
    );
    if (r != null) await gym.repos.templates.save(r, id: edit?.id);
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final repos = gym.repos;
    final running = repos.running;
    final templates = repos.templates.all()
      ..sort((a, b) => a.value.name.compareTo(b.value.name));
    final past = repos.sessionList().where((s) => !s.value.running).toList();
    final p = gym.profile;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (running != null)
          LCard(
            hero: true,
            onTap: () => openSession(context, gym, running.id),
            child: Row(
              children: [
                const IconTile(Icons.play_arrow_rounded, color: gymColor),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Continue: ${running.value.title}',
                    style: t.titleMedium,
                  ),
                ),
                const Icon(Icons.chevron_right_rounded),
              ],
            ),
          )
        else ...[
          FilledButton.icon(
            key: const Key('workout_start'),
            onPressed: () => _start(context),
            style: context.lc.classic
                ? FilledButton.styleFrom(
                    backgroundColor: gymColor,
                    foregroundColor: const Color(0xFF07101F),
                    minimumSize: const Size.fromHeight(56),
                  )
                : FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(context.lc.caps('Start a workout')),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('workout_quick'),
            onPressed: () => _start(context, quick: true),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            icon: const Icon(Icons.bolt_rounded),
            label: const Text('Quick session (10 min)'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            key: const Key('workout_watch'),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => WatchImportScreen(gym: gym)),
            ),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(50),
            ),
            icon: const Icon(Icons.watch_rounded),
            label: const Text('From my watch'),
          ),
        ],
        SectionHeader(
          'My routines',
          action: 'New',
          onAction: () => _newTemplate(context),
        ),
        if (templates.isEmpty)
          Text(
            'Save a workout as a routine (for example "Push day") to start it in one tap.',
            style: t.bodySmall,
          ),
        for (final tp in templates)
          LCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(16, 8, 4, 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(tp.value.name, style: t.titleSmall),
                      Text(
                        '${tp.value.items.length} exercises',
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Start ${tp.value.name}',
                  onPressed: () => _start(context, template: tp.value),
                  icon: Icon(
                    Icons.play_circle_fill_rounded,
                    color: gymInk(context),
                    size: 32,
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') {
                      await _newTemplate(context, edit: tp);
                    } else if (await confirm(
                      context,
                      title: 'Delete routine?',
                      body: tp.value.name,
                    )) {
                      await gym.repos.templates.delete(tp.id);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Edit')),
                    PopupMenuItem(value: 'delete', child: Text('Delete')),
                  ],
                ),
              ],
            ),
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('workout_library'),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => ExerciseLibraryScreen(gym: gym),
                  ),
                ),
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('Exercise library'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                key: const Key('workout_offline'),
                onPressed: () async {
                  snack(context, 'Saving pictures…');
                  final n = await gym.savePicturesOffline();
                  if (context.mounted) {
                    snack(
                      context,
                      n == 0
                          ? 'Log an exercise first, then save its pictures.'
                          : 'Saved $n pictures for offline use.',
                    );
                  }
                },
                icon: const Icon(Icons.download_for_offline_rounded),
                label: const Text('Save pictures'),
              ),
            ),
          ],
        ),
        const SectionHeader('Past workouts'),
        if (past.isEmpty)
          const EmptyState(
            title: 'Your workouts show up here.',
            detail: 'Start one above. Ten minutes counts.',
            icon: Icons.fitness_center_rounded,
          ),
        for (final s in past.take(60))
          LCard(
            key: Key('past_${s.id}'),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
            onTap: () => openSession(context, gym, s.id),
            child: Row(
              children: [
                IconTile(
                  s.value.quick
                      ? Icons.bolt_rounded
                      : Icons.fitness_center_rounded,
                  color: s.value.quick ? LifeColors.today : gymColor,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.value.title, style: t.titleSmall),
                      Text(
                        [
                          niceDate(s.value.date, today: gym.today),
                          '${s.value.doneSets} sets',
                          if (sessionVolume(s.value) > 0)
                            showWeight(sessionVolume(s.value), p),
                          if (s.value.kcal != null) '${s.value.kcal} kcal',
                        ].join(' · '),
                        style: t.bodySmall,
                      ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Delete workout',
                  onPressed: () async {
                    if (await confirm(
                      context,
                      title: 'Delete this workout?',
                      body: '${s.value.title}, ${s.value.date}',
                    )) {
                      await gym.deleteSession(s.id);
                    }
                  },
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    color: context.lc.muted,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TemplateForm extends StatefulWidget {
  const _TemplateForm({required this.gym, this.initial});
  final GymController gym;
  final GymTemplate? initial;
  @override
  State<_TemplateForm> createState() => _TemplateFormState();
}

class _TemplateFormState extends State<_TemplateForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final List<TemplateItem> _items = [...?widget.initial?.items];

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  String _exName(String id) =>
      widget.gym.catalog?.exercise(id, widget.gym.repos).name ??
      id.replaceAll('_', ' ');

  @override
  Widget build(BuildContext context) {
    final p = widget.gym.profile;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      children: [
        Text(
          widget.initial == null ? 'New routine' : 'Edit routine',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        TextField(
          key: const Key('template_name'),
          controller: _name,
          maxLength: 60,
          decoration: const InputDecoration(
            labelText: 'Name',
            hintText: 'Push day',
          ),
        ),
        for (var i = 0; i < _items.length; i++)
          LCard(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.fromLTRB(14, 10, 4, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _exName(_items[i].exerciseId),
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                    IconButton(
                      tooltip: 'Remove',
                      onPressed: () => setState(() => _items.removeAt(i)),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GymStepper(
                      label: 'sets',
                      value: _items[i].sets.toDouble(),
                      min: 1,
                      max: 10,
                      onChanged: (v) => setState(
                        () => _items[i] = TemplateItem(
                          exerciseId: _items[i].exerciseId,
                          sets: v.round(),
                          reps: _items[i].reps,
                          weightKg: _items[i].weightKg,
                        ),
                      ),
                    ),
                    GymStepper(
                      label: 'reps',
                      value: (_items[i].reps ?? 10).toDouble(),
                      min: 1,
                      max: 100,
                      onChanged: (v) => setState(
                        () => _items[i] = TemplateItem(
                          exerciseId: _items[i].exerciseId,
                          sets: _items[i].sets,
                          reps: v.round(),
                          weightKg: _items[i].weightKg,
                        ),
                      ),
                    ),
                    GymStepper(
                      label: 'weight',
                      suffix: p.units,
                      decimals: 1,
                      step: p.lb ? 5 : 2.5,
                      value: _items[i].weightKg == null
                          ? null
                          : double.parse(
                              showWeight(_items[i].weightKg, p, unit: false),
                            ),
                      onChanged: (v) => setState(
                        () => _items[i] = TemplateItem(
                          exerciseId: _items[i].exerciseId,
                          sets: _items[i].sets,
                          reps: _items[i].reps,
                          weightKg: toKg(v, p),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        OutlinedButton.icon(
          onPressed: _items.length >= 30
              ? null
              : () async {
                  final id = await pickExercise(context, widget.gym);
                  if (id != null) {
                    setState(
                      () => _items.add(TemplateItem(exerciseId: id, reps: 10)),
                    );
                  }
                },
          icon: const Icon(Icons.add_rounded),
          label: const Text('Add exercise'),
        ),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('template_save'),
          onPressed: () {
            if (_name.text.trim().isEmpty) {
              snack(context, 'Give the routine a name.');
              return;
            }
            Navigator.pop(
              context,
              GymTemplate(name: _name.text.trim(), items: _items),
            );
          },
          child: const Text('Save routine'),
        ),
      ],
    );
  }
}
