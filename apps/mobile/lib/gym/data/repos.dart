import 'gym_store.dart';
import 'models.dart';

/// A typed record with its id and change time.
class Entry<T> {
  const Entry(this.id, this.value, this.updatedAt);
  final String id;
  final T value;
  final int updatedAt;
}

/// Typed access to one collection of the [GymStore].
class Repo<T> {
  Repo(this.store, this.col, this._from, this._to);
  final GymStore store;
  final String col;
  final T Function(String id, Map<String, dynamic> data) _from;
  final Map<String, dynamic> Function(T value) _to;

  T? get(String id) {
    final r = store.record(col, id);
    if (r == null || r.deleted) return null;
    return _from(id, r.data);
  }

  List<Entry<T>> all() => [
    for (final r in store.live(col))
      Entry(r.id, _from(r.id, r.data), r.updatedAt),
  ];

  /// Saves [value]; a new UUID v4 id is made when [id] is null.
  Future<String> save(T value, {String? id}) async {
    final key = id ?? newUuid();
    await store.put(col, key, _to(value));
    return key;
  }

  Future<void> delete(String id) => store.remove(col, id);
}

/// One repo per collection (docs/GYM.md §3).
class GymRepos {
  GymRepos(this.store)
    : profiles = Repo(
        store,
        Col.profile,
        (_, d) => Profile.fromJson(d),
        (v) => v.toJson(),
      ),
      exercises = Repo(
        store,
        Col.exercise,
        (_, d) => CustomExercise.fromJson(d),
        (v) => v.toJson(),
      ),
      templates = Repo(
        store,
        Col.template,
        (_, d) => GymTemplate.fromJson(d),
        (v) => v.toJson(),
      ),
      sessions = Repo(
        store,
        Col.session,
        (_, d) => GymSession.fromJson(d),
        (v) => v.toJson(),
      ),
      foods = Repo(
        store,
        Col.food,
        (id, d) => Food.fromJson(id, d),
        (v) => v.toJson(),
      ),
      meals = Repo(
        store,
        Col.meal,
        (_, d) => Meal.fromJson(d),
        (v) => v.toJson(),
      ),
      days = Repo(
        store,
        Col.day,
        (_, d) => GymDay.fromJson(d),
        (v) => v.toJson(),
      ),
      health = Repo(
        store,
        Col.health,
        (_, d) => HealthDay.fromJson(d),
        (v) => v.toJson(),
      ),
      body = Repo(
        store,
        Col.body,
        (_, d) => BodyEntry.fromJson(d),
        (v) => v.toJson(),
      );

  final GymStore store;
  final Repo<Profile> profiles;
  final Repo<CustomExercise> exercises;
  final Repo<GymTemplate> templates;
  final Repo<GymSession> sessions;
  final Repo<Food> foods;
  final Repo<Meal> meals;
  final Repo<GymDay> days;
  final Repo<HealthDay> health;
  final Repo<BodyEntry> body;

  Profile get profile => profiles.get(Profile.id) ?? const Profile();
  Future<void> saveProfile(Profile p) => profiles.save(p, id: Profile.id);

  GymDay day(String date) => days.get(date) ?? const GymDay();
  Future<void> saveDay(String date, GymDay d) => days.save(d, id: date);

  HealthDay? healthOn(String date) => health.get(date);

  /// Sessions, newest first.
  List<Entry<GymSession>> sessionList() => sessions.all()
    ..sort((a, b) {
      final d = b.value.date.compareTo(a.value.date);
      if (d != 0) return d;
      return (b.value.startedAt ?? '').compareTo(a.value.startedAt ?? '');
    });

  List<Entry<GymSession>> sessionsOn(String date) =>
      sessionList().where((s) => s.value.date == date).toList();

  List<Entry<Meal>> mealsOn(String date) =>
      meals.all().where((m) => m.value.date == date).toList()
        ..sort((a, b) => a.value.time.compareTo(b.value.time));

  /// A gym day: ticked by hand or any session that day (§3.7).
  bool gymDone(String date) =>
      day(date).gym || sessions.all().any((s) => s.value.date == date);

  /// The session started but not finished.
  Entry<GymSession>? get running {
    for (final s in sessionList()) {
      if (s.value.running) return s;
    }
    return null;
  }

  List<Entry<BodyEntry>> bodyList() =>
      body.all()..sort((a, b) => a.value.date.compareTo(b.value.date));
}
