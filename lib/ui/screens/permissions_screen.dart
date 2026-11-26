import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../services/biometric_service.dart';
import '../../services/permission_service.dart';
import '../widgets/common.dart';
import 'home_shell.dart';

/// Centro de permisos (RNF-02): explica cada permiso y lo solicita en tiempo de
/// ejecución con un diálogo informativo previo.
class PermissionsScreen extends StatefulWidget {
  const PermissionsScreen({super.key, this.continueToHome = false});

  /// true = flujo de onboarding (al terminar va al Home).
  final bool continueToHome;

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen> with WidgetsBindingObserver {
  final _ps = PermissionService();
  final Map<AppPermission, PermissionStatus> _status = {};
  BiometricStatus? _bio;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Al volver de Ajustes del sistema refrescamos el estado.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    final bio = await context.read<AuthController>().biometric.status();
    for (final p in AppPermission.values) {
      _status[p] = await _ps.status(p);
    }
    if (mounted) setState(() => _bio = bio);
  }

  Future<void> _request(AppPermission p) async {
    await _ps.request(context, p);
    await _refresh();
  }

  Future<void> _requestAll() async {
    for (final p in AppPermission.values) {
      if (!mounted) return;
      if (_status[p]?.isGranted != true) await _ps.request(context, p);
    }
    await _refresh();
  }

  void _continue() {
    if (widget.continueToHome) {
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const HomeShell()),
        (_) => false,
      );
    } else {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final allGranted = AppPermission.values.every((p) => _status[p]?.isGranted == true);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Permisos', style: TextStyle(fontWeight: FontWeight.w800)),
        automaticallyImplyLeading: !widget.continueToHome,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          const Text(
            'Para medir tu entrenamiento necesitamos acceso a algunos sensores. '
            'Puedes cambiar estos permisos cuando quieras.',
            style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
          ),
          const SizedBox(height: 20),
          for (final p in AppPermission.values) ...[
            _PermissionTile(
              info: PermissionService.info(p),
              status: _status[p],
              onRequest: () => _request(p),
            ),
            const SizedBox(height: 14),
          ],
          _BiometricTile(status: _bio),
          const SizedBox(height: 28),
          if (!allGranted) ...[
            GradientButton(
              label: 'Permitir todo',
              icon: Icons.verified_user_outlined,
              onPressed: _requestAll,
            ),
            const SizedBox(height: 12),
          ],
          OutlineOrangeButton(
            label: allGranted ? 'Continuar' : 'Continuar sin todos',
            icon: Icons.arrow_forward_rounded,
            onPressed: _continue,
          ),
          if (!allGranted)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Sin ubicación la distancia se estimará por pasos; sin actividad física '
                'los pasos se contarán con el acelerómetro.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
              ),
            ),
        ],
      ),
    );
  }
}

class _PermissionTile extends StatelessWidget {
  const _PermissionTile({required this.info, required this.status, required this.onRequest});

  final ({IconData icon, String title, String body}) info;
  final PermissionStatus? status;
  final VoidCallback onRequest;

  @override
  Widget build(BuildContext context) {
    final granted = status?.isGranted == true;
    final blocked = status?.isPermanentlyDenied == true;
    return FitCard(
      borderColor: granted ? AppColors.success.withValues(alpha: 0.6) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(
            icon: info.icon,
            title: info.title,
            trailing: StatusChip(
              label: granted ? 'Concedido' : (blocked ? 'Bloqueado' : 'Pendiente'),
              color: granted
                  ? AppColors.success
                  : (blocked ? AppColors.danger : AppColors.accent),
              icon: granted ? Icons.check : Icons.hourglass_empty_rounded,
            ),
          ),
          const SizedBox(height: 10),
          Text(info.body, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
          if (!granted) ...[
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonalIcon(
                onPressed: onRequest,
                icon: Icon(blocked ? Icons.settings : Icons.lock_open_rounded),
                label: Text(blocked ? 'Abrir ajustes' : 'Permitir'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _BiometricTile extends StatelessWidget {
  const _BiometricTile({required this.status});
  final BiometricStatus? status;

  @override
  Widget build(BuildContext context) {
    final s = status;
    final ready = s?.ready == true;
    final String text;
    if (s == null) {
      text = 'Verificando sensor biométrico…';
    } else if (!s.hardware) {
      text = 'Este dispositivo no tiene sensor biométrico. Usa usuario y contraseña.';
    } else if (!s.enrolled) {
      text = 'Tu teléfono tiene sensor, pero no hay huellas registradas. '
          'Agrégalas en Ajustes > Seguridad.';
    } else {
      text = 'La biometría no requiere un diálogo de permiso en Android: el sistema '
          'muestra su propio aviso seguro cada vez que validas tu huella.'
          '${s.fingerprint ? ' Huella detectada ✔' : ''}${s.face ? ' · Rostro detectado ✔' : ''}';
    }
    return FitCard(
      borderColor: ready ? AppColors.success.withValues(alpha: 0.6) : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CardTitle(
            icon: Icons.fingerprint,
            title: 'Biometría (huella)',
            trailing: StatusChip(
              label: ready ? 'Disponible' : 'No disponible',
              color: ready ? AppColors.success : AppColors.textSecondary,
              icon: ready ? Icons.check : Icons.block,
            ),
          ),
          const SizedBox(height: 10),
          Text(text, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        ],
      ),
    );
  }
}
