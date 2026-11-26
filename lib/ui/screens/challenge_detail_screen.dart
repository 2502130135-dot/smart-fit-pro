import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../controllers/challenge_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/challenge.dart';
import '../widgets/challenge_card.dart';
import '../widgets/common.dart';

/// Detalle de un reto: objetivo, período, actividades compatibles y medalla.
class ChallengeDetailScreen extends StatelessWidget {
  const ChallengeDetailScreen({super.key, required this.code});
  final String code;

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ChallengeController>();
    final p = c.all.where((x) => x.def.code == code).firstOrNull;
    if (p == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Reto no encontrado')));
    }
    final d = p.def;
    final status = p.status;
    final df = DateFormat('d MMM', 'es');
    final start = p.user?.acceptedAt ?? DateTime.now();
    final end = p.endsAt ?? DateTime.now().add(Duration(days: d.days));

    return Scaffold(
      appBar: AppBar(
        title: Text(d.title, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
        centerTitle: true,
      ),
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          ChallengeCover(def: d, status: status, daysLeft: p.daysLeft, height: 230),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  switch (status) {
                    ChallengeStatus.available => '¿TE ANIMAS?',
                    ChallengeStatus.active => '¡VAS MUY BIEN, SIGUE ASÍ!',
                    ChallengeStatus.completed => '¡RETO COMPLETADO! ${d.medal}',
                    ChallengeStatus.expired => 'SE ACABÓ EL TIEMPO… ¿OTRA VEZ?',
                  },
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, letterSpacing: 0.6),
                ),
                const SizedBox(height: 14),
                if (status == ChallengeStatus.active || status == ChallengeStatus.completed) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: p.percent,
                      minHeight: 14,
                      backgroundColor: AppColors.surfaceHigh,
                      color: status == ChallengeStatus.completed ? AppColors.success : AppColors.accent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text('${d.metric.unit(p.value)} de ${d.metric.unit(d.target)}',
                      style: const TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 16),
                ],
                if (status == ChallengeStatus.available || status == ChallengeStatus.expired)
                  _AcceptButton(onTap: () async {
                    await context.read<ChallengeController>().accept(d.code);
                    if (context.mounted) {
                      showSnack(context, '¡Reto aceptado! Cada entrenamiento suma.',
                          icon: Icons.emoji_events);
                    }
                  }),
                if (status == ChallengeStatus.active)
                  TextButton(
                    onPressed: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('¿Abandonar reto?'),
                          content: const Text('Perderás el progreso de este reto.'),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
                            FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Sí, abandonar')),
                          ],
                        ),
                      );
                      if (ok == true && context.mounted) {
                        await context.read<ChallengeController>().abandon(p);
                      }
                    },
                    child: const Text('Abandonar reto', style: TextStyle(color: AppColors.danger)),
                  ),
                const SizedBox(height: 8),
                const Text(
                  'Tu progreso se calcula automáticamente con los entrenamientos que guardes.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
                const SizedBox(height: 18),
                _InfoRow(icon: Icons.flag_outlined, title: 'OBJETIVO', value: d.metric.unit(d.target)),
                _InfoRow(
                  icon: Icons.calendar_month_outlined,
                  title: 'PERÍODO',
                  value: '${df.format(start)} – ${df.format(end)} (${d.days} días)',
                ),
                _InfoRow(icon: Icons.bolt_outlined, title: 'ACTIVIDADES COMPATIBLES', value: d.compatible),
                _InfoRow(
                  icon: Icons.info_outline,
                  title: 'DESCRIPCIÓN',
                  value: d.description,
                ),
                _InfoRow(
                  leading: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: d.colors),
                    ),
                    child: Text(d.medal, style: const TextStyle(fontSize: 20)),
                  ),
                  title: 'CÓMO GANAR UNA MEDALLA',
                  value: 'Completa el reto y obtén esta medalla para tu perfil.',
                  last: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AcceptButton extends StatelessWidget {
  const _AcceptButton({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      child: InkWell(
        onTap: onTap,
        child: const Padding(
          padding: EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            children: [
              Expanded(
                child: Text('ACEPTAR RETO',
                    style: TextStyle(
                        color: Colors.black,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontSize: 16)),
              ),
              Icon(Icons.add, color: Colors.black, size: 28),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    this.icon,
    this.leading,
    required this.title,
    required this.value,
    this.last = false,
  });

  final IconData? icon;
  final Widget? leading;
  final String title;
  final String value;
  final bool last;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        border: last ? null : const Border(bottom: BorderSide(color: AppColors.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 44,
            child: leading ?? Icon(icon, color: Colors.white, size: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1, fontSize: 13)),
                const SizedBox(height: 4),
                Text(value, style: const TextStyle(color: AppColors.textSecondary, fontSize: 15)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
