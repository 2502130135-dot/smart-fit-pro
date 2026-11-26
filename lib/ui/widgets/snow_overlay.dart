import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:sensors_plus/sensors_plus.dart';

/// ❄️ Nieve animada sobre TODA la app que reacciona al ACELERÓMETRO.
///
/// - Los copos caen en la dirección de la gravedad real del teléfono:
///   si lo inclinas a la izquierda, la nieve se desliza a la izquierda;
///   si lo volteas, ¡cae hacia arriba!
/// - Si agitas el celular, los copos salen disparados (detección de sacudida).
/// - Batería: el listener y la animación se detienen al ir a segundo plano
///   o al desactivar la nieve en Apariencia.
/// - `IgnorePointer`: la nieve nunca bloquea los toques.
class SnowOverlay extends StatefulWidget {
  const SnowOverlay({
    super.key,
    required this.child,
    required this.enabled,
    this.density = 1,
  });

  final Widget child;
  final bool enabled;

  /// 0 = ligera, 1 = media, 2 = tormenta
  final int density;

  @override
  State<SnowOverlay> createState() => _SnowOverlayState();
}

class _Flake {
  double x, y, r, speed, phase, vx = 0, vy = 0, opacity;
  _Flake(this.x, this.y, this.r, this.speed, this.phase, this.opacity);
}

class _SnowOverlayState extends State<SnowOverlay>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _rand = Random();
  final _repaint = ValueNotifier<int>(0);
  final List<_Flake> _flakes = [];
  late final Ticker _ticker = createTicker(_onTick);
  StreamSubscription<AccelerometerEvent>? _sub;

  Size _size = Size.zero;
  Duration _last = Duration.zero;
  double _time = 0;

  // Dirección de la gravedad en coordenadas de pantalla (suavizada)
  double _gx = 0, _gy = 1;
  // Gravedad estimada para detectar sacudidas
  double _ax = 0, _ay = 9.8, _az = 0;
  DateTime _lastShake = DateTime.fromMillisecondsSinceEpoch(0);

  int get _count => const [55, 100, 170][widget.density.clamp(0, 2)];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (widget.enabled) _start();
  }

  @override
  void didUpdateWidget(SnowOverlay old) {
    super.didUpdateWidget(old);
    if (widget.enabled != old.enabled) {
      widget.enabled ? _start() : _stop(clear: true);
    } else if (widget.density != old.density) {
      _resize();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.enabled) return;
    if (state == AppLifecycleState.resumed) {
      _start();
    } else if (state == AppLifecycleState.paused || state == AppLifecycleState.hidden) {
      _stop();
    }
  }

  void _start() {
    if (!_ticker.isActive) {
      _last = Duration.zero;
      _ticker.start();
    }
    _sub ??= accelerometerEventStream(samplingPeriod: SensorInterval.uiInterval).listen(
      _onAccel,
      onError: (Object _) => _sub = null, // sin acelerómetro: la nieve cae normal
      cancelOnError: true,
    );
  }

  void _stop({bool clear = false}) {
    _ticker.stop();
    _sub?.cancel();
    _sub = null;
    if (clear) {
      _flakes.clear();
      _repaint.value++;
    }
  }

  void _onAccel(AccelerometerEvent e) {
    // Dirección de caída en pantalla: x de pantalla = -ax, y de pantalla = +ay
    final norm = sqrt(e.x * e.x + e.y * e.y + e.z * e.z).clamp(1.0, 100.0);
    const k = 0.15; // suavizado
    _gx = _gx * (1 - k) + (-e.x / norm) * k;
    _gy = _gy * (1 - k) + (e.y / norm) * k;

    // Sacudida: aceleración lineal grande
    _ax = 0.8 * _ax + 0.2 * e.x;
    _ay = 0.8 * _ay + 0.2 * e.y;
    _az = 0.8 * _az + 0.2 * e.z;
    final lx = e.x - _ax, ly = e.y - _ay, lz = e.z - _az;
    final lin = sqrt(lx * lx + ly * ly + lz * lz);
    final now = DateTime.now();
    if (lin > 11 && now.difference(_lastShake).inMilliseconds > 400) {
      _lastShake = now;
      for (final f in _flakes) {
        final a = _rand.nextDouble() * 2 * pi;
        final p = 250 + _rand.nextDouble() * 450;
        f.vx += cos(a) * p;
        f.vy += sin(a) * p;
      }
    }
  }

  void _resize() {
    if (_size == Size.zero) return;
    while (_flakes.length < _count) {
      _flakes.add(_newFlake(randomY: true));
    }
    if (_flakes.length > _count) _flakes.removeRange(_count, _flakes.length);
  }

  _Flake _newFlake({bool randomY = false}) {
    final r = 1.2 + pow(_rand.nextDouble(), 2) * 3.6;
    return _Flake(
      _rand.nextDouble() * _size.width,
      randomY ? _rand.nextDouble() * _size.height : -10,
      r,
      22 + r * 16 + _rand.nextDouble() * 20,
      _rand.nextDouble() * 2 * pi,
      0.45 + _rand.nextDouble() * 0.5,
    );
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : ((elapsed - _last).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _last = elapsed;
    _time += dt;
    if (_size == Size.zero) return;
    if (_flakes.length != _count) _resize();

    // Siempre un mínimo de caída hacia abajo cuando el teléfono está plano
    var dx = _gx, dy = _gy;
    final mag = sqrt(dx * dx + dy * dy);
    if (mag < 0.25) {
      dx = dx * 0.6;
      dy = dy * 0.6 + 0.2;
    }

    final w = _size.width, h = _size.height;
    final damp = pow(0.04, dt).toDouble(); // las sacudidas se frenan rápido
    for (final f in _flakes) {
      final wobble = sin(_time * 1.6 + f.phase) * 14;
      f.x += (dx * f.speed + wobble * (dy.abs() > 0.3 ? 1 : 0.3) + f.vx) * dt;
      f.y += (dy * f.speed + f.vy) * dt;
      f.vx *= damp;
      f.vy *= damp;

      if (f.y > h + 12) {
        f.y = -10;
        f.x = _rand.nextDouble() * w;
      } else if (f.y < -14) {
        f.y = h + 10;
        f.x = _rand.nextDouble() * w;
      }
      if (f.x > w + 12) {
        f.x = -10;
      } else if (f.x < -12) {
        f.x = w + 10;
      }
    }
    _repaint.value++;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _stop();
    _ticker.dispose();
    _repaint.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.enabled)
          Positioned.fill(
            child: IgnorePointer(
              child: LayoutBuilder(builder: (context, c) {
                final s = Size(c.maxWidth, c.maxHeight);
                if (s != _size) {
                  _size = s;
                  _flakes.removeWhere((f) => f.x > s.width + 20 || f.y > s.height + 20);
                }
                return RepaintBoundary(
                  child: CustomPaint(
                    size: s,
                    painter: _SnowPainter(_flakes, _repaint),
                  ),
                );
              }),
            ),
          ),
      ],
    );
  }
}

class _SnowPainter extends CustomPainter {
  _SnowPainter(this.flakes, Listenable repaint) : super(repaint: repaint);

  final List<_Flake> flakes;
  final Paint _paint = Paint();
  final Paint _glow = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2.5);

  @override
  void paint(Canvas canvas, Size size) {
    for (final f in flakes) {
      if (f.r > 3.2) {
        _glow.color = Colors.white.withValues(alpha: f.opacity * 0.35);
        canvas.drawCircle(Offset(f.x, f.y), f.r * 1.8, _glow);
      }
      _paint.color = Colors.white.withValues(alpha: f.opacity);
      canvas.drawCircle(Offset(f.x, f.y), f.r, _paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => false;
}
