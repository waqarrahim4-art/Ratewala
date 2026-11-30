package pk.ratewala.rate_wala

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider

/** Home screen widget: gold tola, US dollar, petrol. Data is saved by the Flutter app. */
class RateWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences
    ) {
        appWidgetIds.forEach { id ->
            val views = RemoteViews(context.packageName, R.layout.rate_widget).apply {
                fun put(view: Int, key: String, fallback: String) =
                    setTextViewText(view, widgetData.getString(key, fallback) ?: fallback)
                put(R.id.gold_label, "gold_label", "Gold 24K (Tola)")
                put(R.id.gold_value, "gold_value", "—")
                put(R.id.usd_label, "usd_label", "US Dollar")
                put(R.id.usd_value, "usd_value", "—")
                put(R.id.petrol_label, "petrol_label", "Petrol")
                put(R.id.petrol_value, "petrol_value", "—")
                put(R.id.updated, "updated", "Open app to load rates")
                setOnClickPendingIntent(
                    R.id.widget_root,
                    HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
                )
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }
}
