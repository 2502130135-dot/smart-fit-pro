import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// Layout de las pantallas de acceso (boceto): logo navideño arriba,
/// contenido al centro y decoración (regalo + mancuerna) abajo.
///
/// Usa un `CustomScrollView` + `SliverFillRemaining` para que en pantallas
/// pequeñas o con el teclado abierto todo sea desplazable (sin overflow).
class ChristmasAuthLayout extends StatelessWidget {
  const ChristmasAuthLayout({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.2),
            radius: 1.1,
            colors: [Color(0xFF1A0E05), AppColors.background],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  children: [
                    const _FadedImage(
                      asset: 'assets/images/header_navidad.png',
                      fadeBottom: true,
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 28),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: children,
                      ),
                    ),
                    const Spacer(),
                    const SizedBox(height: 12),
                    const _FadedImage(
                      asset: 'assets/images/footer_navidad.png',
                      fadeBottom: false,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FadedImage extends StatelessWidget {
  const _FadedImage({required this.asset, required this.fadeBottom});

  final String asset;
  final bool fadeBottom;

  @override
  Widget build(BuildContext context) {
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) => LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: fadeBottom
            ? const [Colors.white, Colors.white, Colors.transparent]
            : const [Colors.transparent, Colors.white, Colors.white],
        stops: fadeBottom ? const [0, 0.78, 1] : const [0, 0.3, 1],
      ).createShader(rect),
      child: Image.asset(
        asset,
        width: double.infinity,
        fit: BoxFit.fitWidth,
        filterQuality: FilterQuality.medium,
        // Si el asset faltara, no rompe la app (RNF-04).
        errorBuilder: (_, __, ___) => const SizedBox(height: 120),
      ),
    );
  }
}

/// Título con línea naranja brillante debajo ("Inicio de sesión").
class GlowTitle extends StatelessWidget {
  const GlowTitle(this.text, {super.key, this.italic = true});

  final String text;
  final bool italic;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          text,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 36,
            fontWeight: FontWeight.w900,
            fontStyle: italic ? FontStyle.italic : FontStyle.normal,
            color: Colors.white,
            shadows: const [Shadow(color: Colors.black, blurRadius: 12)],
          ),
        ),
        const SizedBox(height: 8),
        Container(
          height: 3,
          width: 230,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(3),
            gradient: LinearGradient(colors: [
              AppColors.accent.withValues(alpha: 0),
              AppColors.accent,
              AppColors.accent.withValues(alpha: 0),
            ]),
            boxShadow: [
              BoxShadow(color: AppColors.accent.withValues(alpha: 0.8), blurRadius: 10),
            ],
          ),
        ),
      ],
    );
  }
}

/// Título "Regístrate" con mancuernas a los lados.
class DumbbellTitle extends StatelessWidget {
  const DumbbellTitle(this.text, {super.key});
  final String text;

  Widget _side(bool left) {
    final line = Container(
      width: 18,
      height: 4,
      decoration: BoxDecoration(
        color: AppColors.accent,
        borderRadius: BorderRadius.circular(2),
      ),
    );
    final icon = Icon(Icons.fitness_center, color: AppColors.accent, size: 34);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: left ? [icon, line] : [line, icon],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _side(true),
        const SizedBox(width: 14),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 40,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        _side(false),
      ],
    );
  }
}

/// Separador con texto al centro ("Método de acceso rápido").
class LabeledDivider extends StatelessWidget {
  const LabeledDivider(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) {
    final line = Expanded(child: Divider(color: AppColors.accent, thickness: 1.2));
    return Row(
      children: [
        line,
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Text(text,
              style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
        ),
        line,
      ],
    );
  }
}
