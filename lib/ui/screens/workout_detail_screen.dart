import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/activity_type.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/workout_repository.dart';
import '../widgets/common.dart';
import '../widgets/route_map.dart';
import 'share_achievement_screen.dart';

/// Detalle de un entrenamiento guardado: ruta en el mapa + métricas.
class WorkoutDetailScreen extends StatefulWidget {
  const WorkoutDetailScreen({super.key, required this.workout});
  final Workout workout;

  @override
  State<WorkoutDetailScreen> createState() => _WorkoutDetailScreenState();
}

class _WorkoutDetailScreenState extends State<WorkoutDetailScreen> {
  List<LatLng>? _route;

  @override
  void initState() {
    super.initState();
    if (widget.workout.route.isNotEmpty) {
      _route = widget.workout.route;
    } else if (widget.workout.id != null) {
      context.read<WorkoutRepository>().routeOf(widget.workout.id!).then((r) {
        if (mounted) setState(() => _route = r);
      });
    } else {
      _route = const [];
    }
  }

  @override
  Widget build(BuildContext context) {
    final w = widget.workout;
    final route = _route;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Resumen del entrenamiento'),
        actions: [
          IconButton(
            tooltip: 'Compartir logro',
            icon: const Icon(Icons.ios_share_rounded),
            onPressed: route == null
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ShareAchievementScreen(workout: w, route: route),
                    )),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
        children: [
          Row(
            children: [
              Icon(w.activity.icon, color: AppColors.accent),
              const SizedBox(width: 8),
              Text(w.activity.label,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const Spacer(),
              Text(Fmt.date(w.startedAt),
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: SizedBox(
              height: 280,
              child: route == null
                  ? const Center(child: CircularProgressIndicator())
                  : route.isEmpty
                      ? Container(
                          color: AppColors.surface,
                          alignment: Alignment.center,
                          padding: const EdgeInsets.all(24),
                          child: const Text(
                            'Este entrenamiento no tiene ruta GPS registrada\n(se entrenó sin ubicación o en interiores).',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: AppColors.textSecondary),
                          ),
                        )
                      : FlutterMap(
                          options: MapOptions(
                            initialCenter: route.first,
                            initialZoom: 16,
                            initialCameraFit: route.length >= 2
                                ? CameraFit.coordinates(
                                    coordinates: route,
                                    padding: const EdgeInsets.all(36),
                                  )
                                : null,
                          ),
                          children: [
                            RouteMapLayers.tiles(),
                            ...RouteMapLayers.route(route),
                            RouteMapLayers.attribution(),
                          ],
                        ),
            ),
          ),
          const SizedBox(height: 14),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 0.9,
            children: [
              _tile(Icons.timer_outlined, Fmt.duration(w.duration), 'Duración'),
              _tile(Icons.directions_walk, '${w.steps}', 'Pasos'),
              _tile(Icons.route, Fmt.distance(w.distanceM),
                  w.gpsDistanceM > 0 ? 'Distancia GPS' : 'Distancia estimada'),
              _tile(Icons.speed, Fmt.kmh(w.avgSpeedMps), 'km/h promedio'),
              _tile(Icons.bolt, Fmt.kmh(w.maxSpeedMps), 'km/h máxima'),
              _tile(Icons.av_timer, Fmt.pace(w.avgSpeedMps), 'Ritmo min/km'),
              _tile(Icons.local_fire_department, w.calories.toStringAsFixed(0), 'kcal'),
              _tile(Icons.insights, w.dominantIntensity.label, 'Intensidad'),
              _tile(Icons.threed_rotation, '${w.turns}', 'Giros'),
            ],
          ),
          const SizedBox(height: 14),
          FitCard(
            child: Text(
              'Distancia por pasos: ${Fmt.distance(w.estimatedDistanceM)} '
              '(${w.steps} pasos × zancada)   ·   Distancia GPS: ${Fmt.distance(w.gpsDistanceM)}\n'
              'Puntos de ruta: ${route?.length ?? 0}',
              style: const TextStyle(color: AppColors.textSecondary),
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Compartir logro',
            icon: Icons.ios_share_rounded,
            onPressed: route == null
                ? null
                : () => Navigator.of(context).push(MaterialPageRoute(
                      builder: (_) => ShareAchievementScreen(workout: w, route: route),
                    )),
          ),
        ],
      ),
    );
  }

  Widget _tile(IconData icon, String value, String label) => FitCard(
        padding: const EdgeInsets.all(12),
        child: MetricValue(icon: icon, value: value, label: label, valueSize: 18),
      );
}
