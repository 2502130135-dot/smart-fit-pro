import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/theme/app_theme.dart';

/// Capas reutilizables del mapa (OpenStreetMap, sin API key).
class RouteMapLayers {
  RouteMapLayers._();

  static TileLayer tiles() => TileLayer(
        urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
        userAgentPackageName: 'com.upfim.smart_fit_pro',
        maxZoom: 19,
      );

  static List<Widget> route(List<LatLng> points, {LatLng? current}) => [
        if (points.length >= 2)
          PolylineLayer(
            polylines: [
              // contorno + línea para que resalte sobre el mapa
              Polyline(points: points, strokeWidth: 9, color: Colors.black.withValues(alpha: 0.45)),
              Polyline(points: points, strokeWidth: 5.5, color: AppColors.accent),
            ],
          ),
        MarkerLayer(
          markers: [
            if (points.isNotEmpty)
              Marker(
                point: points.first,
                width: 34,
                height: 34,
                child: const _Pin(color: AppColors.success, icon: Icons.flag_rounded),
              ),
            if (current != null)
              Marker(
                point: current,
                width: 30,
                height: 30,
                child: const _CurrentDot(),
              )
            else if (points.length >= 2)
              Marker(
                point: points.last,
                width: 34,
                height: 34,
                child: const _Pin(color: AppColors.christmasRed, icon: Icons.sports_score_rounded),
              ),
          ],
        ),
      ];

  // ignore: prefer_const_constructors
  static Widget attribution() => RichAttributionWidget(
        // ignore: prefer_const_literals_to_create_immutables, prefer_const_constructors
        attributions: [TextSourceAttribution('OpenStreetMap contributors')],
      );
}

class _Pin extends StatelessWidget {
  const _Pin({required this.color, required this.icon});
  final Color color;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: color,
          shape: BoxShape.circle,
          border: Border.all(color: Colors.white, width: 2),
          boxShadow: const [BoxShadow(color: Colors.black54, blurRadius: 6)],
        ),
        child: Icon(icon, color: Colors.white, size: 18),
      );
}

class _CurrentDot extends StatefulWidget {
  const _CurrentDot();
  @override
  State<_CurrentDot> createState() => _CurrentDotState();
}

class _CurrentDotState extends State<_CurrentDot> with SingleTickerProviderStateMixin {
  late final AnimationController _a =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..repeat();

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _a,
      builder: (_, __) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 30 * _a.value,
            height: 30 * _a.value,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent.withValues(alpha: 1 - _a.value),
            ),
          ),
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.accent,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ],
      ),
    );
  }
}
