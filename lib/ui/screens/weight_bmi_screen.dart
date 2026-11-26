// ignore_for_file: prefer_const_constructors
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../controllers/profile_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../widgets/common.dart';

/// Peso, meta de peso y calculadora de IMC.
class WeightBmiScreen extends StatefulWidget {
  const WeightBmiScreen({super.key});

  @override
  State<WeightBmiScreen> createState() => _WeightBmiScreenState();
}

class _WeightBmiScreenState extends State<WeightBmiScreen> {
  final _height = TextEditingController();
  final _weight = TextEditingController();
  final _year = TextEditingController();
  String? _sex;

  @override
  void initState() {
    super.initState();
    final p = context.read<ProfileController>();
    final prof = p.profile;
    if (prof?.heightCm != null) _height.text = prof!.heightCm!.toStringAsFixed(0);
    if (p.currentWeight != null) _weight.text = p.currentWeight!.toStringAsFixed(1);
    if (prof?.birthYear != null) _year.text = '${prof!.birthYear}';
    _sex = prof?.sex;
  }

  @override
  void dispose() {
    _height.dispose();
    _weight.dispose();
    _year.dispose();
    super.dispose();
  }

  double? _num(TextEditingController c) => double.tryParse(c.text.replaceAll(',', '.'));

  Future<void> _calculate() async {
    FocusScope.of(context).unfocus();
    final pc = context.read<ProfileController>();
    final h = _num(_height);
    final w = _num(_weight);
    if (h == null || h < 100 || h > 230) {
      showSnack(context, 'Escribe tu estatura en centímetros (100 – 230).', icon: Icons.height);
      return;
    }
    if (w == null || w < 25 || w > 300) {
      showSnack(context, 'Escribe tu peso en kilogramos (25 – 300).', icon: Icons.monitor_weight);
      return;
    }
    final year = int.tryParse(_year.text);
    final prof = pc.profile;
    if (prof == null) return;
    await pc.saveProfile(prof.copyWith(heightCm: h, sex: _sex, birthYear: year));
    if (pc.currentWeight == null || (pc.currentWeight! - w).abs() >= 0.05) {
      await pc.addWeight(w);
    }
    if (mounted) showSnack(context, 'IMC calculado y guardado ✅', icon: Icons.check_circle);
  }

  Future<void> _addWeight() async {
    final ctrl = TextEditingController();
    final kg = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Registrar peso'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          decoration: const InputDecoration(suffixText: 'kg', hintText: 'Ej. 72.5'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (v != null && v >= 25 && v <= 300) Navigator.pop(ctx, v);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    if (kg == null || !mounted) return;
    await context.read<ProfileController>().addWeight(kg);
    _weight.text = kg.toStringAsFixed(1);
  }

  Future<void> _editGoal() async {
    final pc = context.read<ProfileController>();
    final ctrl = TextEditingController(
        text: pc.profile?.goalWeightKg?.toStringAsFixed(1) ?? '');
    final kg = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Meta de peso'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(suffixText: 'kg', hintText: 'Ej. 70'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancelar')),
          FilledButton(
            onPressed: () {
              final v = double.tryParse(ctrl.text.replaceAll(',', '.'));
              if (v != null && v >= 25 && v <= 300) Navigator.pop(ctx, v);
            },
            child: const Text('Guardar'),
          ),
        ],
      ),
    );
    final prof = pc.profile;
    if (kg == null || prof == null) return;
    await pc.saveProfile(prof.copyWith(goalWeightKg: kg));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProfileController>();
    final goal = p.profile?.goalWeightKg;

    return Scaffold(
      appBar: AppBar(title: const Text('Peso e IMC', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          // Peso actual
          FitCard(
            child: Row(
              children: [
                const Text('⚖️', style: TextStyle(fontSize: 44)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Peso actual', style: TextStyle(color: AppColors.textSecondary)),
                      Text(p.currentWeight == null ? '-- kg' : '${p.currentWeight!.toStringAsFixed(1)} kg',
                          style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                    ],
                  ),
                ),
                IconButton.filled(
                  style: IconButton.styleFrom(backgroundColor: AppColors.accent),
                  onPressed: _addWeight,
                  icon: const Icon(Icons.add, color: Colors.white),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Meta de peso
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text('Meta de peso',
                          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
                    ),
                    IconButton(onPressed: _editGoal, icon: Icon(Icons.edit, color: AppColors.accent)),
                  ],
                ),
                if (goal == null || p.startWeight == null)
                  const Text('Define tu meta y registra tu peso para ver tu avance.',
                      style: TextStyle(color: AppColors.textSecondary))
                else ...[
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: p.goalProgress ?? 0,
                      minHeight: 12,
                      backgroundColor: AppColors.surfaceHigh,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text('${((p.goalProgress ?? 0) * 100).round()}%',
                        style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900)),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(child: MetricValue(value: '${p.startWeight!.toStringAsFixed(1)} kg', label: 'Inicio', valueSize: 18)),
                      Expanded(
                          child: MetricValue(
                              value: '${(p.startWeight! - p.currentWeight!).abs().toStringAsFixed(1)} kg',
                              label: 'Conseguido',
                              valueSize: 18)),
                      Expanded(child: MetricValue(value: '${goal.toStringAsFixed(1)} kg', label: 'Meta', valueSize: 18)),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Calculadora IMC
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const CardTitle(icon: Icons.calculate_outlined, title: 'Calculadora de IMC'),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: _NumField(controller: _height, label: 'Estatura', suffix: 'cm')),
                    const SizedBox(width: 10),
                    Expanded(child: _NumField(controller: _weight, label: 'Peso', suffix: 'kg', decimal: true)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: _NumField(controller: _year, label: 'Año de nacimiento', suffix: '')),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'H', label: Text('Hombre')),
                          ButtonSegment(value: 'M', label: Text('Mujer')),
                        ],
                        selected: _sex == null ? <String>{} : {_sex!},
                        emptySelectionAllowed: true,
                        showSelectedIcon: false,
                        onSelectionChanged: (s) => setState(() => _sex = s.isEmpty ? null : s.first),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                GradientButton(label: 'Calcular IMC', icon: Icons.calculate_rounded, onPressed: _calculate, height: 52),
                if (p.bmi != null) ...[
                  const SizedBox(height: 18),
                  _BmiGauge(bmi: p.bmi!, category: p.bmiCategory!),
                  if (p.healthyRange != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      'Peso saludable para tu estatura: ${p.healthyRange!.$1.toStringAsFixed(1)} – ${p.healthyRange!.$2.toStringAsFixed(1)} kg',
                      style: const TextStyle(color: AppColors.textSecondary),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),

          // Estadísticas
          if (p.weights.isNotEmpty)
            FitCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(
                    child: Text('Estadísticas', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: MetricValue(value: p.bmi?.toStringAsFixed(1) ?? '--', label: 'IMC')),
                    Expanded(child: MetricValue(value: '${p.avgWeight!.toStringAsFixed(1)} kg', label: 'Promedio')),
                  ]),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(child: MetricValue(value: '${p.maxWeight!.toStringAsFixed(1)} kg', label: 'Mayor')),
                    Expanded(child: MetricValue(value: '${p.minWeight!.toStringAsFixed(1)} kg', label: 'Menor')),
                  ]),
                  if (p.weights.length >= 2) ...[
                    const SizedBox(height: 18),
                    SizedBox(height: 160, child: _WeightChart(p: p)),
                  ],
                  const SizedBox(height: 12),
                  const Text('Historial', style: TextStyle(fontWeight: FontWeight.w800)),
                  for (final w in p.weights.reversed.take(10))
                    ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.monitor_weight_outlined, color: AppColors.accent),
                      title: Text('${w.kg.toStringAsFixed(1)} kg',
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle: Text(Fmt.date(w.recordedAt)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary),
                        onPressed: () => p.deleteWeight(w.id!),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _NumField extends StatelessWidget {
  const _NumField({required this.controller, required this.label, required this.suffix, this.decimal = false});
  final TextEditingController controller;
  final String label;
  final String suffix;
  final bool decimal;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.numberWithOptions(decimal: decimal),
      inputFormatters: [FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.,]' : r'[0-9]'))],
      decoration: InputDecoration(
        labelText: label,
        suffixText: suffix,
        filled: true,
        fillColor: AppColors.surfaceHigh,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }
}

/// Indicador de IMC con zonas de color (bajo, saludable, sobrepeso, obesidad).
class _BmiGauge extends StatelessWidget {
  const _BmiGauge({required this.bmi, required this.category});
  final double bmi;
  final BmiCategory category;

  static const _min = 15.0, _max = 40.0;

  @override
  Widget build(BuildContext context) {
    final pos = ((bmi - _min) / (_max - _min)).clamp(0.0, 1.0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(bmi.toStringAsFixed(1),
                style: TextStyle(fontSize: 44, fontWeight: FontWeight.w900, color: category.color)),
            const SizedBox(width: 10),
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(category.label,
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: category.color)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(builder: (context, c) {
          return SizedBox(
            height: 30,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                Positioned(
                  top: 10,
                  left: 0,
                  right: 0,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: Row(children: [
                      // 15–18.5, 18.5–25, 25–30, 30–40
                      Expanded(flex: 35, child: Container(height: 10, color: const Color(0xFF39A0FF))),
                      Expanded(flex: 65, child: Container(height: 10, color: const Color(0xFF2ECC71))),
                      Expanded(flex: 50, child: Container(height: 10, color: const Color(0xFFFFC233))),
                      Expanded(flex: 100, child: Container(height: 10, color: const Color(0xFFFF4D4F))),
                    ]),
                  ),
                ),
                Positioned(
                  left: (c.maxWidth * pos - 9).clamp(0.0, c.maxWidth - 18),
                  top: 0,
                  child: Container(
                    width: 18,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: category.color, width: 3),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
        const SizedBox(height: 6),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('15', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            Text('18.5', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            Text('25', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            Text('30', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
            Text('40', style: TextStyle(fontSize: 11, color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: 10),
        Text(category.advice, style: const TextStyle(color: AppColors.textSecondary)),
      ],
    );
  }
}

class _WeightChart extends StatelessWidget {
  const _WeightChart({required this.p});
  final ProfileController p;

  @override
  Widget build(BuildContext context) {
    final ws = p.weights;
    final values = ws.map((w) => w.kg).toList();
    final goal = p.profile?.goalWeightKg;
    var lo = values.reduce((a, b) => a < b ? a : b);
    var hi = values.reduce((a, b) => a > b ? a : b);
    if (goal != null) {
      if (goal < lo) lo = goal;
      if (goal > hi) hi = goal;
    }
    final accent = AppColors.accent;
    return LineChart(
      LineChartData(
        minY: (lo - 2).floorToDouble(),
        maxY: (hi + 2).ceilToDouble(),
        titlesData: FlTitlesData(show: false),
        borderData: FlBorderData(show: false),
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (_) => FlLine(color: AppColors.border, strokeWidth: 0.6),
        ),
        extraLinesData: goal == null
            ? null
            : ExtraLinesData(horizontalLines: [
                HorizontalLine(y: goal, color: AppColors.success, strokeWidth: 1.5, dashArray: [6, 4]),
              ]),
        lineBarsData: [
          LineChartBarData(
            spots: [for (var i = 0; i < values.length; i++) FlSpot(i.toDouble(), values[i])],
            isCurved: true,
            color: accent,
            barWidth: 3,
            dotData: FlDotData(show: true),
            belowBarData: BarAreaData(
              show: true,
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [accent.withValues(alpha: 0.3), accent.withValues(alpha: 0)],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
