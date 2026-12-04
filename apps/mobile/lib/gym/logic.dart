/// Gym rules that are not plain formulas: targets from the profile, food
/// safety lines (§6), streaks (§7.2), nudges, quick session, history.
library;

import 'data/models.dart';
import 'data/repos.dart';
import 'formulas.dart' as f;

// ---------------------------------------------------------------- copy (§6)

const lowIntakeLine =
    'You ate less than your body uses at rest today. Have a proper meal.';
const overTargetLine = "That's okay. Next meal, back to normal.";

/// Words the Gym copy never uses (checked by tests).
const bannedPhrases = [
  'cheat meal',
  'earn your food',
  'burn it off',
  'punish',
  'over budget',
  'failed',
];

const goalLabels = {
  'lose': 'Lose slowly',
  'maintain': 'Stay the same',
  'gain': 'Gain',
};

// ---------------------------------------------------------------- targets

class Targets {
  const Targets({this.bmr, this.tdee, this.kcal, this.proteinG, this.age});
  final double? bmr;
  final double? tdee;

  /// Daily calorie target (already floored, nearest 10).
  final int? kcal;
  final double? proteinG;
  final int? age;

  bool get complete => bmr != null;
}

Targets targetsFor(Profile p, {DateTime? now}) {
  final kg = p.weightKg;
  final age = p.birthYear == null ? null : f.age(p.birthYear!, now: now);
  final protein = kg == null ? null : f.proteinTarget(kg);
  if (kg == null || p.heightCm == null || age == null) {
    return Targets(proteinG: protein, age: age);
  }
  final bmr = f.bmr(kg: kg, cm: p.heightCm!, age: age, male: p.male);
  final tdee = f.tdee(bmr, p.activity);
  return Targets(
    bmr: bmr,
    tdee: tdee,
    kcal: f.calorieTarget(bmr: bmr, tdee: tdee, goal: p.goal, male: p.male),
    proteinG: protein,
    age: age,
  );
}

// ---------------------------------------------------------------- food

class Totals {
  const Totals({
    this.kcal = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    this.count = 0,
  });
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final int count;
}

Totals totalsOf(Iterable<Meal> meals) {
  var k = 0.0, p = 0.0, c = 0.0, fat = 0.0, n = 0;
  for (final m in meals) {
    k += m.kcal;
    p += m.proteinG;
    c += m.carbsG;
    fat += m.fatG;
    n++;
  }
  return Totals(kcal: k, proteinG: p, carbsG: c, fatG: fat, count: n);
}

/// §6: one calm line when a past day (or today after 21:00) has at least
/// one meal and eaten kcal below BMR. Never praise for low intake.
String? lowIntakeNote({
  required String date,
  required DateTime now,
  required Totals eaten,
  required double? bmr,
}) {
  if (bmr == null || eaten.count == 0 || eaten.kcal >= bmr) return null;
  final today = dateKey(now);
  final past = date.compareTo(today) < 0;
  final lateToday = date == today && now.hour >= 21;
  return past || lateToday ? lowIntakeLine : null;
}

/// §6: above target is fine; neutral words, never red.
String? overTargetNote({required Totals eaten, required int? target}) =>
    target != null && eaten.kcal > target ? overTargetLine : null;

// ---------------------------------------------------------------- calendar

DateTime mondayOf(DateTime d) {
  final day = DateTime(d.year, d.month, d.day);
  return day.subtract(Duration(days: day.weekday - DateTime.monday));
}

/// §7.2 Week streak: consecutive Mon–Sun weeks with at least
/// [perWeek] gym days. The current week counts once it reaches the goal,
/// and never breaks the streak while it is still running.
int weekStreak(Set<String> gymDays, int perWeek, DateTime today) {
  int daysIn(DateTime monday) {
    var n = 0;
    for (var i = 0; i < 7; i++) {
      final d = DateTime(monday.year, monday.month, monday.day + i);
      if (gymDays.contains(dateKey(d))) n++;
    }
    return n;
  }

  final goal = perWeek.clamp(1, 7);
  var week = mondayOf(today);
  var streak = 0;
  if (daysIn(week) >= goal) streak++;
  for (var i = 0; i < 520; i++) {
    week = DateTime(week.year, week.month, week.day - 7);
    if (daysIn(week) >= goal) {
      streak++;
    } else {
      break;
    }
  }
  return streak;
}

int gymDaysInMonth(Set<String> gymDays, DateTime month) {
  final prefix =
      '${month.year.toString().padLeft(4, '0')}-${month.month.toString().padLeft(2, '0')}-';
  return gymDays.where((d) => d.startsWith(prefix)).length;
}

/// Every date with a gym tick or a session.
Set<String> gymDates(GymRepos repos) => {
  for (final s in repos.sessions.all()) s.value.date,
  for (final d in repos.days.all())
    if (d.value.gym) d.id,
};

// ---------------------------------------------------------------- nudges

const _nudges = {
  'firm': [
    'No deals today. Clothes on. Ten minutes.',
    'Show up first. Decide later.',
    'Ten minutes. Start the timer.',
    'You said you would. Go.',
    'Shoes on. The rest follows.',
  ],
  'gentle': [
    'A short session still counts. Ten minutes is plenty.',
    'Be kind to yourself and move a little today.',
    'Any movement today is a win.',
    'Start small. You can stop after ten minutes.',
  ],
  'fun': [
    'Your muscles sent a calendar invite. Accept?',
    'Ten minutes of squats, then bragging rights.',
    'Plot twist: you go to the gym today.',
    'The weights miss you. Go say hi.',
  ],
};

const _doneLines = {
  'firm': 'Done today. That is how it is built.',
  'gentle': 'You showed up today. Well done.',
  'fun': 'Gym: done. Victory dance allowed.',
};

/// One line in the profile's tone; stays the same through the day.
String nudgeLine(String tone, DateTime now, {required bool doneToday}) {
  if (doneToday) return _doneLines[tone] ?? _doneLines['firm']!;
  final list = _nudges[tone] ?? _nudges['firm']!;
  final n = DateTime(
    now.year,
    now.month,
    now.day,
  ).difference(DateTime(2024)).inDays;
  return list[n % list.length];
}

// ---------------------------------------------------------------- sessions

/// §7.3 Quick session: squats, push-ups, plank.
const quickExerciseIds = ['Bodyweight_Squat', 'Pushups', 'Plank'];

GymSession quickSession(DateTime now) => GymSession(
  date: dateKey(now),
  title: 'Quick session',
  type: 'Strength',
  quick: true,
  startedAt: now.toUtc().toIso8601String(),
  entries: const [
    SessionEntry(
      exerciseId: 'Bodyweight_Squat',
      sets: [GymSet(reps: 15), GymSet(reps: 15)],
    ),
    SessionEntry(
      exerciseId: 'Pushups',
      sets: [GymSet(reps: 10), GymSet(reps: 10)],
    ),
    SessionEntry(
      exerciseId: 'Plank',
      sets: [GymSet(durationSec: 30), GymSet(durationSec: 30)],
    ),
  ],
);

GymSession fromTemplate(GymTemplate t, DateTime now) => GymSession(
  date: dateKey(now),
  title: t.name,
  startedAt: now.toUtc().toIso8601String(),
  entries: [
    for (final i in t.items)
      SessionEntry(
        exerciseId: i.exerciseId,
        sets: [
          for (var n = 0; n < i.sets; n++)
            GymSet(reps: i.reps, weightKg: i.weightKg),
        ],
      ),
  ],
);

f.SetLike setLike(GymSet s) => f.SetLike(
  reps: s.reps,
  weightKg: s.weightKg,
  warmup: s.warmup,
  done: s.done,
);

/// One past use of an exercise.
class ExerciseUse {
  const ExerciseUse(this.sessionId, this.session, this.sets);
  final String sessionId;
  final GymSession session;
  final List<GymSet> sets;
}

/// Every session that used [exerciseId], newest first.
List<ExerciseUse> historyOf(
  GymRepos repos,
  String exerciseId, {
  String? excludeSessionId,
}) => [
  for (final s in repos.sessionList())
    if (s.id != excludeSessionId)
      for (final e in s.value.entries)
        if (e.exerciseId == exerciseId) ExerciseUse(s.id, s.value, e.sets),
];

/// "Same as last time": the sets from the latest other session.
List<GymSet>? lastTimeSets(
  GymRepos repos,
  String exerciseId, {
  String? excludeSessionId,
}) {
  for (final u in historyOf(
    repos,
    exerciseId,
    excludeSessionId: excludeSessionId,
  )) {
    final done = u.sets.where((s) => s.done).toList();
    if (done.isNotEmpty) {
      return [for (final s in done) s.copyWith(done: false)];
    }
  }
  return null;
}

/// Sets that count as "earlier" for a PR check of set [index] of the
/// entry at [entryIndex] in [current]: every other session's sets (older
/// or on the same day) plus earlier sets in this session.
List<f.SetLike> earlierSetsFor(
  GymRepos repos,
  String sessionId,
  GymSession current,
  int entryIndex,
  int index,
) {
  final id = current.entries[entryIndex].exerciseId;
  final out = <f.SetLike>[];
  for (final u in historyOf(repos, id, excludeSessionId: sessionId)) {
    if (u.session.date.compareTo(current.date) > 0) continue;
    out.addAll(u.sets.map(setLike));
  }
  for (var e = 0; e < current.entries.length; e++) {
    final entry = current.entries[e];
    if (entry.exerciseId != id) continue;
    for (var i = 0; i < entry.sets.length; i++) {
      if (e < entryIndex || (e == entryIndex && i < index)) {
        out.add(setLike(entry.sets[i]));
      }
    }
  }
  return out;
}

double sessionVolume(GymSession s) =>
    f.volume([for (final e in s.entries) ...e.sets.map(setLike)]);

/// Fills kcal for a finished session (§5.9).
GymSession withCalories(
  GymSession s,
  Profile p, {
  double? watchKcal,
  DateTime? now,
}) {
  final minutes = s.minutes;
  if (minutes == null || minutes <= 0) return s;
  // Never overwrite the watch's or the user's own number.
  if ((s.kcalSource == 'manual' || s.kcalSource == 'watch') && s.kcal != null) {
    return s;
  }
  final age = p.birthYear == null ? null : f.age(p.birthYear!, now: now);
  final r = f.workoutKcal(
    type: s.type,
    minutes: minutes,
    avgHr: s.avgHr?.toDouble(),
    kg: p.weightKg,
    age: age,
    male: p.male,
    watchKcal: watchKcal,
  );
  return s.copyWith(kcal: r.rounded, kcalSource: r.source);
}

// ---------------------------------------------------------------- today

class Burned {
  const Burned({this.bmr, required this.active, required this.estimate});
  final double? bmr;
  final double active;

  /// True when steps / MET guesses were used instead of watch data.
  final bool estimate;
  double? get total =>
      bmr == null ? null : f.burnedToday(bmr: bmr!, active: active);
}

/// §5.11 calories burned on [date].
Burned burnedOn(GymRepos repos, String date, {DateTime? now}) {
  final p = repos.profile;
  final t = targetsFor(p, now: now);
  final h = repos.healthOn(date);
  final sessionKcal = [
    for (final s in repos.sessionsOn(date))
      if (s.value.kcal != null) s.value.kcal!,
  ];
  final active = f.activeKcal(
    watchActiveKcal: h?.activeKcal,
    steps: h?.steps ?? 0,
    kg: p.weightKg,
    sessionKcal: sessionKcal,
  );
  return Burned(bmr: t.bmr, active: active, estimate: h?.activeKcal == null);
}

int stepsOn(GymRepos repos, String date) => repos.healthOn(date)?.steps ?? 0;

/// Display weight in the user's units.
String showWeight(double? kg, Profile p, {bool unit = true}) {
  if (kg == null) return '—';
  final v = p.lb ? kg * f.kgToLb : kg;
  final r = f.round1(v);
  final s = r == r.roundToDouble()
      ? r.toStringAsFixed(0)
      : r.toStringAsFixed(1);
  return unit ? '$s ${p.units}' : s;
}

/// Converts what the user typed (their units) to kg.
double toKg(double v, Profile p) => f.round1(p.lb ? v / f.kgToLb : v);
