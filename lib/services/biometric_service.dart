import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

import '../data/models/app_user.dart';

/// Resultado de un intento de autenticación biométrica.
class BiometricResult {
  final bool success;
  final String message;
  const BiometricResult(this.success, this.message);
}

/// Disponibilidad biométrica del dispositivo.
class BiometricStatus {
  final bool hardware;
  final bool enrolled;
  final bool fingerprint;
  final bool face;
  final bool weak; // biometría "débil" que el sistema permite usar (rostro 2D en muchos Android)
  const BiometricStatus({
    required this.hardware,
    required this.enrolled,
    required this.fingerprint,
    required this.face,
    this.weak = false,
  });

  bool get ready => hardware && enrolled;
}

/// Sensor 1: Huella dactilar (RF-01) mediante la Biometric API (local_auth).
class BiometricService {
  final LocalAuthentication _auth = LocalAuthentication();

  Future<BiometricStatus> status() async {
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      final types = await _auth.getAvailableBiometrics();
      final hasFinger = types.contains(BiometricType.fingerprint) ||
          types.contains(BiometricType.strong);
      return BiometricStatus(
        hardware: supported && canCheck,
        enrolled: types.isNotEmpty,
        fingerprint: hasFinger,
        face: types.contains(BiometricType.face),
        weak: types.contains(BiometricType.weak),
      );
    } on PlatformException catch (e) {
      debugPrint('[Biometric] status error: $e');
      return const BiometricStatus(
          hardware: false, enrolled: false, fingerprint: false, face: false);
    } on LocalAuthException catch (e) {
      debugPrint('[Biometric] status error: ${e.code}');
      return const BiometricStatus(
          hardware: false, enrolled: false, fingerprint: false, face: false);
    }
  }

  /// Verifica si el método elegido puede usarse en este dispositivo.
  Future<String?> validateMethod(QuickAccess method) async {
    if (method == QuickAccess.none) return null;
    final s = await status();
    if (!s.hardware) {
      return 'Tu dispositivo no cuenta con sensor biométrico compatible.';
    }
    if (!s.enrolled) {
      return 'No tienes huellas/rostro registrados. Regístralos en Ajustes > Seguridad.';
    }
    if (method == QuickAccess.face && !s.face && !s.weak) {
      return 'Tu teléfono tiene desbloqueo facial solo con cámara, pero Android no permite '
          'que otras apps lo usen por seguridad. Elige "Huella dactilar".';
    }
    return null;
  }

  /// Solicita la huella registrada en el dispositivo (solo biometría, sin PIN).
  Future<BiometricResult> authenticate({
    String reason = 'Coloca tu dedo en el sensor para acceder a Smart Fit Pro',
  }) async {
    try {
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
      return ok
          ? const BiometricResult(true, '¡Huella verificada! Acceso concedido.')
          : const BiometricResult(false, 'No se pudo verificar la huella.');
    } on LocalAuthException catch (e) {
      return BiometricResult(false, _messageFor(e.code));
    } on PlatformException catch (e) {
      return BiometricResult(false, 'Error del sensor biométrico: ${e.message ?? e.code}');
    }
  }

  String _messageFor(LocalAuthExceptionCode code) {
    switch (code) {
      case LocalAuthExceptionCode.userCanceled:
      case LocalAuthExceptionCode.systemCanceled:
        return 'Autenticación cancelada.';
      case LocalAuthExceptionCode.noBiometricHardware:
        return 'Este dispositivo no tiene sensor de huella.';
      case LocalAuthExceptionCode.noBiometricsEnrolled:
      case LocalAuthExceptionCode.noCredentialsSet:
        return 'No hay huellas registradas en el dispositivo.';
      case LocalAuthExceptionCode.temporaryLockout:
        return 'Demasiados intentos fallidos. Intenta de nuevo en 30 segundos.';
      case LocalAuthExceptionCode.biometricLockout:
        return 'Sensor bloqueado. Desbloquea el teléfono con tu PIN y reintenta.';
      case LocalAuthExceptionCode.timeout:
        return 'Se agotó el tiempo para colocar tu huella.';
      case LocalAuthExceptionCode.authInProgress:
        return 'Ya hay una verificación en curso.';
      case LocalAuthExceptionCode.biometricHardwareTemporarilyUnavailable:
        return 'El sensor no está disponible en este momento.';
      default:
        return 'Huella no reconocida. Intenta nuevamente.';
    }
  }
}