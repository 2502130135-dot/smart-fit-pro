import 'dart:convert';
import 'dart:isolate';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';

/// Una regla de la política de contraseñas.
class PasswordRule {
  final String label;
  final bool ok;
  const PasswordRule(this.label, this.ok);
}

/// Política de contraseñas seguras (basada en recomendaciones OWASP).
class PasswordPolicy {
  PasswordPolicy._();

  static const minLength = 8;

  /// Contraseñas comunes que se rechazan aunque cumplan las reglas.
  static const _common = {
    '12345678', '123456789', 'password', 'password1', 'contraseña', 'qwerty123',
    'abc12345', 'iloveyou', '11111111', 'admin123', 'smartfit', 'smartfit1',
    'Password1!', 'Qwerty123!', 'Abc123456!', 'Navidad2026!',
  };

  static List<PasswordRule> rules(String pw, {String username = ''}) {
    final u = username.trim().toLowerCase();
    return [
      PasswordRule('Mínimo $minLength caracteres', pw.length >= minLength),
      PasswordRule('Una letra mayúscula (A-Z)', RegExp(r'[A-ZÁÉÍÓÚÑ]').hasMatch(pw)),
      PasswordRule('Una letra minúscula (a-z)', RegExp(r'[a-záéíóúñ]').hasMatch(pw)),
      PasswordRule('Un número (0-9)', RegExp(r'\d').hasMatch(pw)),
      PasswordRule('Un símbolo (!@#\$%&*.-_)', RegExp(r'[^A-Za-z0-9ÁÉÍÓÚÑáéíóúñ\s]').hasMatch(pw)),
      PasswordRule('Sin espacios', pw.isNotEmpty && !pw.contains(' ')),
      PasswordRule('No contiene tu usuario',
          pw.isNotEmpty && (u.length < 3 || !pw.toLowerCase().contains(u))),
      PasswordRule('No es una contraseña común', pw.isNotEmpty && !_common.contains(pw)),
    ];
  }

  static bool isValid(String pw, {String username = ''}) =>
      rules(pw, username: username).every((r) => r.ok);

  static String? firstError(String pw, {String username = ''}) {
    for (final r in rules(pw, username: username)) {
      if (!r.ok) return 'Falta: ${r.label.toLowerCase()}';
    }
    return null;
  }

  /// Fuerza 0..4 (incluye bonus por longitud).
  static int strength(String pw, {String username = ''}) {
    if (pw.isEmpty) return 0;
    final passed = rules(pw, username: username).where((r) => r.ok).length;
    var score = (passed / 8 * 3).floor();
    if (passed == 8 && pw.length >= 12) score = 4;
    if (passed == 8 && score < 3) score = 3;
    return score.clamp(0, 4);
  }

  static String strengthLabel(int s) =>
      const ['Muy débil', 'Débil', 'Regular', 'Fuerte', 'Excelente'][s.clamp(0, 4)];

  static Color strengthColor(int s) => const [
        Color(0xFFFF4D4F),
        Color(0xFFFF7A45),
        Color(0xFFFFC233),
        Color(0xFF52C41A),
        Color(0xFF2ECC71),
      ][s.clamp(0, 4)];
}

/// Hash de contraseñas con PBKDF2-HMAC-SHA256 + sal aleatoria.
///
/// 15,000 iteraciones hacen que un ataque de fuerza bruta sea miles de veces más
/// lento. Se calcula en un Isolate para no congelar la interfaz.
class PasswordHasher {
  PasswordHasher._();

  static const iterations = 15000;

  static Future<String> hash(String password, String salt, int iterations) {
    if (iterations <= 1) return Future.value(_legacy(password, salt));
    return Isolate.run(() => _pbkdf2Hex(password, salt, iterations));
  }

  /// Comparación en tiempo constante (evita ataques de temporización).
  static bool equals(String a, String b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a.codeUnitAt(i) ^ b.codeUnitAt(i);
    }
    return diff == 0;
  }

  static String _legacy(String password, String salt) =>
      sha256.convert(utf8.encode('$salt::$password')).toString();

  static String _pbkdf2Hex(String password, String salt, int iterations) {
    final hmac = Hmac(sha256, utf8.encode(password));
    var u = hmac.convert([...utf8.encode(salt), 0, 0, 0, 1]).bytes;
    final out = List<int>.from(u);
    for (var i = 1; i < iterations; i++) {
      u = hmac.convert(u).bytes;
      for (var j = 0; j < out.length; j++) {
        out[j] ^= u[j];
      }
    }
    final sb = StringBuffer();
    for (final b in out) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }
}
