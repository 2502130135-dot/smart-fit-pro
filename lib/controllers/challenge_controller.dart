import 'package:flutter/foundation.dart';

import '../data/models/challenge.dart';
import '../data/models/workout.dart';
import '../data/repositories/challenge_repository.dart';
import '../data/repositories/workout_repository.dart';

/// Retos: catálogo + progreso calculado con el historial de entrenamientos.
class ChallengeController extends ChangeNotifier {
  ChallengeController(this._repo, this._workouts);

  final ChallengeRepository _repo;
  final WorkoutRepository _workouts;

  int? _userId;
  List<ChallengeProgress> _items = [];
  bool loading = false;

  /// Retos recién completados (para mostrar la medalla una sola vez).
  final List<ChallengeDef> newlyCompleted = [];

  List<ChallengeProgress> get all => _items;
  List<ChallengeProgress> get active =>
      _items.where((c) => c.status == ChallengeStatus.active).toList();
  List<ChallengeProgress> get completed =>
      _items.where((c) => c.status == ChallengeStatus.completed).toList();
  List<ChallengeProgress> get available => _items
      .where((c) => c.status == ChallengeStatus.available || c.status == ChallengeStatus.expired)
      .toList();

  Future<void> load(int userId) async {
    _userId = userId;
    loading = true;
    notifyListeners();
    final accepted = await _repo.listByUser(userId);
    final workouts = await _workouts.listByUser(userId);

    final items = <ChallengeProgress>[];
    for (final def in ChallengeDef.catalog) {
      // El registro más reciente de ese reto (pueden repetirse si expiran)
      UserChallenge? uc;
      for (final a in accepted) {
        if (a.code == def.code) {
          uc = a;
          break;
        }
      }
      final value = uc == null ? 0.0 : _progress(def, uc, workouts);
      final p = ChallengeProgress(def, uc, value);
      if (uc != null && uc.completedAt == null && value >= def.target && uc.id != null) {
        await _repo.markCompleted(uc.id!);
        newlyCompleted.add(def);
      }
      items.add(p);
    }
    _items = items;
    loading = false;
    notifyListeners();
  }

  double _progress(ChallengeDef def, UserChallenge uc, List<Workout> ws) {
    final end = uc.acceptedAt.add(Duration(days: def.days));
    final inWindow = ws.where((w) =>
        !w.startedAt.isBefore(uc.acceptedAt) &&
        w.startedAt.isBefore(end) &&
        (def.activity == null || w.activity == def.activity));
    return switch (def.metric) {
      ChallengeMetric.distanceKm => inWindow.fold<double>(0, (s, w) => s + w.distanceM / 1000),
      ChallengeMetric.steps => inWindow.fold<double>(0, (s, w) => s + w.steps),
      ChallengeMetric.workouts => inWindow.length.toDouble(),
      ChallengeMetric.calories => inWindow.fold<double>(0, (s, w) => s + w.calories),
    };
  }

  Future<void> accept(String code) async {
    final id = _userId;
    if (id == null) return;
    await _repo.accept(id, code);
    await load(id);
  }

  Future<void> abandon(ChallengeProgress p) async {
    final id = _userId;
    final ucId = p.user?.id;
    if (id == null || ucId == null) return;
    await _repo.abandon(ucId);
    await load(id);
  }

  List<ChallengeDef> takeNewlyCompleted() {
    final list = List.of(newlyCompleted);
    newlyCompleted.clear();
    return list;
  }

  void clear() {
    _userId = null;
    _items = [];
    newlyCompleted.clear();
    notifyListeners();
  }
}
