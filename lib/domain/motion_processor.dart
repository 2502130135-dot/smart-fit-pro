import 'dart:collection';
import 'dart:math';

import '../data/models/workout.dart';

/// Procesa el ACELERÓMETRO (RF-03).
///
/// 1. Filtro paso-bajo  → separa la gravedad de la aceleración lineal.
/// 2. Magnitud lineal √(x²+y²+z²) y su RMS en una ventana de ~2 s.
/// 3. Clasifica la intensidad: Descanso / Caminata / Trote.
/// 4. Detector de zancadas: proyecta la aceleración lineal sobre la gravedad
///    (componente VERTICAL) y cuenta picos con histéresis (respaldo del podómetro).
/// 5. Inclinación (pitch/roll) a partir del vector de gravedad.
class MotionProcessor {
  // Umbrales (m/s²) calibrados empíricamente con el teléfono en mano/bolsillo.
  static const double restThreshold = 0.7;
  static const double jogThreshold = 3.2;
  static const double _alpha = 0.8; // filtro paso-bajo de gravedad
  static const int _windowSize = 30; // ≈2 s a ~15 Hz
  static const double _stepHigh = 1.2; // m/s² hacia arriba
  static const double _stepLow = 0.0; // se rearma al cruzar 0
  static const Duration _minStepGap = Duration(milliseconds: 280);

  // Lectura cruda (con gravedad)
  double x = 0, y = 0, z = 0;
  // Gravedad estimada
  double _gx = 0, _gy = 0, _gz = 9.81;
  bool _initialized = false;
  // Aceleración lineal
  double linX = 0, linY = 0, linZ = 0;
  double linearMagnitude = 0;
  double verticalAccel = 0; // componente de la aceleración en el eje de la gravedad

  final Queue<double> _window = Queue<double>();
  double _sumSq = 0;
  double rms = 0;
  double peak = 0; // pico de la sesión

  Intensity intensity = Intensity.descanso;

  // Detección de pasos de respaldo
  int detectedSteps = 0;
  bool _armed = false;
  DateTime _lastStep = DateTime.fromMillisecondsSinceEpoch(0);
  final Queue<DateTime> _stepTimes = Queue<DateTime>();

  void add(double ax, double ay, double az, DateTime t) {
    x = ax;
    y = ay;
    z = az;

    if (!_initialized) {
      _gx = ax;
      _gy = ay;
      _gz = az;
      _initialized = true;
    } else {
      _gx = _alpha * _gx + (1 - _alpha) * ax;
      _gy = _alpha * _gy + (1 - _alpha) * ay;
      _gz = _alpha * _gz + (1 - _alpha) * az;
    }

    linX = ax - _gx;
    linY = ay - _gy;
    linZ = az - _gz;
    linearMagnitude = sqrt(linX * linX + linY * linY + linZ * linZ);
    if (linearMagnitude > peak) peak = linearMagnitude;
    final gNorm = sqrt(_gx * _gx + _gy * _gy + _gz * _gz);
    verticalAccel = gNorm == 0 ? 0.0 : (linX * _gx + linY * _gy + linZ * _gz) / gNorm;

    // RMS en ventana deslizante O(1)
    final sq = linearMagnitude * linearMagnitude;
    _window.addLast(sq);
    _sumSq += sq;
    if (_window.length > _windowSize) _sumSq -= _window.removeFirst();
    rms = sqrt(max(0, _sumSq) / _window.length);

    intensity = rms < restThreshold
        ? Intensity.descanso
        : (rms < jogThreshold ? Intensity.caminata : Intensity.trote);

    _detectStep(t);
  }

  void _detectStep(DateTime t) {
    if (!_armed && verticalAccel > _stepHigh) {
      if (t.difference(_lastStep) >= _minStepGap) {
        detectedSteps++;
        _lastStep = t;
        _stepTimes.addLast(t);
      }
      _armed = true;
    } else if (_armed && verticalAccel < _stepLow) {
      _armed = false;
    }
    while (_stepTimes.isNotEmpty && t.difference(_stepTimes.first).inSeconds > 10) {
      _stepTimes.removeFirst();
    }
  }

  /// Cadencia estimada (pasos/min) con los pasos detectados en los últimos 10 s.
  double get cadence => _stepTimes.length * 6.0;

  /// Inclinación adelante/atrás (°) según la gravedad. 0° = plano, 90° = vertical.
  double get accelPitch => atan2(_gy, _gz) * 180 / pi;

  /// Inclinación lateral (°) según la gravedad.
  double get accelRoll => atan2(-_gx, sqrt(_gy * _gy + _gz * _gz)) * 180 / pi;

  /// Nivel 0..1 para la barra de intensidad.
  double get level => (rms / 6).clamp(0.0, 1.0);

  void reset() {
    _initialized = false;
    _window.clear();
    _sumSq = 0;
    rms = 0;
    peak = 0;
    linearMagnitude = 0;
    intensity = Intensity.descanso;
    detectedSteps = 0;
    _armed = false;
    _stepTimes.clear();
  }
}
