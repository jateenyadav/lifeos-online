import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../../widgets/ui.dart';
import '../data/models.dart';
import '../gym_controller.dart';
import '../logic.dart';
import 'widgets.dart';

const _monthNames = [
  'January',
  'February',
  'March',
  'April',
  'May',
  'June',
  'July',
  'August',
  'September',
  'October',
  'November',
  'December',
];

/// Calendar: month grid with up to 3 dots (gym, steps, food), week streak
/// and gym days this month (§7.2). Missed days are just empty, never red.
class GymCalendarTab extends StatefulWidget {
  const GymCalendarTab({super.key, required this.gym});
  final GymController gym;
  @override
  State<GymCalendarTab> createState() => _GymCalendarTabState();
}

class _GymCalendarTabState extends State<GymCalendarTab> {
  DateTime? _month;
  GymController get gym => widget.gym;

  DateTime get month {
    final now = gym.clock();
    return _month ?? DateTime(now.year, now.month);
  }

  void _shift(int n) =>
      setState(() => _month = DateTime(month.year, month.month + n));

  bool _stepsDone(String date) {
    final r = gym.repos;
    return r.day(date).steps || stepsOn(r, date) >= r.profile.stepGoal;
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final c = context.lc;
    final repos = gym.repos;
    final now = gym.clock();
    final today = dateKey(now);
    final gymSet = gymDates(repos);
    final streak = weekStreak(gymSet, repos.profile.gymDaysPerWeek, now);
    final inMonth = gymDaysInMonth(gymSet, month);
    final first = DateTime(month.year, month.month);
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final lead = first.weekday - DateTime.monday;
    final cells = lead + daysInMonth;
    final rows = (cells / 7).ceil();
    final isThisMonth = month.year == now.year && month.month == now.month;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StatGrid(
          minWidth: 130,
          children: [
            StatTile(
              key: const Key('calendar_streak'),
              label:
                  'Week streak · ${repos.profile.gymDaysPerWeek}+ days a week',
              value: '$streak ${streak == 1 ? 'week' : 'weeks'}',
              icon: Icons.local_fire_department_rounded,
              color: gymAccent(context),
            ),
            StatTile(
              key: const Key('calendar_month_days'),
              label: 'Gym days in ${_monthNames[month.month - 1]}',
              value: '$inMonth',
              icon: Icons.fitness_center_rounded,
              color: context.lc.tone(LifeColors.today),
            ),
          ],
        ),
        LCard(
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 14),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    key: const Key('calendar_prev'),
                    tooltip: 'Previous month',
                    onPressed: () => _shift(-1),
                    icon: const Icon(Icons.chevron_left_rounded),
                  ),
                  Expanded(
                    child: Text(
                      '${_monthNames[month.month - 1]} ${month.year}',
                      key: const Key('calendar_title'),
                      textAlign: TextAlign.center,
                      style: t.titleMedium,
                    ),
                  ),
                  IconButton(
                    key: const Key('calendar_next'),
                    tooltip: 'Next month',
                    onPressed: isThisMonth ? null : () => _shift(1),
                    icon: const Icon(Icons.chevron_right_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Row(
                children: [
                  for (final d in const ['M', 'T', 'W', 'T', 'F', 'S', 'S'])
                    Expanded(
                      child: Text(
                        d,
                        textAlign: TextAlign.center,
                        style: t.labelSmall,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              for (var r = 0; r < rows; r++)
                Row(
                  children: [
                    for (var col = 0; col < 7; col++)
                      Expanded(
                        child: _cell(
                          r * 7 + col - lead + 1,
                          daysInMonth,
                          today,
                        ),
                      ),
                  ],
                ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 14,
                runSpacing: 6,
                alignment: WrapAlignment.center,
                children: [
                  _legend(gymAccent(context), 'Gym'),
                  _legend(context.lc.tone(LifeColors.today), 'Steps goal'),
                  _legend(context.lc.tone(LifeColors.money), 'Ate properly'),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.sticky_note_2_outlined,
                        size: 12,
                        color: c.muted,
                      ),
                      const SizedBox(width: 4),
                      Text('Note', style: t.labelSmall),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        Text(
          'A missed day is just a day. The streak counts weeks, so one off day never undoes your work.',
          textAlign: TextAlign.center,
          style: t.bodySmall,
        ),
      ],
    );
  }

  Widget _legend(Color color, String label) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      _Dot(color: color, on: true),
      const SizedBox(width: 4),
      Flexible(
        child: Text(label, style: Theme.of(context).textTheme.labelSmall),
      ),
    ],
  );

  Widget _cell(int day, int daysInMonth, String today) {
    if (day < 1 || day > daysInMonth) return const SizedBox(height: 52);
    final c = context.lc;
    final t = Theme.of(context).textTheme;
    final date = dateKey(DateTime(month.year, month.month, day));
    final repos = gym.repos;
    final g = repos.gymDone(date);
    final s = _stepsDone(date);
    final f = repos.day(date).food;
    final note = repos.day(date).note.trim().isNotEmpty;
    final isToday = date == today;
    final future = date.compareTo(today) > 0;
    final label = [
      niceDate(date),
      if (g) 'gym done',
      if (s) 'steps goal reached',
      if (f) 'ate properly',
      if (note) 'has a note',
    ].join(', ');
    return Semantics(
      button: !future,
      label: label,
      excludeSemantics: true,
      child: InkWell(
        key: Key('calendar_day_$date'),
        borderRadius: BorderRadius.circular(c.classic ? 14 : c.smallRadius),
        onTap: future ? null : () => _openDay(date),
        child: Container(
          height: 52,
          margin: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(c.classic ? 14 : c.smallRadius),
            color: g
                ? gymAccent(
                    context,
                  ).withValues(alpha: c.loudLight ? .4 : (c.dark ? .14 : .12))
                : null,
            border: isToday
                ? Border.all(color: gymInk(context), width: 2)
                : null,
          ),
          // Scales down instead of overflowing with very large text.
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '$day',
                      style: t.titleSmall?.copyWith(
                        color: future ? c.muted.withValues(alpha: .5) : c.text,
                        fontFeatures: tabular,
                      ),
                    ),
                    if (note) ...[
                      const SizedBox(width: 2),
                      Icon(
                        Icons.sticky_note_2_outlined,
                        size: 10,
                        color: c.muted,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _Dot(color: gymAccent(context), on: g),
                    const SizedBox(width: 3),
                    _Dot(color: context.lc.tone(LifeColors.today), on: s),
                    const SizedBox(width: 3),
                    _Dot(color: context.lc.tone(LifeColors.money), on: f),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openDay(String date) =>
      showGymSheet<void>(context, (_) => _DaySheet(gym: gym, date: date));
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color, required this.on});
  final Color color;
  final bool on;
  @override
  Widget build(BuildContext context) {
    final lc = context.lc;
    final col = !lc.classic
        ? lc.ink(color)
        : lc.dark
        ? color
        : Color.lerp(color, Colors.black, .3)!;
    return Container(
      width: 6,
      height: 6,
      decoration: BoxDecoration(
        // Level Up: square pixels.
        shape: context.lc.arcade ? BoxShape.rectangle : BoxShape.circle,
        color: on ? col : Colors.transparent,
        border: on
            ? null
            : Border.all(
                color: context.lc.arcade ? context.lc.muted : context.lc.border,
              ),
      ),
    );
  }
}

/// One day: sessions, meals, note and ticks.
class _DaySheet extends StatefulWidget {
  const _DaySheet({required this.gym, required this.date});
  final GymController gym;
  final String date;
  @override
  State<_DaySheet> createState() => _DaySheetState();
}

class _DaySheetState extends State<_DaySheet> {
  late final _note = TextEditingController(
    text: widget.gym.repos.day(widget.date).note,
  );

  @override
  void dispose() {
    // Sheet swiped away: keep what was typed.
    _saveNote();
    _note.dispose();
    super.dispose();
  }

  Future<void> _saveNote() async {
    final g = widget.gym;
    if (_note.text != g.repos.day(widget.date).note) {
      await g.setDayNote(widget.date, _note.text);
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.gym,
    builder: (context, _) {
      final gym = widget.gym;
      final repos = gym.repos;
      final date = widget.date;
      final t = Theme.of(context).textTheme;
      final day = repos.day(date);
      final sessions = repos.sessionsOn(date);
      final eaten = totalsOf(repos.mealsOn(date).map((m) => m.value));
      final steps = stepsOn(repos, date);
      final hasSession = sessions.isNotEmpty;
      return SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(niceDate(date, today: gym.today), style: t.headlineSmall),
            const SizedBox(height: 12),
            SwitchListTile(
              key: const Key('day_gym_tick'),
              contentPadding: EdgeInsets.zero,
              value: day.gym || hasSession,
              onChanged: hasSession ? null : (v) => gym.setGymTick(date, v),
              title: const Text('Trained today'),
              subtitle: Text(
                hasSession
                    ? 'Ticked by your session.'
                    : 'Tick it for training done somewhere else.',
              ),
            ),
            SwitchListTile(
              key: const Key('day_food_tick'),
              contentPadding: EdgeInsets.zero,
              value: day.food,
              onChanged: (v) => gym.setFoodTick(date, v),
              title: const Text('Ate properly'),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(
                  child: GymPill(
                    '${fmtInt(steps)} steps',
                    icon: Icons.directions_walk_rounded,
                    color: context.lc.tone(LifeColors.today),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: GymPill(
                    eaten.count == 0
                        ? 'No food logged'
                        : '${fmtInt(eaten.kcal)} kcal · ${fmtInt(eaten.proteinG)} g protein',
                    icon: Icons.restaurant_rounded,
                    color: context.lc.tone(LifeColors.money),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Text('Sessions', style: t.titleMedium),
            const SizedBox(height: 6),
            if (sessions.isEmpty)
              Text('No session logged.', style: t.bodySmall),
            for (final s in sessions)
              LCard(
                margin: const EdgeInsets.only(bottom: 8),
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    IconTile(
                      s.value.quick
                          ? Icons.bolt_rounded
                          : Icons.fitness_center_rounded,
                      color: gymAccent(context),
                      size: 36,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(s.value.title, style: t.titleSmall),
                          Text(
                            [
                              '${s.value.entries.length} exercise${s.value.entries.length == 1 ? '' : 's'}',
                              if (s.value.minutes != null)
                                '${s.value.minutes!.round()} min',
                              if (s.value.kcal != null) '${s.value.kcal} kcal',
                            ].join(' · '),
                            style: t.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 10),
            TextField(
              key: const Key('day_note'),
              controller: _note,
              minLines: 2,
              maxLines: 5,
              maxLength: 2000,
              decoration: const InputDecoration(
                labelText: 'Note for the day',
                hintText: 'How did it feel?',
              ),
              onEditingComplete: _saveNote,
              onTapOutside: (_) => _saveNote(),
            ),
            const SizedBox(height: 8),
            FilledButton(
              key: const Key('day_note_save'),
              onPressed: () async {
                await _saveNote();
                if (context.mounted) Navigator.pop(context);
              },
              child: const Text('Done'),
            ),
          ],
        ),
      );
    },
  );
}
