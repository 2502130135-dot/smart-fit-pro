import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/auth_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/app_user.dart';
import '../../data/repositories/auth_repository.dart';
import '../../domain/password_policy.dart';
import '../widgets/christmas_auth_layout.dart';
import '../widgets/common.dart';
import '../widgets/password_strength.dart';
import 'permissions_screen.dart';

/// Pantalla "Regístrate" (boceto 1).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  QuickAccess _method = QuickAccess.fingerprint;

  @override
  void initState() {
    super.initState();
    // Redibuja el medidor de fuerza mientras se escribe
    _passCtrl.addListener(_refresh);
    _userCtrl.addListener(_refresh);
  }

  void _refresh() => setState(() {});

  @override
  void dispose() {
    _userCtrl.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  String? _validateUser(String? v) {
    final s = (v ?? '').trim();
    if (s.isEmpty) return 'Ingresa un usuario';
    if (s.length < 4) return 'Mínimo 4 caracteres';
    if (!RegExp(r'^[a-zA-Z0-9_.]+$').hasMatch(s)) {
      return 'Solo letras, números, punto y guion bajo';
    }
    return null;
  }

  String? _validatePass(String? v) =>
      PasswordPolicy.firstError(v ?? '', username: _userCtrl.text);

  Future<void> _register() async {
    if (!_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthController>();
    try {
      await auth.register(
        username: _userCtrl.text,
        password: _passCtrl.text,
        method: _method,
      );
      await auth.login(_userCtrl.text, _passCtrl.text);
      if (!mounted) return;
      await showResultDialog(
        context,
        success: true,
        title: '¡Cuenta creada!',
        message: _method == QuickAccess.none
            ? 'Tu cuenta está lista.'
            : '${_method.label} vinculada correctamente. '
                'La próxima vez podrás entrar con un solo toque.',
        buttonText: 'Continuar',
      );
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const PermissionsScreen(continueToHome: true)),
        (_) => false,
      );
    } on AuthException catch (e) {
      if (!mounted) return;
      showResultDialog(context, success: false, title: 'No se pudo registrar', message: e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = context.watch<AuthController>().busy;
    return ChristmasAuthLayout(
      children: [
        const DumbbellTitle('Regístrate'),
        const SizedBox(height: 26),
        Form(
          key: _formKey,
          child: Column(
            children: [
              FitTextField(
                controller: _userCtrl,
                hint: 'Usuario',
                icon: Icons.person_outline_rounded,
                validator: _validateUser,
              ),
              const SizedBox(height: 16),
              FitTextField(
                controller: _passCtrl,
                hint: 'Contraseña',
                icon: Icons.lock_outline_rounded,
                isPassword: true,
                validator: _validatePass,
              ),
              PasswordStrength(password: _passCtrl.text, username: _userCtrl.text),
              const SizedBox(height: 16),
              FitTextField(
                controller: _confirmCtrl,
                hint: 'Confirma tu contraseña',
                icon: Icons.lock_outline_rounded,
                isPassword: true,
                textInputAction: TextInputAction.done,
                validator: (v) => v != _passCtrl.text ? 'Las contraseñas no coinciden' : null,
              ),
            ],
          ),
        ),
        const SizedBox(height: 26),
        const LabeledDivider('Método de acceso rápido'),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: _QuickAccessCard(
                selected: _method == QuickAccess.fingerprint,
                icon: Icon(Icons.fingerprint, color: AppColors.accent, size: 42),
                label: 'Huella\ndactilar',
                onTap: () => setState(() => _method =
                    _method == QuickAccess.fingerprint ? QuickAccess.none : QuickAccess.fingerprint),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: _QuickAccessCard(
                selected: _method == QuickAccess.face,
                icon: const _FaceScanIcon(),
                label: 'Reconocimiento\nfacial',
                onTap: () => setState(() =>
                    _method = _method == QuickAccess.face ? QuickAccess.none : QuickAccess.face),
              ),
            ),
          ],
        ),
        const SizedBox(height: 26),
        GradientButton(
          label: 'Registrarme ya',
          icon: Icons.manage_accounts_outlined,
          loading: busy,
          onPressed: _register,
        ),
        const SizedBox(height: 14),
        Center(
          child: TextButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: Text(
              '¿Ya tienes cuenta? Inicia sesión',
              style: TextStyle(color: AppColors.accent, fontSize: 17, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickAccessCard extends StatelessWidget {
  const _QuickAccessCard({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final Widget icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: selected ? AppColors.accent : AppColors.border,
          width: selected ? 2 : 1.2,
        ),
        boxShadow: selected
            ? [BoxShadow(color: AppColors.accent.withValues(alpha: 0.35), blurRadius: 14)]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
            child: Row(
              children: [
                icon,
                const SizedBox(width: 10),
                Expanded(
                  child: Text(label,
                      style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.2)),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  child: selected
                      ? CircleAvatar(
                          key: ValueKey('on'),
                          radius: 13,
                          backgroundColor: AppColors.accent,
                          child: Icon(Icons.check, size: 18, color: Colors.white),
                        )
                      : Container(
                          key: const ValueKey('off'),
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white70, width: 1.6),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Ícono de escaneo facial (marco + carita) como en el boceto.
class _FaceScanIcon extends StatelessWidget {
  const _FaceScanIcon();

  @override
  Widget build(BuildContext context) {
    return const SizedBox(
      width: 42,
      height: 42,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.crop_free_rounded, color: Colors.white, size: 42),
          Icon(Icons.sentiment_satisfied_alt_outlined, color: Colors.white, size: 22),
        ],
      ),
    );
  }
}
