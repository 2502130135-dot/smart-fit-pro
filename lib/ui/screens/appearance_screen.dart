import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/settings_controller.dart';
import '../../core/theme/app_theme.dart';
import '../widgets/common.dart';

/// Apariencia: color del tema (naranja, morado, rosa, verde, azul) y nieve.
class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.watch<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: const Text('Apariencia', style: TextStyle(fontWeight: FontWeight.w800))),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
        children: [
          const Text('COLOR DEL TEMA',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 1.5,
            children: [
              for (final p in AppPalette.values)
                _PaletteCard(
                  palette: p,
                  selected: p == s.palette,
                  onTap: () => context.read<SettingsController>().setPalette(p),
                ),
            ],
          ),
          const SizedBox(height: 24),
          const Text('NIEVE NAVIDEÑA',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          FitCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  value: s.snowEnabled,
                  onChanged: (v) => context.read<SettingsController>().setSnow(v),
                  title: const Text('Nieve en pantalla ❄️', style: TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: const Text(
                    'Usa el acelerómetro: inclina el teléfono y la nieve se desliza; agítalo y los copos vuelan.',
                    style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                  ),
                ),
                if (s.snowEnabled) ...[
                  const SizedBox(height: 8),
                  const Text('Intensidad', style: TextStyle(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(value: 0, label: Text('Ligera')),
                        ButtonSegment(value: 1, label: Text('Media')),
                        ButtonSegment(value: 2, label: Text('Tormenta')),
                      ],
                      selected: {s.snowDensity},
                      showSelectedIcon: false,
                      onSelectionChanged: (v) => context.read<SettingsController>().setSnowDensity(v.first),
                    ),
                  ),
                ],
                const SizedBox(height: 10),
                const Text(
                  '🔋 La nieve se detiene sola cuando la app pasa a segundo plano.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaletteCard extends StatelessWidget {
  const _PaletteCard({required this.palette, required this.selected, required this.onTap});
  final AppPalette palette;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [palette.dark, palette.base, palette.light],
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
          ),
          border: Border.all(color: selected ? Colors.white : Colors.transparent, width: 3),
          boxShadow: selected
              ? [BoxShadow(color: palette.base.withValues(alpha: 0.5), blurRadius: 16)]
              : null,
        ),
        child: Stack(
          children: [
            Align(
              alignment: Alignment.bottomLeft,
              child: Text(palette.label,
                  style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
            ),
            if (selected)
              const Align(
                alignment: Alignment.topRight,
                child: CircleAvatar(
                  radius: 13,
                  backgroundColor: Colors.white,
                  child: Icon(Icons.check, size: 18, color: Colors.black),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
