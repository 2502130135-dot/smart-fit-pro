import 'dart:math';

/// Procesa el GIROSCOPIO (RF-04).
///
/// - Velocidad angular ωx, ωy, ωz (rad/s) y su magnitud.
/// - Orientación (pitch/roll) con FILTRO COMPLEMENTARIO:
///     ángulo = 0.96·(ángulo + ω·dt) + 0.04·ángulo_acelerómetro
///   El giroscopio da respuesta rápida y el acelerómetro corrige la deriva.
/// - Giro acumulado sobre el eje Z (yaw relativo) y conteo de giros corporales.
class OrientationProcessor {
  static const double _k = 0.96;
  static const double turnThreshold = 2.0; // rad/s
  static const Duration _turnDebounce = Duration(milliseconds: 700);

  double wx = 0, wy = 0, wz = 0;
  double angularSpeed = 0;
  double maxAngularSpeed = 0;

  double pitch = 0; // grados
  double roll = 0; // grados
  double yaw = 0; // grados acumulados (relativo al inicio)
  int turns = 0;

  DateTime? _last;
  DateTime _lastTurn = DateTime.fromMillisecondsSinceEpoch(0);
  bool _seeded = false;

  void add(double x, double y, double z, DateTime t,
      {required double accelPitch, required double accelRoll}) {
    wx = x;
    wy = y;
    wz = z;
    angularSpeed = sqrt(x * x + y * y + z * z);
    if (angularSpeed > maxAngularSpeed) maxAngularSpeed = angularSpeed;

    if (!_seeded) {
      pitch = accelPitch;
      roll = accelRoll;
      _seeded = true;
    }

    final last = _last;
    _last = t;
    if (last != null) {
      // dt acotado para evitar saltos tras pausas/segundo plano
      final dt = (t.difference(last).inMicroseconds / 1e6).clamp(0.0, 0.2);
      const toDeg = 180 / pi;
      pitch = _k * (pitch + x * dt * toDeg) + (1 - _k) * accelPitch;
      roll = _k * (roll + y * dt * toDeg) + (1 - _k) * accelRoll;
      yaw = (yaw + z * dt * toDeg) % 360;
    }

    if (z.abs() > turnThreshold && t.difference(_lastTurn) > _turnDebounce) {
      turns++;
      _lastTurn = t;
    }
  }

  /// Orientación legible del dispositivo.
  String get orientationLabel {
    final p = pitch.abs();
    if (p > 60) return 'Vertical';
    if (p < 25 && roll.abs() < 25) return 'Horizontal';
    return 'Inclinado';
  }

  bool get rotating => angularSpeed > 0.8;

  void reset() {
    wx = 0;
    wy = 0;
    wz = 0;
    angularSpeed = 0;
    maxAngularSpeed = 0;
    yaw = 0;
    turns = 0;
    _last = null;
    _seeded = false;
  }

  /// Tras una pausa, evita integrar el tiempo que el sensor estuvo apagado.
  void pause() => _last = null;
}
