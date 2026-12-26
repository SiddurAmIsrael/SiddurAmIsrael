package com.sidduramisrael.app

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Shows the next halachic time and the one after it. The app writes the times of the coming two
 * weeks (see zmanim_widget.dart) and has the widget redrawn when each of them passes.
 */
class ZmanimWidgetProvider : HomeWidgetProvider() {

    private data class Zman(val label: String, val time: Long)

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val coming = comingZmanim(widgetData.getString("zmanim", null))
        val clock = SimpleDateFormat("HH:mm", Locale.US)
        // The clock of the chosen city, or that of the phone.
        widgetData.getString("timeZone", null)?.let { clock.timeZone = TimeZone.getTimeZone(it) }

        val views = RemoteViews(context.packageName, R.layout.zmanim_widget).apply {
            setOnClickPendingIntent(
                R.id.widget_root,
                HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java),
            )
            val next = coming.firstOrNull()
            setTextViewText(
                R.id.widget_label,
                next?.label ?: context.getString(R.string.widget_empty),
            )
            setTextViewText(R.id.widget_time, next?.let { clock.format(Date(it.time)) }.orEmpty())
            setViewVisibility(R.id.widget_time, if (next == null) View.GONE else View.VISIBLE)

            val after = coming.getOrNull(1)
            setTextViewText(
                R.id.widget_next,
                after?.let { "${it.label} ${clock.format(Date(it.time))}" }.orEmpty(),
            )
            setViewVisibility(R.id.widget_next, if (after == null) View.GONE else View.VISIBLE)
        }
        appWidgetIds.forEach { appWidgetManager.updateAppWidget(it, views) }
    }

    private fun comingZmanim(json: String?): List<Zman> {
        if (json == null) return emptyList()
        val now = System.currentTimeMillis()
        val list = JSONArray(json)
        return (0 until list.length())
            .map { list.getJSONObject(it) }
            .map { Zman(it.getString("label"), it.getLong("time")) }
            .filter { it.time > now }
    }
}
