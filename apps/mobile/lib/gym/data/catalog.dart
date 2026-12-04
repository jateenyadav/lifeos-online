import 'dart:convert';

import 'package:flutter/services.dart';

import 'models.dart';
import 'repos.dart';

/// One exercise: from the free-exercise-db dataset or user-made.
class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    this.category = 'strength',
    this.equipment,
    this.level,
    this.primaryMuscles = const [],
    this.secondaryMuscles = const [],
    this.instructions = const [],
    this.images = const [],
    this.notes = '',
    this.custom = false,
  });
  final String id;
  final String name;
  final String category;
  final String? equipment;
  final String? level;
  final List<String> primaryMuscles;
  final List<String> secondaryMuscles;
  final List<String> instructions;

  /// Full picture URLs (start and end position).
  final List<String> images;
  final String notes;
  final bool custom;

  factory Exercise.fromDataset(Map<String, dynamic> j, String imageBase) =>
      Exercise(
        id: j['id'] as String,
        name: j['name'] as String? ?? j['id'] as String,
        category: j['category'] as String? ?? 'strength',
        equipment: j['equipment'] as String?,
        level: j['level'] as String?,
        primaryMuscles: List<String>.from(j['primaryMuscles'] as List? ?? []),
        secondaryMuscles: List<String>.from(
          j['secondaryMuscles'] as List? ?? [],
        ),
        instructions: List<String>.from(j['instructions'] as List? ?? []),
        images: [
          for (final i in (j['images'] as List? ?? const [])) '$imageBase$i',
        ],
      );

  factory Exercise.custom(String id, CustomExercise c) => Exercise(
    id: id,
    name: c.name,
    category: c.category,
    equipment: c.equipment,
    primaryMuscles: c.primaryMuscles,
    secondaryMuscles: c.secondaryMuscles,
    instructions: c.instructions,
    notes: c.notes,
    custom: true,
  );

  /// Weight-free movements (push-ups, plank) log reps or time only.
  bool get bodyOnly => equipment == 'body only' || equipment == null;
  bool get timed =>
      category == 'stretching' ||
      category == 'cardio' ||
      name.toLowerCase().contains('plank');
}

/// The built-in exercise and food lists (assets/gym, docs/GYM.md §2).
class GymCatalog {
  GymCatalog({
    required this.imageBase,
    required this.exercises,
    required this.foods,
  }) : _byId = {for (final e in exercises) e.id: e};

  final String imageBase;
  final List<Exercise> exercises;
  final List<Food> foods;
  final Map<String, Exercise> _byId;
  late final Map<String, Food> _foodById = {for (final f in foods) f.id: f};

  static const exercisesAsset = 'assets/gym/exercises.json';
  static const foodsAsset = 'assets/gym/foods-in.json';

  static Future<GymCatalog> load([AssetBundle? bundle]) async {
    final b = bundle ?? rootBundle;
    return GymCatalog.fromJson(
      jsonDecode(await b.loadString(exercisesAsset)) as Map<String, dynamic>,
      jsonDecode(await b.loadString(foodsAsset)) as Map<String, dynamic>,
    );
  }

  factory GymCatalog.fromJson(
    Map<String, dynamic> exercisesJson,
    Map<String, dynamic> foodsJson,
  ) {
    final base = exercisesJson['imageBase'] as String? ?? '';
    return GymCatalog(
      imageBase: base,
      exercises: [
        for (final e in exercisesJson['exercises'] as List? ?? const [])
          Exercise.fromDataset(Map<String, dynamic>.from(e as Map), base),
      ],
      foods: [
        for (final f in foodsJson['foods'] as List? ?? const [])
          Food.fromJson(
            (f as Map)['id'] as String,
            Map<String, dynamic>.from(f),
            custom: false,
          ),
      ],
    );
  }

  /// Built-in or the user's own exercise (unknown ids get a plain card).
  Exercise exercise(String id, GymRepos repos) {
    final built = _byId[id];
    if (built != null) return built;
    final c = repos.exercises.get(id);
    if (c != null) return Exercise.custom(id, c);
    return Exercise(id: id, name: id.replaceAll('_', ' '));
  }

  /// Built-in list + user's exercises, user's first.
  List<Exercise> allExercises(GymRepos repos) => [
    for (final e in repos.exercises.all()) Exercise.custom(e.id, e.value),
    ...exercises,
  ];

  Food? food(String id, GymRepos repos) => _foodById[id] ?? repos.foods.get(id);

  List<Food> allFoods(GymRepos repos) => [
    for (final f in repos.foods.all()) f.value,
    ...foods,
  ];

  List<String> get muscles =>
      {for (final e in exercises) ...e.primaryMuscles}.toList()..sort();

  List<String> get equipment => {
    for (final e in exercises)
      if (e.equipment != null) e.equipment!,
  }.toList()..sort();
}
