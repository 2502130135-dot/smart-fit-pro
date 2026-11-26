import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/password_policy.dart';
import '../../services/permission_service.dart';
import '../widgets/christmas_auth_layout.dart';
import '../widgets/common.dart';
import 'home_shell.dart';
import 'permissions_screen.dart';
import 'register_screen.dart';

/// Pantalla "Inicio de sesión" (boceto 2).
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.prefillUser});
  final String? prefillUser;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _userCtrl = TextEditingController(text: widget.prefillUser);
  final _passCtrl = TextEditingController();

  static const supportEmail = 'smartfitpro@correo.com';

  @override
  void initState() {
    super.initState();
    context.read<AuthController>().loadLinkedBiometric();
  }

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }

  Future<void> _login() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthController>();
    try {
      await auth.login(_userCtrl.text, _passCtrl.text);
      if (!mounted) return;
      await _goHome();
    } on AuthException catch (e) {
      if (!mounted) return;
      showResultDialog(context, success: false, title: 'No se pudo iniciar sesión', message: e.message);
    }
  }

  /// Sensor 1 – Huella: alerta de éxito o fallo y acceso solo si es válida.
  Future<void> _loginBiometric() async {
    final auth = context.read<AuthController>();
    final res = await auth.loginWithBiometrics();
    if (!mounted) return;
    await showResultDialog(
      context,
      success: res.success,
      title: res.success ? '¡Acceso concedido!' : 'Acceso denegado',
      message: res.success
          ? 'Bienvenido de nuevo, ${auth.user?.username}. ${res.message}'
          : res.message,
      buttonText: res.success ? 'Entrar' : 'Reintentar',
    );
    if (res.success && mounted) await _goHome();
  }

  Future<void> _goHome() async {
    final ps = PermissionService();
    final allGranted = await ps.isGranted(AppPermission.location) &&
        await ps.isGranted(AppPermission.activity);
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) =>
            allGranted ? const HomeShell() : const PermissionsScreen(continueToHome: true),
      ),
      (_) => false,
    );
  }

  Future<void> _forgotPassword() async {
    final userCtrl = TextEditingController(text: _userCtrl.text);
    final passCtrl = TextEditingController();
    final key = GlobalKey<FormState>();
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.lock_reset_rounded, color: AppColors.accent, size: 42),
        title: const Text('Recuperar contraseña'),
        content: Form(
          key: key,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Por seguridad confirmaremos tu identidad con la huella vinculada a tu cuenta.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: userCtrl,
                decoration: const InputDecoration(labelText: 'Usuario'),
                validator: (v) => (v ?? '').trim().isEmpty ? 'Escribe tu usuario' : null,
              ),
              TextFormField(
                controller: passCtrl,
                obscureText: true,
                decoration: const InputDecoration(labelText: 'Nueva contraseña'),
                validator: (v) => PasswordPolicy.firstError(v ?? '', username: userCtrl.text),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancelar')),
          FilledButton.icon(
            onPressed: () {
              if (key.currentState!.validate()) Navigator.pop(ctx, true);
            },
            icon: const Icon(Icons.fingerprint),
            label: const Text('Verificar'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final res = await context.read<AuthController>().resetPassword(userCtrl.text, passCtrl.text);
    if (!mounted) return;
    showResultDialog(
      context,
      success: res.success,
      title: res.success ? 'Listo' : 'No se pudo cambiar',
      message: res.message,
    );
  }

  Future<void> _openMail() async {
    final uri = Uri(
      scheme: 'mailto',
      path: supportEmail,
      queryParameters: {'subject': 'Quejas y sugerencias - Smart Fit Pro'},
    );
    final ok = await launchUrl(uri);
    if (!ok && mounted) showSnack(context, 'No hay una app de correo configurada.');
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final isFace = auth.linkedMethod == QuickAccess.face;

    return ChristmasAuthLayout(
      children: [
        const GlowTitle('Inicio de sesión'),
        const SizedBox(height: 30),
        Form(
          key: _formKey,
          child: Column(
            children: [
              FitTextField(
                controller: _userCtrl,
                hint: 'Ingresa tu usuario',
                icon: Icons.person_outline_rounded,
                validator: (v) => (v ?? '').trim().isEmpty ? 'Ingresa tu usuario' : null,
              ),
              const SizedBox(height: 16),
              FitTextField(
                controller: _passCtrl,
                hint: 'Ingresa tu contraseña',
                icon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _login(),
                validator: (v) => (v ?? '').isEmpty ? 'Ingresa tu contraseña' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Center(
          child: TextButton(
            onPressed: _forgotPassword,
            child: Text(
              '¿Olvidaste tu contraseña? Haz clic aquí',
              style: TextStyle(
                  color: AppColors.accent, fontSize: 15, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        const SizedBox(height: 8),
        GradientButton(
          label: 'Iniciar',
          icon: Icons.login_rounded,
          loading: auth.busy,
          onPressed: _login,
        ),
        const SizedBox(height: 16),
        OutlineOrangeButton(
          label: 'Registrarme',
          icon: Icons.person_add_alt_1_outlined,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const RegisterScreen()),
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.border),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: auth.busy ? null : _loginBiometric,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 14),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(isFace ? Icons.face_retouching_natural : Icons.fingerprint,
                        color: AppColors.accent, size: 40),
                    const SizedBox(width: 14),
                    Text(isFace ? 'Reconocimiento facial' : 'Huella dactilar',
                        style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 22),
        GestureDetector(
          onTap: _openMail,
          child: Text.rich(
            TextSpan(children: [
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Icon(Icons.mail_outline_rounded, size: 20, color: Colors.white),
                ),
              ),
              TextSpan(text: 'Quejas y sugerencias al correo: '),
              TextSpan(
                text: supportEmail,
                style: TextStyle(color: AppColors.accent, fontWeight: FontWeight.w600),
              ),
            ]),
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14),
          ),
        ),
      ],
    );
  }
}
