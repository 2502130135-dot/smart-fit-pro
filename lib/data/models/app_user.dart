/// Método de acceso rápido elegido en el registro.
enum QuickAccess { none, fingerprint, face }

extension QuickAccessX on QuickAccess {
  String get dbValue => name;
  String get label => switch (this) {
        QuickAccess.fingerprint => 'Huella dactilar',
        QuickAccess.face => 'Reconocimiento facial',
        QuickAccess.none => 'Ninguno',
      };

  static QuickAccess parse(String? v) => QuickAccess.values.firstWhere(
        (e) => e.name == v,
        orElse: () => QuickAccess.none,
      );
}

class AppUser {
  final int? id;
  final String username;
  final String passwordHash;
  final String salt;
  final QuickAccess quickAccess;
  final DateTime createdAt;
  final int pwdIterations; // 1 = hash antiguo (SHA-256 simple), >1 = PBKDF2
  final int failedAttempts;
  final DateTime? lockedUntil;

  const AppUser({
    this.id,
    required this.username,
    required this.passwordHash,
    required this.salt,
    required this.quickAccess,
    required this.createdAt,
    this.pwdIterations = 1,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  Map<String, Object?> toMap() => {
        if (id != null) 'id': id,
        'username': username,
        'password_hash': passwordHash,
        'salt': salt,
        'quick_access': quickAccess.dbValue,
        'created_at': createdAt.toIso8601String(),
        'pwd_iterations': pwdIterations,
        'failed_attempts': failedAttempts,
        'locked_until': lockedUntil?.toIso8601String(),
      };

  factory AppUser.fromMap(Map<String, Object?> m) => AppUser(
        id: m['id'] as int?,
        username: m['username'] as String,
        passwordHash: m['password_hash'] as String,
        salt: m['salt'] as String,
        quickAccess: QuickAccessX.parse(m['quick_access'] as String?),
        createdAt: DateTime.parse(m['created_at'] as String),
        pwdIterations: (m['pwd_iterations'] as int?) ?? 1,
        failedAttempts: (m['failed_attempts'] as int?) ?? 0,
        lockedUntil: m['locked_until'] == null
            ? null
            : DateTime.parse(m['locked_until'] as String),
      );
}
