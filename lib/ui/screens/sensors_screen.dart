import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/workout_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/workout.dart';
import '../../services/biometric_service.dart';
import '../widgets/common.dart';
import '../widgets/live_chart.dart';

/// Monitor de los 5 componentes: estado del sensor, listener activo y gráficas en vivo.
class SensorsScreen extends StatefulWidget {
  const SensorsScreen({super.key});

  @override
  State<SensorsScreen> createState() => _SensorsScreenState();
}

class _SensorsScreenState extends State<SensorsScreen> {
  late final WorkoutController _ctrl;
  BiometricStatus? _bio;

  @override
  void initState() {
    super.initState();
    _ctrl = context.read<WorkoutController>();
    _ctrl.acquirePreview();
    context.read<AuthController>().biometric.status().then((s) {
      if (mounted) setState(() => _bio = s);
    });
  }

  @override
  void dispose() {
    _ctrl.releasePreview();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutController>();
    final m = w.motion;
    final o = w.orientation;

    return Scaffold(
      appBar: AppBar(title: const Text('Monitor de sensores', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        const Text('Monitor de sensores',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          'Listeners activos: ${w.activeListeners}. Al salir de esta pantalla o enviar la '
          'app a segundo plano se liberan automáticamente.',
          style: const TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 14),
        FitCard(
          child: Column(
            children: [
              _SensorRow(
                icon: Icons.fingerprint,
                name: 'Huella dactilar',
                detail: _bio == null
                    ? 'Verificando…'
                    : (_bio!.ready ? 'Sensor listo y huella registrada' : 'No disponible'),
                ok: _bio?.ready == true,
                active: false,
                onDemand: true,
              ),
              _SensorRow(
                icon: Icons.directions_walk,
                name: 'Podómetro',
                detail: w.usingFallbackSteps
                    ? 'Usando acelerómetro como respaldo'
                    : 'STEP_COUNTER · ${w.steps} pasos en sesión',
                ok: w.pedometerAvailable,
                active: w.pedometerActive,
              ),
              _SensorRow(
                icon: Icons.speed,
                name: 'Acelerómetro',
                detail: '${m.intensity.label} · |a| ${m.linearMagnitude.toStringAsFixed(2)} m/s²',
                ok: w.accelerometerAvailable,
                active: w.accelActive,
              ),
              _SensorRow(
                icon: Icons.threed_rotation,
                name: 'Giroscopio',
                detail: '|ω| ${o.angularSpeed.toStringAsFixed(2)} rad/s · ${o.orientationLabel}',
                ok: w.gyroscopeAvailable,
                active: w.gyroActive,
              ),
              _SensorRow(
                icon: Icons.gps_fixed,
                name: 'GPS',
                detail: w.isActiveSession
                    ? '${w.route.length} puntos de ruta'
                    : 'Se enciende solo durante el entrenamiento',
                ok: true,
                active: w.gpsActive,
                last: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardTitle(
                icon: Icons.show_chart,
                title: 'Aceleración lineal |a| (m/s²)',
                trailing: Text(m.linearMagnitude.toStringAsFixed(2),
                    style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.accent)),
              ),
              const SizedBox(height: 12),
              LiveLineChart(values: w.accelHistory, maxY: 12),
              const SizedBox(height: 8),
              Text(
                'X ${m.x.toStringAsFixed(2)}   Y ${m.y.toStringAsFixed(2)}   Z ${m.z.toStringAsFixed(2)}   '
                '· pico ${m.peak.toStringAsFixed(1)}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        FitCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CardTitle(
                icon: Icons.threed_rotation,
                title: 'Velocidad angular |ω| (rad/s)',
                trailing: Text(o.angularSpeed.toStringAsFixed(2),
                    style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.walk)),
              ),
              const SizedBox(height: 12),
              LiveLineChart(values: w.gyroHistory, maxY: 8, color: AppColors.walk),
              const SizedBox(height: 8),
              Text(
                'ωX ${o.wx.toStringAsFixed(2)}   ωY ${o.wy.toStringAsFixed(2)}   ωZ ${o.wz.toStringAsFixed(2)}\n'
                'Pitch ${o.pitch.toStringAsFixed(1)}°   Roll ${o.roll.toStringAsFixed(1)}°   '
                'Giro Z ${o.yaw.toStringAsFixed(0)}°   Giros ${o.turns}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ],
          ),
        ),
      ],
    ),
    );
  }
}

class _SensorRow extends StatelessWidget {
  const _SensorRow({
    required this.icon,
    required this.name,
    required this.detail,
    required this.ok,
    required this.active,
    this.onDemand = false,
    this.last = false,
  });

  final IconData icon;
  final String name;
  final String detail;
  final bool ok;
  final bool active;
  final bool onDemand;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final Color color;
    final String label;
    if (!ok) {
      color = AppColors.danger;
      label = 'N/D';
    } else if (onDemand) {
      color = AppColors.walk;
      label = 'A demanda';
    } else if (active) {
      color = AppColors.success;
      label = 'Activo';
    } else {
      color = AppColors.textSecondary;
      label = 'Liberado';
    }
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        children: [
          Icon(icon, color: AppColors.accent),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w700)),
                Text(detail,
                    style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
              ],
            ),
          ),
          StatusChip(label: label, color: color),
        ],
      ),
    );
  }
}
