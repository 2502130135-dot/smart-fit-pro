import 'dart:io' show Platform;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';

import '../core/theme/app_theme.dart';

/// Tipos de permiso que la app necesita (RNF-02).
enum AppPermission { location, activity }

/// Gestión de permisos en tiempo de ejecución (Runtime Permissions).
///
/// Flujo: 1) diálogo informativo propio (por qué se necesita)
///        2) diálogo del sistema
///        3) si fue denegado permanentemente → ofrecer abrir Ajustes.
class PermissionService {
  Permission _map(AppPermission p) => switch (p) {
        AppPermission.location => Permission.locationWhenInUse,
        // Android 10+: ACTIVITY_RECOGNITION. iOS: Motion & Fitness (CoreMotion).
        AppPermission.activity =>
          Platform.isIOS ? Permission.sensors : Permission.activityRecognition,
      };

  Future<PermissionStatus> status(AppPermission p) => _map(p).status;

  Future<bool> isGranted(AppPermission p) async => (await status(p)).isGranted;

  /// Solicita el permiso mostrando antes un diálogo claro con la justificación.
  Future<bool> request(BuildContext context, AppPermission p) async {
    final perm = _map(p);
    var st = await perm.status;
    if (st.isGranted) return true;

    if (!context.mounted) return false;
    if (st.isPermanentlyDenied) {
      return _goToSettings(context, p);
    }

    final accepted = await _rationale(context, p);
    if (accepted != true) return false;

    st = await perm.request();
    if (st.isGranted) return true;
    if (st.isPermanentlyDenied && context.mounted) {
      return _goToSettings(context, p);
    }
    return false;
  }

  /// Verifica que el GPS del dispositivo esté encendido.
  Future<bool> ensureLocationServiceOn(BuildContext context) async {
    if (await Geolocator.isLocationServiceEnabled()) return true;
    if (!context.mounted) return false;
    final open = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.location_off_rounded, color: AppColors.accent, size: 40),
        title: const Text('GPS desactivado'),
        content: const Text(
            'Activa la ubicación del dispositivo para trazar tu recorrido en el mapa.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Ahora no')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true), child: const Text('Activar GPS')),
        ],
      ),
    );
    if (open == true) await Geolocator.openLocationSettings();
    return Geolocator.isLocationServiceEnabled();
  }

  // ---------------- Diálogos ----------------

  static ({IconData icon, String title, String body}) info(AppPermission p) => switch (p) {
        AppPermission.location => (
            icon: Icons.location_on_rounded,
            title: 'Ubicación (GPS)',
            body: 'Smart Fit Pro usa tu ubicación SOLO mientras entrenas para obtener '
                'coordenadas en tiempo real, trazar tu ruta en el mapa y calcular distancia '
                'y velocidad. No se comparte con nadie.',
          ),
        AppPermission.activity => (
            icon: Icons.directions_walk_rounded,
            title: 'Actividad física',
            body: 'Necesitamos acceso al podómetro y sensores de movimiento para contar '
                'tus pasos y estimar la distancia recorrida durante el entrenamiento.',
          ),
      };

  Future<bool?> _rationale(BuildContext context, AppPermission p) {
    final i = info(p);
    return showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        icon: Icon(i.icon, color: AppColors.accent, size: 44),
        title: Text('Permiso de ${i.title}'),
        content: Text(i.body, textAlign: TextAlign.center),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No permitir')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Continuar')),
        ],
      ),
    );
  }

  Future<bool> _goToSettings(BuildContext context, AppPermission p) async {
    final i = info(p);
    final go = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.settings_rounded, color: AppColors.accent, size: 40),
        title: Text('${i.title} bloqueado'),
        content: const Text(
            'Denegaste este permiso de forma permanente. Para usar esta función, '
            'actívalo manualmente en los Ajustes de la aplicación.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Abrir ajustes')),
        ],
      ),
    );
    if (go == true) await openAppSettings();
    return false;
  }
}
