import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:smart_fit_pro/data/models/workout.dart';
import 'package:smart_fit_pro/domain/motion_processor.dart';
import 'package:smart_fit_pro/domain/orientation_processor.dart';

void main() {
  group('MotionProcessor (acelerómetro)', () {
    test('teléfono quieto → Descanso y 0 pasos', () {
      final m = MotionProcessor();
      var t = DateTime(2026);
      for (var i = 0; i < 60; i++) {
        m.add(0, 0, 9.81, t);
        t = t.add(const Duration(milliseconds: 66));
      }
      expect(m.intensity, Intensity.descanso);
      expect(m.detectedSteps, 0);
    });

    test('oscilación de ~2 Hz → detecta zancadas y deja de ser Descanso', () {
      final m = MotionProcessor();
      var t = DateTime(2026);
      for (var i = 0; i < 150; i++) {
        final s = 4.0 * sin(2 * pi * 2 * i * 0.066); // 2 pasos/s, 4 m/s²
        m.add(0, s, 9.81 + s, t);
        t = t.add(const Duration(milliseconds: 66));
      }
      expect(m.detectedSteps, greaterThan(10));
      expect(m.intensity, isNot(Intensity.descanso));
    });

    test('teléfono vertical → pitch ≈ 90°', () {
      final m = MotionProcessor();
      for (var i = 0; i < 30; i++) {
        m.add(0, 9.81, 0, DateTime(2026).add(Duration(milliseconds: 66 * i)));
      }
      expect(m.accelPitch, closeTo(90, 1));
    });
  });

  group('OrientationProcessor (giroscopio)', () {
    test('giro rápido en Z cuenta un giro', () {
      final o = OrientationProcessor();
      var t = DateTime(2026);
      for (var i = 0; i < 10; i++) {
        o.add(0, 0, 3.0, t, accelPitch: 0, accelRoll: 0);
        t = t.add(const Duration(milliseconds: 66));
      }
      expect(o.turns, 1);
      expect(o.yaw, greaterThan(0));
    });

    test('sin rotación → Horizontal', () {
      final o = OrientationProcessor();
      o.add(0, 0, 0, DateTime(2026), accelPitch: 0, accelRoll: 0);
      expect(o.orientationLabel, 'Horizontal');
    });
  });
}
