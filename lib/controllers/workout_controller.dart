import 'dart:async';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:geolocator/geolocator.dart' hide ActivityType;import 'package:latlong2/latlong.dart';
import 'package:pedometer/pedometer.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../data/models/activity_type.dart';
import '../data/models/workout.dart';
import '../data/repositories/workout_repository.dart';
import '../domain/motion_processor.dart';
import '../domain/orientation_processor.dart';
import '../services/sensors/sensor_hub.dart';

enum WorkoutStatus { idle, running, paused }

/// Orquesta la sesión de entrenamiento: podómetro + acelerómetro + giroscopio + GPS.
///
/// OPTIMIZACIÓN DE BATERÍA (RNF-01)
/// Todos los listeners se encienden/apagan desde un único método, [_syncStreams],
/// que decide qué sensores se necesitan según:
///   • estado de la sesión (corriendo / pausada / inactiva)
///   • si alguna pantalla visible pidió vista previa (acquire/releasePreview)
///   • si la app está en primer plano (WidgetsBindingObserver)
/// Al ir a segundo plano TODOS los streams se cancelan; al volver se reanudan.
/// El podómetro es acumulativo, así que los pasos dados en segundo plano no se pierden.
class WorkoutController extends ChangeNotifier with WidgetsBindingObserver {
  WorkoutController(this._hub, this._repo) {
    WidgetsBinding.instance.addObserver(this);
  }

  final SensorHub _hub;
  final WorkoutRepository _repo;

  final MotionProcessor motion = MotionProcessor();
  final OrientationProcessor orientation = OrientationProcessor();

  static const int chartSamples = 90; // ≈6 s a 15 Hz

  // Parámetros personalizados (vienen del perfil del usuario)
  ActivityType _activity = ActivityType.caminata;
  ActivityType get activity => _activity;
  int stepGoal = 8000;
  double weightKg = 70; // peso para calorías (último peso registrado)
  double strideLengthM = 0.75; // zancada calculada con la estatura

  // ------------------------------------------------------------------ estado
  WorkoutStatus _status = WorkoutStatus.idle;
  WorkoutStatus get status => _status;
  bool get isRunning => _status == WorkoutStatus.running;
  bool get isActiveSession => _status != WorkoutStatus.idle;

  int? _userId;
  DateTime? _startedAt;
  Duration _accumulated = Duration.zero;
  DateTime? _segmentStart;

  bool _inForeground = true;
  int _previewRefs = 0;
  bool _gpsAllowed = false;
  bool _disposed = false;

  Timer? _ticker;
  DateTime _lastTick = DateTime.now();
  Timer? _notifyTimer;
  bool _dirty = false;

  // ------------------------------------------------------------------ pasos
  int _stepsAccum = 0;
  int? _pedoBaseline;
  int _pedoSegment = 0;
  int _fallbackBase = 0;
  bool _pedometerEverFired = false;
  bool usingFallbackSteps = false;

  int get steps =>
      _stepsAccum + (usingFallbackSteps ? motion.detectedSteps - _fallbackBase : _pedoSegment);

  double get estimatedDistanceM => _activity.countsSteps ? steps * strideLengthM : 0.0;

  // ------------------------------------------------------------------ GPS
  final List<LatLng> route = [];
  Position? lastPosition;
  DateTime? _lastFixAt;
  bool _breakRoute = false;
  bool gpsWeak = false;
  double gpsDistanceM = 0;
  double currentSpeedMps = 0;
  double maxSpeedMps = 0;

  double get distanceM => gpsDistanceM > 0 ? gpsDistanceM : estimatedDistanceM;

  // ------------------------------------------------------------------ métricas
  double calories = 0;
  final Map<Intensity, double> _intensitySeconds = {
    for (final i in Intensity.values) i: 0,
  };

  final List<double> accelHistory = [];
  final List<double> gyroHistory = [];

  Duration get elapsed {
    final seg = _segmentStart;
    return _accumulated + (seg == null ? Duration.zero : DateTime.now().difference(seg));
  }

  double get avgSpeedMps {
    final s = elapsed.inSeconds;
    return s == 0 ? 0.0 : distanceM / s;
  }

  double get stepProgress => (steps / stepGoal).clamp(0.0, 1.0);

  // ------------------------------------------------------------------ disponibilidad
  bool get pedometerAvailable => _hub.pedometer.available;
  bool get accelerometerAvailable => _hub.accelerometer.available;
  bool get gyroscopeAvailable => _hub.gyroscope.available;
  bool get gpsAvailable => _gpsAllowed && _hub.gps.available;
  int get activeListeners => _hub.activeCount;
  bool get accelActive => _hub.accelerometer.isActive;
  bool get gyroActive => _hub.gyroscope.isActive;
  bool get pedometerActive => _hub.pedometer.isActive;
  bool get gpsActive => _hub.gps.isActive;

  // ================================================================== API

  /// Elige el tipo de actividad (solo antes de iniciar).
  void setActivity(ActivityType a) {
    if (_status != WorkoutStatus.idle || a == _activity) return;
    _activity = a;
    _notifyNow();
  }

  /// Personaliza metas y estimaciones con los datos del perfil.
  void configure({required int stepGoal, required double weightKg, double? heightCm}) {
    this.stepGoal = stepGoal;
    this.weightKg = weightKg;
    strideLengthM = (heightCm != null && heightCm > 0 && _activity.countsSteps)
        ? heightCm / 100 * _activity.strideFactor
        : _activity.defaultStride;
  }

  /// Las pantallas que muestran datos de movimiento sin sesión activa
  /// piden los sensores al entrar y los liberan al salir (dispose).
  void acquirePreview() {
    _previewRefs++;
    _syncStreams();
  }

  void releasePreview() {
    _previewRefs = max(0, _previewRefs - 1);
    _syncStreams();
  }

  void start({required int userId, required bool gpsAllowed, required bool activityAllowed}) {
    if (_status != WorkoutStatus.idle) return;
    _resetSession();
    _userId = userId;
    _gpsAllowed = gpsAllowed;
    _hub.gps.resetAvailability();
    if (activityAllowed) _hub.pedometer.resetAvailability();
    usingFallbackSteps = !activityAllowed || !_hub.pedometer.available;
    _fallbackBase = motion.detectedSteps;
    _startedAt = DateTime.now();
    _segmentStart = _startedAt;
    _status = WorkoutStatus.running;
    _startTicker();
    _syncStreams();
  }

  void pause() {
    if (_status != WorkoutStatus.running) return;
    _closeSegment();
    _status = WorkoutStatus.paused;
    _ticker?.cancel();
    _syncStreams();
  }

  void resume() {
    if (_status != WorkoutStatus.paused) return;
    _fallbackBase = motion.detectedSteps;
    _segmentStart = DateTime.now();
    _breakRoute = true;
    _status = WorkoutStatus.running;
    _startTicker();
    _syncStreams();
  }

  /// Finaliza y guarda en el historial. Devuelve el entrenamiento guardado.
  Future<Workout?> finish() async {
    if (_status == WorkoutStatus.idle) return null;
    if (_status == WorkoutStatus.running) _closeSegment();

    final now = DateTime.now();
    final w = Workout(
      userId: _userId!,
      activity: _activity,
      startedAt: _startedAt ?? now,
      endedAt: now,
      durationSec: _accumulated.inSeconds,
      steps: steps,
      distanceM: distanceM,
      gpsDistanceM: gpsDistanceM,
      estimatedDistanceM: estimatedDistanceM,
      avgSpeedMps: _accumulated.inSeconds == 0 ? 0.0 : distanceM / _accumulated.inSeconds,
      maxSpeedMps: maxSpeedMps,
      calories: calories,
      dominantIntensity: _dominantIntensity(),
      turns: orientation.turns,
      route: List.of(route),
    );

    _status = WorkoutStatus.idle;
    _ticker?.cancel();
    await _syncStreams();

    final saved = await _repo.save(w);
    _resetSession();
    _notifyNow();
    return saved;
  }

  /// Descarta la sesión sin guardar.
  Future<void> discard() async {
    _status = WorkoutStatus.idle;
    _ticker?.cancel();
    await _syncStreams();
    _resetSession();
    _notifyNow();
  }

  /// Al cerrar sesión se libera absolutamente todo.
  Future<void> shutdown() async {
    _status = WorkoutStatus.idle;
    _previewRefs = 0;
    _ticker?.cancel();
    await _hub.stopAll();
    _resetSession();
    _notifyNow();
  }

  /// Ubicación puntual para centrar el mapa (no abre stream).
  Future<LatLng?> locateOnce() async {
    final p = await _hub.currentPosition();
    if (p == null) return null;
    lastPosition = p;
    _scheduleNotify();
    return LatLng(p.latitude, p.longitude);
  }

  // ================================================================== ciclo de vida

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _inForeground = true;
        if (isRunning) _startTicker();
        _syncStreams();
        break;
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        _inForeground = false;
        _ticker?.cancel();
        _syncStreams();
        break;
      case AppLifecycleState.inactive:
        // Diálogos del sistema (p. ej. huella): no se liberan sensores.
        break;
    }
  }

  /// Único punto que enciende/apaga listeners → fácil de auditar.
  Future<void> _syncStreams() async {
    final running = _status == WorkoutStatus.running;
    final needMotion = _inForeground && (running || _previewRefs > 0);
    final needSession = _inForeground && running;

    if (needMotion) {
      _hub.accelerometer.start(_onAccelerometer, onError: (_) => _scheduleNotify());
      _hub.gyroscope.start(_onGyroscope, onError: (_) => _scheduleNotify());
    } else {
      orientation.pause();
      await _hub.accelerometer.stop();
      await _hub.gyroscope.stop();
    }

    if (needSession) {
      if (!usingFallbackSteps) {
        _hub.pedometer.start(_onSteps, onError: (_) => _switchToFallbackSteps());
      }
      if (_gpsAllowed) {
        _hub.gps.start(_onPosition, onError: (_) => _scheduleNotify());
      }
    } else {
      await _hub.pedometer.stop();
      await _hub.gps.stop();
    }
    _scheduleNotify();
  }

  // ================================================================== handlers

  void _onAccelerometer(AccelerometerEvent e) {
    final now = DateTime.now();
    motion.add(e.x, e.y, e.z, now);
    _push(accelHistory, motion.linearMagnitude);
    _scheduleNotify();
  }

  void _onGyroscope(GyroscopeEvent e) {
    orientation.add(e.x, e.y, e.z, DateTime.now(),
        accelPitch: motion.accelPitch, accelRoll: motion.accelRoll);
    _push(gyroHistory, orientation.angularSpeed);
    _scheduleNotify();
  }

  void _onSteps(StepCount e) {
    if (_status != WorkoutStatus.running) return;
    _pedometerEverFired = true;
    final base = _pedoBaseline;
    if (base == null || e.steps < base) {
      // primer evento del segmento o el contador se reinició (reboot)
      _pedoBaseline = e.steps - _pedoSegment;
    }
    _pedoSegment = e.steps - _pedoBaseline!;
    _scheduleNotify();
  }

  void _switchToFallbackSteps() {
    if (usingFallbackSteps) return;
    _stepsAccum += _pedoSegment;
    _pedoSegment = 0;
    _pedoBaseline = null;
    _fallbackBase = motion.detectedSteps;
    usingFallbackSteps = true;
    _hub.pedometer.stop();
    debugPrint('[Sensor] Podómetro no disponible → conteo por acelerómetro');
    _scheduleNotify();
  }

  void _onPosition(Position p) {
    lastPosition = p;
    if (_status != WorkoutStatus.running) return;

    if (p.accuracy > 30) {
      gpsWeak = true;
      _scheduleNotify();
      return;
    }
    gpsWeak = false;
    final point = LatLng(p.latitude, p.longitude);
    final now = DateTime.now();

    if (route.isNotEmpty && !_breakRoute) {
      final prev = route.last;
      final d = Geolocator.distanceBetween(
          prev.latitude, prev.longitude, point.latitude, point.longitude);
      if (d < 2) return; // ruido estando quieto
      final dt = _lastFixAt == null ? 1.0 : max(1, now.difference(_lastFixAt!).inSeconds).toDouble();
      if (d / dt > 12) return; // >43 km/h a pie = salto de GPS, se descarta
      gpsDistanceM += d;
    }
    _breakRoute = false;
    _lastFixAt = now;
    route.add(point);

    currentSpeedMps = p.speed.isFinite && p.speed > 0 ? p.speed : 0;
    if (currentSpeedMps > maxSpeedMps) maxSpeedMps = currentSpeedMps;
    _scheduleNotify();
  }

  // ================================================================== helpers

  void _startTicker() {
    _ticker?.cancel();
    _lastTick = DateTime.now();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
  }

  void _tick() {
    final now = DateTime.now();
    final dt = now.difference(_lastTick).inMilliseconds / 1000.0;
    _lastTick = now;
    if (_status == WorkoutStatus.running) {
      final i = motion.intensity;
      final met = _activity.met(i, speedMps: _hub.gps.isActive ? currentSpeedMps : 0);
      calories += met * weightKg * dt / 3600.0;
      _intensitySeconds[i] = (_intensitySeconds[i] ?? 0) + dt;

      // Watchdog: si el podómetro no reporta pero el acelerómetro sí detecta
      // zancadas, cambiamos al conteo de respaldo (RNF-04).
      if (!usingFallbackSteps &&
          !_pedometerEverFired &&
          elapsed.inSeconds > 15 &&
          motion.detectedSteps - _fallbackBase > 12) {
        _switchToFallbackSteps();
      }
    }
    _notifyNow();
  }

  void _closeSegment() {
    final seg = _segmentStart;
    if (seg != null) _accumulated += DateTime.now().difference(seg);
    _segmentStart = null;
    _stepsAccum = steps;
    _pedoSegment = 0;
    _pedoBaseline = null;
    _fallbackBase = motion.detectedSteps;
    _breakRoute = true;
  }

  Intensity _dominantIntensity() {
    final moving = Map.of(_intensitySeconds)..remove(Intensity.descanso);
    final movingTotal = moving.values.fold<double>(0, (a, b) => a + b);
    if (movingTotal < 10) return Intensity.descanso;
    return moving.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  void _resetSession() {
    _userId = null;
    _startedAt = null;
    _accumulated = Duration.zero;
    _segmentStart = null;
    _stepsAccum = 0;
    _pedoBaseline = null;
    _pedoSegment = 0;
    _pedometerEverFired = false;
    usingFallbackSteps = false;
    _fallbackBase = motion.detectedSteps;
    route.clear();
    lastPosition = null;
    _lastFixAt = null;
    _breakRoute = false;
    gpsWeak = false;
    gpsDistanceM = 0;
    currentSpeedMps = 0;
    maxSpeedMps = 0;
    calories = 0;
    for (final i in Intensity.values) {
      _intensitySeconds[i] = 0;
    }
    orientation.reset();
    motion.peak = 0;
  }

  void _push(List<double> list, double v) {
    list.add(v);
    if (list.length > chartSamples) list.removeAt(0);
  }

  /// Limita los repintados a 10 por segundo (RNF-03: UI fluida < 100 ms).
  void _scheduleNotify() {
    _dirty = true;
    _notifyTimer ??= Timer(const Duration(milliseconds: 100), () {
      _notifyTimer = null;
      if (_dirty) _notifyNow();
    });
  }

  void _notifyNow() {
    _dirty = false;
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);
    _ticker?.cancel();
    _notifyTimer?.cancel();
    _hub.stopAll();
    super.dispose();
  }
}
