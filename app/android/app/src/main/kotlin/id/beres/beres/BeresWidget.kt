package id.beres.beres

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.view.View
import android.widget.RemoteViews
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Widget layar utama. Isinya disiapkan aplikasi (lihat lib/platform/home_widget.dart) dan disimpan di sini. */
class BeresWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        for (id in ids) manager.updateAppWidget(id, build(context))
    }

    companion object {
        private const val PREFS = "beres_widget"
        private const val SCENE = "widget_scene.png"

        /** Simpan isi baru lalu perbarui semua widget yang terpasang. */
        fun save(context: Context, date: String, theme: String, title: String, lines: List<String>, ink: Int, muted: Int, png: ByteArray?) {
            if (png != null) File(context.filesDir, SCENE).writeBytes(png)
            context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit()
                .putString("date", date)
                .putString("theme", theme)
                .putString("title", title)
                .putString("lines", lines.joinToString("\n"))
                .putInt("ink", ink)
                .putInt("muted", muted)
                .apply()
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(ComponentName(context, BeresWidget::class.java))
            for (id in ids) manager.updateAppWidget(id, build(context))
        }

        private fun build(context: Context): RemoteViews {
            val p = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            val v = RemoteViews(context.packageName, R.layout.beres_widget)
            val bg = when (p.getString("theme", "mekar")) {
                "tangguh" -> R.drawable.widget_bg_tangguh
                "kalem" -> R.drawable.widget_bg_kalem
                else -> R.drawable.widget_bg_mekar
            }
            v.setInt(R.id.widget_root, "setBackgroundResource", bg)
            // Isi kemarin tidak ditampilkan sebagai hari ini; ajak buka aplikasi supaya isinya diperbarui.
            val today = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
            val fresh = p.getString("date", null) == today
            v.setTextViewText(R.id.widget_title, if (fresh) p.getString("title", "") else context.getString(R.string.widget_stale))
            if (p.contains("ink")) v.setTextColor(R.id.widget_title, p.getInt("ink", 0))
            val lines = if (fresh) p.getString("lines", "")!!.split("\n").filter { it.isNotBlank() } else emptyList()
            val ids = intArrayOf(R.id.widget_line1, R.id.widget_line2, R.id.widget_line3)
            for ((i, id) in ids.withIndex()) {
                val line = lines.getOrNull(i)
                v.setViewVisibility(id, if (line == null) View.GONE else View.VISIBLE)
                if (line != null) {
                    v.setTextViewText(id, line)
                    if (p.contains("muted")) v.setTextColor(id, p.getInt("muted", 0))
                }
            }
            val scene = File(context.filesDir, SCENE)
            v.setViewVisibility(R.id.widget_scene, if (fresh && scene.exists()) View.VISIBLE else View.GONE)
            if (fresh && scene.exists()) BitmapFactory.decodeFile(scene.path)?.let { v.setImageViewBitmap(R.id.widget_scene, it) }
            val open = context.packageManager.getLaunchIntentForPackage(context.packageName)
                ?: Intent(context, MainActivity::class.java)
            v.setOnClickPendingIntent(
                R.id.widget_root,
                PendingIntent.getActivity(context, 0, open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT),
            )
            return v
        }
    }
}
