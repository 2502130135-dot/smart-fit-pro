import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Base de datos local SQLite (RF-06: Persistencia).
///
/// v1: users, workouts, route_points
/// v2: + seguridad de contraseña (PBKDF2 / bloqueo), tipo de actividad,
///       profiles (estatura y objetivos), weights (historial de peso),
///       challenges (retos aceptados)
///
/// `onUpgrade` migra sin perder datos a quien ya tenía la v1 instalada.
class AppDatabase {
  AppDatabase._();
  static final AppDatabase instance = AppDatabase._();

  static const _dbName = 'smart_fit_pro.db';
  static const _dbVersion = 2;

  Database? _db;

  Future<Database> get database async => _db ??= await _open();

  Future<Database> _open() async {
    final dir = await getDatabasesPath();
    return openDatabase(
      p.join(dir, _dbName),
      version: _dbVersion,
      onConfigure: (db) => db.execute('PRAGMA foreign_keys = ON'),
      onCreate: (db, version) async {
        await _createV1(db);
        await _migrateToV2(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) await _migrateToV2(db);
      },
    );
  }

  Future<void> _createV1(Database db) async {
    await db.execute('''
      CREATE TABLE users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        username TEXT NOT NULL UNIQUE COLLATE NOCASE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        quick_access TEXT NOT NULL DEFAULT 'none',
        created_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE workouts (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        started_at TEXT NOT NULL,
        ended_at TEXT NOT NULL,
        duration_sec INTEGER NOT NULL,
        steps INTEGER NOT NULL,
        distance_m REAL NOT NULL,
        gps_distance_m REAL NOT NULL,
        estimated_distance_m REAL NOT NULL,
        avg_speed_mps REAL NOT NULL,
        max_speed_mps REAL NOT NULL,
        calories REAL NOT NULL,
        dominant_intensity TEXT NOT NULL,
        turns INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE route_points (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        workout_id INTEGER NOT NULL REFERENCES workouts(id) ON DELETE CASCADE,
        seq INTEGER NOT NULL,
        lat REAL NOT NULL,
        lng REAL NOT NULL
      )
    ''');

    await db.execute('CREATE INDEX idx_workouts_user ON workouts(user_id, started_at DESC)');
    await db.execute('CREATE INDEX idx_points_workout ON route_points(workout_id, seq)');
  }

  Future<void> _migrateToV2(Database db) async {
    // Seguridad de contraseña
    await db.execute('ALTER TABLE users ADD COLUMN pwd_iterations INTEGER NOT NULL DEFAULT 1');
    await db.execute('ALTER TABLE users ADD COLUMN failed_attempts INTEGER NOT NULL DEFAULT 0');
    await db.execute('ALTER TABLE users ADD COLUMN locked_until TEXT');

    // Tipo de actividad
    await db.execute(
        "ALTER TABLE workouts ADD COLUMN activity_type TEXT NOT NULL DEFAULT 'caminata'");

    await db.execute('''
      CREATE TABLE profiles (
        user_id INTEGER PRIMARY KEY REFERENCES users(id) ON DELETE CASCADE,
        height_cm REAL,
        sex TEXT,
        birth_year INTEGER,
        goal_weight_kg REAL,
        step_goal INTEGER NOT NULL DEFAULT 8000,
        weekly_km_goal REAL NOT NULL DEFAULT 15,
        daily_kcal_goal INTEGER NOT NULL DEFAULT 400
      )
    ''');

    await db.execute('''
      CREATE TABLE weights (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        kg REAL NOT NULL,
        recorded_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE challenges (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        user_id INTEGER NOT NULL REFERENCES users(id) ON DELETE CASCADE,
        code TEXT NOT NULL,
        accepted_at TEXT NOT NULL,
        completed_at TEXT
      )
    ''');

    await db.execute('CREATE INDEX idx_weights_user ON weights(user_id, recorded_at)');
    await db.execute('CREATE INDEX idx_challenges_user ON challenges(user_id, code)');
  }
}
