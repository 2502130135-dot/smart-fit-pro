// ignore_for_file: prefer_const_constructors
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/workout.dart';
import '../../data/repositories/workout_repository.dart';
import '../widgets/common.dart';
import 'workout_detail_screen.dart';

/// RF-06: historial de entrenamientos y estadísticas acumuladas.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<Workout>? _items;
  WorkoutStats _stats = const WorkoutStats();

  WorkoutRepository get _repo => context.read<WorkoutRepository>();
  int? get _userId => context.read<AuthController>().user?.id;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = _userId;
    final repo = _repo;
    if (id == null) return;
    final items = await repo.listByUser(id);
    final stats = await repo.statsByUser(id);
    if (!mounted) return;
    setState(() {
      _items = items;
      _stats = stats;
    });
  }

  Future<bool> _confirmDelete() async =>
      await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('¿Eliminar entrenamiento?'),
          content: const Text('Esta acción no se puede deshacer.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Eliminar'),
            ),
          ],
        ),
      ) ??
          false;

  @override
  Widget build(BuildContext context) {
    final items = _items;
    return Scaffold(
      appBar: AppBar(title: const Text('Historial', style: TextStyle(fontWeight: FontWeight.w800))),
      body: items == null
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
        color: AppColors.accent,
        onRefresh: _load,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            _StatsCard(stats: _stats),
            if (items.isNotEmpty) ...[
              const SizedBox(height: 14),
              _StepsChart(items: items.take(7).toList().reversed.toList()),
            ],
            const SizedBox(height: 18),
            if (items.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 40),
                child: Column(
                  children: [
                    Icon(Icons.fitness_center, size: 60, color: AppColors.border),
                    SizedBox(height: 12),
                    Text('Aún no tienes entrenamientos guardados.',
                        style: TextStyle(color: AppColors.textSecondary)),
                  ],
                ),
              ),
            for (final w in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Dismissible(
                  key: ValueKey(w.id),
                  direction: DismissDirection.endToStart,
                  confirmDismiss: (_) => _confirmDelete(),
                  onDismissed: (_) async {
                    await _repo.delete(w.id!);
                    _load();
                  },
                  background: Container(
                    alignment: Alignment.centerRight,
                    padding: const EdgeInsets.only(right: 24),
                    decoration: BoxDecoration(
                      color: AppColors.danger.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: const Icon(Icons.delete_outline, color: AppColors.danger),
                  ),
                  child: _WorkoutTile(
                    w: w,
                    onTap: () async {
                      await Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => WorkoutDetailScreen(workout: w),
                      ));
                      _load();
                    },
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});
  final WorkoutStats stats;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF3A1A00), AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Estadísticas acumuladas',
              style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.accentLight)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: MetricValue(value: '${stats.totalWorkouts}', label: 'Entrenamientos')),
              Expanded(child: MetricValue(value: '${stats.totalSteps}', label: 'Pasos')),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: MetricValue(value: Fmt.km(stats.totalDistanceM), label: 'Kilómetros')),
              Expanded(
                  child: MetricValue(
                      value: Fmt.duration(Duration(seconds: stats.totalDurationSec)),
                      label: 'Tiempo total')),
              Expanded(
                  child: MetricValue(value: stats.totalCalories.toStringAsFixed(0), label: 'kcal')),
            ],
          ),
        ],
      ),
    );
  }
}

class _StepsChart extends StatelessWidget {
  const _StepsChart({required this.items});
  final List<Workout> items;

  @override
  Widget build(BuildContext context) {
    final maxSteps = items.fold<int>(0, (m, w) => w.steps > m ? w.steps : m);
    final maxY = (maxSteps == 0 ? 100 : maxSteps * 1.2).toDouble();
    return FitCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CardTitle(icon: Icons.bar_chart_rounded, title: 'Pasos · últimos entrenamientos'),
          const SizedBox(height: 16),
          SizedBox(
            height: 150,
            child: BarChart(
              BarChartData(
                maxY: maxY,
                alignment: BarChartAlignment.spaceAround,
                borderData: FlBorderData(show: false),
                gridData: FlGridData(show: false),
                barTouchData: BarTouchData(enabled: false),
                titlesData: FlTitlesData(
                  leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 20,
                      getTitlesWidget: (v, meta) {
                        final i = v.toInt();
                        if (i < 0 || i >= items.length) return const SizedBox.shrink();
                        return Text('${items[i].steps}',
                            style: const TextStyle(fontSize: 10, color: AppColors.textSecondary));
                      },
                    ),
                  ),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      reservedSize: 24,
                      getTitlesWidget: (v, meta) {
                        final i = v.toInt();
                        if (i < 0 || i >= items.length) return const SizedBox.shrink();
                        return Padding(
                          padding: const EdgeInsets.only(top: 6),
                          child: Text(Fmt.shortDate(items[i].startedAt),
                              style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                        );
                      },
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < items.length; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: items[i].steps.toDouble(),
                          width: 18,
                          borderRadius: BorderRadius.circular(6),
                          gradient: LinearGradient(
                            colors: [AppColors.accentDark, AppColors.accentLight],
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkoutTile extends StatelessWidget {
  const _WorkoutTile({required this.w, required this.onTap});
  final Workout w;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = switch (w.dominantIntensity) {
      Intensity.trote => AppColors.accent,
      Intensity.caminata => AppColors.walk,
      Intensity.descanso => AppColors.textSecondary,
    };
    return Material(
      color: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: const BorderSide(color: AppColors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  w.dominantIntensity == Intensity.trote
                      ? Icons.directions_run
                      : Icons.directions_walk,
                  color: color,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(Fmt.date(w.startedAt),
                        style: const TextStyle(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 4),
                    Text(
                      '${Fmt.duration(w.duration)} · ${w.steps} pasos · ${Fmt.distance(w.distanceM)}',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${w.calories.toStringAsFixed(0)} kcal',
                      style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700)),
                  const Icon(Icons.chevron_right, color: AppColors.textSecondary),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}