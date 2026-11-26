import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/challenge.dart';

/// Tarjeta de reto estilo "Motívate con retos" (portada + etiquetas tipo póster).
class ChallengeCard extends StatelessWidget {
  const ChallengeCard({super.key, required this.p, required this.onTap, this.compact = false});

  final ChallengeProgress p;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final d = p.def;
    final status = p.status;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppColors.border),
          color: AppColors.surface,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ChallengeCover(def: d, height: compact ? 120 : 160, status: status, daysLeft: p.daysLeft),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(d.subtitle.toUpperCase(),
                      style: const TextStyle(
                          fontWeight: FontWeight.w900, letterSpacing: 0.8, fontSize: 14)),
                  const SizedBox(height: 10),
                  if (status == ChallengeStatus.active || status == ChallengeStatus.completed) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: p.percent,
                        minHeight: 10,
                        backgroundColor: AppColors.surfaceHigh,
                        color: status == ChallengeStatus.completed
                            ? AppColors.success
                            : AppColors.accent,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${d.metric.unit(p.value)} de ${d.metric.unit(d.target)} · ${(p.percent * 100).toStringAsFixed(0)}%',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                    ),
                  ] else
                    Text(d.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Portada del reto: degradado, ícono gigante, copos y etiquetas tipo póster.
class ChallengeCover extends StatelessWidget {
  const ChallengeCover({
    super.key,
    required this.def,
    required this.status,
    required this.daysLeft,
    this.height = 160,
  });

  final ChallengeDef def;
  final ChallengeStatus status;
  final int daysLeft;
  final double height;

  @override
  Widget build(BuildContext context) {
    final tagText = switch (status) {
      ChallengeStatus.available => '${def.days} DÍAS',
      ChallengeStatus.active => 'TERMINA EN $daysLeft ${daysLeft == 1 ? 'DÍA' : 'DÍAS'}',
      ChallengeStatus.completed => 'COMPLETADO ${def.medal}',
      ChallengeStatus.expired => 'EXPIRADO · REINTENTA',
    };
    return Container(
      height: height,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: def.colors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -20,
            bottom: -30,
            child: Icon(def.icon, size: height * 1.1, color: Colors.white.withValues(alpha: 0.13)),
          ),
          const Positioned(top: 14, right: 60, child: Icon(Icons.ac_unit, size: 14, color: Colors.white38)),
          const Positioned(top: 40, right: 24, child: Icon(Icons.ac_unit, size: 10, color: Colors.white24)),
          const Positioned(top: 70, right: 100, child: Icon(Icons.ac_unit, size: 12, color: Colors.white30)),
          Positioned(
            left: 14,
            bottom: 14,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Tag(def.title, big: true),
                const SizedBox(height: 4),
                _Tag(tagText),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag(this.text, {this.big = false});
  final String text;
  final bool big;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: big ? 6 : 4),
      color: Colors.white,
      child: Text(
        text,
        style: TextStyle(
          color: Colors.black,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.8,
          fontSize: big ? 17 : 11.5,
        ),
      ),
    );
  }
}
