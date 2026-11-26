import 'package:flutter/foundation.dart';

import '../data/models/app_user.dart';
import '../data/repositories/auth_repository.dart';
import '../services/biometric_service.dart';

/// Lógica de autenticación (usuario/contraseña + huella dactilar).
class AuthController extends ChangeNotifier {
  AuthController(this._repo, this._bio);

  final AuthRepository _repo;
  final BiometricService _bio;

  AppUser? _user;
  AppUser? get user => _user;
  bool get isLoggedIn => _user != null;

  AppUser? _biometricUser;
  /// Método rápido vinculado en este dispositivo (para la etiqueta del botón de login).
  QuickAccess get linkedMethod => _biometricUser?.quickAccess ?? QuickAccess.fingerprint;
  bool get hasLinkedBiometric => _biometricUser != null;

  bool _busy = false;
  bool get busy => _busy;

  BiometricService get biometric => _bio;

  Future<void> loadLinkedBiometric() async {
    _biometricUser = await _repo.biometricUser();
    notifyListeners();
  }

  Future<T> _run<T>(Future<T> Function() task) async {
    _busy = true;
    notifyListeners();
    try {
      return await task();
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// Registro. Si se eligió acceso rápido, primero se valida la huella/rostro
  /// registrado en el dispositivo para vincularlo a la cuenta.
  Future<AppUser> register({
    required String username,
    required String password,
    required QuickAccess method,
  }) =>
      _run(() async {
        if (await _repo.findByUsername(username) != null) {
          throw const AuthException('Ese usuario ya está registrado.');
        }
        if (method != QuickAccess.none) {
          final problem = await _bio.validateMethod(method);
          if (problem != null) throw AuthException(problem);
          final res = await _bio.authenticate(
            reason: 'Verifica tu ${method == QuickAccess.face ? 'rostro' : 'huella'} '
                'para vincularla a tu cuenta de Smart Fit Pro',
          );
          if (!res.success) throw AuthException(res.message);
        }
        final user = await _repo.register(
          username: username,
          password: password,
          quickAccess: method,
        );
        if (method != QuickAccess.none) _biometricUser = user;
        return user;
      });

  Future<void> login(String username, String password) => _run(() async {
        _user = await _repo.login(username, password);
      });

  /// RF-01: acceso concedido solo tras validar la huella registrada.
  Future<BiometricResult> loginWithBiometrics() => _run(() async {
        final linked = await _repo.biometricUser();
        if (linked == null) {
          return const BiometricResult(
            false,
            'Aún no hay una cuenta vinculada a tu huella en este dispositivo. '
            'Regístrate y elige "Huella dactilar" como método de acceso rápido.',
          );
        }
        final res = await _bio.authenticate();
        if (res.success) {
          _user = linked;
          _biometricUser = linked;
        }
        return res;
      });

  /// Recuperación de contraseña validando la huella del dueño de la cuenta.
  Future<BiometricResult> resetPassword(String username, String newPassword) =>
      _run(() async {
        final user = await _repo.findByUsername(username);
        final linked = await _repo.biometricUser();
        if (user == null) {
          return const BiometricResult(false, 'El usuario no existe.');
        }
        if (linked == null || linked.id != user.id) {
          return const BiometricResult(
            false,
            'Esta cuenta no tiene huella vinculada en este dispositivo. '
            'Escríbenos a smartfitpro@correo.com para recuperarla.',
          );
        }
        final res = await _bio.authenticate(
            reason: 'Confirma tu huella para cambiar la contraseña');
        if (!res.success) return res;
        try {
          await _repo.updatePassword(user, newPassword);
        } on AuthException catch (e) {
          return BiometricResult(false, e.message);
        }
        return const BiometricResult(true, 'Contraseña actualizada correctamente.');
      });

  /// Cambiar contraseña desde el perfil (pide la actual).
  Future<void> changePassword(String current, String newPassword) => _run(() async {
        final u = _user;
        if (u == null) throw const AuthException('Inicia sesión de nuevo.');
        await _repo.changePassword(u, current, newPassword);
        _user = await _repo.findById(u.id!);
      });

  void logout() {
    _user = null;
    notifyListeners();
  }
}
