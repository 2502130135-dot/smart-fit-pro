package com.upfim.smart_fit_pro

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Widget de pantalla de inicio de Smart Fit Pro.
 * Muestra pasos de hoy, % de la meta, calorías y km.
 * Los datos los escribe Flutter con home_widget (HomeWidgetService.dart).
 */
class SmartFitWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val steps = widgetData.getString("steps", "0") ?: "0"
        val goal = widgetData.getString("goal", "8000") ?: "8000"
        val percent = (widgetData.getString("percent", "0") ?: "0").toIntOrNull() ?: 0
        val kcal = widgetData.getString("kcal", "0") ?: "0"
        val km = widgetData.getString("km", "0.00") ?: "0.00"
        val updated = widgetData.getString("updated", "--:--") ?: "--:--"

        // Al tocar el widget se abre la app
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java)
        val pending = PendingIntent.getActivity(
            context,
            0,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )

        for (id in appWidgetIds) {
            val views = RemoteViews(context.packageName, R.layout.smart_fit_widget).apply {
                setTextViewText(R.id.widget_steps, steps)
                setTextViewText(R.id.widget_goal, "de $goal pasos · $percent%")
                setProgressBar(R.id.widget_progress, 100, percent.coerceIn(0, 100), false)
                setTextViewText(R.id.widget_kcal, "🔥 $kcal kcal")
                setTextViewText(R.id.widget_km, "📍 $km km")
                setTextViewText(R.id.widget_updated, "Actualizado $updated")
                setOnClickPendingIntent(R.id.widget_root, pending)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
