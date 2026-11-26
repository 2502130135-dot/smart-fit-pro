// ignore_for_file: prefer_const_constructors
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Gráfica de línea en tiempo real (sin animación para no saturar la UI).
class LiveLineChart extends StatelessWidget {
  LiveLineChart({
    super.key,
    required this.values,
    required this.maxY,
    this.color,
    this.capacity = 90,
    this.height = 120,
  });

  final List<double> values;
  final double maxY;
  final Color? color;
  final int capacity;
  final double height;

  @override
  Widget build(BuildContext context) {
    final color = this.color ?? AppColors.accent;
    final offset = capacity - values.length;
    final spots = <FlSpot>[
      for (var i = 0; i < values.length; i++)
        FlSpot((i + offset).toDouble(), values[i].clamp(0.0, maxY)),
    ];
    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: capacity.toDouble(),
          minY: 0,
          maxY: maxY,
          clipData: FlClipData.all(),
          lineTouchData: LineTouchData(enabled: false),
          titlesData: FlTitlesData(show: false),
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            show: true,
            drawVerticalLine: false,
            horizontalInterval: maxY / 4,
            getDrawingHorizontalLine: (_) =>
                FlLine(color: AppColors.border, strokeWidth: 0.6),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: spots.isEmpty ? [FlSpot(capacity.toDouble(), 0)] : spots,
              isCurved: true,
              curveSmoothness: 0.2,
              color: color,
              barWidth: 2.5,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [color.withValues(alpha: 0.35), color.withValues(alpha: 0)],
                ),
              ),
            ),
          ],
        ),
        duration: Duration.zero,
      ),
    );
  }
}
