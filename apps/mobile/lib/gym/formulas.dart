/// Gym formulas, exactly as docs/GYM.md §5. The website uses the same ones;
/// the test vectors in test/gym/formulas_test.dart must pass in both apps.
library;

import 'dart:math' as math;

const kgToLb = 2.20462;

/// Rounds to one decimal (for display and stored weights).
double round1(num v) => (v * 10).round() / 10;

/// §5.1 Estimated 1-rep max (Epley). Null outside 1..12 reps.
double? e1rm(num? weightKg, int? reps) {
  if (weightKg == null || reps == null || reps < 1 || reps > 12) return null;
  if (reps == 1) return weightKg.toDouble();
  return weightKg * (1 + reps / 30);
}

/// One set as the formulas see it.
class SetLike {
  const SetLike({
    this.reps,
    this.weightKg,
    this.warmup = false,
    this.done = true,
  });
  final int? reps;
  final double? weightKg;
  final bool warmup;
  final bool done;

  /// Counts for volume, e1RM and PRs.
  bool get working => done && !warmup;
}

/// §5.2 Volume: sum of weight × reps over done, non-warm-up sets.
double volume(Iterable<SetLike> sets) {
  var total = 0.0;
  for (final s in sets) {
    if (!s.working) continue;
    total += (s.weightKg ?? 0) * (s.reps ?? 0);
  }
  return total;
}

/// Best e1RM over working sets (null when none has an estimate).
double? bestE1rm(Iterable<SetLike> sets) {
  double? best;
  for (final s in sets) {
    if (!s.working) continue;
    final v = e1rm(s.weightKg, s.reps);
    if (v != null && (best == null || v > best)) best = v;
  }
  return best;
}

/// §5.3 Personal best. [earlier] are all earlier sets of the same exercise.
/// A working set is a PR when its e1RM beats every earlier e1RM, or (no
/// estimate, e.g. 15 reps) its weight beats the heaviest earlier weight for
/// that rep count. The very first time an exercise is logged is not a PR
/// (nothing to beat yet).
bool isPersonalBest(SetLike candidate, Iterable<SetLike> earlier) {
  if (!candidate.working || (candidate.weightKg ?? 0) <= 0) return false;
  final working = earlier.where((s) => s.working).toList();
  if (working.isEmpty) return false;
  final v = e1rm(candidate.weightKg, candidate.reps);
  if (v != null) {
    final prev = bestE1rm(working);
    return prev == null || v > prev + 1e-9;
  }
  final same = working.where((s) => s.reps == candidate.reps).toList();
  if (same.isEmpty) return false;
  final heaviest = same.map((s) => s.weightKg ?? 0).reduce(math.max);
  return candidate.weightKg! > heaviest + 1e-9;
}

/// §5.4 Age.
int age(int birthYear, {DateTime? now}) =>
    (now ?? DateTime.now()).year - birthYear;

/// §5.5 BMR (Mifflin-St Jeor). Sex not set ([male] null) uses the
/// midpoint constant −78.
double bmr({
  required double kg,
  required double cm,
  required int age,
  required bool? male,
}) => 10 * kg + 6.25 * cm - 5 * age + (male == null ? -78 : (male ? 5 : -161));

const activityFactors = {
  'low': 1.2,
  'light': 1.375,
  'moderate': 1.55,
  'high': 1.725,
};

/// §5.6 Daily energy estimate.
double tdee(double bmr, String activity) =>
    bmr * (activityFactors[activity] ?? activityFactors['light']!);

/// The lowest daily target ever offered (§5.7 floor before rounding).
double calorieFloor({required double bmr, required bool? male}) =>
    math.max(bmr, male == false ? 1200 : 1500);

/// §5.7 Calorie target: goal adjustment, then floor, then nearest 10.
/// [male] null = unknown sex (floor 1500).
int calorieTarget({
  required double bmr,
  required double tdee,
  required String goal,
  required bool? male,
}) {
  final raw = switch (goal) {
    'gain' => tdee + 300,
    'lose' => tdee - math.min(500, 0.2 * tdee),
    _ => tdee,
  };
  final floored = math.max(raw, calorieFloor(bmr: bmr, male: male));
  return ((floored / 10).round() * 10);
}

/// §5.8 Protein target in grams (1.6 g/kg) and the shown range.
double proteinTarget(double kg) => 1.6 * kg;
(double, double) proteinRange(double kg) => (1.2 * kg, 2.0 * kg);

/// §5.9 Keytel heart-rate calories (kcal per minute, never below 0).
double keytelPerMinute({
  required double hr,
  required double kg,
  required int age,
  required bool male,
}) {
  final v = male
      ? (-55.0969 + 0.6309 * hr + 0.1988 * kg + 0.2017 * age) / 4.184
      : (-20.4022 + 0.4472 * hr - 0.1263 * kg + 0.074 * age) / 4.184;
  return math.max(0, v);
}

const metByType = {
  'Strength': 3.5,
  'Cardio': 7.0,
  'Mobility': 2.5,
  'Other': 3.5,
};

/// Weight used when the profile has none (shown as an "estimate").
const defaultKg = 70.0;

class WorkoutKcal {
  const WorkoutKcal(this.kcal, this.source, {this.estimate = false});
  final double kcal;

  /// 'hr' | 'met' | 'watch'.
  final String source;

  /// True when the weight was unknown (70 kg used).
  final bool estimate;
  int get rounded => kcal.round().clamp(0, 5000);
}

/// §5.9 Workout calories. [watchKcal] (an overlapping watch exercise
/// session from Health Connect) wins when present.
WorkoutKcal workoutKcal({
  required String type,
  required double minutes,
  double? avgHr,
  double? kg,
  int? age,
  bool? male,
  double? watchKcal,
}) {
  if (watchKcal != null && watchKcal > 0) {
    return WorkoutKcal(watchKcal, 'watch');
  }
  if (avgHr != null &&
      avgHr >= 90 &&
      male != null &&
      kg != null &&
      age != null) {
    return WorkoutKcal(
      keytelPerMinute(hr: avgHr, kg: kg, age: age, male: male) * minutes,
      'hr',
    );
  }
  final met = metByType[type] ?? metByType['Other']!;
  return WorkoutKcal(
    met * (kg ?? defaultKg) * minutes / 60,
    'met',
    estimate: kg == null,
  );
}

/// §5.10 Steps calories (only when the watch gave no active calories).
double stepsKcal(int steps, double kg) => steps * kg * 0.0005;

/// §5.11 Active calories today: watch active kcal if present, else steps
/// calories + today's session kcal.
double activeKcal({
  int? watchActiveKcal,
  required int steps,
  double? kg,
  required Iterable<int> sessionKcal,
}) {
  if (watchActiveKcal != null) return watchActiveKcal.toDouble();
  return stepsKcal(steps, kg ?? defaultKg) +
      sessionKcal.fold<int>(0, (a, b) => a + b);
}

/// §5.11 Calories burned today = BMR + active.
double burnedToday({required double bmr, required double active}) =>
    bmr + active;
