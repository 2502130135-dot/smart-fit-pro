import 'package:sqflite/sqflite.dart';

import '../db/app_database.dart';
import '../models/user_profile.dart';

/// Perfil (estatura, objetivos) e historial de peso.
class ProfileRepository {
  ProfileRepository(this._dbProvider);

  final AppDatabase _dbProvider;

  Future<UserProfile> get(int userId) async {
    final db = await _dbProvider.database;
    final rows = await db.query('profiles', where: 'user_id = ?', whereArgs: [userId], limit: 1);
    return rows.isEmpty ? UserProfile(userId: userId) : UserProfile.fromMap(rows.first);
  }

  Future<void> save(UserProfile p) async {
    final db = await _dbProvider.database;
    await db.insert('profiles', p.toMap(), conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<List<WeightEntry>> weights(int userId) async {
    final db = await _dbProvider.database;
    final rows = await db.query('weights',
        where: 'user_id = ?', whereArgs: [userId], orderBy: 'recorded_at ASC');
    return rows.map(WeightEntry.fromMap).toList();
  }

  Future<void> addWeight(int userId, double kg) async {
    final db = await _dbProvider.database;
    await db.insert(
      'weights',
      WeightEntry(userId: userId, kg: kg, recordedAt: DateTime.now()).toMap(),
    );
  }

  Future<void> deleteWeight(int id) async {
    final db = await _dbProvider.database;
    await db.delete('weights', where: 'id = ?', whereArgs: [id]);
  }
}
