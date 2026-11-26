import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/challenge_controller.dart';
import '../../core/theme/app_theme.dart';
import '../../data/models/challenge.dart';
import '../widgets/challenge_card.dart';
import 'challenge_detail_screen.dart';

/// Pestaña "Retos": activos, disponibles y medallero.
class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  void _open(BuildContext context, ChallengeProgress p) => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ChallengeDetailScreen(code: p.def.code)),
      );

  @override
  Widget build(BuildContext context) {
    final c = context.watch<ChallengeController>();
    if (c.loading && c.all.isEmpty) return const Center(child: CircularProgressIndicator());

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
      children: [
        const Text('MOTÍVATE\nCON RETOS',
            style: TextStyle(
                fontSize: 32, fontWeight: FontWeight.w900, height: 1.05, letterSpacing: 0.5)),
        const SizedBox(height: 6),
        const Text('Acepta un reto, entrena y gana medallas para tu perfil.',
            style: TextStyle(color: AppColors.textSecondary)),
        const SizedBox(height: 18),

        // Medallero
        _MedalShelf(completed: c.completed),
        const SizedBox(height: 18),

        if (c.active.isNotEmpty) ...[
          const _Section('En curso'),
          for (final p in c.active) ...[
            ChallengeCard(p: p, onTap: () => _open(context, p)),
            const SizedBox(height: 14),
          ],
        ],
        const _Section('Disponibles'),
        for (final p in c.available) ...[
          ChallengeCard(p: p, onTap: () => _open(context, p)),
          const SizedBox(height: 14),
        ],
        if (c.completed.isNotEmpty) ...[
          const _Section('Completados'),
          for (final p in c.completed) ...[
            ChallengeCard(p: p, compact: true, onTap: () => _open(context, p)),
            const SizedBox(height: 14),
          ],
        ],
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(text.toUpperCase(),
            style: TextStyle(
                color: AppColors.accent, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
      );
}

class _MedalShelf extends StatelessWidget {
  const _MedalShelf({required this.completed});
  final List<ChallengeProgress> completed;

  @override
  Widget build(BuildContext context) {
    final total = ChallengeDef.catalog.length;
    final won = completed.map((p) => p.def.code).toSet();
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: [AppColors.accent.withValues(alpha: 0.25), AppColors.surface],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: AppColors.accent.withValues(alpha: 0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Medallero · ${won.length}/$total',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final d in ChallengeDef.catalog)
                Tooltip(
                  message: d.title,
                  child: Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: won.contains(d.code) ? LinearGradient(colors: d.colors) : null,
                      color: won.contains(d.code) ? null : AppColors.surfaceHigh,
                      border: Border.all(
                          color: won.contains(d.code) ? Colors.white : AppColors.border, width: 2),
                    ),
                    child: won.contains(d.code)
                        ? Text(d.medal, style: const TextStyle(fontSize: 24))
                        : const Icon(Icons.lock_outline, color: AppColors.textSecondary, size: 20),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
