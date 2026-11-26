import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/activity_type.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/workout_repository.dart';
import '../../domain/stats_calculator.dart';
import '../widgets/common.dart';
import '../widgets/stat_bar_chart.dart';
import 'history_screen.dart';

/// Pestaña "Estadísticas": gráfica de calorías (y pasos/km/minutos) por semana, mes o año.
class StatsScreen extends StatefulWidget {
  const StatsScreen({super.key});

  @override
  State<StatsScreen> createState() => _StatsScreenState();
}

class _StatsScreenState extends State<StatsScreen> {
  List<Workout>? _all;
  StatsPeriod _period = StatsPeriod.semana;
  StatsMetric _metric = StatsMetric.calorias;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = context.read<AuthController>().user?.id;
    final repo = context.read<WorkoutRepository>();
    if (id == null) return;
    final ws = await repo.listByUser(id);
    if (mounted) setState(() => _all = ws);
  }

  @override
  Widget build(BuildContext context) {
    final all = _all;
    if (all == null) return const Center(child: CircularProgressIndicator());
    final profile = context.watch<ProfileController>();
    final r = StatsCalculator.compute(all, _period, _metric);
    final kcal = StatsCalculator.compute(all, _period, StatsMetric.calorias);
    final steps = StatsCalculator.compute(all, _period, StatsMetric.pasos);
    final km = StatsCalculator.compute(all, _period, StatsMetric.distancia);
    final min = StatsCalculator.compute(all, _period, StatsMetric.minutos);
    final goal = _metric == StatsMetric.calorias && _period != StatsPeriod.anio
        ? profile.dailyKcalGoal.toDouble()
        : null;

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          const Text('Estadísticas', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
          const SizedBox(height: 12),
          _Tabs<StatsPeriod>(
            values: StatsPeriod.values,
            selected: _period,
            label: (p) => p.label,
            onChanged: (p) => setState(() => _period = p),
          ),
          const SizedBox(height: 14),
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final m in StatsMetric.values) ...[
                        ChoiceChip(
                          label: Text(m.label),
                          selected: m == _metric,
                          onSelected: (_) => setState(() => _metric = m),
                          selectedColor: AppColors.accent,
                          backgroundColor: AppColors.surfaceHigh,
                          labelStyle: TextStyle(
                            color: m == _metric ? Colors.white : AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                          side: BorderSide.none,
                          showCheckmark: false,
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Text('${_metric.format(r.total)} ${_metric.unit}',
                    style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                _DeltaPill(delta: r.delta, metric: _metric, period: _period),
                const SizedBox(height: 14),
                StatBarChart(buckets: r.buckets, metric: _metric, goalLine: goal),
              ],
            ),
          ),
          const SizedBox(height: 14),
          FitCard(
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(child: _Summary('Calorías', '${kcal.total.toStringAsFixed(0)} kcal', kcal.delta, StatsMetric.calorias)),
                    Expanded(child: _Summary('Pasos', steps.total.toStringAsFixed(0), steps.delta, StatsMetric.pasos)),
                  ],
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(child: _Summary('Distancia', '${km.total.toStringAsFixed(2)} km', km.delta, StatsMetric.distancia)),
                    Expanded(child: _Summary('Minutos activos', min.total.toStringAsFixed(0), min.delta, StatsMetric.minutos)),
                  ],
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
                  icon: Icons.pie_chart_outline_rounded,
                  title: 'Actividades',
                  trailing: Text('${r.workouts} entrenamientos',
                      style: const TextStyle(color: AppColors.textSecondary)),
                ),
                const SizedBox(height: 12),
                if (r.workouts == 0)
                  const Text('Sin entrenamientos en este período.',
                      style: TextStyle(color: AppColors.textSecondary))
                else
                  for (final a in ActivityType.values)
                    if ((r.byActivity[a] ?? 0) > 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Icon(a.icon, color: AppColors.accent),
                            const SizedBox(width: 10),
                            SizedBox(width: 82, child: Text(a.label)),
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(6),
                                child: LinearProgressIndicator(
                                  value: r.byActivity[a]! / r.workouts,
                                  minHeight: 8,
                                  backgroundColor: AppColors.surfaceHigh,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text('${r.byActivity[a]}', style: const TextStyle(fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          GradientButton(
            label: 'Historial',
            icon: Icons.history_rounded,
            onPressed: () async {
              await Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const HistoryScreen()));
              _load();
            },
          ),
        ],
      ),
    );
  }
}

class _Tabs<T> extends StatelessWidget {
  const _Tabs({required this.values, required this.selected, required this.label, required this.onChanged});

  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final v in values)
          Expanded(
            child: InkWell(
              onTap: () => onChanged(v),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(label(v),
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 16,
                          color: v == selected ? AppColors.accent : AppColors.textSecondary,
                        )),
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    height: 3,
                    color: v == selected ? AppColors.accent : AppColors.border,
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _DeltaPill extends StatelessWidget {
  const _DeltaPill({required this.delta, required this.metric, required this.period});
  final double delta;
  final StatsMetric metric;
  final StatsPeriod period;

  @override
  Widget build(BuildContext context) {
    final up = delta >= 0;
    final color = up ? AppColors.success : AppColors.danger;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(up ? Icons.arrow_upward : Icons.arrow_downward, size: 14, color: Colors.white),
                const SizedBox(width: 3),
                Text('${up ? '+' : ''}${metric.format(delta)} ${metric.unit}',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 12.5)),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text('vs ${period.previousLabel}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary(this.label, this.value, this.delta, this.metric);
  final String label;
  final String value;
  final double delta;
  final StatsMetric metric;

  @override
  Widget build(BuildContext context) {
    final up = delta >= 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(color: AppColors.textSecondary)),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        ),
        Text('${up ? '↑ +' : '↓ '}${metric.format(delta)}',
            style: TextStyle(color: up ? AppColors.success : AppColors.danger, fontWeight: FontWeight.w700)),
      ],
    );
  }
}
