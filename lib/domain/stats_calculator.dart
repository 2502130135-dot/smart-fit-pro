import '../data/models/activity_type.dart';
import '../data/models/workout.dart';

enum StatsPeriod { semana, mes, anio }

enum StatsMetric { calorias, pasos, distancia, minutos }

extension StatsPeriodX on StatsPeriod {
  String get label => switch (this) {
        StatsPeriod.semana => 'Semana',
        StatsPeriod.mes => 'Mes',
        StatsPeriod.anio => 'Año',
      };
  String get previousLabel => switch (this) {
        StatsPeriod.semana => 'semana anterior',
        StatsPeriod.mes => 'mes anterior',
        StatsPeriod.anio => 'año anterior',
      };
}

extension StatsMetricX on StatsMetric {
  String get label => switch (this) {
        StatsMetric.calorias => 'Calorías',
        StatsMetric.pasos => 'Pasos',
        StatsMetric.distancia => 'Distancia',
        StatsMetric.minutos => 'Minutos',
      };
  String get unit => switch (this) {
        StatsMetric.calorias => 'kcal',
        StatsMetric.pasos => 'pasos',
        StatsMetric.distancia => 'km',
        StatsMetric.minutos => 'min',
      };

  double of(Workout w) => switch (this) {
        StatsMetric.calorias => w.calories,
        StatsMetric.pasos => w.steps.toDouble(),
        StatsMetric.distancia => w.distanceM / 1000,
        StatsMetric.minutos => w.durationSec / 60,
      };

  String format(double v) => this == StatsMetric.distancia
      ? v.toStringAsFixed(v < 10 ? 2 : 1)
      : v.toStringAsFixed(0);
}

class StatsBucket {
  final String label;
  final double value;
  const StatsBucket(this.label, this.value);
}

class StatsResult {
  final List<StatsBucket> buckets;
  final double total;
  final double previousTotal;
  final int workouts;
  final Map<ActivityType, int> byActivity;

  const StatsResult({
    required this.buckets,
    required this.total,
    required this.previousTotal,
    required this.workouts,
    required this.byActivity,
  });

  double get delta => total - previousTotal;
  double get maxValue => buckets.fold<double>(0, (m, b) => b.value > m ? b.value : m);
}

/// Resumen del día / semana para el Inicio y el widget.
class DaySummary {
  final int steps;
  final double kcal;
  final double km;
  final int minutes;
  final double weekKm;
  const DaySummary({this.steps = 0, this.kcal = 0, this.km = 0, this.minutes = 0, this.weekKm = 0});
}

/// Agrega el historial en barras para las gráficas (lógica pura y testeable).
class StatsCalculator {
  StatsCalculator._();

  static const _weekDays = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];
  static const _months = ['E', 'F', 'M', 'A', 'M', 'J', 'J', 'A', 'S', 'O', 'N', 'D'];

  static DateTime _d(DateTime t) => DateTime(t.year, t.month, t.day);

  static StatsResult compute(
    List<Workout> all,
    StatsPeriod period,
    StatsMetric metric, {
    DateTime? now,
  }) {
    final today = _d(now ?? DateTime.now());
    final buckets = <StatsBucket>[];
    late DateTime from, to, prevFrom;

    switch (period) {
      case StatsPeriod.semana:
      case StatsPeriod.mes:
        final days = period == StatsPeriod.semana ? 7 : 30;
        from = today.subtract(Duration(days: days - 1));
        to = today.add(const Duration(days: 1));
        prevFrom = from.subtract(Duration(days: days));
        for (var i = 0; i < days; i++) {
          final day = from.add(Duration(days: i));
          final v = all
              .where((w) => _d(w.startedAt) == day)
              .fold<double>(0, (s, w) => s + metric.of(w));
          final label = period == StatsPeriod.semana
              ? _weekDays[day.weekday - 1]
              : (i % 5 == 0 || i == days - 1 ? '${day.day}' : '');
          buckets.add(StatsBucket(label, v));
        }
        break;
      case StatsPeriod.anio:
        from = DateTime(today.year, 1, 1);
        to = DateTime(today.year + 1, 1, 1);
        prevFrom = DateTime(today.year - 1, 1, 1);
        for (var m = 1; m <= 12; m++) {
          final v = all
              .where((w) => w.startedAt.year == today.year && w.startedAt.month == m)
              .fold<double>(0, (s, w) => s + metric.of(w));
          buckets.add(StatsBucket(_months[m - 1], v));
        }
        break;
    }

    final inRange = all.where((w) => !w.startedAt.isBefore(from) && w.startedAt.isBefore(to));
    final prev = all.where((w) => !w.startedAt.isBefore(prevFrom) && w.startedAt.isBefore(from));
    final byActivity = <ActivityType, int>{};
    for (final w in inRange) {
      byActivity[w.activity] = (byActivity[w.activity] ?? 0) + 1;
    }

    return StatsResult(
      buckets: buckets,
      total: inRange.fold<double>(0, (s, w) => s + metric.of(w)),
      previousTotal: prev.fold<double>(0, (s, w) => s + metric.of(w)),
      workouts: inRange.length,
      byActivity: byActivity,
    );
  }

  static DaySummary today(List<Workout> all, {DateTime? now}) {
    final t = _d(now ?? DateTime.now());
    final monday = t.subtract(Duration(days: t.weekday - 1));
    final todays = all.where((w) => _d(w.startedAt) == t);
    final week = all.where((w) => !w.startedAt.isBefore(monday));
    return DaySummary(
      steps: todays.fold<int>(0, (s, w) => s + w.steps),
      kcal: todays.fold<double>(0, (s, w) => s + w.calories),
      km: todays.fold<double>(0, (s, w) => s + w.distanceM / 1000),
      minutes: todays.fold<int>(0, (s, w) => s + w.durationSec ~/ 60),
      weekKm: week.fold<double>(0, (s, w) => s + w.distanceM / 1000),
    );
  }

  /// Racha: días consecutivos (hasta hoy o ayer) con al menos un entrenamiento.
  static int streak(List<Workout> all, {DateTime? now}) {
    final days = all.map((w) => _d(w.startedAt)).toSet();
    var d = _d(now ?? DateTime.now());
    if (!days.contains(d)) d = d.subtract(const Duration(days: 1));
    var n = 0;
    while (days.contains(d)) {
      n++;
      d = d.subtract(const Duration(days: 1));
    }
    return n;
  }
}
