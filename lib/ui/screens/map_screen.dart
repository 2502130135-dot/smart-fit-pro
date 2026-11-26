import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import '../../controllers/workout_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../services/permission_service.dart';
import '../widgets/common.dart';
import '../widgets/route_map.dart';

/// RF-05: mapa interactivo con el trazado de la ruta en tiempo real.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _map = MapController();
  bool _ready = false;
  bool _follow = true;
  LatLng? _lastCentered;
  LatLng? _idlePosition;

  static const _fallbackCenter = LatLng(20.4814, -99.2167); // Ixmiquilpan, Hgo. (UPFIM)

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _locateIfIdle());
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  /// Sin sesión activa solo pedimos UNA lectura (no abrimos stream → ahorro de batería).
  Future<void> _locateIfIdle() async {
    final w = context.read<WorkoutController>();
    if (w.isActiveSession) return;
    final ps = PermissionService();
    if (!await ps.isGranted(AppPermission.location)) {
      if (!mounted) return;
      final ok = await ps.request(context, AppPermission.location);
      if (!ok) return;
    }
    final p = await w.locateOnce();
    if (!mounted || p == null) return;
    setState(() => _idlePosition = p);
    _moveTo(p, 17);
  }

  void _moveTo(LatLng p, [double? zoom]) {
    if (!_ready) return;
    _map.move(p, zoom ?? _map.camera.zoom);
    _lastCentered = p;
  }

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutController>();
    final pos = w.lastPosition;
    final current = pos == null ? _idlePosition : LatLng(pos.latitude, pos.longitude);

    // Seguir al usuario cuando llega una nueva coordenada
    if (_follow && current != null && current != _lastCentered) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _moveTo(current);
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Mapa en vivo', style: TextStyle(fontWeight: FontWeight.w800))),
      body: Stack(
      children: [
        FlutterMap(
          mapController: _map,
          options: MapOptions(
            initialCenter: current ?? _fallbackCenter,
            initialZoom: current == null ? 14 : 17,
            onMapReady: () {
              _ready = true;
              if (current != null) _moveTo(current);
            },
            onPositionChanged: (camera, hasGesture) {
              if (hasGesture && _follow) setState(() => _follow = false);
            },
          ),
          children: [
            RouteMapLayers.tiles(),
            ...RouteMapLayers.route(w.route, current: current),
            RouteMapLayers.attribution(),
          ],
        ),

        // Panel superior: coordenadas en tiempo real
        Positioned(
          top: 12,
          left: 12,
          right: 12,
          child: FitCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                Icon(
                  w.gpsActive ? Icons.gps_fixed : Icons.gps_not_fixed,
                  color: w.gpsActive ? AppColors.success : AppColors.textSecondary,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: current == null
                      ? const Text('Obteniendo ubicación…')
                      : Text(
                          'Lat ${Fmt.coord(current.latitude)}\nLng ${Fmt.coord(current.longitude)}',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
                if (pos != null)
                  StatusChip(
                    label: '±${pos.accuracy.toStringAsFixed(0)} m',
                    color: w.gpsWeak ? AppColors.accent : AppColors.success,
                  ),
              ],
            ),
          ),
        ),

        // Panel inferior: métricas del recorrido
        Positioned(
          left: 12,
          right: 12,
          bottom: 12,
          child: FitCard(
            child: w.isActiveSession
                ? Row(
                    children: [
                      Expanded(child: MetricValue(value: Fmt.km(w.gpsDistanceM), label: 'km (GPS)')),
                      Expanded(child: MetricValue(value: Fmt.kmh(w.currentSpeedMps), label: 'km/h')),
                      Expanded(child: MetricValue(value: Fmt.pace(w.avgSpeedMps), label: 'min/km')),
                      Expanded(child: MetricValue(value: Fmt.duration(w.elapsed), label: 'Tiempo')),
                    ],
                  )
                : Row(
                    children: [
                      Icon(Icons.info_outline, color: AppColors.accent),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Inicia un entrenamiento en la pestaña "Entrenar" para trazar tu ruta.',
                        ),
                      ),
                    ],
                  ),
          ),
        ),

        // Botón para volver a seguir la ubicación
        Positioned(
          right: 18,
          bottom: 110,
          child: FloatingActionButton.small(
            heroTag: 'recenter',
            backgroundColor: _follow ? AppColors.accent : AppColors.surfaceHigh,
            onPressed: () {
              setState(() => _follow = true);
              if (current != null) _moveTo(current, 17);
            },
            child: const Icon(Icons.my_location, color: Colors.white),
          ),
        ),
      ],
    ),
    );
  }
}
