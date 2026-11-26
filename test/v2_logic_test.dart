import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fit_pro/data/models/activity_type.dart';
import 'package:smart_fit_pro/data/models/workout.dart';
import 'package:smart_fit_pro/domain/password_policy.dart';
import 'package:smart_fit_pro/domain/stats_calculator.dart';

Workout _w(DateTime start, {double kcal = 100, int steps = 1000, double m = 1000}) => Workout(
      userId: 1,
      startedAt: start,
      endedAt: start.add(const Duration(minutes: 20)),
      durationSec: 1200,
      steps: steps,
      distanceM: m,
      gpsDistanceM: m,
      estimatedDistanceM: m,
      avgSpeedMps: 1,
      maxSpeedMps: 2,
      calories: kcal,
      dominantIntensity: Intensity.caminata,
      turns: 0,
    );

void main() {
  group('PasswordPolicy', () {
    test('rechaza contraseñas débiles', () {
      expect(PasswordPolicy.isValid('123456'), isFalse);
      expect(PasswordPolicy.isValid('password1'), isFalse);
      expect(PasswordPolicy.isValid('Abcdefgh1'), isFalse); // sin símbolo
    });

    test('rechaza contraseña que contiene el usuario', () {
      expect(PasswordPolicy.isValid('Daniel#2026x', username: 'daniel'), isFalse);
    });

    test('acepta contraseña fuerte', () {
      expect(PasswordPolicy.isValid('Nieve#Pista42', username: 'dani'), isTrue);
      expect(PasswordPolicy.strength('Nieve#Pista42', username: 'dani'), 4);
    });
  });

  group('StatsCalculator', () {
    final now = DateTime(2026, 12, 10, 18);

    test('semana: 7 barras y total de calorías', () {
      final ws = [
        _w(DateTime(2026, 12, 10, 8), kcal: 200),
        _w(DateTime(2026, 12, 9, 8), kcal: 150),
        _w(DateTime(2026, 11, 20, 8), kcal: 999), // fuera de la semana
      ];
      final r = StatsCalculator.compute(ws, StatsPeriod.semana, StatsMetric.calorias, now: now);
      expect(r.buckets.length, 7);
      expect(r.total, 350);
      expect(r.buckets.last.value, 200);
    });

    test('año: 12 meses', () {
      final r = StatsCalculator.compute([_w(DateTime(2026, 3, 1))], StatsPeriod.anio,
          StatsMetric.pasos, now: now);
      expect(r.buckets.length, 12);
      expect(r.buckets[2].value, 1000);
    });

    test('racha de días consecutivos', () {
      final ws = [
        _w(DateTime(2026, 12, 10)),
        _w(DateTime(2026, 12, 9)),
        _w(DateTime(2026, 12, 8)),
        _w(DateTime(2026, 12, 5)),
      ];
      expect(StatsCalculator.streak(ws, now: now), 3);
    });
  });

  group('ActivityType', () {
    test('correr quema más que caminar a la misma intensidad', () {
      expect(ActivityType.running.met(Intensity.trote),
          greaterThan(ActivityType.caminata.met(Intensity.trote)));
    });

    test('bici usa la velocidad del GPS', () {
      expect(ActivityType.bici.met(Intensity.descanso, speedMps: 6.5), greaterThan(6));
      expect(ActivityType.bici.countsSteps, isFalse);
    });
  });
}
