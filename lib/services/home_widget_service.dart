import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';

/// Actualiza el WIDGET de la pantalla de inicio de Android con el progreso del día.
///
/// Los datos se guardan como texto en las SharedPreferences del plugin y el
/// proveedor nativo (SmartFitWidgetProvider.kt) los pinta en el widget.
class HomeWidgetService {
  HomeWidgetService._();

  static const _provider = 'com.upfim.smart_fit_pro.SmartFitWidgetProvider';

  static Future<void> update({
    required int steps,
    required int stepGoal,
    required double kcal,
    required double km,
  }) async {
    if (defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final percent = stepGoal == 0 ? 0 : (steps * 100 / stepGoal).clamp(0, 100).round();
      final now = DateTime.now();
      await HomeWidget.saveWidgetData<String>('steps', '$steps');
      await HomeWidget.saveWidgetData<String>('goal', '$stepGoal');
      await HomeWidget.saveWidgetData<String>('percent', '$percent');
      await HomeWidget.saveWidgetData<String>('kcal', kcal.toStringAsFixed(0));
      await HomeWidget.saveWidgetData<String>('km', km.toStringAsFixed(2));
      await HomeWidget.saveWidgetData<String>(
          'updated', '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}');
      await HomeWidget.updateWidget(qualifiedAndroidName: _provider);
    } catch (e) {
      // Si el widget no está agregado o el plugin falla, la app sigue normal (RNF-04).
      debugPrint('[Widget] No se pudo actualizar: $e');
    }
  }
}
