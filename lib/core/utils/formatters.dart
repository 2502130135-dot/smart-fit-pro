import 'package:intl/intl.dart';

/// Funciones de formato reutilizables en toda la UI.
class Fmt {
  Fmt._();

  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  static String km(double meters) => (meters / 1000).toStringAsFixed(2);

  static String distance(double meters) =>
      meters < 1000 ? '${meters.toStringAsFixed(0)} m' : '${km(meters)} km';

  /// Velocidad en km/h a partir de m/s.
  static String kmh(double mps) => (mps * 3.6).toStringAsFixed(1);

  /// Ritmo (min/km) a partir de m/s.
  static String pace(double mps) {
    if (mps < 0.3) return '--:--';
    final secPerKm = 1000 / mps;
    final m = secPerKm ~/ 60;
    final s = (secPerKm % 60).round().toString().padLeft(2, '0');
    return '$m:$s';
  }

  static String date(DateTime d) =>
      DateFormat('dd MMM yyyy · HH:mm', 'es').format(d);

  static String shortDate(DateTime d) => DateFormat('dd/MM', 'es').format(d);

  static String coord(double v) => v.toStringAsFixed(6);
}
