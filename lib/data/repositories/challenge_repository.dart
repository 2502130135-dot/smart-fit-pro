import '../db/app_database.dart';
import '../models/challenge.dart';

/// Retos aceptados por el usuario.
class ChallengeRepository {
  ChallengeRepository(this._dbProvider);

  final AppDatabase _dbProvider;

  Future<List<UserChallenge>> listByUser(int userId) async {
    final db = await _dbProvider.database;
    final rows = await db.query('challenges',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'accepted_at DESC');
    return rows.map(UserChallenge.fromMap).toList();
  }

  Future<void> accept(int userId, String code) async {
    final db = await _dbProvider.database;
    await db.insert(
      'challenges',
      UserChallenge(userId: userId, code: code, acceptedAt: DateTime.now()).toMap(),
    );
  }

  Future<void> markCompleted(int id) async {
    final db = await _dbProvider.database;
    await db.update('challenges', {'completed_at': DateTime.now().toIso8601String()},
        where: 'id = ?', whereArgs: [id]);
  }

  Future<void> abandon(int id) async {
    final db = await _dbProvider.database;
    await db.delete('challenges', where: 'id = ?', whereArgs: [id]);
  }
}
