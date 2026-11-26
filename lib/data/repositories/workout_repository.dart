import 'package:latlong2/latlong.dart';

import '../db/app_database.dart';
import '../models/workout.dart';

/// Repositorio del historial de entrenamientos (RF-06).
class WorkoutRepository {
  WorkoutRepository(this._dbProvider);

  final AppDatabase _dbProvider;

  /// Guarda el entrenamiento y su ruta GPS en una sola transacción.
  Future<Workout> save(Workout w) async {
    final db = await _dbProvider.database;
    late int id;
    await db.transaction((txn) async {
      id = await txn.insert('workouts', w.toMap());
      final batch = txn.batch();
      for (var i = 0; i < w.route.length; i++) {
        batch.insert('route_points', {
          'workout_id': id,
          'seq': i,
          'lat': w.route[i].latitude,
          'lng': w.route[i].longitude,
        });
      }
      await batch.commit(noResult: true);
    });
    return Workout.fromMap({...w.toMap(), 'id': id}, route: w.route);
  }

  /// Lista del historial (sin cargar las rutas para que sea rápida).
  Future<List<Workout>> listByUser(int userId) async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'workouts',
      where: 'user_id = ?',
      whereArgs: [userId],
      orderBy: 'started_at DESC',
    );
    return rows.map(Workout.fromMap).toList();
  }

  /// Carga la ruta de un entrenamiento (para el detalle con mapa).
  Future<List<LatLng>> routeOf(int workoutId) async {
    final db = await _dbProvider.database;
    final rows = await db.query(
      'route_points',
      where: 'workout_id = ?',
      whereArgs: [workoutId],
      orderBy: 'seq ASC',
    );
    return rows
        .map((r) => LatLng((r['lat'] as num).toDouble(), (r['lng'] as num).toDouble()))
        .toList();
  }

  Future<WorkoutStats> statsByUser(int userId) async {
    final db = await _dbProvider.database;
    final rows = await db.rawQuery('''
      SELECT COUNT(*) AS n,
             COALESCE(SUM(steps), 0) AS steps,
             COALESCE(SUM(distance_m), 0) AS dist,
             COALESCE(SUM(duration_sec), 0) AS dur,
             COALESCE(SUM(calories), 0) AS kcal
      FROM workouts WHERE user_id = ?
    ''', [userId]);
    final r = rows.first;
    return WorkoutStats(
      totalWorkouts: (r['n'] as num).toInt(),
      totalSteps: (r['steps'] as num).toInt(),
      totalDistanceM: (r['dist'] as num).toDouble(),
      totalDurationSec: (r['dur'] as num).toInt(),
      totalCalories: (r['kcal'] as num).toDouble(),
    );
  }

  Future<void> delete(int workoutId) async {
    final db = await _dbProvider.database;
    await db.delete('workouts', where: 'id = ?', whereArgs: [workoutId]);
  }
}
