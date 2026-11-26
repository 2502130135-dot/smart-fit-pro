import 'dart:convert';
import 'dart:math';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:sqflite/sqflite.dart';

import '../../domain/password_policy.dart';
import '../db/app_database.dart';
import '../models/app_user.dart';

class AuthException implements Exception {
  final String message;
  const AuthException(this.message);
  @override
  String toString() => message;
}

/// Acceso a datos de usuarios.
///
/// Seguridad:
///  • Contraseñas con PBKDF2-HMAC-SHA256 (15,000 iteraciones) + sal única por usuario.
///  • Comparación en tiempo constante.
///  • Bloqueo temporal de la cuenta tras 5 intentos fallidos.
///  • Mensaje genérico ("usuario o contraseña incorrectos") para no revelar qué usuarios existen.
///  • Usuarios con hash antiguo (v1) se actualizan automáticamente al iniciar sesión.
class AuthRepository {
  AuthRepository(this._dbProvider);

  final AppDatabase _dbProvider;

  static const maxAttempts = 5;
  static const lockDuration = Duration(seconds: 60);
  static const _kBiometricUserId = 'biometric_user_id';

  Future<AppUser> register({
    required String username,
    required String password,
    required QuickAccess quickAccess,
  }) async {
    final error = PasswordPolicy.firstError(password, username: username);
    if (error != null) throw AuthException(error);

    final db = await _dbProvider.database;
    final exists = await db.query('users',
        where: 'username = ?', whereArgs: [username.trim()], limit: 1);
    if (exists.isNotEmpty) {
      throw const AuthException('Ese usuario ya está registrado.');
    }
    final salt = _newSalt();
    final user = AppUser(
      username: username.trim(),
      passwordHash: await PasswordHasher.hash(password, salt, PasswordHasher.iterations),
      salt: salt,
      quickAccess: quickAccess,
      createdAt: DateTime.now(),
      pwdIterations: PasswordHasher.iterations,
    );
    final id = await db.insert('users', user.toMap(),
        conflictAlgorithm: ConflictAlgorithm.abort);
    final saved = AppUser.fromMap({...user.toMap(), 'id': id});
    if (quickAccess != QuickAccess.none) {
      await setBiometricUser(id);
    }
    return saved;
  }

  Future<AppUser> login(String username, String password) async {
    final user = await findByUsername(username);
    if (user == null) {
      // Simula el costo del hash para no revelar si el usuario existe.
      await PasswordHasher.hash(password, 'x', PasswordHasher.iterations);
      throw const AuthException('Usuario o contraseña incorrectos.');
    }

    final locked = user.lockedUntil;
    if (locked != null && locked.isAfter(DateTime.now())) {
      final s = locked.difference(DateTime.now()).inSeconds + 1;
      throw AuthException('Cuenta bloqueada por seguridad. Intenta de nuevo en $s segundos.');
    }

    final hash = await PasswordHasher.hash(password, user.salt, user.pwdIterations);
    final db = await _dbProvider.database;

    if (!PasswordHasher.equals(hash, user.passwordHash)) {
      final attempts = user.failedAttempts + 1;
      if (attempts >= maxAttempts) {
        await db.update(
          'users',
          {
            'failed_attempts': 0,
            'locked_until': DateTime.now().add(lockDuration).toIso8601String(),
          },
          where: 'id = ?',
          whereArgs: [user.id],
        );
        throw AuthException(
            'Demasiados intentos fallidos. Cuenta bloqueada ${lockDuration.inSeconds} segundos.');
      }
      await db.update('users', {'failed_attempts': attempts},
          where: 'id = ?', whereArgs: [user.id]);
      final left = maxAttempts - attempts;
      throw AuthException(
          'Usuario o contraseña incorrectos. Te ${left == 1 ? 'queda 1 intento' : 'quedan $left intentos'}.');
    }

    // Éxito: reinicia contador y actualiza hash antiguo a PBKDF2.
    final updates = <String, Object?>{'failed_attempts': 0, 'locked_until': null};
    if (user.pwdIterations < PasswordHasher.iterations) {
      final salt = _newSalt();
      updates['salt'] = salt;
      updates['password_hash'] =
          await PasswordHasher.hash(password, salt, PasswordHasher.iterations);
      updates['pwd_iterations'] = PasswordHasher.iterations;
    }
    await db.update('users', updates, where: 'id = ?', whereArgs: [user.id]);
    return (await findById(user.id!))!;
  }

  Future<AppUser?> findByUsername(String username) async {
    final db = await _dbProvider.database;
    final rows = await db.query('users',
        where: 'username = ?', whereArgs: [username.trim()], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  Future<AppUser?> findById(int id) async {
    final db = await _dbProvider.database;
    final rows = await db.query('users', where: 'id = ?', whereArgs: [id], limit: 1);
    return rows.isEmpty ? null : AppUser.fromMap(rows.first);
  }

  /// Cambia la contraseña verificando la actual.
  Future<void> changePassword(AppUser user, String current, String newPassword) async {
    final fresh = await findById(user.id!);
    if (fresh == null) throw const AuthException('Usuario no encontrado.');
    final hash = await PasswordHasher.hash(current, fresh.salt, fresh.pwdIterations);
    if (!PasswordHasher.equals(hash, fresh.passwordHash)) {
      throw const AuthException('La contraseña actual no es correcta.');
    }
    if (current == newPassword) {
      throw const AuthException('La nueva contraseña debe ser diferente a la actual.');
    }
    await updatePassword(fresh, newPassword);
  }

  Future<void> updatePassword(AppUser user, String newPassword) async {
    final error = PasswordPolicy.firstError(newPassword, username: user.username);
    if (error != null) throw AuthException(error);
    final db = await _dbProvider.database;
    final salt = _newSalt();
    await db.update(
      'users',
      {
        'password_hash': await PasswordHasher.hash(newPassword, salt, PasswordHasher.iterations),
        'salt': salt,
        'pwd_iterations': PasswordHasher.iterations,
        'failed_attempts': 0,
        'locked_until': null,
      },
      where: 'id = ?',
      whereArgs: [user.id],
    );
  }

  // ---- Vinculación biométrica (SharedPreferences) ----

  Future<void> setBiometricUser(int userId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kBiometricUserId, userId);
  }

  Future<AppUser?> biometricUser() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt(_kBiometricUserId);
    if (id == null) return null;
    final user = await findById(id);
    if (user == null || user.quickAccess == QuickAccess.none) return null;
    return user;
  }

  String _newSalt() {
    final r = Random.secure();
    return base64UrlEncode(List<int>.generate(16, (_) => r.nextInt(256)));
  }
}
