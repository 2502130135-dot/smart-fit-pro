import 'package:flutter/material.dart';

import 'activity_type.dart';

/// Qué mide un reto.
enum ChallengeMetric { distanceKm, steps, workouts, calories }

extension ChallengeMetricX on ChallengeMetric {
  String unit(double v) => switch (this) {
        ChallengeMetric.distanceKm => '${v.toStringAsFixed(1)} km',
        ChallengeMetric.steps => '${v.toStringAsFixed(0)} pasos',
        ChallengeMetric.workouts => '${v.toStringAsFixed(0)} entrenamientos',
        ChallengeMetric.calories => '${v.toStringAsFixed(0)} kcal',
      };
}

/// Definición de un reto del catálogo.
class ChallengeDef {
  final String code;
  final String title;
  final String subtitle;
  final String description;
  final ChallengeMetric metric;
  final double target;
  final int days;
  final ActivityType? activity; // null = cualquier actividad
  final IconData icon;
  final List<Color> colors;
  final String medal;

  const ChallengeDef({
    required this.code,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.metric,
    required this.target,
    required this.days,
    this.activity,
    required this.icon,
    required this.colors,
    required this.medal,
  });

  String get compatible => activity == null ? 'Caminata, Running, Bicicleta, Montaña' : activity!.label;

  static ChallengeDef? byCode(String code) {
    for (final c in catalog) {
      if (c.code == code) return c;
    }
    return null;
  }

  static const catalog = <ChallengeDef>[
    ChallengeDef(
      code: 'navidad_25k',
      title: 'RETO NAVIDEÑO 25 KM',
      subtitle: 'Llega a Navidad en tu mejor forma',
      description: 'Acumula 25 km en 30 días con cualquier actividad. ¡El regalo eres tú!',
      metric: ChallengeMetric.distanceKm,
      target: 25,
      days: 30,
      icon: Icons.ac_unit_rounded,
      colors: [Color(0xFFD62828), Color(0xFF7F1D1D)],
      medal: '🎄',
    ),
    ChallengeDef(
      code: 'mes_30k',
      title: '1 MES, 30 KM',
      subtitle: 'El clásico de los corredores',
      description: 'Suma 30 km en un mes. Valen caminata, running, bici y montaña.',
      metric: ChallengeMetric.distanceKm,
      target: 30,
      days: 30,
      icon: Icons.flag_rounded,
      colors: [Color(0xFFFF7A00), Color(0xFF9A3412)],
      medal: '🏅',
    ),
    ChallengeDef(
      code: 'pasos_50k',
      title: '50,000 PASOS',
      subtitle: 'Una semana sin parar',
      description: 'Da 50,000 pasos en 7 días. ¡Unos 7,000 al día!',
      metric: ChallengeMetric.steps,
      target: 50000,
      days: 7,
      icon: Icons.directions_walk_rounded,
      colors: [Color(0xFF3B82F6), Color(0xFF1E3A8A)],
      medal: '👟',
    ),
    ChallengeDef(
      code: 'constancia_5',
      title: '5 ENTRENAMIENTOS',
      subtitle: 'La constancia gana',
      description: 'Completa 5 entrenamientos en 7 días.',
      metric: ChallengeMetric.workouts,
      target: 5,
      days: 7,
      icon: Icons.event_repeat_rounded,
      colors: [Color(0xFF22C55E), Color(0xFF14532D)],
      medal: '🔥',
    ),
    ChallengeDef(
      code: 'kcal_2000',
      title: 'QUEMA 2,000 KCAL',
      subtitle: 'Adiós a los romeritos 😅',
      description: 'Quema 2,000 kcal en 14 días con cualquier actividad.',
      metric: ChallengeMetric.calories,
      target: 2000,
      days: 14,
      icon: Icons.local_fire_department_rounded,
      colors: [Color(0xFFFF4FA3), Color(0xFF831843)],
      medal: '💪',
    ),
    ChallengeDef(
      code: 'bici_50k',
      title: '50 KM EN BICI',
      subtitle: 'Rueda hasta la meta',
      description: 'Pedalea 50 km en 30 días.',
      metric: ChallengeMetric.distanceKm,
      target: 50,
      days: 30,
      activity: ActivityType.bici,
      icon: Icons.directions_bike_rounded,
      colors: [Color(0xFF8B5CF6), Color(0xFF4C1D95)],
      medal: '🚴',
    ),
    ChallengeDef(
      code: 'montana_10k',
      title: '10 KM DE MONTAÑA',
      subtitle: 'Conquista la cima',
      description: 'Recorre 10 km de senderismo o montaña en 30 días.',
      metric: ChallengeMetric.distanceKm,
      target: 10,
      days: 30,
      activity: ActivityType.montana,
      icon: Icons.terrain_rounded,
      colors: [Color(0xFF0EA5E9), Color(0xFF0C4A6E)],
      medal: '⛰️',
    ),
  ];
}

/// Reto aceptado por el usuario (tabla `challenges`).
class UserChallenge {
  final int? id;
  final int userId;
  final String code;
  final DateTime acceptedAt;
  final DateTime? completedAt;

  const UserChallenge({
    this.id,
    required this.userId,
    required this.code,
    required this.acceptedAt,
    this.completedAt,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'user_id': userId,
        'code': code,
        'accepted_at': acceptedAt.toIso8601String(),
        'completed_at': completedAt?.toIso8601String(),
      };

  factory UserChallenge.fromMap(Map<String, Object?> m) => UserChallenge(
        id: m['id'] as int?,
        userId: m['user_id'] as int,
        code: m['code'] as String,
        acceptedAt: DateTime.parse(m['accepted_at'] as String),
        completedAt: m['completed_at'] == null ? null : DateTime.parse(m['completed_at'] as String),
      );
}

enum ChallengeStatus { available, active, completed, expired }

/// Reto + progreso calculado a partir del historial.
class ChallengeProgress {
  final ChallengeDef def;
  final UserChallenge? user;
  final double value;

  const ChallengeProgress(this.def, this.user, this.value);

  double get percent => (value / def.target).clamp(0.0, 1.0);

  DateTime? get endsAt => user?.acceptedAt.add(Duration(days: def.days));

  int get daysLeft {
    final e = endsAt;
    if (e == null) return def.days;
    final d = e.difference(DateTime.now()).inHours / 24;
    return d <= 0 ? 0 : d.ceil();
  }

  ChallengeStatus get status {
    final u = user;
    if (u == null) return ChallengeStatus.available;
    if (u.completedAt != null || value >= def.target) return ChallengeStatus.completed;
    if (DateTime.now().isAfter(endsAt!)) return ChallengeStatus.expired;
    return ChallengeStatus.active;
  }
}
