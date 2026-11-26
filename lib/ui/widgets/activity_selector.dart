import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/activity_type.dart';

/// Selector horizontal de tipo de actividad (Caminata, Running, Bici, Montaña).
class ActivitySelector extends StatelessWidget {
  const ActivitySelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.enabled = true,
  });

  final ActivityType selected;
  final ValueChanged<ActivityType> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final a in ActivityType.values) ...[
          Expanded(
            child: _Chip(
              type: a,
              selected: a == selected,
              onTap: enabled ? () => onChanged(a) : null,
            ),
          ),
          if (a != ActivityType.values.last) const SizedBox(width: 8),
        ],
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.type, required this.selected, this.onTap});

  final ActivityType type;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final accent = AppColors.accent;
    return Opacity(
      opacity: onTap == null && !selected ? 0.4 : 1,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          gradient: selected ? AppColors.accentGradient : null,
          color: selected ? null : AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? accent : AppColors.border),
          boxShadow: selected
              ? [BoxShadow(color: accent.withValues(alpha: 0.35), blurRadius: 12)]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: [
                  Icon(type.icon, color: Colors.white, size: 26),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(type.label,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
