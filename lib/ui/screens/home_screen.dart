import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/challenge_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../controllers/workout_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/activity_type.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/stats_calculator.dart';
import '../../services/home_widget_service.dart';
import '../widgets/challenge_card.dart';
import '../widgets/common.dart';
import '../widgets/stat_bar_chart.dart';
import 'challenge_detail_screen.dart';
import 'weight_bmi_screen.dart';

/// Pestaña "Inicio": resumen del día, objetivo, calorías de la semana y retos.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.onStartActivity, required this.onOpenChallenges});

  final ValueChanged<ActivityType> onStartActivity;
  final VoidCallback onOpenChallenges;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<Workout>? _workouts;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = context.read<AuthController>().user?.id;
    final repo = context.read<WorkoutRepository>();
    final profile = context.read<ProfileController>();
    if (id == null) return;
    final ws = await repo.listByUser(id);
    if (!mounted) return;
    setState(() => _workouts = ws);
    final t = StatsCalculator.today(ws);
    HomeWidgetService.update(
      steps: t.steps,
      stepGoal: profile.stepGoal,
      kcal: t.kcal,
      km: t.km,
    );
  }

  @override
  Widget build(BuildContext context) {
    final ws = _workouts;
    if (ws == null) return const Center(child: CircularProgressIndicator());

    final user = context.select<AuthController, String>((a) => a.user?.username ?? '');
    final profile = context.watch<ProfileController>();
    final live = context.watch<WorkoutController>();
    final challenges = context.watch<ChallengeController>();

    final t = StatsCalculator.today(ws);
    // Si hay un entrenamiento en curso, se suma en vivo
    final steps = t.steps + (live.isActiveSession ? live.steps : 0);
    final kcal = t.kcal + (live.isActiveSession ? live.calories : 0);
    final km = t.km + (live.isActiveSession ? live.distanceM / 1000 : 0);
    final weekKm = t.weekKm + (live.isActiveSession ? live.distanceM / 1000 : 0);
    final goal = profile.stepGoal;
    final pct = goal == 0 ? 0.0 : (steps / goal).clamp(0.0, 1.0);
    final week = StatsCalculator.compute(ws, StatsPeriod.semana, StatsMetric.calorias);
    final streak = StatsCalculator.streak(ws);
    final activeChallenge = challenges.active.isEmpty ? null : challenges.active.first;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Text('¡Hola, $user! 🎄',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          Text(_capitalize(DateFormat("EEEE d 'de' MMMM", 'es').format(DateTime.now())),
              style: const TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),

          // --- Pasos y calorías hoy ---
          Row(
            children: [
              Expanded(
                child: _BigStat(
                  emoji: '🏃',
                  label: 'Pasos hoy',
                  value: NumberFormat.decimalPattern('es').format(steps),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _BigStat(
                  emoji: '🔥',
                  label: 'Calorías hoy',
                  value: '${kcal.toStringAsFixed(0)} kcal',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // --- Objetivo actual ---
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Objetivo actual', style: TextStyle(color: AppColors.textSecondary)),
                Text('${NumberFormat.decimalPattern('es').format(goal)} pasos / día',
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                _PillProgress(value: pct),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(child: MetricValue(value: Fmt.distance(km * 1000), label: 'Distancia hoy', valueSize: 18)),
                    Expanded(child: MetricValue(value: '${t.minutes + (live.isActiveSession ? live.elapsed.inMinutes : 0)}', label: 'Minutos activos', valueSize: 18)),
                    Expanded(child: MetricValue(value: '$streak 🔥', label: 'Racha (días)', valueSize: 18)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // --- Meta semanal ---
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(
                  icon: Icons.flag_rounded,
                  title: 'Meta semanal',
                  trailing: Text(
                    '${weekKm.toStringAsFixed(1)} / ${profile.weeklyKmGoal.toStringAsFixed(0)} km',
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: profile.weeklyKmGoal == 0
                        ? 0.0
                        : (weekKm / profile.weeklyKmGoal).clamp(0.0, 1.0),
                    minHeight: 10,
                    backgroundColor: AppColors.surfaceHigh,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // --- Calorías de la semana ---
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CardTitle(
                  icon: Icons.local_fire_department_rounded,
                  title: 'Calorías de la semana',
                  trailing: Text('${week.total.toStringAsFixed(0)} kcal',
                      style: const TextStyle(fontWeight: FontWeight.w800)),
                ),
                const SizedBox(height: 14),
                StatBarChart(
                  buckets: week.buckets,
                  metric: StatsMetric.calorias,
                  goalLine: profile.dailyKcalGoal.toDouble(),
                  height: 170,
                ),
                const SizedBox(height: 6),
                Row(children: [
                  Container(width: 14, height: 2, color: AppColors.success),
                  const SizedBox(width: 6),
                  Text('Meta diaria: ${profile.dailyKcalGoal} kcal',
                      style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
                ]),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // --- Empezar ---
          const Text('Empieza a entrenar',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 10),
          Row(
            children: [
              for (final a in ActivityType.values) ...[
                Expanded(child: _StartTile(type: a, onTap: () => widget.onStartActivity(a))),
                if (a != ActivityType.values.last) const SizedBox(width: 8),
              ],
            ],
          ),
          const SizedBox(height: 18),

          // --- Reto ---
          Row(
            children: [
              const Expanded(
                child: Text('Tu reto', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              ),
              TextButton(
                onPressed: widget.onOpenChallenges,
                child: Text('Ver todos', style: TextStyle(color: AppColors.accent)),
              ),
            ],
          ),
          if (activeChallenge != null)
            ChallengeCard(
              p: activeChallenge,
              compact: true,
              onTap: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => ChallengeDetailScreen(code: activeChallenge.def.code),
              )),
            )
          else
            FitCard(
              child: Row(
                children: [
                  const Text('🏆', style: TextStyle(fontSize: 34)),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Únete a un reto y gana medallas para tu perfil.',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ),
                  FilledButton(onPressed: widget.onOpenChallenges, child: const Text('Ver retos')),
                ],
              ),
            ),
          const SizedBox(height: 12),

          // --- IMC ---
          if (profile.bmi != null)
            InkWell(
              borderRadius: BorderRadius.circular(22),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const WeightBmiScreen())),
              child: FitCard(
                child: Row(
                  children: [
                    const Text('⚖️', style: TextStyle(fontSize: 30)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('IMC ${profile.bmi!.toStringAsFixed(1)}',
                              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          Text(profile.bmiCategory!.label,
                              style: TextStyle(color: profile.bmiCategory!.color)),
                        ],
                      ),
                    ),
                    Text('${profile.currentWeight!.toStringAsFixed(1)} kg',
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  static String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);
}

class _BigStat extends StatelessWidget {
  const _BigStat({required this.emoji, required this.label, required this.value});
  final String emoji, label, value;

  @override
  Widget build(BuildContext context) {
    return FitCard(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 12),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(shape: BoxShape.circle, gradient: AppColors.accentGradient),
            child: Text(emoji, style: const TextStyle(fontSize: 30)),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(color: AppColors.textSecondary)),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
  }
}

/// Barra de progreso con píldora de porcentaje (estilo FITAPP).
class _PillProgress extends StatelessWidget {
  const _PillProgress({required this.value});
  final double value;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, c) {
      const pillW = 52.0;
      final x = (c.maxWidth - pillW) * value;
      return SizedBox(
        height: 28,
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Container(
              height: 10,
              decoration: BoxDecoration(
                color: AppColors.surfaceHigh,
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            AnimatedContainer(
              duration: const Duration(milliseconds: 500),
              height: 10,
              width: (c.maxWidth * value).clamp(10.0, c.maxWidth),
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [AppColors.accentLight, AppColors.accent]),
                borderRadius: BorderRadius.circular(6),
              ),
            ),
            AnimatedPositioned(
              duration: const Duration(milliseconds: 500),
              left: x,
              child: Container(
                width: pillW,
                padding: const EdgeInsets.symmetric(vertical: 4),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.accent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('${(value * 100).round()}%',
                    style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
              ),
            ),
          ],
        ),
      );
    });
  }
}

class _StartTile extends StatelessWidget {
  const _StartTile({required this.type, required this.onTap});
  final ActivityType type;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              Icon(type.icon, color: AppColors.accent, size: 28),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(type.label,
                    style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
