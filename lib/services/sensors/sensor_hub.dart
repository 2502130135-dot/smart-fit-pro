import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:pedometer/pedometer.dart';
import 'package:sensors_plus/sensors_plus.dart';

import 'managed_stream.dart';

/// Punto único de acceso a los sensores de hardware y al GPS.
///
/// Se usa `SensorInterval.uiInterval` (~15 Hz) en lugar de `gameInterval`/`fastest`
/// porque es suficiente para clasificar intensidad y detectar zancadas, y consume
/// mucha menos batería.
class SensorHub {
  /// Sensor 2 – Podómetro (STEP_COUNTER). Entrega pasos acumulados desde el arranque.
  final pedometer = ManagedStream<StepCount>(
    'Podómetro',
    () => Pedometer.stepCountStream,
  );

  /// Sensor 3 – Acelerómetro (incluye gravedad; la separamos con un filtro paso-bajo).
  final accelerometer = ManagedStream<AccelerometerEvent>(
    'Acelerómetro',
    () => accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval),
  );

  /// Sensor 4 – Giroscopio (velocidad angular en rad/s).
  final gyroscope = ManagedStream<GyroscopeEvent>(
    'Giroscopio',
    () => gyroscopeEventStream(samplingPeriod: SensorInterval.uiInterval),
  );

  /// GPS – posiciones en tiempo real.
  final gps = ManagedStream<Position>(
    'GPS',
    () => Geolocator.getPositionStream(locationSettings: _locationSettings()),
  );

  List<ManagedStream<Object?>> get all => [pedometer, accelerometer, gyroscope, gps];

  int get activeCount => all.where((s) => s.isActive).length;

  Future<void> stopAll() async {
    for (final s in all) {
      await s.stop();
    }
  }

  static LocationSettings _locationSettings() {
    const accuracy = LocationAccuracy.bestForNavigation;
    const distanceFilter = 3; // metros: evita actualizaciones inútiles estando quieto
    if (defaultTargetPlatform == TargetPlatform.android) {
      return AndroidSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        intervalDuration: const Duration(seconds: 2),
      );
    }
    if (defaultTargetPlatform == TargetPlatform.iOS) {
      return AppleSettings(
        accuracy: accuracy,
        distanceFilter: distanceFilter,
        activityType: ActivityType.fitness,
        pauseLocationUpdatesAutomatically: true,
      );
    }
    return const LocationSettings(accuracy: accuracy, distanceFilter: distanceFilter);
  }

  /// Lectura única de la posición actual (para centrar el mapa sin abrir un stream).
  Future<Position?> currentPosition() async {
    try {
      final last = await Geolocator.getLastKnownPosition();
      if (last != null) return last;
      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
    } catch (e) {
      debugPrint('[GPS] No se pudo obtener la posición: $e');
      return null;
    }
  }
}
