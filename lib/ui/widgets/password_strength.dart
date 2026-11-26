import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../domain/password_policy.dart';

/// Medidor de fuerza + lista de requisitos que se actualiza mientras escribes.
class PasswordStrength extends StatelessWidget {
  const PasswordStrength({super.key, required this.password, this.username = ''});

  final String password;
  final String username;

  @override
  Widget build(BuildContext context) {
    final s = PasswordPolicy.strength(password, username: username);
    final color = PasswordPolicy.strengthColor(s);
    final rules = PasswordPolicy.rules(password, username: username);

    return AnimatedSize(
      duration: const Duration(milliseconds: 220),
      child: password.isEmpty
          ? const SizedBox(width: double.infinity)
          : Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface.withValues(alpha: 0.92),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            height: 6,
                            margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                            decoration: BoxDecoration(
                              color: i < s ? color : AppColors.surfaceHigh,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                        ),
                      const SizedBox(width: 12),
                      Text(PasswordPolicy.strengthLabel(s),
                          style: TextStyle(color: color, fontWeight: FontWeight.w800)),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 12,
                    runSpacing: 6,
                    children: [
                      for (final r in rules)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(r.ok ? Icons.check_circle : Icons.radio_button_unchecked,
                                size: 16, color: r.ok ? AppColors.success : AppColors.textSecondary),
                            const SizedBox(width: 5),
                            Text(r.label,
                                style: TextStyle(
                                    fontSize: 12.5,
                                    color: r.ok ? Colors.white : AppColors.textSecondary)),
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
    );
  }
}
