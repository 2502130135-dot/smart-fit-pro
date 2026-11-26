import 'package:latlong2/latlong.dart';

import 'activity_type.dart';

/// Intensidad del movimiento clasificada con el acelerómetro.
enum Intensity { descanso, caminata, trote }

extension IntensityX on Intensity {
  String get label => switch (this) {
        Intensity.descanso => 'Descanso',
        Intensity.caminata => 'Caminata',
        Intensity.trote => 'Trote',
      };

  /// Equivalente metabólico (MET) aproximado para estimar calorías.
  double get met => switch (this) {
        Intensity.descanso => 1.2,
        Intensity.caminata => 3.5,
        Intensity.trote => 7.0,
      };

  static Intensity parse(String? v) => Intensity.values.firstWhere(
        (e) => e.name == v,
        orElse: () => Intensity.descanso,
      );
}

/// Un entrenamiento guardado en el historial (tabla `workouts` + `route_points`).
class Workout {
  final int? id;
  final int userId;
  final ActivityType activity;
  final DateTime startedAt;
  final DateTime endedAt;
  final int durationSec;
  final int steps;
  final double distanceM; // distancia final (GPS si existe, si no estimada por pasos)
  final double gpsDistanceM;
  final double estimatedDistanceM;
  final double avgSpeedMps;
  final double maxSpeedMps;
  final double calories;
  final Intensity dominantIntensity;
  final int turns; // giros detectados con el giroscopio
  final List<LatLng> route;

  const Workout({
    this.id,
    required this.userId,
    this.activity = ActivityType.caminata,
    required this.startedAt,
    required this.endedAt,
    required this.durationSec,
    required this.steps,
    required this.distanceM,
    required this.gpsDistanceM,
    required this.estimatedDistanceM,
    required this.avgSpeedMps,
    required this.maxSpeedMps,
    required this.calories,
    required this.dominantIntensity,
    required this.turns,
    this.route = const [],
  });

  Duration get duration => Duration(seconds: durationSec);

  /// Fecha local (yyyy-mm-dd) para agrupar en estadísticas.
  DateTime get day => DateTime(startedAt.year, startedAt.month, startedAt.day);

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'activity_type': activity.name,
        'started_at': startedAt.toIso8601String(),
        'ended_at': endedAt.toIso8601String(),
        'duration_sec': durationSec,
        'steps': steps,
        'distance_m': distanceM,
        'gps_distance_m': gpsDistanceM,
        'estimated_distance_m': estimatedDistanceM,
        'avg_speed_mps': avgSpeedMps,
        'max_speed_mps': maxSpeedMps,
        'calories': calories,
        'dominant_intensity': dominantIntensity.name,
        'turns': turns,
      };

  factory Workout.fromMap(Map<String, Object?> m, {List<LatLng> route = const []}) =>
      Workout(
        id: m['id'] as int?,
        userId: m['user_id'] as int,
        activity: ActivityTypeX.parse(m['activity_type'] as String?),
        startedAt: DateTime.parse(m['started_at'] as String),
        endedAt: DateTime.parse(m['ended_at'] as String),
        durationSec: m['duration_sec'] as int,
        steps: m['steps'] as int,
        distanceM: (m['distance_m'] as num).toDouble(),
        gpsDistanceM: (m['gps_distance_m'] as num).toDouble(),
        estimatedDistanceM: (m['estimated_distance_m'] as num).toDouble(),
        avgSpeedMps: (m['avg_speed_mps'] as num).toDouble(),
        maxSpeedMps: (m['max_speed_mps'] as num).toDouble(),
        calories: (m['calories'] as num).toDouble(),
        dominantIntensity: IntensityX.parse(m['dominant_intensity'] as String?),
        turns: m['turns'] as int,
        route: route,
      );

  Workout withRoute(List<LatLng> r) => Workout(
        id: id,
        userId: userId,
        activity: activity,
        startedAt: startedAt,
        endedAt: endedAt,
        durationSec: durationSec,
        steps: steps,
        distanceM: distanceM,
        gpsDistanceM: gpsDistanceM,
        estimatedDistanceM: estimatedDistanceM,
        avgSpeedMps: avgSpeedMps,
        maxSpeedMps: maxSpeedMps,
        calories: calories,
        dominantIntensity: dominantIntensity,
        turns: turns,
        route: r,
      );
}

/// Estadísticas acumuladas del usuario.
class WorkoutStats {
  final int totalWorkouts;
  final int totalSteps;
  final double totalDistanceM;
  final int totalDurationSec;
  final double totalCalories;

  const WorkoutStats({
    this.totalWorkouts = 0,
    this.totalSteps = 0,
    this.totalDistanceM = 0,
    this.totalDurationSec = 0,
    this.totalCalories = 0,
  });
}
