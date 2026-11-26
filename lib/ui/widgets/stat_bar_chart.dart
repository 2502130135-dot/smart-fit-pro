// ignore_for_file: prefer_const_constructors
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/stats_calculator.dart';

/// Gráfica de barras de estadísticas (calorías, pasos, km, minutos) con tooltip.
class StatBarChart extends StatelessWidget {
  const StatBarChart({
    super.key,
    required this.buckets,
    required this.metric,
    this.height = 190,
    this.goalLine,
  });

  final List<StatsBucket> buckets;
  final StatsMetric metric;
  final double height;

  /// Línea punteada de objetivo diario (opcional).
  final double? goalLine;

  @override
  Widget build(BuildContext context) {
    final maxV = buckets.fold<double>(0, (m, b) => b.value > m ? b.value : m);
    final top = [maxV, goalLine ?? 0.0].reduce((a, b) => a > b ? a : b);
    final maxY = top <= 0 ? 10.0 : top * 1.2;
    final barWidth = buckets.length > 12 ? 6.0 : (buckets.length > 7 ? 14.0 : 22.0);

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          minY: 0,
          alignment: BarChartAlignment.spaceAround,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) => FlLine(color: AppColors.border, strokeWidth: 0.6),
          ),
          extraLinesData: goalLine == null
              ? null
              : ExtraLinesData(horizontalLines: [
                  HorizontalLine(
                    y: goalLine!,
                    color: AppColors.success,
                    strokeWidth: 1.5,
                    dashArray: [6, 4],
                  ),
                ]),
          barTouchData: BarTouchData(
            enabled: true,
            touchTooltipData: BarTouchTooltipData(
              getTooltipColor: (_) => AppColors.surfaceHigh,
              getTooltipItem: (group, groupIndex, rod, rodIndex) => BarTooltipItem(
                '${metric.format(rod.toY)} ${metric.unit}',
                TextStyle(color: AppColors.accentLight, fontWeight: FontWeight.w800),
              ),
            ),
          ),
          titlesData: FlTitlesData(
            leftTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 38,
                interval: maxY / 4,
                getTitlesWidget: (v, meta) => v == 0 || v >= maxY
                    ? const SizedBox.shrink()
                    : Text(_compact(v),
                        style: const TextStyle(fontSize: 10, color: AppColors.textSecondary)),
              ),
            ),
            rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) {
                  final i = v.toInt();
                  if (i < 0 || i >= buckets.length) return const SizedBox.shrink();
                  return Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(buckets[i].label,
                        style: const TextStyle(fontSize: 11, color: AppColors.textSecondary)),
                  );
                },
              ),
            ),
          ),
          barGroups: [
            for (var i = 0; i < buckets.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: buckets[i].value,
                    width: barWidth,
                    borderRadius: BorderRadius.circular(barWidth / 2.5),
                    gradient: LinearGradient(
                      colors: [AppColors.accentDark, AppColors.accentLight],
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                    ),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maxY,
                      color: AppColors.surfaceHigh.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static String _compact(double v) {
    if (v >= 1000) return '${(v / 1000).toStringAsFixed(v >= 10000 ? 0 : 1)}k';
    return v.toStringAsFixed(v < 10 ? 1 : 0);
  }
}
