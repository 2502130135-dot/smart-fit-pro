import 'package:flutter/material.dart';

import '../data/models/user_profile.dart';
import '../data/repositories/profile_repository.dart';

/// Categoría de IMC (OMS).
class BmiCategory {
  final String label;
  final Color color;
  final String advice;
  const BmiCategory(this.label, this.color, this.advice);

  static BmiCategory of(double bmi) {
    if (bmi < 18.5) {
      return const BmiCategory('Bajo peso', Color(0xFF39A0FF),
          'Considera aumentar tu ingesta calórica con alimentos nutritivos.');
    }
    if (bmi < 25) {
      return const BmiCategory('Peso saludable', Color(0xFF2ECC71),
          '¡Excelente! Mantén tus hábitos de actividad y alimentación.');
    }
    if (bmi < 30) {
      return const BmiCategory('Sobrepeso', Color(0xFFFFC233),
          'Combina entrenamientos aeróbicos con una dieta balanceada.');
    }
    return const BmiCategory('Obesidad', Color(0xFFFF4D4F),
        'Te recomendamos consultar a un profesional de la salud.');
  }
}

/// Perfil, objetivos, peso e IMC del usuario activo.
class ProfileController extends ChangeNotifier {
  ProfileController(this._repo);

  final ProfileRepository _repo;

  UserProfile? _profile;
  List<WeightEntry> _weights = [];
  bool loading = false;

  UserProfile? get profile => _profile;
  List<WeightEntry> get weights => _weights;

  int get stepGoal => _profile?.stepGoal ?? 8000;
  double get weeklyKmGoal => _profile?.weeklyKmGoal ?? 15;
  int get dailyKcalGoal => _profile?.dailyKcalGoal ?? 400;
  double? get heightCm => _profile?.heightCm;

  double? get currentWeight => _weights.isEmpty ? null : _weights.last.kg;
  double? get startWeight => _weights.isEmpty ? null : _weights.first.kg;
  double? get maxWeight =>
      _weights.isEmpty ? null : _weights.map((w) => w.kg).reduce((a, b) => a > b ? a : b);
  double? get minWeight =>
      _weights.isEmpty ? null : _weights.map((w) => w.kg).reduce((a, b) => a < b ? a : b);
  double? get avgWeight => _weights.isEmpty
      ? null
      : _weights.fold<double>(0, (s, w) => s + w.kg) / _weights.length;

  /// Peso para calcular calorías (70 kg si no hay registros).
  double get weightForCalories => currentWeight ?? 70;

  /// IMC = peso (kg) / estatura (m)²
  double? get bmi {
    final w = currentWeight, h = heightCm;
    if (w == null || h == null || h <= 0) return null;
    final m = h / 100;
    return w / (m * m);
  }

  BmiCategory? get bmiCategory => bmi == null ? null : BmiCategory.of(bmi!);

  /// Rango de peso saludable para la estatura (IMC 18.5 – 24.9).
  (double, double)? get healthyRange {
    final h = heightCm;
    if (h == null) return null;
    final m = h / 100;
    return (18.5 * m * m, 24.9 * m * m);
  }

  /// Avance hacia la meta de peso (0..1), funciona para bajar o subir.
  double? get goalProgress {
    final s = startWeight, c = currentWeight, g = _profile?.goalWeightKg;
    if (s == null || c == null || g == null || s == g) return null;
    return ((s - c) / (s - g)).clamp(0.0, 1.0);
  }

  Future<void> load(int userId) async {
    loading = true;
    notifyListeners();
    _profile = await _repo.get(userId);
    _weights = await _repo.weights(userId);
    loading = false;
    notifyListeners();
  }

  Future<void> saveProfile(UserProfile p) async {
    await _repo.save(p);
    _profile = p;
    notifyListeners();
  }

  Future<void> addWeight(double kg) async {
    final p = _profile;
    if (p == null) return;
    await _repo.addWeight(p.userId, kg);
    _weights = await _repo.weights(p.userId);
    notifyListeners();
  }

  Future<void> deleteWeight(int id) async {
    final p = _profile;
    if (p == null) return;
    await _repo.deleteWeight(id);
    _weights = await _repo.weights(p.userId);
    notifyListeners();
  }

  void clear() {
    _profile = null;
    _weights = [];
    notifyListeners();
  }
}
