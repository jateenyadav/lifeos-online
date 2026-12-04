import 'data/models.dart';
import 'data/repos.dart';

/// XP and levels (docs/design/LOOKS.md §3). XP is computed from the gym
/// records every time: never stored or synced, never goes down, and nothing
/// is taken away for a missed day. It is never tied to calories, weight or
/// eating less (docs/GYM.md §6).
class XpLevel {
  const XpLevel(this.xp);

  /// Total XP.
  final int xp;

  /// Level, from 1.
  int get level {
    var l = 1;
    while (xpToReach(l + 1) <= xp) {
      l++;
    }
    return l;
  }

  /// XP earned inside the current level.
  int get into => xp - xpToReach(level);

  /// XP the current level spans (to the next level).
  int get span => xpToReach(level + 1) - xpToReach(level);

  /// 0..1 progress to the next level.
  double get progress => span == 0 ? 0 : into / span;

  String get title => titleFor(level);

  @override
  String toString() => 'XpLevel($xp xp, level $level, $into/$span)';
}

/// Total XP needed to reach [level]: 50 × L × (L − 1).
int xpToReach(int level) => level <= 1 ? 0 : 50 * level * (level - 1);

String titleFor(int level) => level >= 15
    ? 'Legend'
    : level >= 10
    ? 'Beast'
    : level >= 6
    ? 'Grinder'
    : level >= 3
    ? 'Lifter'
    : 'Rookie';

/// XP for one calendar day.
int xpForDay({
  required bool finishedSession,
  required bool gymTick,
  required bool stepsGoal,
  required bool ateProperly,
  required bool note,
}) =>
    (finishedSession
        ? 100
        : gymTick
        ? 50
        : 0) +
    (stepsGoal ? 40 : 0) +
    (ateProperly ? 30 : 0) +
    (note ? 10 : 0);

/// XP from every day in the gym records.
XpLevel xpOf(GymRepos repos) {
  final goal = repos.profile.stepGoal;
  final finished = <String>{
    for (final s in repos.sessions.all())
      if (!s.value.running) s.value.date,
  };
  final days = {for (final d in repos.days.all()) d.id: d.value};
  final health = {for (final h in repos.health.all()) h.id: h.value};
  final dates = {...finished, ...days.keys, ...health.keys};
  var total = 0;
  for (final date in dates) {
    final day = days[date] ?? const GymDay();
    final steps = health[date]?.steps ?? 0;
    total += xpForDay(
      finishedSession: finished.contains(date),
      gymTick: day.gym,
      stepsGoal: day.steps || (goal > 0 && steps >= goal),
      ateProperly: day.food,
      note: day.note.trim().isNotEmpty,
    );
  }
  return XpLevel(total);
}

/// Beast Mode "DAY N": day 1 is the day of the first gym record (today when
/// there is none yet).
int dayNumber(GymRepos repos, DateTime now) {
  String? first;
  void see(String d) {
    if (d.length == 10 && (first == null || d.compareTo(first!) < 0)) {
      first = d;
    }
  }

  for (final s in repos.sessions.all()) {
    see(s.value.date);
  }
  for (final d in repos.days.all()) {
    see(d.id);
  }
  for (final h in repos.health.all()) {
    see(h.id);
  }
  for (final m in repos.meals.all()) {
    see(m.value.date);
  }
  for (final b in repos.body.all()) {
    see(b.value.date);
  }
  if (first == null) return 1;
  final d = parseDate(first!);
  // UTC midnights, so a daylight-saving change never loses a day.
  final today = DateTime.utc(now.year, now.month, now.day);
  final start = DateTime.utc(d.year, d.month, d.day);
  final n = today.difference(start).inDays + 1;
  return n < 1 ? 1 : n;
}
