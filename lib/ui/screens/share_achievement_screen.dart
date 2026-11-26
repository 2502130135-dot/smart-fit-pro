import 'dart:math';

import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart' show LatLng;

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/activity_type.dart';
import '../../data/models/workout.dart';
import '../../services/share_service.dart';
import '../widgets/common.dart';

/// "Comparte tus logros": tarjeta tipo póster con la silueta de tu ruta,
/// que se exporta como imagen y se comparte (WhatsApp, Instagram, etc.).
class ShareAchievementScreen extends StatefulWidget {
  const ShareAchievementScreen({super.key, required this.workout, required this.route});
  final Workout workout;
  final List<LatLng> route;

  @override
  State<ShareAchievementScreen> createState() => _ShareAchievementScreenState();
}

enum _Backdrop { tema, noche, navidad }

class _ShareAchievementScreenState extends State<ShareAchievementScreen> {
  final _boundary = GlobalKey();
  _Backdrop _bg = _Backdrop.tema;
  bool _sharing = false;

  Future<void> _share() async {
    setState(() => _sharing = true);
    final w = widget.workout;
    final ok = await ShareService.shareWidgetImage(
      _boundary,
      text: '¡Completé ${Fmt.distance(w.distanceM)} de ${w.activity.label.toLowerCase()} '
          'en ${Fmt.duration(w.duration)} con Smart Fit Pro! 💪🎄',
    );
    if (!mounted) return;
    setState(() => _sharing = false);
    if (!ok) showSnack(context, 'No se pudo compartir la imagen.', icon: Icons.error_outline);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('COMPARTE TUS LOGROS',
            style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1)),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(28, 4, 28, 28),
        children: [
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: RepaintBoundary(
                key: _boundary,
                child: AspectRatio(
                  aspectRatio: 9 / 16,
                  child: _PosterCard(workout: widget.workout, route: widget.route, backdrop: _bg),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (final b in _Backdrop.values) ...[
                ChoiceChip(
                  label: Text(switch (b) {
                    _Backdrop.tema => 'Mi tema',
                    _Backdrop.noche => 'Noche',
                    _Backdrop.navidad => 'Navidad 🎄',
                  }),
                  selected: b == _bg,
                  showCheckmark: false,
                  selectedColor: AppColors.accent,
                  backgroundColor: AppColors.surfaceHigh,
                  side: BorderSide.none,
                  onSelected: (_) => setState(() => _bg = b),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 18),
          GradientButton(
            label: 'Compartir',
            icon: Icons.ios_share_rounded,
            loading: _sharing,
            onPressed: _share,
          ),
        ],
      ),
    );
  }
}

class _PosterCard extends StatelessWidget {
  const _PosterCard({required this.workout, required this.route, required this.backdrop});
  final Workout workout;
  final List<LatLng> route;
  final _Backdrop backdrop;

  @override
  Widget build(BuildContext context) {
    final w = workout;
    final colors = switch (backdrop) {
      _Backdrop.tema => [AppColors.accentDark, const Color(0xFF0B0B0F)],
      _Backdrop.noche => [const Color(0xFF1E293B), const Color(0xFF020617)],
      _Backdrop.navidad => [const Color(0xFFB91C1C), const Color(0xFF14532D)],
    };
    final isBike = w.activity == ActivityType.bici;

    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: colors, begin: Alignment.topCenter, end: Alignment.bottomCenter),
        ),
        child: Stack(
          children: [
            // Ícono gigante de la actividad como textura de fondo
            Positioned(
              right: -40,
              bottom: 40,
              child: Icon(w.activity.icon, size: 260, color: Colors.white.withValues(alpha: 0.06)),
            ),
            // Copos de nieve decorativos (fijos para que la imagen sea estable)
            const Positioned.fill(child: CustomPaint(painter: _StaticSnowPainter())),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
              child: Column(
                children: [
                  const Spacer(),
                  SizedBox(
                    height: 84,
                    width: 130,
                    child: route.length >= 2
                        ? CustomPaint(painter: _RouteOutlinePainter(route))
                        : Icon(w.activity.icon, size: 72, color: Colors.white),
                  ),
                  const SizedBox(height: 14),
                  Text(w.activity.label.toUpperCase(),
                      style: const TextStyle(
                          fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: 2)),
                  const _Line(),
                  _Stat(value: Fmt.km(w.distanceM), unit: 'km', label: 'Distancia'),
                  _Stat(value: Fmt.duration(w.duration), unit: '', label: 'Duración'),
                  isBike
                      ? _Stat(value: Fmt.kmh(w.avgSpeedMps), unit: 'km/h', label: 'Velocidad media')
                      : _Stat(value: Fmt.pace(w.avgSpeedMps), unit: '/km', label: 'Ritmo medio'),
                  _Stat(value: w.calories.toStringAsFixed(0), unit: 'kcal', label: 'Calorías'),
                  const _Line(),
                  const Spacer(),
                  const Text.rich(
                    TextSpan(children: [
                      TextSpan(text: 'SMART '),
                      TextSpan(text: 'FIT'),
                      TextSpan(text: ' PRO', style: TextStyle(fontSize: 12, letterSpacing: 3)),
                    ]),
                    style: TextStyle(fontWeight: FontWeight.w900, fontStyle: FontStyle.italic, fontSize: 20),
                  ),
                  Text(Fmt.date(w.startedAt),
                      style: const TextStyle(fontSize: 11, color: Colors.white70)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line();
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.symmetric(vertical: 8),
    height: 1.2,
    width: 170,
    color: Colors.white70,
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.unit, required this.label});
  final String value, unit, label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Column(
        children: [
          Text.rich(
            TextSpan(children: [
              TextSpan(text: value, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w900)),
              if (unit.isNotEmpty)
                TextSpan(text: ' $unit', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
            ]),
          ),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.white70)),
        ],
      ),
    );
  }
}

/// Dibuja la silueta de la ruta GPS normalizada al recuadro (como en las apps de running).
class _RouteOutlinePainter extends CustomPainter {
  _RouteOutlinePainter(this.route);
  final List<LatLng> route;

  @override
  void paint(Canvas canvas, Size size) {
    var minLat = route.first.latitude, maxLat = minLat;
    var minLng = route.first.longitude, maxLng = minLng;
    for (final p in route) {
      minLat = min(minLat, p.latitude);
      maxLat = max(maxLat, p.latitude);
      minLng = min(minLng, p.longitude);
      maxLng = max(maxLng, p.longitude);
    }
    // Corrige la distorsión de la longitud según la latitud
    final k = cos(((minLat + maxLat) / 2) * pi / 180);
    final spanX = max((maxLng - minLng) * k, 1e-9);
    final spanY = max(maxLat - minLat, 1e-9);
    final scale = min(size.width / spanX, size.height / spanY);
    final offX = (size.width - spanX * scale) / 2;
    final offY = (size.height - spanY * scale) / 2;

    final path = Path();
    for (var i = 0; i < route.length; i++) {
      final x = offX + (route[i].longitude - minLng) * k * scale;
      final y = offY + (maxLat - route[i].latitude) * scale;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(_RouteOutlinePainter old) => old.route != route;
}

class _StaticSnowPainter extends CustomPainter {
  const _StaticSnowPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final r = Random(7);
    final paint = Paint();
    for (var i = 0; i < 45; i++) {
      paint.color = Colors.white.withValues(alpha: 0.15 + r.nextDouble() * 0.4);
      canvas.drawCircle(
        Offset(r.nextDouble() * size.width, r.nextDouble() * size.height),
        0.8 + r.nextDouble() * 2.2,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}