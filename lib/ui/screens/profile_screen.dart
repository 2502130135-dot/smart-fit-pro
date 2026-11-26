import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../controllers/challenge_controller.dart';
import '../../controllers/profile_controller.dart';
import '../../controllers/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/app_user.dart';
import '../widgets/common.dart';
import 'appearance_screen.dart';
import 'change_password_screen.dart';
import 'goals_screen.dart';
import 'permissions_screen.dart';
import 'sensors_screen.dart';
import 'weight_bmi_screen.dart';

/// Pestaña "Perfil": cuenta, peso/IMC, objetivos, apariencia, widget y seguridad.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.onLogout});
  final VoidCallback onLogout;

  void _push(BuildContext context, Widget screen) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthController>().user;
    final p = context.watch<ProfileController>();
    final s = context.watch<SettingsController>();
    final medals = context.watch<ChallengeController>().completed.length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        // Tarjeta de usuario
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: LinearGradient(
              colors: [AppColors.accentDark, AppColors.accent, AppColors.accentLight],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 32,
                backgroundColor: Colors.white,
                child: Text(
                  (user?.username.isNotEmpty ?? false) ? user!.username[0].toUpperCase() : '?',
                  style: TextStyle(
                      fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.accentDark),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user?.username ?? '',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 2),
                    Text(
                      '🏅 $medals medallas · ${user?.quickAccess == QuickAccess.none ? 'Sin biometría' : '🔒 ${user?.quickAccess.label}'}',
                      style: const TextStyle(color: Colors.white),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // Peso actual (estilo FITAPP)
        InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: () => _push(context, const WeightBmiScreen()),
          child: FitCard(
            child: Row(
              children: [
                const Text('⚖️', style: TextStyle(fontSize: 40)),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Peso actual', style: TextStyle(color: AppColors.textSecondary)),
                      Text(
                        p.currentWeight == null ? 'Registra tu peso' : '${p.currentWeight!.toStringAsFixed(1)} kg',
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
                      ),
                      if (p.bmi != null)
                        Text('IMC ${p.bmi!.toStringAsFixed(1)} · ${p.bmiCategory!.label}',
                            style: TextStyle(color: p.bmiCategory!.color, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                CircleAvatar(
                  backgroundColor: AppColors.accent,
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        const _Header('Mi entrenamiento'),
        _Tile(
          icon: Icons.track_changes_rounded,
          title: 'Objetivos',
          subtitle: '${p.stepGoal} pasos/día · ${p.weeklyKmGoal.toStringAsFixed(0)} km/semana · ${p.dailyKcalGoal} kcal/día',
          onTap: () => _push(context, const GoalsScreen()),
        ),
        _Tile(
          icon: Icons.monitor_weight_outlined,
          title: 'Peso e IMC',
          subtitle: 'Calcula tu IMC y sigue tu meta de peso',
          onTap: () => _push(context, const WeightBmiScreen()),
        ),

        const _Header('Apariencia'),
        _Tile(
          icon: Icons.palette_outlined,
          title: 'Tema y nieve',
          subtitle: '${s.palette.label} · Nieve ${s.snowEnabled ? 'activada ❄️' : 'desactivada'}',
          onTap: () => _push(context, const AppearanceScreen()),
        ),
        _Tile(
          icon: Icons.widgets_outlined,
          title: 'Widget en pantalla de inicio',
          subtitle: 'Ve tus pasos sin abrir la app',
          onTap: () => showDialog<void>(
            context: context,
            builder: (ctx) => AlertDialog(
              icon: Icon(Icons.widgets_rounded, color: AppColors.accent, size: 44),
              title: const Text('Agrega el widget'),
              content: const Text(
                '1. Mantén presionado un espacio vacío de tu pantalla de inicio.\n'
                '2. Toca "Widgets".\n'
                '3. Busca "Smart Fit Pro" y arrástralo a tu pantalla.\n\n'
                'Se actualiza cada vez que abres la app o terminas un entrenamiento.',
              ),
              actions: [
                FilledButton(onPressed: () => Navigator.pop(ctx), child: const Text('Entendido')),
              ],
            ),
          ),
        ),

        const _Header('Seguridad y sensores'),
        _Tile(
          icon: Icons.password_rounded,
          title: 'Cambiar contraseña',
          subtitle: 'PBKDF2 · bloqueo tras 5 intentos',
          onTap: () => _push(context, const ChangePasswordScreen()),
        ),
        _Tile(
          icon: Icons.verified_user_outlined,
          title: 'Permisos',
          subtitle: 'Ubicación, actividad física y biometría',
          onTap: () => _push(context, const PermissionsScreen()),
        ),
        _Tile(
          icon: Icons.sensors_rounded,
          title: 'Monitor de sensores',
          subtitle: 'Gráficas en vivo de acelerómetro y giroscopio',
          onTap: () => _push(context, const SensorsScreen()),
        ),
        const SizedBox(height: 18),
        OutlineOrangeButton(
          label: 'Cerrar sesión',
          icon: Icons.logout_rounded,
          color: AppColors.danger,
          onPressed: onLogout,
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 8),
        child: Text(text.toUpperCase(),
            style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
      );
}

class _Tile extends StatelessWidget {
  const _Tile({required this.icon, required this.title, required this.subtitle, required this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        child: ListTile(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          onTap: onTap,
          leading: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppColors.accent),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text(subtitle, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5)),
          trailing: const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ),
      ),
    );
  }
}
