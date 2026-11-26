/// Perfil físico y objetivos del usuario (tabla `profiles`).
class UserProfile {
  final int userId;
  final double? heightCm;
  final String? sex; // 'H' hombre, 'M' mujer
  final int? birthYear;
  final double? goalWeightKg;
  final int stepGoal;
  final double weeklyKmGoal;
  final int dailyKcalGoal;

  const UserProfile({
    required this.userId,
    this.heightCm,
    this.sex,
    this.birthYear,
    this.goalWeightKg,
    this.stepGoal = 8000,
    this.weeklyKmGoal = 15,
    this.dailyKcalGoal = 400,
  });

  int? get age => birthYear == null ? null : DateTime.now().year - birthYear!;

  Map<String, Object?> toMap() => {
        'user_id': userId,
        'height_cm': heightCm,
        'sex': sex,
        'birth_year': birthYear,
        'goal_weight_kg': goalWeightKg,
        'step_goal': stepGoal,
        'weekly_km_goal': weeklyKmGoal,
        'daily_kcal_goal': dailyKcalGoal,
      };

  factory UserProfile.fromMap(Map<String, Object?> m) => UserProfile(
        userId: m['user_id'] as int,
        heightCm: (m['height_cm'] as num?)?.toDouble(),
        sex: m['sex'] as String?,
        birthYear: m['birth_year'] as int?,
        goalWeightKg: (m['goal_weight_kg'] as num?)?.toDouble(),
        stepGoal: (m['step_goal'] as int?) ?? 8000,
        weeklyKmGoal: (m['weekly_km_goal'] as num?)?.toDouble() ?? 15,
        dailyKcalGoal: (m['daily_kcal_goal'] as int?) ?? 400,
      );

  UserProfile copyWith({
    double? heightCm,
    String? sex,
    int? birthYear,
    double? goalWeightKg,
    int? stepGoal,
    double? weeklyKmGoal,
    int? dailyKcalGoal,
  }) =>
      UserProfile(
        userId: userId,
        heightCm: heightCm ?? this.heightCm,
        sex: sex ?? this.sex,
        birthYear: birthYear ?? this.birthYear,
        goalWeightKg: goalWeightKg ?? this.goalWeightKg,
        stepGoal: stepGoal ?? this.stepGoal,
        weeklyKmGoal: weeklyKmGoal ?? this.weeklyKmGoal,
        dailyKcalGoal: dailyKcalGoal ?? this.dailyKcalGoal,
      );
}

/// Registro de peso (tabla `weights`).
class WeightEntry {
  final int? id;
  final int userId;
  final double kg;
  final DateTime recordedAt;

  const WeightEntry({this.id, required this.userId, required this.kg, required this.recordedAt});

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'kg': kg,
        'recorded_at': recordedAt.toIso8601String(),
      };

  factory WeightEntry.fromMap(Map<String, Object?> m) => WeightEntry(
        id: m['id'] as int?,
        userId: m['user_id'] as int,
        kg: (m['kg'] as num).toDouble(),
        recordedAt: DateTime.parse(m['recorded_at'] as String),
      );
}
