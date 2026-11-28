part of 'store.dart';

class GymExercise {
  const GymExercise(
    this.id,
    this.title,
    this.weekday,
    this.sets,
    this.reps, {
    this.active = true,
  });

  final int id;
  final String title;
  final int weekday;
  final int sets;
  final int reps;
  final bool active;
}

class GymResult {
  const GymResult(
    this.id,
    this.exerciseId,
    this.day,
    this.weightGrams,
    this.reps,
  );

  final int id;
  final int exerciseId;
  final DateTime day;
  final int weightGrams;
  final List<int> reps;
}

class Outfit {
  const Outfit(this.id, this.title, this.occasion, this.caption);

  final int id;
  final String title;
  final String occasion;
  final String caption;
}

extension PersonalStore on TempusDatabase {
  Future<void> createPersonalTables() async {
    await customStatement(
      'CREATE TABLE gym_exercises (id INTEGER PRIMARY KEY, title TEXT NOT NULL, '
      'weekday INTEGER NOT NULL CHECK (weekday BETWEEN 1 AND 7), sets INTEGER NOT NULL, '
      'reps INTEGER NOT NULL, active INTEGER NOT NULL DEFAULT 1)',
    );
    await customStatement(
      'CREATE TABLE gym_results (id INTEGER PRIMARY KEY, exercise_id INTEGER NOT NULL '
      'REFERENCES gym_exercises(id), day TEXT NOT NULL, weight_grams INTEGER NOT NULL '
      'CHECK (weight_grams >= 0), reps TEXT NOT NULL)',
    );
    await customStatement(
      'CREATE INDEX gym_results_history ON gym_results(exercise_id, day, id)',
    );
    await customStatement(
      'CREATE TABLE outfits (id INTEGER PRIMARY KEY, title TEXT NOT NULL, '
      'occasion TEXT NOT NULL, caption TEXT NOT NULL, photo BLOB NOT NULL)',
    );

    for (final (title, sets, reps) in const [
      ('Подтягивания', 3, 12),
      ('Тяга горизонтального блока', 3, 15),
      ('Тяга верхнего блока', 2, 12),
      ('Армейский жим штанги стоя', 3, 12),
      ('Разведения гантелей в стороны', 3, 12),
      ('Разведения на заднюю дельту', 3, 12),
    ]) {
      await saveExercise(GymExercise(0, title, DateTime.monday, sets, reps));
    }
  }

  Future<List<GymExercise>> gymExercises() async {
    final rows = await customSelect(
      'SELECT id, title, weekday, sets, reps, active FROM gym_exercises ORDER BY weekday, id',
    ).get();
    return [
      for (final row in rows)
        GymExercise(
          row.read<int>('id'),
          row.read<String>('title'),
          row.read<int>('weekday'),
          row.read<int>('sets'),
          row.read<int>('reps'),
          active: row.read<int>('active') == 1,
        ),
    ];
  }

  Future<void> saveExercise(GymExercise exercise) {
    final values = [
      exercise.title,
      exercise.weekday,
      exercise.sets,
      exercise.reps,
    ];
    if (exercise.id == 0) {
      return customStatement(
        'INSERT INTO gym_exercises(title, weekday, sets, reps) VALUES (?, ?, ?, ?)',
        values,
      );
    }
    return customStatement(
      'UPDATE gym_exercises SET title = ?, weekday = ?, sets = ?, reps = ? WHERE id = ?',
      [...values, exercise.id],
    );
  }

  Future<void> archiveExercise(int id) =>
      customStatement('UPDATE gym_exercises SET active = 0 WHERE id = ?', [id]);

  Future<List<GymResult>> gymResults() async {
    final rows = await customSelect(
      'SELECT id, exercise_id, day, weight_grams, reps FROM gym_results ORDER BY day DESC, id DESC',
    ).get();
    return [
      for (final row in rows)
        GymResult(
          row.read<int>('id'),
          row.read<int>('exercise_id'),
          DateTime.parse(row.read<String>('day')),
          row.read<int>('weight_grams'),
          row
              .read<String>('reps')
              .split(',')
              .map(int.parse)
              .toList(growable: false),
        ),
    ];
  }

  Future<void> saveGymResult(GymResult result) {
    final values = [
      result.exerciseId,
      dayKey(result.day),
      result.weightGrams,
      result.reps.join(','),
    ];
    if (result.id == 0) {
      return customStatement(
        'INSERT INTO gym_results(exercise_id, day, weight_grams, reps) VALUES (?, ?, ?, ?)',
        values,
      );
    }
    return customStatement(
      'UPDATE gym_results SET exercise_id = ?, day = ?, weight_grams = ?, reps = ? WHERE id = ?',
      [...values, result.id],
    );
  }

  Future<void> deleteGymResult(int id) =>
      customStatement('DELETE FROM gym_results WHERE id = ?', [id]);

  Future<List<Outfit>> outfits() async {
    final rows = await customSelect(
      'SELECT id, title, occasion, caption FROM outfits ORDER BY id DESC',
    ).get();
    return [
      for (final row in rows)
        Outfit(
          row.read<int>('id'),
          row.read<String>('title'),
          row.read<String>('occasion'),
          row.read<String>('caption'),
        ),
    ];
  }

  Future<Uint8List?> outfitPhoto(int id) async {
    final row = await customSelect(
      'SELECT photo FROM outfits WHERE id = ?',
      variables: [Variable<int>(id)],
    ).getSingleOrNull();
    return row?.read<Uint8List>('photo');
  }

  Future<void> saveOutfit(Outfit outfit, Uint8List? photo) {
    final details = [outfit.title, outfit.occasion, outfit.caption];
    if (outfit.id == 0) {
      return customStatement(
        'INSERT INTO outfits(title, occasion, caption, photo) VALUES (?, ?, ?, ?)',
        [...details, photo],
      );
    }
    return customStatement(
      'UPDATE outfits SET title = ?, occasion = ?, caption = ?, '
      'photo = COALESCE(?, photo) WHERE id = ?',
      [...details, photo, outfit.id],
    );
  }

  Future<void> deleteOutfit(int id) =>
      customStatement('DELETE FROM outfits WHERE id = ?', [id]);
}

final gymExercisesProvider = FutureProvider.autoDispose<List<GymExercise>>(
  (ref) => ref.watch(databaseProvider).gymExercises(),
);
final gymResultsProvider = FutureProvider.autoDispose<List<GymResult>>(
  (ref) => ref.watch(databaseProvider).gymResults(),
);
final outfitsProvider = FutureProvider.autoDispose<List<Outfit>>(
  (ref) => ref.watch(databaseProvider).outfits(),
);
final outfitPhotoProvider = FutureProvider.autoDispose.family<Uint8List?, int>(
  (ref, id) => ref.watch(databaseProvider).outfitPhoto(id),
);
