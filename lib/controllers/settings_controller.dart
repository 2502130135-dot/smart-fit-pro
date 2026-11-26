import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/theme/app_theme.dart';

/// Preferencias de apariencia (SharedPreferences): paleta de color y nieve.
class SettingsController extends ChangeNotifier {
  static const _kPalette = 'palette';
  static const _kSnow = 'snow_enabled';
  static const _kSnowDensity = 'snow_density';

  AppPalette _palette = AppPalette.naranja;
  bool _snowEnabled = true;
  int _snowDensity = 1;

  AppPalette get palette => _palette;
  bool get snowEnabled => _snowEnabled;
  int get snowDensity => _snowDensity;

  /// Se llama en main() antes de runApp para arrancar ya con el tema guardado.
  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    _palette = AppPaletteX.parse(p.getString(_kPalette));
    _snowEnabled = p.getBool(_kSnow) ?? true;
    _snowDensity = (p.getInt(_kSnowDensity) ?? 1).clamp(0, 2);
    AppColors.palette = _palette;
  }

  Future<void> setPalette(AppPalette v) async {
    if (v == _palette) return;
    _palette = v;
    AppColors.palette = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPalette, v.name);
  }

  Future<void> setSnow(bool v) async {
    _snowEnabled = v;
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setBool(_kSnow, v);
  }

  Future<void> setSnowDensity(int v) async {
    _snowDensity = v.clamp(0, 2);
    notifyListeners();
    final p = await SharedPreferences.getInstance();
    await p.setInt(_kSnowDensity, _snowDensity);
  }
}
