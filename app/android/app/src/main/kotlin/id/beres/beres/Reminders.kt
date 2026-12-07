package id.beres.beres

import android.Manifest
import android.app.Activity
import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject

/**
 * Notifikasi Beres: pengingat tugas dan pengingat badan (makan, minum air, tidur). Dart mengirim daftar lengkap
 * lewat kanal beres/notify; daftarnya disimpan supaya bisa dipasang ulang setelah HP dinyalakan ulang.
 * Pengingat harian memasang dirinya lagi untuk besok setiap kali muncul, jadi tetap jalan walau aplikasi tidak dibuka.
 */
object Reminders {
    private const val PREFS = "beres_reminders"
    private const val KEY = "items"
    const val REQUEST = 4208
    private const val DAY = 24L * 60 * 60 * 1000

    fun channels(context: Context) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = context.getSystemService(NotificationManager::class.java)
        nm.createNotificationChannel(
            NotificationChannel("tasks", "Pengingat tugas", NotificationManager.IMPORTANCE_HIGH).apply {
                description = "Tugas yang waktunya tiba"
            },
        )
        nm.createNotificationChannel(
            NotificationChannel("care", "Pengingat badan", NotificationManager.IMPORTANCE_DEFAULT).apply {
                description = "Makan, minum air, dan tidur"
            },
        )
    }

    fun granted(context: Context): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU ||
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) == PackageManager.PERMISSION_GRANTED

    fun attach(activity: Activity, messenger: BinaryMessenger): (Int, IntArray) -> Boolean {
        var pending: MethodChannel.Result? = null
        channels(activity)
        MethodChannel(messenger, "beres/notify").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "granted" -> result.success(granted(activity))
                    "request" -> {
                        if (granted(activity)) {
                            result.success(true)
                        } else {
                            pending?.success(false)
                            pending = result
                            activity.requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), REQUEST)
                        }
                    }
                    "schedule" -> {
                        val items = JSONArray(call.argument<String>("items") ?: "[]")
                        replace(activity, items)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("notify", e.message, null)
            }
        }
        return { code, grants ->
            if (code == REQUEST) {
                pending?.success(grants.isNotEmpty() && grants[0] == PackageManager.PERMISSION_GRANTED)
                pending = null
                true
            } else {
                false
            }
        }
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)

    /** Batalkan semua alarm lama, simpan daftar baru, pasang semuanya. */
    fun replace(context: Context, items: JSONArray) {
        val old = JSONArray(prefs(context).getString(KEY, "[]"))
        for (i in 0 until old.length()) cancel(context, old.getJSONObject(i).getInt("id"))
        prefs(context).edit().putString(KEY, items.toString()).apply()
        armAll(context)
    }

    /** Pasang semua yang tersimpan; pengingat harian yang sudah lewat digeser ke kejadian berikutnya. */
    fun armAll(context: Context) {
        val items = JSONArray(prefs(context).getString(KEY, "[]"))
        val now = System.currentTimeMillis()
        val keep = JSONArray()
        for (i in 0 until items.length()) {
            val it = items.getJSONObject(i)
            var at = it.getLong("at")
            if (at <= now) {
                if (!it.optBoolean("daily")) continue
                at += ((now - at) / DAY + 1) * DAY
                it.put("at", at)
            }
            keep.put(it)
            arm(context, it)
        }
        prefs(context).edit().putString(KEY, keep.toString()).apply()
    }

    private fun intent(context: Context, id: Int, item: JSONObject?): PendingIntent {
        val i = Intent(context, ReminderReceiver::class.java).setAction("id.beres.beres.REMIND.$id")
        if (item != null) i.putExtra("item", item.toString())
        return PendingIntent.getBroadcast(context, id, i, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    private fun cancel(context: Context, id: Int) {
        context.getSystemService(AlarmManager::class.java).cancel(intent(context, id, null))
    }

    private fun arm(context: Context, item: JSONObject) {
        val am = context.getSystemService(AlarmManager::class.java)
        val pi = intent(context, item.getInt("id"), item)
        val at = item.getLong("at")
        // Tepat waktu kalau HP mengizinkan alarm tepat; kalau tidak, Android boleh menggeser beberapa menit.
        val exact = Build.VERSION.SDK_INT < Build.VERSION_CODES.S || am.canScheduleExactAlarms()
        if (exact) {
            am.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        } else {
            am.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, at, pi)
        }
    }

    /** Dipanggil saat alarm berbunyi: tampilkan notifikasi, lalu pasang lagi untuk besok kalau harian. */
    fun fire(context: Context, raw: String) {
        val item = JSONObject(raw)
        val id = item.getInt("id")
        if (granted(context)) {
            channels(context)
            val open = context.packageManager.getLaunchIntentForPackage(context.packageName)!!
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val tap = PendingIntent.getActivity(context, id, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val channel = item.optString("channel", "tasks")
            val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                android.app.Notification.Builder(context, channel)
            } else {
                @Suppress("DEPRECATION")
                android.app.Notification.Builder(context)
            }
            val n = b.setSmallIcon(R.drawable.ic_stat_beres)
                .setContentTitle(item.optString("title"))
                .setContentText(item.optString("body"))
                .setStyle(android.app.Notification.BigTextStyle().bigText(item.optString("body")))
                .setContentIntent(tap)
                .setAutoCancel(true)
                .setColor(0xFF2F6B4F.toInt())
                .build()
            context.getSystemService(NotificationManager::class.java).notify(id, n)
        }
        val items = JSONArray(prefs(context).getString(KEY, "[]"))
        for (i in 0 until items.length()) {
            val it = items.getJSONObject(i)
            if (it.getInt("id") != id) continue
            if (it.optBoolean("daily")) {
                it.put("at", it.getLong("at") + DAY)
                arm(context, it)
            }
        }
        prefs(context).edit().putString(KEY, items.toString()).apply()
    }
}

class ReminderReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        intent.getStringExtra("item")?.let { Reminders.fire(context, it) }
    }
}

/** Alarm hilang saat HP dimatikan atau aplikasi diperbarui; pasang lagi dari daftar yang tersimpan. */
class ReminderBoot : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        Reminders.armAll(context)
        // Hitung langkah yang menyala sebelum HP dimatikan ikut menyala lagi.
        if (StepService.enabled(context)) {
            try {
                StepService.start(context, 0)
            } catch (_: Exception) {
            }
        }
    }
}
