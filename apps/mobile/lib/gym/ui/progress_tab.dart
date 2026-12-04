import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/ui.dart';
import '../data/models.dart';
import '../data/repos.dart';
import '../formulas.dart' as f;
import '../gym_controller.dart';
import '../logic.dart';
import 'widgets.dart';

/// Progress (§7.4): strength per exercise, weekly volume, sessions per
/// week, steps, eaten vs burned, and an optional, collapsed Body section.
class GymProgressTab extends StatefulWidget {
  const GymProgressTab({super.key, required this.gym});
  final GymController gym;
  @override
  State<GymProgressTab> createState() => _GymProgressTabState();
}

class _GymProgressTabState extends State<GymProgressTab> {
  String? _exercise;
  GymController get gym => widget.gym;

  Duration get _anim =>
      context.reduceMotion ? Duration.zero : const Duration(milliseconds: 400);

  double _unit(double kg) => gym.profile.lb ? kg * f.kgToLb : kg;

  /// Exercises with at least one done working set, most used first.
  List<String> _loggedExercises() {
    final counts = <String, int>{};
    for (final s in gym.repos.sessions.all()) {
      for (final e in s.value.entries) {
        if (e.sets.any((x) => x.done && !x.warmup)) {
          counts[e.exerciseId] = (counts[e.exerciseId] ?? 0) + 1;
        }
      }
    }
    return counts.keys.toList()
      ..sort((a, b) => counts[b]!.compareTo(counts[a]!));
  }

  String _name(String id) =>
      gym.catalog?.exercise(id, gym.repos).name ?? id.replaceAll('_', ' ');

  DateTime get _now => gym.clock();

  List<DateTime> _weeks(int n) {
    final monday = mondayOf(_now);
    return [
      for (var i = n - 1; i >= 0; i--)
        DateTime(monday.year, monday.month, monday.day - 7 * i),
    ];
  }

  bool _inWeek(String date, DateTime monday) {
    final end = DateTime(monday.year, monday.month, monday.day + 7);
    final d = parseDate(date);
    return !d.isBefore(monday) && d.isBefore(end);
  }

  static String _short(DateTime d) => '${d.day}/${d.month}';

  @override
  Widget build(BuildContext context) {
    final repos = gym.repos;
    final logged = _loggedExercises();
    if (_exercise == null || !logged.contains(_exercise)) {
      _exercise = logged.isEmpty ? null : logged.first;
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _strength(logged),
        _weekly(repos),
        _steps(repos),
        _energy(repos),
        _Body(gym: gym, anim: _anim),
      ],
    );
  }

  // ------------------------------------------------------------ strength

  Widget _strength(List<String> logged) {
    final t = Theme.of(context).textTheme;
    final c = context.lc;
    if (logged.isEmpty) {
      return const EmptyState(
        title: 'Your strength chart starts with one set.',
        detail: 'Log a workout and tick a set. Best lifts show up here.',
        icon: Icons.show_chart_rounded,
      );
    }
    final id = _exercise!;
    final uses = historyOf(gym.repos, id).reversed.toList()
      ..sort((a, b) => a.session.date.compareTo(b.session.date));
    final e1 = <FlSpot>[];
    final best = <FlSpot>[];
    final labels = <String>[];
    for (final u in uses) {
      final sets = u.sets.map(setLike).toList();
      final working = sets.where((s) => s.working).toList();
      if (working.isEmpty) continue;
      final x = labels.length.toDouble();
      labels.add(_short(parseDate(u.session.date)));
      final e = f.bestE1rm(working);
      if (e != null) e1.add(FlSpot(x, f.round1(_unit(e))));
      final w = working.map((s) => s.weightKg ?? 0).reduce(math.max);
      best.add(FlSpot(x, f.round1(_unit(w))));
    }
    final allE1 = e1.map((s) => s.y);
    final topE1 = allE1.isEmpty ? null : allE1.reduce(math.max);
    final topW = best.isEmpty ? null : best.map((s) => s.y).reduce(math.max);
    final unit = gym.profile.units;
    // Second line: a colour apart from the Gym accent in every look.
    final second = c.arcade ? LifeColors.pixelYellow : c.info;
    return LCard(
      key: const Key('progress_strength'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle('Strength', icon: Icons.trending_up_rounded),
          DropdownButton<String>(
            key: const Key('progress_exercise'),
            value: id,
            isExpanded: true,
            underline: const SizedBox.shrink(),
            items: [
              for (final e in logged)
                DropdownMenuItem(
                  value: e,
                  child: Text(_name(e), overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => setState(() => _exercise = v),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              GymPill(
                'Est. 1-rep max ${topE1 == null ? '—' : '${fmt1(topE1)} $unit'}',
                color: gymAccent(context),
              ),
              GymPill(
                'Best weight ${topW == null ? '—' : '${fmt1(topW)} $unit'}',
                color: second,
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (labels.length < 2)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Log this exercise once more to see a line.',
                style: t.bodySmall,
              ),
            )
          else
            SizedBox(
              height: 180,
              child: LineChart(
                duration: _anim,
                LineChartData(
                  gridData: const FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                  titlesData: _titles(labels),
                  lineBarsData: [
                    _line(e1, gymAccent(context)),
                    _line(best, second),
                  ],
                ),
              ),
            ),
          if (labels.length >= 2)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Line: estimated 1-rep max (warm-ups never count). Second line: heaviest weight.',
                style: t.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  LineChartBarData _line(List<FlSpot> spots, Color color) => LineChartBarData(
    spots: spots,
    // Loud looks in light mode: the darker ink, so the line reads on white.
    color: context.lc.ink(color),
    isCurved: true,
    preventCurveOverShooting: true,
    barWidth: 3,
    dotData: FlDotData(show: spots.length < 12),
  );

  FlTitlesData _titles(List<String> labels, {bool left = true}) {
    final every = math.max(1, (labels.length / 5).ceil());
    return FlTitlesData(
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      leftTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: left,
          reservedSize: 40,
          getTitlesWidget: (v, meta) => Text(
            v >= 1000 ? '${fmt1(v / 1000)}k' : fmt1(v),
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ),
      ),
      bottomTitles: AxisTitles(
        sideTitles: SideTitles(
          showTitles: true,
          interval: 1,
          getTitlesWidget: (v, _) {
            final i = v.round();
            if (i < 0 || i >= labels.length || i % every != 0) {
              return const SizedBox.shrink();
            }
            return Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                labels[i],
                style: Theme.of(context).textTheme.labelSmall,
              ),
            );
          },
        ),
      ),
    );
  }

  BarChartGroupData _bar(int x, List<(double, Color)> rods) =>
      BarChartGroupData(
        x: x,
        barsSpace: 3,
        barRods: [
          for (final r in rods)
            BarChartRodData(
              toY: r.$1,
              color: r.$2,
              width: rods.length > 1 ? 8 : 14,
              borderRadius: BorderRadius.circular(4),
              // Loud looks in light mode: fills keep a black edge (§1b).
              borderSide: context.lc.loudLight
                  ? const BorderSide(color: Color(0xFF0B0B0B), width: 1.5)
                  : null,
            ),
        ],
      );

  // ------------------------------------------------------------ weekly

  Widget _weekly(GymRepos repos) {
    final t = Theme.of(context).textTheme;
    final weeks = _weeks(8);
    final sessions = repos.sessions.all();
    final volume = <double>[];
    final count = <int>[];
    for (final w in weeks) {
      final inWeek = sessions.where((s) => _inWeek(s.value.date, w)).toList();
      volume.add(inWeek.fold(0.0, (a, s) => a + sessionVolume(s.value)));
      count.add(inWeek.length);
    }
    final labels = [for (final w in weeks) _short(w)];
    final goal = repos.profile.gymDaysPerWeek.toDouble();
    if (count.every((n) => n == 0)) {
      return const EmptyState(
        title: 'Weekly totals appear after your first session.',
        detail: 'Even a 10-minute quick session counts.',
        icon: Icons.bar_chart_rounded,
      );
    }
    return LCard(
      key: const Key('progress_weekly'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle('Sessions per week', icon: Icons.event_available_rounded),
          SizedBox(
            height: 150,
            child: BarChart(
              duration: _anim,
              BarChartData(
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: _titles(labels),
                maxY: math.max(goal, count.reduce(math.max).toDouble()) + 1,
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    HorizontalLine(
                      y: goal,
                      color: context.lc.muted,
                      strokeWidth: 1,
                      dashArray: const [4, 4],
                    ),
                  ],
                ),
                barGroups: [
                  for (var i = 0; i < count.length; i++)
                    _bar(i, [(count[i].toDouble(), gymAccent(context))]),
                ],
              ),
            ),
          ),
          Text(
            'Dashed line: your goal of ${goal.round()} a week.',
            style: t.bodySmall,
          ),
          const SizedBox(height: 18),
          CardTitle(
            'Weekly volume (${repos.profile.units})',
            icon: Icons.stacked_bar_chart_rounded,
          ),
          SizedBox(
            height: 150,
            child: BarChart(
              duration: _anim,
              BarChartData(
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: _titles(labels),
                barGroups: [
                  for (var i = 0; i < volume.length; i++)
                    _bar(i, [(f.round1(_unit(volume[i])), context.lc.info)]),
                ],
              ),
            ),
          ),
          Text(
            'Weight × reps of ticked, non-warm-up sets.',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ steps

  Widget _steps(GymRepos repos) {
    final t = Theme.of(context).textTheme;
    final now = _now;
    final days = [
      for (var i = 13; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final steps = [for (final d in days) stepsOn(repos, dateKey(d)).toDouble()];
    final goal = repos.profile.stepGoal.toDouble();
    if (steps.every((s) => s == 0)) {
      return const EmptyState(
        title: 'No steps yet.',
        detail:
            'Connect your watch or allow the phone step counter in Gym settings.',
        icon: Icons.directions_walk_rounded,
      );
    }
    final avg = steps.reduce((a, b) => a + b) / steps.length;
    return LCard(
      key: const Key('progress_steps'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle(
            'Steps per day',
            icon: Icons.directions_walk_rounded,
            trailing: GymPill(
              'avg ${fmtInt(avg)}',
              color: context.lc.tone(LifeColors.today),
            ),
          ),
          SizedBox(
            height: 150,
            child: BarChart(
              duration: _anim,
              BarChartData(
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: _titles([for (final d in days) _short(d)]),
                maxY: math.max(goal, steps.reduce(math.max)) * 1.1,
                extraLinesData: ExtraLinesData(
                  horizontalLines: [
                    HorizontalLine(
                      y: goal,
                      color: context.lc.muted,
                      strokeWidth: 1,
                      dashArray: const [4, 4],
                    ),
                  ],
                ),
                barGroups: [
                  for (var i = 0; i < steps.length; i++)
                    _bar(i, [(steps[i], context.lc.tone(LifeColors.today))]),
                ],
              ),
            ),
          ),
          Text(
            'Dashed line: your goal of ${fmtInt(goal)} steps.',
            style: t.bodySmall,
          ),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ energy

  Widget _energy(GymRepos repos) {
    final t = Theme.of(context).textTheme;
    final c = context.lc;
    final now = _now;
    final days = [
      for (var i = 6; i >= 0; i--) DateTime(now.year, now.month, now.day - i),
    ];
    final eaten = <double>[];
    final burned = <double>[];
    for (final d in days) {
      final key = dateKey(d);
      eaten.add(totalsOf(repos.mealsOn(key).map((m) => m.value)).kcal);
      final b = burnedOn(repos, key, now: now);
      burned.add(b.total ?? b.active);
    }
    final complete = gym.targets.complete;
    if (eaten.every((v) => v == 0) && burned.every((v) => v == 0)) {
      return const SizedBox.shrink();
    }
    return LCard(
      key: const Key('progress_energy'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CardTitle('Eaten and used', icon: Icons.local_dining_rounded),
          SizedBox(
            height: 160,
            child: BarChart(
              duration: _anim,
              BarChartData(
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: _titles([for (final d in days) _short(d)]),
                barGroups: [
                  for (var i = 0; i < days.length; i++)
                    _bar(i, [
                      (eaten[i], context.lc.tone(LifeColors.money)),
                      (burned[i], gymAccent(context)),
                    ]),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            children: [
              GymPill('Eaten', color: context.lc.tone(LifeColors.money)),
              GymPill(
                complete ? 'Used (body + moving)' : 'Moving only',
                color: gymAccent(context),
              ),
            ],
          ),
          if (!complete)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Add your details in Gym settings to include what your body uses at rest.',
                style: t.bodySmall?.copyWith(color: c.muted),
              ),
            ),
        ],
      ),
    );
  }
}

/// Optional body weight, collapsed by default. No reminders; the chart
/// shows the 7-day average, not single weigh-ins (§6).
class _Body extends StatefulWidget {
  const _Body({required this.gym, required this.anim});
  final GymController gym;
  final Duration anim;
  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  final _weight = TextEditingController();
  final _waist = TextEditingController();

  @override
  void dispose() {
    _weight.dispose();
    _waist.dispose();
    super.dispose();
  }

  /// 7-day average weight (kg) ending on each entry's date.
  static List<(String, double)> average(List<Entry<BodyEntry>> entries) {
    final out = <(String, double)>[];
    for (final e in entries) {
      final end = parseDate(e.value.date);
      final start = end.subtract(const Duration(days: 6));
      final window = entries
          .where((o) {
            final d = parseDate(o.value.date);
            return !d.isBefore(start) && !d.isAfter(end);
          })
          .map((o) => o.value.weightKg);
      out.add((e.value.date, window.reduce((a, b) => a + b) / window.length));
    }
    return out;
  }

  Future<void> _add() async {
    final gym = widget.gym;
    final p = gym.profile;
    final w = double.tryParse(_weight.text.trim().replaceAll(',', '.'));
    final waist = double.tryParse(_waist.text.trim().replaceAll(',', '.'));
    if (w == null) {
      snack(context, 'Enter a weight.');
      return;
    }
    final kg = toKg(w, p);
    if (kg < 25 || kg > 300) {
      snack(context, 'That weight looks off. Check the units in settings.');
      return;
    }
    final date = gym.today;
    // One entry per day: replace today's if there is one.
    final existing = gym.repos.bodyList().where((e) => e.value.date == date);
    await gym.repos.body.save(
      BodyEntry(
        date: date,
        weightKg: kg,
        waistCm: waist == null || waist < 40 || waist > 200 ? null : waist,
      ),
      id: existing.isEmpty ? null : existing.first.id,
    );
    _weight.clear();
    _waist.clear();
    if (mounted) FocusScope.of(context).unfocus();
  }

  @override
  Widget build(BuildContext context) {
    final gym = widget.gym;
    final t = Theme.of(context).textTheme;
    final p = gym.profile;
    final entries = gym.repos.bodyList();
    final avg = average(entries);
    return LCard(
      key: const Key('progress_body'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: const Key('progress_body_tile'),
          initiallyExpanded: false,
          leading: IconTile(
            Icons.monitor_weight_outlined,
            color: gymAccent(context),
            size: 32,
          ),
          title: const Text('Body (optional)'),
          subtitle: Text(
            avg.isEmpty
                ? 'Weight is optional. Weekly is plenty.'
                : '7-day average ${showWeight(avg.last.$2, p)}',
            style: t.bodySmall,
          ),
          childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
          children: [
            Row(
              children: [
                Expanded(
                  child: TextField(
                    key: const Key('body_weight'),
                    controller: _weight,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Weight',
                      suffixText: p.units,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    key: const Key('body_waist'),
                    controller: _waist,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Waist (optional)',
                      suffixText: 'cm',
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                IconButton.filledTonal(
                  key: const Key('body_add'),
                  tooltip: 'Save',
                  onPressed: _add,
                  icon: const Icon(Icons.check_rounded),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (avg.length >= 2)
              SizedBox(
                height: 150,
                child: LineChart(
                  duration: widget.anim,
                  LineChartData(
                    gridData: const FlGridData(show: false),
                    borderData: FlBorderData(show: false),
                    titlesData: const FlTitlesData(
                      rightTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 40,
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: [
                          for (var i = 0; i < avg.length; i++)
                            FlSpot(
                              i.toDouble(),
                              f.round1(p.lb ? avg[i].$2 * f.kgToLb : avg[i].$2),
                            ),
                        ],
                        isCurved: true,
                        preventCurveOverShooting: true,
                        color: gymAccent(context),
                        barWidth: 3,
                        dotData: const FlDotData(show: false),
                      ),
                    ],
                  ),
                ),
              ),
            for (final e in entries.reversed.take(8))
              ListTile(
                dense: true,
                contentPadding: EdgeInsets.zero,
                title: Text(showWeight(e.value.weightKg, p)),
                subtitle: Text(
                  '${niceDate(e.value.date, today: gym.today)}${e.value.waistCm == null ? '' : ' · waist ${fmt1(e.value.waistCm!)} cm'}',
                ),
                trailing: IconButton(
                  tooltip: 'Delete entry',
                  onPressed: () => gym.repos.body.delete(e.id),
                  icon: const Icon(Icons.delete_outline_rounded),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
