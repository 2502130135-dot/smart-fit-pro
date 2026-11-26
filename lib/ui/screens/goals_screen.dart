import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/profile_controller.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/common.dart';

/// Objetivos personales: pasos diarios, km por semana y calorías diarias.
class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});

  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  late double _steps;
  late double _km;
  late double _kcal;

  @override
  void initState() {
    super.initState();
    final p = context.read<ProfileController>();
    _steps = p.stepGoal.toDouble().clamp(2000.0, 30000.0);
    _km = p.weeklyKmGoal.clamp(5.0, 150.0);
    _kcal = p.dailyKcalGoal.toDouble().clamp(100.0, 2000.0);
  }

  Future<void> _save() async {
    final pc = context.read<ProfileController>();
    final prof = pc.profile;
    if (prof == null) return;
    await pc.saveProfile(prof.copyWith(
      stepGoal: _steps.round(),
      weeklyKmGoal: _km.roundToDouble(),
      dailyKcalGoal: _kcal.round(),
    ));
    if (!mounted) return;
    showSnack(context, 'Objetivos guardados 🎯', icon: Icons.check_circle);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Mis objetivos', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const Text('Ajusta tus metas. Se usan en el Inicio, la gráfica de calorías y el widget.',
              style: TextStyle(color: AppColors.textSecondary)),
          const SizedBox(height: 16),
          _GoalSlider(
            emoji: '👟',
            title: 'Pasos por día',
            value: _steps,
            min: 2000,
            max: 30000,
            divisions: 56,
            format: (v) => '${v.round()} pasos',
            hint: 'La OMS sugiere entre 7,000 y 10,000 pasos diarios.',
            onChanged: (v) => setState(() => _steps = v),
          ),
          _GoalSlider(
            emoji: '📍',
            title: 'Kilómetros por semana',
            value: _km,
            min: 5,
            max: 150,
            divisions: 145,
            format: (v) => '${v.round()} km',
            hint: 'Suma de todas tus actividades de lunes a domingo.',
            onChanged: (v) => setState(() => _km = v),
          ),
          _GoalSlider(
            emoji: '🔥',
            title: 'Calorías activas por día',
            value: _kcal,
            min: 100,
            max: 2000,
            divisions: 38,
            format: (v) => '${v.round()} kcal',
            hint: 'Aparece como línea verde en tu gráfica de calorías.',
            onChanged: (v) => setState(() => _kcal = v),
          ),
          const SizedBox(height: 10),
          GradientButton(label: 'Guardar objetivos', icon: Icons.save_rounded, onPressed: _save),
        ],
      ),
    );
  }
}

class _GoalSlider extends StatelessWidget {
  const _GoalSlider({
    required this.emoji,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.format,
    required this.hint,
    required this.onChanged,
  });

  final String emoji;
  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String Function(double) format;
  final String hint;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: FitCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(emoji, style: const TextStyle(fontSize: 26)),
                const SizedBox(width: 10),
                Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16))),
                Text(format(value),
                    style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900, fontSize: 18)),
              ],
            ),
            Slider(value: value, min: min, max: max, divisions: divisions, onChanged: onChanged),
            Text(hint, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
          ],
        ),
      ),
    );
  }
}
