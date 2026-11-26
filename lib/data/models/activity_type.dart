import 'package:flutter/material.dart';

import 'workout.dart';

/// Tipo de entrenamiento que elige el usuario antes de iniciar.
enum ActivityType { caminata, running, bici, montana }

extension ActivityTypeX on ActivityType {
  String get label => switch (this) {
        ActivityType.caminata => 'Caminata',
        ActivityType.running => 'Running',
        ActivityType.bici => 'Bicicleta',
        ActivityType.montana => 'Montaña',
      };

  IconData get icon => switch (this) {
        ActivityType.caminata => Icons.directions_walk_rounded,
        ActivityType.running => Icons.directions_run_rounded,
        ActivityType.bici => Icons.directions_bike_rounded,
        ActivityType.montana => Icons.hiking_rounded,
      };

  /// En bici no tiene sentido contar pasos: la distancia viene del GPS.
  bool get countsSteps => this != ActivityType.bici;

  /// Longitud de zancada como fracción de la estatura (fórmulas clásicas).
  double get strideFactor => switch (this) {
        ActivityType.caminata => 0.415,
        ActivityType.running => 0.65,
        ActivityType.montana => 0.37,
        ActivityType.bici => 0,
      };

  /// Zancada por defecto (m) si no se conoce la estatura.
  double get defaultStride => switch (this) {
        ActivityType.caminata => 0.75,
        ActivityType.running => 1.05,
        ActivityType.montana => 0.65,
        ActivityType.bici => 0,
      };

  /// MET (equivalente metabólico) según actividad, intensidad y velocidad.
  /// Fuente de referencia: Compendium of Physical Activities (valores aproximados).
  double met(Intensity intensity, {double speedMps = 0}) {
    if (this == ActivityType.bici) {
      if (speedMps > 0.5) {
        final kmh = speedMps * 3.6;
        if (kmh < 3) return 1.3;
        if (kmh < 16) return 4.0;
        if (kmh < 20) return 6.8;
        if (kmh < 25) return 8.0;
        return 10.0;
      }
      return switch (intensity) {
        Intensity.descanso => 1.3,
        Intensity.caminata => 5.0,
        Intensity.trote => 8.0,
      };
    }
    return switch ((this, intensity)) {
      (_, Intensity.descanso) => 1.3,
      (ActivityType.caminata, Intensity.caminata) => 3.5,
      (ActivityType.caminata, Intensity.trote) => 6.0,
      (ActivityType.running, Intensity.caminata) => 4.5,
      (ActivityType.running, Intensity.trote) => 9.0,
      (ActivityType.montana, Intensity.caminata) => 5.3,
      (ActivityType.montana, Intensity.trote) => 7.5,
      _ => 3.5,
    };
  }

  static ActivityType parse(String? v) => ActivityType.values.firstWhere(
        (e) => e.name == v,
        orElse: () => ActivityType.caminata,
      );
}
