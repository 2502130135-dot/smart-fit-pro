import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/password_policy.dart';
import '../widgets/common.dart';
import '../widgets/password_strength.dart';

/// Cambiar contraseña con política de seguridad y medidor de fuerza.
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void initState() {
    super.initState();
    _new.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _current.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    try {
      await context.read<AuthController>().changePassword(_current.text, _new.text);
      if (!mounted) return;
      await showResultDialog(context,
          success: true, title: 'Contraseña actualizada', message: 'Tu cuenta está más segura 🔒');
      if (mounted) Navigator.of(context).pop();
    } on AuthException catch (e) {
      if (!mounted) return;
      showResultDialog(context, success: false, title: 'No se pudo cambiar', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    final username = auth.user?.username ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Cambiar contraseña', style: TextStyle(fontWeight: FontWeight.w800))),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
          children: [
            const Text(
              'Tu contraseña se protege con PBKDF2-SHA256 (15,000 iteraciones) y una sal única. '
              'Tras 5 intentos fallidos la cuenta se bloquea 60 segundos.',
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 18),
            FitTextField(
              controller: _current,
              hint: 'Contraseña actual',
              icon: Icons.lock_clock_outlined,
              isPassword: true,
              validator: (v) => (v ?? '').isEmpty ? 'Escribe tu contraseña actual' : null,
            ),
            const SizedBox(height: 14),
            FitTextField(
              controller: _new,
              hint: 'Nueva contraseña',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
              validator: (v) => PasswordPolicy.firstError(v ?? '', username: username),
            ),
            PasswordStrength(password: _new.text, username: username),
            const SizedBox(height: 14),
            FitTextField(
              controller: _confirm,
              hint: 'Confirma la nueva contraseña',
              icon: Icons.lock_outline_rounded,
              isPassword: true,
              textInputAction: TextInputAction.done,
              validator: (v) => v != _new.text ? 'Las contraseñas no coinciden' : null,
            ),
            const SizedBox(height: 24),
            GradientButton(
              label: 'Guardar',
              icon: Icons.shield_outlined,
              loading: auth.busy,
              onPressed: _save,
            ),
          ],
        ),
      ),
    );
  }
}
