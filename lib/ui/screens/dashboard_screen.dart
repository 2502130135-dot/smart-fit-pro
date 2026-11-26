import 'dart:math';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/challenge_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../controllers/workout_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/activity_type.dart';
import '../../data/models/challenge.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/stats_calculator.dart';
import '../../services/home_widget_service.dart';
import '../../services/permission_service.dart';
import '../widgets/activity_selector.dart';
import '../widgets/common.dart';
import 'map_screen.dart';
import 'workout_detail_screen.dart';

/// Dashboard de entrenamiento con métricas en tiempo real.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late final WorkoutController _ctrl;
  bool _starting = false;

  @override
  void initState() {
    super.initState();
    _ctrl = context.read<WorkoutController>();
    _ctrl.acquirePreview(); // acelerómetro + giroscopio solo mientras esta pantalla es visible
  }

  @override
  void dispose() {
    _ctrl.releasePreview(); // libera listeners al cambiar de pantalla
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _starting = true);
    final ps = PermissionService();
    final activity = await ps.request(context, AppPermission.activity);
    if (!mounted) return;
    final location = await ps.request(context, AppPermission.location);
    if (!mounted) return;
    var gps = false;
    if (location) gps = await ps.ensureLocationServiceOn(context);
    if (!mounted) return;

    final userId = context.read<AuthController>().user?.id;
    final profile = context.read<ProfileController>();
    setState(() => _starting = false);
    if (userId == null) return;

    // Personaliza con el perfil: meta de pasos, peso (calorías) y estatura (zancada)
    _ctrl.configure(
      stepGoal: profile.stepGoal,
      weightKg: profile.weightForCalories,
      heightCm: profile.heightCm,
    );
    _ctrl.start(userId: userId, gpsAllowed: gps, activityAllowed: activity);
    if (!gps) {
      showSnack(
          context,
          _ctrl.activity == ActivityType.bici
              ? 'En bici se necesita GPS para medir la distancia. Actívalo para mejores datos.'
              : 'Entrenando sin GPS: la distancia se estimará con tus pasos.',
          icon: Icons.gps_off);
    }
    if (!activity) {
      showSnack(context, 'Sin permiso de actividad: contaremos pasos con el acelerómetro.',
          icon: Icons.directions_walk);
    }
  }

  Future<void> _finish() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.flag_rounded, color: AppColors.accent, size: 40),
        title: const Text('¿Finalizar entrenamiento?'),
        content: const Text('Se guardará en tu historial con fecha, duración, pasos y ruta.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, null),
            child: const Text('Seguir'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Descartar', style: TextStyle(color: AppColors.danger)),
          ),
          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Guardar')),
        ],
      ),
    );
    if (ok == null) return;
    if (ok == false) {
      await _ctrl.discard();
      return;
    }
    final saved = await _ctrl.finish();
    if (!mounted || saved == null) return;
    showSnack(context, 'Entrenamiento guardado en tu historial', icon: Icons.check_circle);

    // Actualiza retos y el widget de la pantalla de inicio
    final challenges = context.read<ChallengeController>();
    final repo = context.read<WorkoutRepository>();
    final stepGoal = context.read<ProfileController>().stepGoal;
    await challenges.load(saved.userId);
    final today = StatsCalculator.today(await repo.listByUser(saved.userId));
    HomeWidgetService.update(
        steps: today.steps, stepGoal: stepGoal, kcal: today.kcal, km: today.km);
    if (!mounted) return;

    for (final def in challenges.takeNewlyCompleted()) {
      if (!mounted) return;
      await _medalDialog(def);
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => WorkoutDetailScreen(workout: saved)),
    );
  }

  Future<void> _medalDialog(ChallengeDef def) => showDialog<void>(
        context: context,
        builder: (ctx) => AlertDialog(
          icon: Container(
            width: 96,
            height: 96,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: def.colors),
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Text(def.medal, style: const TextStyle(fontSize: 46)),
          ),
          title: const Text('¡RETO COMPLETADO!', textAlign: TextAlign.center),
          content: Text('Ganaste la medalla de "${def.title}". ¡Eres imparable! 🎉',
              textAlign: TextAlign.center),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('¡Genial!')),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final w = context.watch<WorkoutController>();
    final user = context.select<AuthController, String>((a) => a.user?.username ?? '');

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        _Header(user: user, w: w),
        const SizedBox(height: 14),
        ActivitySelector(
          selected: w.activity,
          enabled: !w.isActiveSession,
          onChanged: _ctrl.setActivity,
        ),
        const SizedBox(height: 14),
        _StepsRing(w: w),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: FitCard(
                child: MetricValue(
                  icon: Icons.timer_outlined,
                  value: Fmt.duration(w.elapsed),
                  label: 'Duración',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FitCard(
                child: MetricValue(
                  icon: Icons.route_outlined,
                  value: '${Fmt.km(w.distanceM)} km',
                  label: w.gpsDistanceM > 0 ? 'Distancia GPS' : 'Distancia estimada',
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FitCard(
                child: MetricValue(
                  icon: Icons.local_fire_department_outlined,
                  value: w.calories.toStringAsFixed(0),
                  label: 'kcal',
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        _IntensityCard(w: w),
        const SizedBox(height: 14),
        _GyroCard(w: w),
        const SizedBox(height: 14),
        _GpsCard(
          w: w,
          onOpenMap: () => Navigator.of(context)
              .push(MaterialPageRoute(builder: (_) => const MapScreen())),
        ),
        const SizedBox(height: 20),
        _Controls(
          status: w.status,
          starting: _starting,
          onStart: _start,
          onPause: _ctrl.pause,
          onResume: _ctrl.resume,
          onFinish: _finish,
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------

class _Header extends StatelessWidget {
  const _Header({required this.user, required this.w});
  final String user;
  final WorkoutController w;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (w.status) {
      WorkoutStatus.running => ('En curso', AppColors.success),
      WorkoutStatus.paused => ('En pausa', AppColors.accent),
      WorkoutStatus.idle => ('Listo', AppColors.textSecondary),
    };
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('¡Hola, $user! 💪',
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              const Text('A darle con todo esta Navidad 🎄',
                  style: TextStyle(color: AppColors.textSecondary)),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            StatusChip(label: label, color: color, icon: Icons.circle),
            const SizedBox(height: 6),
            // Indicador de optimización de batería: cuántos listeners hay activos.
            StatusChip(
              label: '${w.activeListeners} sensores activos',
              color: w.activeListeners == 0 ? AppColors.textSecondary : AppColors.walk,
              icon: Icons.battery_charging_full_rounded,
            ),
          ],
        ),
      ],
    );
  }
}

class _StepsRing extends StatelessWidget {
  const _StepsRing({required this.w});
  final WorkoutController w;

  @override
  Widget build(BuildContext context) {
    // En bici el anillo muestra la velocidad (0–40 km/h) en lugar de pasos
    final bike = w.activity == ActivityType.bici;
    final progress = bike ? (w.currentSpeedMps * 3.6 / 40).clamp(0.0, 1.0) : w.stepProgress;
    return FitCard(
      padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 16),
      child: Column(
        children: [
          SizedBox(
            width: 200,
            height: 200,
            child: Stack(
              fit: StackFit.expand,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: progress),
                  duration: const Duration(milliseconds: 400),
                  builder: (_, v, __) => CircularProgressIndicator(
                    value: v,
                    strokeWidth: 14,
                    strokeCap: StrokeCap.round,
                    backgroundColor: AppColors.surfaceHigh,
                    color: AppColors.accent,
                  ),
                ),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(w.activity.icon, color: AppColors.accent, size: 30),
                    Text(
                      bike ? Fmt.kmh(w.currentSpeedMps) : '${w.steps}',
                      style: const TextStyle(fontSize: 46, fontWeight: FontWeight.w900),
                    ),
                    Text(bike ? 'km/h' : 'de ${w.stepGoal} pasos',
                        style: const TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              StatusChip(
                label: w.usingFallbackSteps
                    ? 'Fuente: acelerómetro (respaldo)'
                    : 'Fuente: podómetro',
                color: w.usingFallbackSteps ? AppColors.accent : AppColors.success,
                icon: Icons.sensors,
              ),
              StatusChip(
                label: w.activity == ActivityType.bici
                    ? 'GPS: ${Fmt.distance(w.gpsDistanceM)}'
                    : 'Estimado: ${Fmt.distance(w.estimatedDistanceM)}',
                color: AppColors.walk,
                icon: Icons.straighten,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _IntensityCard extends StatelessWidget {
  const _IntensityCard({required this.w});
  final WorkoutController w;

  @override
  Widget build(BuildContext context) {
    final m = w.motion;
    final (color, icon) = switch (m.intensity) {
      Intensity.descanso => (AppColors.textSecondary, Icons.self_improvement),
      Intensity.caminata => (AppColors.walk, Icons.directions_walk),
      Intensity.trote => (AppColors.accent, Icons.directions_run),
    };
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(
            icon: Icons.speed_rounded,
            title: 'Acelerómetro · Intensidad',
            trailing: _LiveDot(active: w.accelActive, available: w.accelerometerAvailable),
          ),
          const SizedBox(height: 14),
          if (!w.accelerometerAvailable)
            const Text('Este dispositivo no tiene acelerómetro.',
                style: TextStyle(color: AppColors.danger))
          else ...[
            Row(
              children: [
                Icon(icon, color: color, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      m.intensity.label,
                      key: ValueKey(m.intensity),
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: color),
                    ),
                  ),
                ),
                MetricValue(
                  value: '${m.rms.toStringAsFixed(2)} m/s²',
                  label: 'RMS (2 s)',
                  valueSize: 16,
                ),
              ],
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: m.level,
                minHeight: 10,
                backgroundColor: AppColors.surfaceHigh,
                color: color,
              ),
            ),
            const SizedBox(height: 6),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Descanso', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                Text('Caminata', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                Text('Trote', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: MetricValue(value: m.x.toStringAsFixed(2), label: 'X (m/s²)', valueSize: 17)),
                Expanded(child: MetricValue(value: m.y.toStringAsFixed(2), label: 'Y (m/s²)', valueSize: 17)),
                Expanded(child: MetricValue(value: m.z.toStringAsFixed(2), label: 'Z (m/s²)', valueSize: 17)),
                Expanded(
                  child: MetricValue(
                      value: m.cadence.toStringAsFixed(0), label: 'Zancadas/min', valueSize: 17),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GyroCard extends StatelessWidget {
  const _GyroCard({required this.w});
  final WorkoutController w;

  @override
  Widget build(BuildContext context) {
    final o = w.orientation;
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(
            icon: Icons.threed_rotation_rounded,
            title: 'Giroscopio · Orientación',
            trailing: _LiveDot(active: w.gyroActive, available: w.gyroscopeAvailable),
          ),
          const SizedBox(height: 14),
          if (!w.gyroscopeAvailable)
            const Text(
              'Este dispositivo no tiene giroscopio. La inclinación se calcula solo con el acelerómetro.',
              style: TextStyle(color: AppColors.danger),
            )
          else
            Row(
              children: [
                // Teléfono que rota en vivo según el roll calculado
                Container(
                  width: 86,
                  height: 86,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceHigh,
                    border: Border.all(
                        color: o.rotating ? AppColors.accent : AppColors.border, width: 2),
                  ),
                  child: Transform.rotate(
                    angle: -o.roll * pi / 180,
                    child: Icon(Icons.smartphone_rounded,
                        size: 46, color: o.rotating ? AppColors.accent : Colors.white),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(o.orientationLabel,
                          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 4),
                      Text(
                        'Inclinación ${o.pitch.toStringAsFixed(0)}° · Lateral ${o.roll.toStringAsFixed(0)}°',
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text('Giros detectados: ${o.turns}',
                          style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ],
            ),
          if (w.gyroscopeAvailable) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(child: MetricValue(value: o.wx.toStringAsFixed(2), label: 'ωX (rad/s)', valueSize: 17)),
                Expanded(child: MetricValue(value: o.wy.toStringAsFixed(2), label: 'ωY (rad/s)', valueSize: 17)),
                Expanded(child: MetricValue(value: o.wz.toStringAsFixed(2), label: 'ωZ (rad/s)', valueSize: 17)),
                Expanded(
                    child: MetricValue(
                        value: '${o.yaw.toStringAsFixed(0)}°', label: 'Giro Z', valueSize: 17)),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _GpsCard extends StatelessWidget {
  const _GpsCard({required this.w, required this.onOpenMap});
  final WorkoutController w;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final p = w.lastPosition;
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(
            icon: Icons.gps_fixed_rounded,
            title: 'GPS en tiempo real',
            trailing: _LiveDot(active: w.gpsActive, available: true),
          ),
          const SizedBox(height: 12),
          if (!w.isActiveSession)
            const Text('Inicia un entrenamiento para registrar coordenadas y tu ruta.',
                style: TextStyle(color: AppColors.textSecondary))
          else if (!w.gpsAvailable)
            Text('GPS sin permiso o desactivado: distancia estimada por pasos.',
                style: TextStyle(color: AppColors.accent))
          else if (p == null)
            const Row(children: [
              SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)),
              SizedBox(width: 10),
              Text('Buscando señal GPS…'),
            ])
          else ...[
            Row(
              children: [
                Expanded(child: MetricValue(value: Fmt.coord(p.latitude), label: 'Latitud', valueSize: 16)),
                Expanded(child: MetricValue(value: Fmt.coord(p.longitude), label: 'Longitud', valueSize: 16)),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: MetricValue(value: Fmt.kmh(w.currentSpeedMps), label: 'km/h', valueSize: 16)),
                Expanded(child: MetricValue(value: Fmt.pace(w.avgSpeedMps), label: 'Ritmo min/km', valueSize: 16)),
                Expanded(
                    child: MetricValue(
                        value: '±${p.accuracy.toStringAsFixed(0)} m',
                        label: w.gpsWeak ? 'Señal débil' : 'Precisión',
                        valueSize: 16,
                        color: w.gpsWeak ? AppColors.accent : Colors.white)),
              ],
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: onOpenMap,
              icon: Icon(Icons.map_outlined, color: AppColors.accent),
              label: Text('Ver mapa', style: TextStyle(color: AppColors.accent)),
            ),
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot({required this.active, required this.available});
  final bool active;
  final bool available;

  @override
  Widget build(BuildContext context) {
    if (!available) {
      return const StatusChip(label: 'N/D', color: AppColors.danger, icon: Icons.block);
    }
    return StatusChip(
      label: active ? 'EN VIVO' : 'Pausado',
      color: active ? AppColors.success : AppColors.textSecondary,
      icon: active ? Icons.sensors : Icons.pause,
    );
  }
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.status,
    required this.starting,
    required this.onStart,
    required this.onPause,
    required this.onResume,
    required this.onFinish,
  });

  final WorkoutStatus status;
  final bool starting;
  final VoidCallback onStart, onPause, onResume, onFinish;

  @override
  Widget build(BuildContext context) {
    switch (status) {
      case WorkoutStatus.idle:
        return GradientButton(
          label: 'Iniciar entrenamiento',
          icon: Icons.play_arrow_rounded,
          loading: starting,
          onPressed: onStart,
        );
      case WorkoutStatus.running:
      case WorkoutStatus.paused:
        final running = status == WorkoutStatus.running;
        return Row(
          children: [
            Expanded(
              child: OutlineOrangeButton(
                label: running ? 'Pausar' : 'Reanudar',
                icon: running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                onPressed: running ? onPause : onResume,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GradientButton(
                label: 'Finalizar',
                icon: Icons.stop_rounded,
                onPressed: onFinish,
                gradient: const LinearGradient(
                    colors: [Color(0xFFFF5A5F), AppColors.christmasRed]),
              ),
            ),
          ],
        );
    }
  }
}
