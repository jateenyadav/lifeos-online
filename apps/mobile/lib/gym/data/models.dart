/// Typed Gym records (docs/GYM.md §3). Every `toJson` writes exactly the
/// keys the server's schema allows (unknown keys are rejected there) and
/// clamps values into the allowed ranges.
library;

import 'dart:math' as math;

import '../formulas.dart' show round1;

/// Collections (`col`).
abstract final class Col {
  static const profile = 'profile';
  static const exercise = 'exercise';
  static const template = 'template';
  static const session = 'session';
  static const food = 'food';
  static const meal = 'meal';
  static const day = 'day';
  static const health = 'health';
  static const body = 'body';
  static const all = [
    profile,
    exercise,
    template,
    session,
    food,
    meal,
    day,
    health,
    body,
  ];
}

/// Sync state of a local record.
abstract final class Dirty {
  static const clean = 0;
  static const pending = 1;

  /// The server refused it (bad data). Not retried until edited again.
  static const rejected = 2;
}

/// The shared envelope `{col, id, updatedAt, deleted, data}` plus the local
/// `dirty` flag.
class GymRecord {
  const GymRecord({
    required this.col,
    required this.id,
    required this.updatedAt,
    this.deleted = false,
    this.data = const {},
    this.dirty = Dirty.clean,
  });
  final String col;
  final String id;
  final int updatedAt;
  final bool deleted;
  final Map<String, dynamic> data;
  final int dirty;

  String get key => '$col/$id';

  GymRecord copyWith({int? dirty}) => GymRecord(
    col: col,
    id: id,
    updatedAt: updatedAt,
    deleted: deleted,
    data: data,
    dirty: dirty ?? this.dirty,
  );

  Map<String, dynamic> toEnvelope() => {
    'col': col,
    'id': id,
    'updatedAt': updatedAt,
    'deleted': deleted,
    'data': deleted ? <String, dynamic>{} : data,
  };

  static GymRecord? fromEnvelope(Object? raw, {int dirty = Dirty.clean}) {
    if (raw is! Map) return null;
    final col = raw['col'];
    final id = raw['id'];
    final at = raw['updatedAt'];
    if (col is! String || id is! String || at is! num) return null;
    if (!Col.all.contains(col) || id.isEmpty) return null;
    final data = raw['data'];
    return GymRecord(
      col: col,
      id: id,
      updatedAt: at.toInt(),
      deleted: raw['deleted'] == true,
      data: data is Map ? Map<String, dynamic>.from(data) : const {},
      dirty: dirty,
    );
  }
}

// ---------------------------------------------------------------- helpers

String _str(Object? v, int max, [String fallback = '']) {
  final s = v is String ? v : fallback;
  return s.length > max ? s.substring(0, max) : s;
}

String? _strOrNull(Object? v, int max) {
  if (v is! String || v.isEmpty) return null;
  return v.length > max ? v.substring(0, max) : v;
}

int? _int(Object? v, int min, int max) {
  if (v is! num || v.isNaN) return null;
  return v.round().clamp(min, max);
}

double? _num(Object? v, num min, num max) {
  if (v is! num || v.isNaN) return null;
  return round1(v.clamp(min, max));
}

double _numOr(Object? v, num min, num max, double fallback) =>
    _num(v, min, max) ?? fallback;

T _oneOf<T>(Object? v, List<T> allowed, T fallback) =>
    allowed.contains(v) ? v as T : fallback;

List<String> _strings(Object? v, int maxItems, [int maxLen = 80]) {
  if (v is! List) return const [];
  return v
      .whereType<String>()
      .where((s) => s.isNotEmpty)
      .take(maxItems)
      .map((s) => s.length > maxLen ? s.substring(0, maxLen) : s)
      .toList();
}

/// `YYYY-MM-DD` for a local day.
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

DateTime parseDate(String key) {
  final p = key.split('-');
  if (p.length != 3) return DateTime(1970);
  return DateTime(
    int.tryParse(p[0]) ?? 1970,
    int.tryParse(p[1]) ?? 1,
    int.tryParse(p[2]) ?? 1,
  );
}

bool _isDate(Object? v) =>
    v is String && RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(v);

String _date(Object? v) => _isDate(v) ? v as String : dateKey(DateTime.now());

String? _iso(Object? v) =>
    v is String && DateTime.tryParse(v) != null ? v : null;

String hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

// ---------------------------------------------------------------- profile

class Profile {
  const Profile({
    this.sex,
    this.birthYear,
    this.heightCm,
    this.weightKg,
    this.activity = 'light',
    this.goal = 'maintain',
    this.stepGoal = 8000,
    this.gymDaysPerWeek = 4,
    this.units = 'kg',
    this.restSeconds = 90,
    this.nudge = 'firm',
  });
  final String? sex;
  final int? birthYear;
  final double? heightCm;
  final double? weightKg;
  final String activity;
  final String goal;
  final int stepGoal;
  final int gymDaysPerWeek;
  final String units;
  final int restSeconds;
  final String nudge;

  static const id = 'me';

  bool? get male => sex == null ? null : sex == 'male';
  bool get lb => units == 'lb';

  factory Profile.fromJson(Map<String, dynamic> j) {
    final now = DateTime.now().year;
    return Profile(
      sex: _oneOf<String?>(j['sex'], const ['male', 'female'], null),
      birthYear: _int(j['birthYear'], 1920, now - 10),
      heightCm: _num(j['heightCm'], 100, 250),
      weightKg: _num(j['weightKg'], 25, 300),
      activity: _oneOf(j['activity'], const [
        'low',
        'light',
        'moderate',
        'high',
      ], 'light'),
      goal: _oneOf(j['goal'], const ['maintain', 'lose', 'gain'], 'maintain'),
      stepGoal: _int(j['stepGoal'], 1000, 50000) ?? 8000,
      gymDaysPerWeek: _int(j['gymDaysPerWeek'], 1, 7) ?? 4,
      units: _oneOf(j['units'], const ['kg', 'lb'], 'kg'),
      restSeconds: _int(j['restSeconds'], 15, 600) ?? 90,
      nudge: _oneOf(j['nudge'], const ['firm', 'gentle', 'fun'], 'firm'),
    );
  }

  Map<String, dynamic> toJson() => Profile.fromJson({
    'sex': sex,
    'birthYear': birthYear,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'activity': activity,
    'goal': goal,
    'stepGoal': stepGoal,
    'gymDaysPerWeek': gymDaysPerWeek,
    'units': units,
    'restSeconds': restSeconds,
    'nudge': nudge,
  })._raw();

  Map<String, dynamic> _raw() => {
    'sex': sex,
    'birthYear': birthYear,
    'heightCm': heightCm,
    'weightKg': weightKg,
    'activity': activity,
    'goal': goal,
    'stepGoal': stepGoal,
    'gymDaysPerWeek': gymDaysPerWeek,
    'units': units,
    'restSeconds': restSeconds,
    'nudge': nudge,
  };

  Profile copyWith({
    Object? sex = _keep,
    Object? birthYear = _keep,
    Object? heightCm = _keep,
    Object? weightKg = _keep,
    String? activity,
    String? goal,
    int? stepGoal,
    int? gymDaysPerWeek,
    String? units,
    int? restSeconds,
    String? nudge,
  }) => Profile(
    sex: sex == _keep ? this.sex : sex as String?,
    birthYear: birthYear == _keep ? this.birthYear : birthYear as int?,
    heightCm: heightCm == _keep ? this.heightCm : heightCm as double?,
    weightKg: weightKg == _keep ? this.weightKg : weightKg as double?,
    activity: activity ?? this.activity,
    goal: goal ?? this.goal,
    stepGoal: stepGoal ?? this.stepGoal,
    gymDaysPerWeek: gymDaysPerWeek ?? this.gymDaysPerWeek,
    units: units ?? this.units,
    restSeconds: restSeconds ?? this.restSeconds,
    nudge: nudge ?? this.nudge,
  );
}

const _keep = Object();

// ---------------------------------------------------------------- exercise

const exerciseCategories = [
  'cardio',
  'olympic weightlifting',
  'plyometrics',
  'powerlifting',
  'strength',
  'stretching',
  'strongman',
];

/// A user-made exercise (`exercise` record).
class CustomExercise {
  const CustomExercise({
    required this.name,
    this.category = 'strength',
    this.equipment,
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.instructions = const [],
    this.notes = '',
  });
  final String name;
  final String category;
  final String? equipment;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final List<String> instructions;
  final String notes;

  factory CustomExercise.fromJson(Map<String, dynamic> j) => CustomExercise(
    name: _str(j['name'], 80, 'Exercise').trim().isEmpty
        ? 'Exercise'
        : _str(j['name'], 80, 'Exercise'),
    category: _oneOf(j['category'], exerciseCategories, 'strength'),
    equipment: _strOrNull(j['equipment'], 40),
    primaryMuscles: _strings(j['primaryMuscles'], 6, 40),
    secondaryMuscles: _strings(j['secondaryMuscles'], 6, 40),
    instructions: _strings(j['instructions'], 20, 300),
    notes: _str(j['notes'], 1000),
  );

  Map<String, dynamic> toJson() {
    final c = CustomExercise.fromJson({
      'name': name,
      'category': category,
      'equipment': equipment,
      'primaryMuscles': primaryMuscles,
      'secondaryMuscles': secondaryMuscles,
      'instructions': instructions,
      'notes': notes,
    });
    return {
      'name': c.name,
      'category': c.category,
      'equipment': c.equipment,
      'primaryMuscles': c.primaryMuscles,
      'secondaryMuscles': c.secondaryMuscles,
      'instructions': c.instructions,
      'notes': c.notes,
    };
  }
}

// ---------------------------------------------------------------- template

class TemplateItem {
  const TemplateItem({
    required this.exerciseId,
    this.sets = 3,
    this.reps,
    this.weightKg,
  });
  final String exerciseId;
  final int sets;
  final int? reps;
  final double? weightKg;

  factory TemplateItem.fromJson(Map<String, dynamic> j) => TemplateItem(
    exerciseId: _str(j['exerciseId'], 120),
    sets: _int(j['sets'], 1, 10) ?? 3,
    reps: _int(j['reps'], 1, 100),
    weightKg: _num(j['weightKg'], 0, 1000),
  );

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'sets': sets.clamp(1, 10),
    'reps': reps?.clamp(1, 100),
    'weightKg': weightKg == null ? null : round1(weightKg!.clamp(0, 1000)),
  };
}

class GymTemplate {
  const GymTemplate({required this.name, this.items = const []});
  final String name;
  final List<TemplateItem> items;

  factory GymTemplate.fromJson(Map<String, dynamic> j) => GymTemplate(
    name: _str(j['name'], 60, 'Routine'),
    items: [
      for (final i in (j['items'] as List? ?? const []).take(30))
        if (i is Map) TemplateItem.fromJson(Map<String, dynamic>.from(i)),
    ].where((i) => i.exerciseId.isNotEmpty).toList(),
  );

  Map<String, dynamic> toJson() => {
    'name': _str(name.trim().isEmpty ? 'Routine' : name, 60),
    'items': [for (final i in items.take(30)) i.toJson()],
  };
}

// ---------------------------------------------------------------- session

class GymSet {
  const GymSet({
    this.reps,
    this.weightKg,
    this.durationSec,
    this.distanceM,
    this.warmup = false,
    this.done = false,
  });
  final int? reps;
  final double? weightKg;
  final int? durationSec;
  final double? distanceM;
  final bool warmup;
  final bool done;

  factory GymSet.fromJson(Map<String, dynamic> j) => GymSet(
    reps: _int(j['reps'], 0, 200),
    weightKg: _num(j['weightKg'], 0, 1000),
    durationSec: _int(j['durationSec'], 0, 86400),
    distanceM: _num(j['distanceM'], 0, 200000),
    warmup: j['warmup'] == true,
    done: j['done'] == true,
  );

  Map<String, dynamic> toJson() => {
    'reps': reps?.clamp(0, 200),
    'weightKg': weightKg == null ? null : round1(weightKg!.clamp(0, 1000)),
    'durationSec': durationSec?.clamp(0, 86400),
    'distanceM': distanceM == null ? null : round1(distanceM!.clamp(0, 200000)),
    'warmup': warmup,
    'done': done,
  };

  GymSet copyWith({
    Object? reps = _keep,
    Object? weightKg = _keep,
    Object? durationSec = _keep,
    bool? warmup,
    bool? done,
  }) => GymSet(
    reps: reps == _keep ? this.reps : reps as int?,
    weightKg: weightKg == _keep ? this.weightKg : weightKg as double?,
    durationSec: durationSec == _keep ? this.durationSec : durationSec as int?,
    distanceM: distanceM,
    warmup: warmup ?? this.warmup,
    done: done ?? this.done,
  );
}

class SessionEntry {
  const SessionEntry({
    required this.exerciseId,
    this.note = '',
    this.sets = const [],
  });
  final String exerciseId;
  final String note;
  final List<GymSet> sets;

  factory SessionEntry.fromJson(Map<String, dynamic> j) => SessionEntry(
    exerciseId: _str(j['exerciseId'], 120),
    note: _str(j['note'], 500),
    sets: [
      for (final s in (j['sets'] as List? ?? const []).take(30))
        if (s is Map) GymSet.fromJson(Map<String, dynamic>.from(s)),
    ],
  );

  Map<String, dynamic> toJson() => {
    'exerciseId': exerciseId,
    'note': _str(note, 500),
    'sets': [for (final s in sets.take(30)) s.toJson()],
  };

  SessionEntry copyWith({String? note, List<GymSet>? sets}) => SessionEntry(
    exerciseId: exerciseId,
    note: note ?? this.note,
    sets: sets ?? this.sets,
  );
}

const sessionTypes = ['Strength', 'Cardio', 'Mobility', 'Other'];

class GymSession {
  const GymSession({
    required this.date,
    this.title = 'Workout',
    this.type = 'Strength',
    this.startedAt,
    this.endedAt,
    this.quick = false,
    this.note = '',
    this.entries = const [],
    this.avgHr,
    this.maxHr,
    this.kcal,
    this.kcalSource,
  });
  final String date;
  final String title;
  final String type;
  final String? startedAt;
  final String? endedAt;
  final bool quick;
  final String note;
  final List<SessionEntry> entries;
  final int? avgHr;
  final int? maxHr;
  final int? kcal;
  final String? kcalSource;

  factory GymSession.fromJson(Map<String, dynamic> j) => GymSession(
    date: _date(j['date']),
    title: _str(j['title'], 80, 'Workout').isEmpty
        ? 'Workout'
        : _str(j['title'], 80, 'Workout'),
    type: _oneOf(j['type'], sessionTypes, 'Strength'),
    startedAt: _iso(j['startedAt']),
    endedAt: _iso(j['endedAt']),
    quick: j['quick'] == true,
    note: _str(j['note'], 2000),
    entries: [
      for (final e in (j['entries'] as List? ?? const []).take(40))
        if (e is Map) SessionEntry.fromJson(Map<String, dynamic>.from(e)),
    ].where((e) => e.exerciseId.isNotEmpty).toList(),
    avgHr: _int(j['avgHr'], 30, 230),
    maxHr: _int(j['maxHr'], 30, 230),
    kcal: _int(j['kcal'], 0, 5000),
    kcalSource: _oneOf<String?>(j['kcalSource'], const [
      'hr',
      'met',
      'watch',
      'manual',
    ], null),
  );

  Map<String, dynamic> toJson() => {
    'date': date,
    'title': _str(title.trim().isEmpty ? 'Workout' : title, 80),
    'type': type,
    'startedAt': startedAt,
    'endedAt': endedAt,
    'quick': quick,
    'note': _str(note, 2000),
    'entries': [for (final e in entries.take(40)) e.toJson()],
    'avgHr': avgHr?.clamp(30, 230),
    'maxHr': maxHr?.clamp(30, 230),
    'kcal': kcal?.clamp(0, 5000),
    'kcalSource': kcalSource,
  };

  DateTime? get start =>
      startedAt == null ? null : DateTime.tryParse(startedAt!);
  DateTime? get end => endedAt == null ? null : DateTime.tryParse(endedAt!);

  /// Length in minutes (10 for a quick session without times).
  double? get minutes {
    final s = start, e = end;
    if (s != null && e != null && e.isAfter(s)) {
      return e.difference(s).inSeconds / 60;
    }
    return quick ? 10 : null;
  }

  bool get running => startedAt != null && endedAt == null;

  int get doneSets =>
      entries.fold(0, (a, e) => a + e.sets.where((s) => s.done).length);

  GymSession copyWith({
    String? date,
    String? title,
    String? type,
    Object? startedAt = _keep,
    Object? endedAt = _keep,
    bool? quick,
    String? note,
    List<SessionEntry>? entries,
    Object? avgHr = _keep,
    Object? maxHr = _keep,
    Object? kcal = _keep,
    Object? kcalSource = _keep,
  }) => GymSession(
    date: date ?? this.date,
    title: title ?? this.title,
    type: type ?? this.type,
    startedAt: startedAt == _keep ? this.startedAt : startedAt as String?,
    endedAt: endedAt == _keep ? this.endedAt : endedAt as String?,
    quick: quick ?? this.quick,
    note: note ?? this.note,
    entries: entries ?? this.entries,
    avgHr: avgHr == _keep ? this.avgHr : avgHr as int?,
    maxHr: maxHr == _keep ? this.maxHr : maxHr as int?,
    kcal: kcal == _keep ? this.kcal : kcal as int?,
    kcalSource: kcalSource == _keep ? this.kcalSource : kcalSource as String?,
  );
}

// ---------------------------------------------------------------- food

/// A food (built-in `in:...` from foods-in.json or a user `food` record).
class Food {
  const Food({
    required this.id,
    required this.name,
    required this.serving,
    this.grams,
    required this.kcal,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
    this.barcode,
    this.group,
    this.custom = false,
  });
  final String id;
  final String name;
  final String serving;
  final double? grams;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;
  final String? barcode;

  /// Built-in group ("Breads"); null for the user's own foods.
  final String? group;
  final bool custom;

  factory Food.fromJson(
    String id,
    Map<String, dynamic> j, {
    bool custom = true,
  }) => Food(
    id: id,
    name: _str(j['name'], 80, 'Food'),
    serving: _str(j['serving'], 40, '1 serving'),
    grams: _num(j['grams'], 0, 10000),
    kcal: _numOr(j['kcal'], 0, 5000, 0),
    proteinG: _numOr(j['proteinG'], 0, 500, 0),
    carbsG: _numOr(j['carbsG'], 0, 500, 0),
    fatG: _numOr(j['fatG'], 0, 500, 0),
    barcode: _strOrNull(j['barcode'], 32),
    group: custom ? null : _strOrNull(j['group'], 40),
    custom: custom,
  );

  /// Data of a user `food` record.
  Map<String, dynamic> toJson() => {
    'name': _str(name.trim().isEmpty ? 'Food' : name, 80),
    'serving': _str(serving.trim().isEmpty ? '1 serving' : serving, 40),
    'grams': grams == null ? null : round1(grams!.clamp(0, 10000)),
    'kcal': round1(kcal.clamp(0, 5000)),
    'proteinG': round1(proteinG.clamp(0, 500)),
    'carbsG': round1(carbsG.clamp(0, 500)),
    'fatG': round1(fatG.clamp(0, 500)),
    'barcode': barcode,
  };
}

const mealSlots = ['breakfast', 'lunch', 'snack', 'dinner'];
const mealSlotLabels = {
  'breakfast': 'Breakfast',
  'lunch': 'Lunch',
  'snack': 'Snacks',
  'dinner': 'Dinner',
};

/// The slot that fits the time of day.
String slotFor(DateTime t) => t.hour < 11
    ? 'breakfast'
    : t.hour < 16
    ? 'lunch'
    : t.hour < 19
    ? 'snack'
    : 'dinner';

class Meal {
  const Meal({
    required this.date,
    required this.time,
    required this.slot,
    required this.foodId,
    required this.name,
    this.qty = 1,
    this.kcal = 0,
    this.proteinG = 0,
    this.carbsG = 0,
    this.fatG = 0,
  });
  final String date;
  final String time;
  final String slot;
  final String foodId;
  final String name;
  final double qty;
  final double kcal;
  final double proteinG;
  final double carbsG;
  final double fatG;

  /// Totals for [qty] servings of [food], copied now so later edits to the
  /// food do not change history.
  factory Meal.of(
    Food food, {
    required String date,
    required String time,
    required String slot,
    double qty = 1,
  }) {
    final q = qty.clamp(0.25, 20).toDouble();
    return Meal(
      date: date,
      time: time,
      slot: slot,
      foodId: food.id,
      name: food.name,
      qty: q,
      kcal: round1(food.kcal * q),
      proteinG: round1(food.proteinG * q),
      carbsG: round1(food.carbsG * q),
      fatG: round1(food.fatG * q),
    );
  }

  /// Same food, new quantity (scales the copied totals).
  Meal withQty(double qty) {
    final q = qty.clamp(0.25, 20).toDouble();
    final f = this.qty == 0 ? 1 : q / this.qty;
    return Meal(
      date: date,
      time: time,
      slot: slot,
      foodId: foodId,
      name: name,
      qty: q,
      kcal: round1(kcal * f),
      proteinG: round1(proteinG * f),
      carbsG: round1(carbsG * f),
      fatG: round1(fatG * f),
    );
  }

  Meal moved({String? date, String? time, String? slot}) => Meal(
    date: date ?? this.date,
    time: time ?? this.time,
    slot: slot ?? this.slot,
    foodId: foodId,
    name: name,
    qty: qty,
    kcal: kcal,
    proteinG: proteinG,
    carbsG: carbsG,
    fatG: fatG,
  );

  factory Meal.fromJson(Map<String, dynamic> j) => Meal(
    date: _date(j['date']),
    time: j['time'] is String && RegExp(r'^\d{2}:\d{2}$').hasMatch(j['time'])
        ? j['time'] as String
        : '12:00',
    slot: _oneOf(j['slot'], mealSlots, 'snack'),
    foodId: _str(j['foodId'], 120),
    name: _str(j['name'], 80, 'Food'),
    qty: _numOr(j['qty'], 0.25, 20, 1),
    kcal: _numOr(j['kcal'], 0, 100000, 0),
    proteinG: _numOr(j['proteinG'], 0, 10000, 0),
    carbsG: _numOr(j['carbsG'], 0, 10000, 0),
    fatG: _numOr(j['fatG'], 0, 10000, 0),
  );

  Map<String, dynamic> toJson() => {
    'date': date,
    'time': time,
    'slot': slot,
    'foodId': foodId,
    'name': _str(name.trim().isEmpty ? 'Food' : name, 80),
    // qty is in quarter servings (0.25..20).
    'qty': ((qty.clamp(0.25, 20)) * 100).round() / 100,
    'kcal': round1(math.max(0, kcal)),
    'proteinG': round1(math.max(0, proteinG)),
    'carbsG': round1(math.max(0, carbsG)),
    'fatG': round1(math.max(0, fatG)),
  };
}

// ---------------------------------------------------------------- day

class GymDay {
  const GymDay({
    this.gym = false,
    this.food = false,
    this.steps = false,
    this.note = '',
  });
  final bool gym;
  final bool food;
  final bool steps;
  final String note;

  factory GymDay.fromJson(Map<String, dynamic> j) => GymDay(
    gym: j['gym'] == true,
    food: j['food'] == true,
    steps: j['steps'] == true,
    note: _str(j['note'], 2000),
  );

  Map<String, dynamic> toJson() => {
    'gym': gym,
    'food': food,
    'steps': steps,
    'note': _str(note, 2000),
  };

  GymDay copyWith({bool? gym, bool? food, bool? steps, String? note}) => GymDay(
    gym: gym ?? this.gym,
    food: food ?? this.food,
    steps: steps ?? this.steps,
    note: note ?? this.note,
  );
}

// ---------------------------------------------------------------- health

class HealthDay {
  const HealthDay({
    this.steps = 0,
    this.activeKcal,
    this.totalKcal,
    this.avgHr,
    this.restingHr,
    this.maxHr,
    this.distanceM,
    this.source = 'phone',
    required this.syncedAt,
  });
  final int steps;
  final int? activeKcal;
  final int? totalKcal;
  final int? avgHr;
  final int? restingHr;
  final int? maxHr;
  final int? distanceM;
  final String source;
  final String syncedAt;

  factory HealthDay.fromJson(Map<String, dynamic> j) => HealthDay(
    steps: _int(j['steps'], 0, 200000) ?? 0,
    activeKcal: _int(j['activeKcal'], 0, 20000),
    totalKcal: _int(j['totalKcal'], 0, 30000),
    avgHr: _int(j['avgHr'], 20, 250),
    restingHr: _int(j['restingHr'], 20, 250),
    maxHr: _int(j['maxHr'], 20, 250),
    distanceM: _int(j['distanceM'], 0, 1000000),
    source: _oneOf(j['source'], const [
      'health_connect',
      'phone',
      'manual',
    ], 'phone'),
    syncedAt: _iso(j['syncedAt']) ?? DateTime.now().toUtc().toIso8601String(),
  );

  Map<String, dynamic> toJson() => {
    'steps': steps.clamp(0, 200000),
    'activeKcal': activeKcal,
    'totalKcal': totalKcal,
    'avgHr': avgHr,
    'restingHr': restingHr,
    'maxHr': maxHr,
    'distanceM': distanceM,
    'source': source,
    'syncedAt': syncedAt,
  };

  /// Same numbers (ignores [syncedAt]); avoids rewriting unchanged days.
  bool sameAs(HealthDay o) =>
      steps == o.steps &&
      activeKcal == o.activeKcal &&
      totalKcal == o.totalKcal &&
      avgHr == o.avgHr &&
      restingHr == o.restingHr &&
      maxHr == o.maxHr &&
      distanceM == o.distanceM &&
      source == o.source;
}

// ---------------------------------------------------------------- body

class BodyEntry {
  const BodyEntry({required this.date, required this.weightKg, this.waistCm});
  final String date;
  final double weightKg;
  final double? waistCm;

  factory BodyEntry.fromJson(Map<String, dynamic> j) => BodyEntry(
    date: _date(j['date']),
    weightKg: _numOr(j['weightKg'], 25, 300, 70),
    waistCm: _num(j['waistCm'], 40, 200),
  );

  Map<String, dynamic> toJson() => {
    'date': date,
    'weightKg': round1(weightKg.clamp(25, 300)),
    'waistCm': waistCm == null ? null : round1(waistCm!.clamp(40, 200)),
  };
}
