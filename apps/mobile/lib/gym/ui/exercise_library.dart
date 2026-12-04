import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/ui.dart';
import '../data/catalog.dart';
import '../data/models.dart';
import '../formulas.dart' as f;
import '../gym_controller.dart';
import '../logic.dart';
import 'widgets.dart';

/// Opens the library to pick one exercise; returns its id.
Future<String?> pickExercise(BuildContext context, GymController gym) =>
    Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => ExerciseLibraryScreen(gym: gym, pick: true),
      ),
    );

/// 876 exercises (free-exercise-db) + the user's own, with search and
/// muscle / equipment filters.
class ExerciseLibraryScreen extends StatefulWidget {
  const ExerciseLibraryScreen({
    super.key,
    required this.gym,
    this.pick = false,
  });
  final GymController gym;
  final bool pick;
  @override
  State<ExerciseLibraryScreen> createState() => _ExerciseLibraryScreenState();
}

class _ExerciseLibraryScreenState extends State<ExerciseLibraryScreen> {
  GymController get gym => widget.gym;
  String _query = '';
  String? _muscle;
  String? _equipment;
  bool _mine = false;

  List<Exercise> _filtered(GymCatalog cat) {
    final q = _query.trim().toLowerCase();
    final used = {
      for (final s in gym.repos.sessions.all())
        for (final e in s.value.entries) e.exerciseId,
    };
    final all = cat.allExercises(gym.repos).where((e) {
      if (_mine && !e.custom && !used.contains(e.id)) return false;
      if (_muscle != null &&
          !e.primaryMuscles.contains(_muscle) &&
          !e.secondaryMuscles.contains(_muscle)) {
        return false;
      }
      if (_equipment != null && e.equipment != _equipment) return false;
      if (q.isEmpty) return true;
      return e.name.toLowerCase().contains(q) ||
          e.primaryMuscles.any((m) => m.contains(q));
    }).toList();
    if (q.isNotEmpty) {
      all.sort((a, b) {
        final sa = a.name.toLowerCase().startsWith(q) ? 0 : 1;
        final sb = b.name.toLowerCase().startsWith(q) ? 0 : 1;
        return sa != sb ? sa - sb : a.name.compareTo(b.name);
      });
    }
    return all;
  }

  Future<void> _filter(
    String title,
    List<String> options,
    String? current,
    ValueChanged<String?> set,
  ) async {
    final r = await showGymSheet<String>(
      context,
      (ctx) => ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          Text(title, style: Theme.of(ctx).textTheme.titleLarge),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ChoiceChip(
                label: const Text('Any'),
                selected: current == null,
                onSelected: (_) => Navigator.pop(ctx, ''),
              ),
              for (final o in options)
                ChoiceChip(
                  label: Text(titleCase(o)),
                  selected: current == o,
                  onSelected: (_) => Navigator.pop(ctx, o),
                ),
            ],
          ),
        ],
      ),
    );
    if (r != null) setState(() => set(r.isEmpty ? null : r));
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: gym,
    builder: (context, _) {
      final cat = gym.catalog;
      final list = cat == null ? const <Exercise>[] : _filtered(cat);
      return Scaffold(
        appBar: AppBar(
          title: Text(widget.pick ? 'Add exercise' : 'Exercise library'),
        ),
        floatingActionButton: FloatingActionButton.extended(
          key: const Key('library_custom'),
          onPressed: () async {
            final id = await editCustomExercise(context, gym);
            if (id != null && widget.pick && context.mounted) {
              Navigator.of(context).pop(id);
            }
          },
          icon: const Icon(Icons.add_rounded),
          label: const Text('My own'),
        ),
        body: cat == null
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                    child: TextField(
                      key: const Key('library_search'),
                      onChanged: (v) => setState(() => _query = v),
                      decoration: const InputDecoration(
                        prefixIcon: Icon(Icons.search_rounded),
                        hintText: 'Search 870+ exercises',
                      ),
                    ),
                  ),
                  SizedBox(
                    height: 44,
                    child: ListView(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      children: [
                        FilterChip(
                          label: const Text('Mine'),
                          selected: _mine,
                          onSelected: (v) => setState(() => _mine = v),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('library_muscle'),
                          label: Text(
                            _muscle == null ? 'Muscle' : titleCase(_muscle!),
                          ),
                          selected: _muscle != null,
                          onSelected: (_) => _filter(
                            'Muscle',
                            cat.muscles,
                            _muscle,
                            (v) => _muscle = v,
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          key: const Key('library_equipment'),
                          label: Text(
                            _equipment == null
                                ? 'Equipment'
                                : titleCase(_equipment!),
                          ),
                          selected: _equipment != null,
                          onSelected: (_) => _filter(
                            'Equipment',
                            cat.equipment,
                            _equipment,
                            (v) => _equipment = v,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        '${list.length} exercises',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ),
                  ),
                  Expanded(
                    child: list.isEmpty
                        ? const Padding(
                            padding: EdgeInsets.all(20),
                            child: EmptyState(
                              title: 'Nothing matches.',
                              detail:
                                  'Try another word or make your own exercise.',
                              icon: Icons.search_off_rounded,
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                            itemCount: list.length,
                            itemBuilder: (context, i) => _ExerciseCard(
                              exercise: list[i],
                              onTap: () async {
                                final add = await showExerciseDetail(
                                  context,
                                  gym,
                                  list[i],
                                  pick: widget.pick,
                                );
                                if (add == true && context.mounted) {
                                  Navigator.of(context).pop(list[i].id);
                                }
                              },
                            ),
                          ),
                  ),
                ],
              ),
      );
    },
  );
}

class _ExerciseCard extends StatelessWidget {
  const _ExerciseCard({required this.exercise, required this.onTap});
  final Exercise exercise;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return LCard(
      key: Key('exercise_${exercise.id}'),
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(10),
      onTap: onTap,
      child: Row(
        children: [
          ExercisePicture(exercise: exercise, size: 72),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  exercise.name,
                  style: t.titleSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  [
                    ...exercise.primaryMuscles.map(titleCase),
                    if (exercise.equipment != null)
                      titleCase(exercise.equipment!),
                  ].join(' · '),
                  style: t.bodySmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (exercise.custom) ...[
                  const SizedBox(height: 4),
                  const GymPill('My own', color: gymColor),
                ],
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: context.lc.muted),
        ],
      ),
    );
  }
}

/// Both pictures, instructions and the user's history. Returns true when
/// "Add to workout" was tapped.
Future<bool?> showExerciseDetail(
  BuildContext context,
  GymController gym,
  Exercise ex, {
  bool pick = false,
}) => showGymSheet<bool>(
  context,
  (ctx) => _Detail(gym: gym, exercise: ex, pick: pick),
  full: true,
);

class _Detail extends StatefulWidget {
  const _Detail({
    required this.gym,
    required this.exercise,
    required this.pick,
  });
  final GymController gym;
  final Exercise exercise;
  final bool pick;
  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> {
  int _frame = 0;
  Timer? _loop;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Two-frame loop (start ↔ end position); still when motion is reduced.
    if (!context.reduceMotion &&
        _loop == null &&
        widget.exercise.images.length > 1) {
      _loop = Timer.periodic(const Duration(milliseconds: 1100), (_) {
        if (mounted) setState(() => _frame = 1 - _frame);
      });
    }
  }

  @override
  void dispose() {
    _loop?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.exercise;
    final gym = widget.gym;
    final t = Theme.of(context).textTheme;
    final p = gym.profile;
    final history = historyOf(gym.repos, ex.id).take(10).toList();
    final w = MediaQuery.sizeOf(context).width;
    return ListView(
      key: const Key('exercise_detail'),
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
      children: [
        Text(ex.name, style: t.headlineSmall),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final m in ex.primaryMuscles)
              GymPill(titleCase(m), color: gymColor),
            for (final m in ex.secondaryMuscles) GymPill(titleCase(m)),
            if (ex.equipment != null)
              GymPill(
                titleCase(ex.equipment!),
                icon: Icons.fitness_center_rounded,
              ),
            if (ex.level != null) GymPill(titleCase(ex.level!)),
          ],
        ),
        const SizedBox(height: 14),
        if (ex.images.isNotEmpty)
          Row(
            children: [
              for (var i = 0; i < ex.images.length.clamp(0, 2); i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Expanded(
                  child: AnimatedOpacity(
                    opacity:
                        context.reduceMotion ||
                            ex.images.length < 2 ||
                            _frame == i
                        ? 1
                        : .45,
                    duration: const Duration(milliseconds: 300),
                    child: ExercisePicture(
                      exercise: ex,
                      index: i,
                      size: (w - 50) / 2,
                      radius: 18,
                    ),
                  ),
                ),
              ],
            ],
          ),
        if (widget.pick) ...[
          const SizedBox(height: 14),
          FilledButton.icon(
            key: const Key('exercise_add'),
            onPressed: () => Navigator.pop(context, true),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Add to workout'),
          ),
        ],
        if (ex.instructions.isNotEmpty) ...[
          const SectionHeader('How to do it'),
          for (var i = 0; i < ex.instructions.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: 26,
                    child: Text(
                      '${i + 1}.',
                      style: t.titleSmall?.copyWith(color: gymInk(context)),
                    ),
                  ),
                  Expanded(
                    child: Text(ex.instructions[i], style: t.bodyMedium),
                  ),
                ],
              ),
            ),
        ],
        if (ex.notes.isNotEmpty) ...[
          const SectionHeader('Notes'),
          Text(ex.notes, style: t.bodyMedium),
        ],
        const SectionHeader('Your history'),
        if (history.isEmpty)
          Text('Not logged yet.', style: t.bodySmall)
        else
          for (final h in history)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                children: [
                  SizedBox(
                    width: 96,
                    child: Text(
                      niceDate(h.session.date, today: gym.today),
                      style: t.labelMedium,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      h.sets
                          .where((s) => s.done && !s.warmup)
                          .map(
                            (s) => s.durationSec != null && s.reps == null
                                ? '${s.durationSec}s'
                                : s.weightKg == null
                                ? '${s.reps ?? 0}'
                                : '${showWeight(s.weightKg, p, unit: false)}×${s.reps ?? 0}',
                          )
                          .join('  '),
                      style: t.bodySmall?.copyWith(fontFeatures: tabular),
                    ),
                  ),
                  Text(() {
                    final b = f.bestE1rm(h.sets.map(setLike));
                    return b == null
                        ? ''
                        : 'e1RM ${showWeight(b, p, unit: false)}';
                  }(), style: t.labelSmall),
                ],
              ),
            ),
        if (ex.custom) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () async {
              Navigator.pop(context);
              await editCustomExercise(context, gym, id: ex.id);
            },
            icon: const Icon(Icons.edit_rounded),
            label: const Text('Edit my exercise'),
          ),
        ],
      ],
    );
  }
}

/// Create or edit a user-made exercise; returns its id.
Future<String?> editCustomExercise(
  BuildContext context,
  GymController gym, {
  String? id,
}) async {
  final existing = id == null ? null : gym.repos.exercises.get(id);
  final r = await showGymSheet<CustomExercise>(
    context,
    (_) => _CustomForm(
      initial: existing,
      muscles: gym.catalog?.muscles ?? const [],
      equipment: gym.catalog?.equipment ?? const [],
    ),
  );
  if (r == null) return null;
  return gym.repos.exercises.save(r, id: id);
}

class _CustomForm extends StatefulWidget {
  const _CustomForm({
    this.initial,
    required this.muscles,
    required this.equipment,
  });
  final CustomExercise? initial;
  final List<String> muscles;
  final List<String> equipment;
  @override
  State<_CustomForm> createState() => _CustomFormState();
}

class _CustomFormState extends State<_CustomForm> {
  late final _name = TextEditingController(text: widget.initial?.name ?? '');
  late final _steps = TextEditingController(
    text: widget.initial?.instructions.join('\n') ?? '',
  );
  late final _notes = TextEditingController(text: widget.initial?.notes ?? '');
  late String _category = widget.initial?.category ?? 'strength';
  late String? _equipment = widget.initial?.equipment;
  late final Set<String> _primary = {...?widget.initial?.primaryMuscles};

  @override
  void dispose() {
    _name.dispose();
    _steps.dispose();
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.initial == null ? 'My own exercise' : 'Edit exercise',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 12),
        TextField(
          key: const Key('custom_name'),
          controller: _name,
          maxLength: 80,
          autofocus: widget.initial == null,
          decoration: const InputDecoration(labelText: 'Name'),
        ),
        DropdownButtonFormField<String>(
          initialValue: _category,
          decoration: const InputDecoration(labelText: 'Kind'),
          items: [
            for (final c in exerciseCategories)
              DropdownMenuItem(value: c, child: Text(titleCase(c))),
          ],
          onChanged: (v) => setState(() => _category = v ?? _category),
        ),
        const SizedBox(height: 10),
        DropdownButtonFormField<String?>(
          initialValue: _equipment,
          decoration: const InputDecoration(labelText: 'Equipment'),
          items: [
            const DropdownMenuItem(value: null, child: Text('None')),
            for (final e in widget.equipment)
              DropdownMenuItem(value: e, child: Text(titleCase(e))),
          ],
          onChanged: (v) => setState(() => _equipment = v),
        ),
        const SizedBox(height: 12),
        Text(
          'Main muscles (up to 6)',
          style: Theme.of(context).textTheme.labelMedium,
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final m in widget.muscles)
              FilterChip(
                label: Text(titleCase(m)),
                selected: _primary.contains(m),
                onSelected: (v) => setState(() {
                  if (v && _primary.length < 6) {
                    _primary.add(m);
                  } else {
                    _primary.remove(m);
                  }
                }),
              ),
          ],
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _steps,
          maxLines: 4,
          decoration: const InputDecoration(labelText: 'Steps (one per line)'),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _notes,
          maxLength: 1000,
          maxLines: 2,
          decoration: const InputDecoration(labelText: 'Notes'),
        ),
        FilledButton(
          key: const Key('custom_save'),
          onPressed: () {
            if (_name.text.trim().isEmpty) {
              snack(context, 'Give it a name.');
              return;
            }
            Navigator.pop(
              context,
              CustomExercise(
                name: _name.text.trim(),
                category: _category,
                equipment: _equipment,
                primaryMuscles: _primary.toList(),
                instructions: _steps.text
                    .split('\n')
                    .map((s) => s.trim())
                    .where((s) => s.isNotEmpty)
                    .toList(),
                notes: _notes.text,
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    ),
  );
}
