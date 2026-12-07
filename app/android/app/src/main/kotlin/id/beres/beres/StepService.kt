package id.beres.beres

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.IBinder
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Menghitung langkah saat Beres tertutup. Berjalan sebagai layanan latar depan dengan notifikasi kecil yang menetap
 * (syarat Android untuk mendengarkan sensor terus). Hasil per hari disimpan; aplikasi mengambilnya saat dibuka.
 */
class StepService : Service(), SensorEventListener {
    private var lastNotified = 0L
    private var lastShown = -1

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        channel(this)
        val n = notification(this, todaySteps(this))
        try {
            if (Build.VERSION.SDK_INT >= 34) {
                startForeground(ID, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_HEALTH)
            } else {
                startForeground(ID, n)
            }
        } catch (e: Exception) {
            // Izin Aktivitas fisik dicabut atau Android menolak: berhenti tanpa membuat aplikasi tertutup.
            prefs(this).edit().putBoolean("on", false).apply()
            stopSelf()
            return START_NOT_STICKY
        }
        val sm = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val s = sm.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)
        if (s == null) {
            stopSelf()
            return START_NOT_STICKY
        }
        sm.unregisterListener(this)
        // Laporan dikumpulkan sampai 30 detik supaya hemat baterai; sensornya tetap menghitung setiap langkah.
        sm.registerListener(this, s, SensorManager.SENSOR_DELAY_NORMAL, 30_000_000)
        return START_STICKY
    }

    override fun onSensorChanged(e: SensorEvent) {
        val (date, steps) = record(this, e.values[0].toDouble())
        listener?.invoke(date, steps)
        val now = System.currentTimeMillis()
        if (steps != lastShown && now - lastNotified > 15_000) {
            lastNotified = now
            lastShown = steps
            getSystemService(NotificationManager::class.java).notify(ID, notification(this, steps))
        }
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    override fun onDestroy() {
        (getSystemService(Context.SENSOR_SERVICE) as SensorManager).unregisterListener(this)
        super.onDestroy()
    }

    companion object {
        private const val ID = 7301
        private const val PREFS = "beres_steps"

        /** Dipasang aplikasi selama terbuka: setiap pembacaan baru (tanggal, langkah hari itu). */
        var listener: ((String, Int) -> Unit)? = null

        private fun prefs(c: Context) = c.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        private fun today() = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

        fun enabled(c: Context) = prefs(c).getBoolean("on", false)

        /** [seed]: langkah hari ini yang sudah dihitung aplikasi, supaya hitungan tidak mulai dari nol lagi. */
        fun start(c: Context, seed: Int) {
            prefs(c).edit().putBoolean("on", true).putInt("seed", seed).apply()
            val i = Intent(c, StepService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) c.startForegroundService(i) else c.startService(i)
        }

        fun stop(c: Context) {
            prefs(c).edit().putBoolean("on", false).apply()
            c.stopService(Intent(c, StepService::class.java))
        }

        fun history(c: Context): Map<String, Int> {
            val h = JSONObject(prefs(c).getString("hist", "{}")!!)
            return h.keys().asSequence().associateWith { h.getInt(it) }
        }

        private fun todaySteps(c: Context): Int = history(c)[today()] ?: 0

        /** Sama dengan stepUpdate di Dart: sensor memberi total sejak HP dinyalakan. */
        @Synchronized
        fun record(c: Context, reading: Double): Pair<String, Int> {
            val p = prefs(c)
            val today = today()
            val date = p.getString("date", null)
            val last = p.getFloat("last", 0f).toDouble()
            val oldBase = p.getFloat("base", 0f).toDouble()
            val base = when {
                date == null -> reading - p.getInt("seed", 0)
                date != today -> if (reading < last) 0.0 else last
                reading < last -> -(last - oldBase)
                else -> oldBase
            }
            val steps = maxOf(0, Math.round(reading - base).toInt())
            val h = JSONObject(p.getString("hist", "{}")!!)
            h.put(today, steps)
            val keys = h.keys().asSequence().sorted().toList()
            for (k in keys.dropLast(14)) h.remove(k)
            p.edit()
                .putString("date", today)
                .putFloat("base", base.toFloat())
                .putFloat("last", reading.toFloat())
                .putString("hist", h.toString())
                .apply()
            return today to steps
        }

        private fun channel(c: Context) {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
            c.getSystemService(NotificationManager::class.java).createNotificationChannel(
                NotificationChannel("steps", "Hitung langkah", NotificationManager.IMPORTANCE_LOW).apply {
                    description = "Notifikasi tetap selama Beres menghitung langkah"
                    setShowBadge(false)
                },
            )
        }

        private fun notification(c: Context, steps: Int): Notification {
            val open = c.packageManager.getLaunchIntentForPackage(c.packageName)!!
                .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
            val tap = PendingIntent.getActivity(c, ID, open, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
            val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(c, "steps")
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(c)
            }
            val text = String.format(Locale.GERMANY, "%,d", steps) // 1.234
            return b.setSmallIcon(R.drawable.ic_stat_steps)
                .setContentTitle("$text langkah hari ini")
                .setContentText("Beres menghitung langkah. Matikan di kartu Badan.")
                .setContentIntent(tap)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setShowWhen(false)
                .setColor(0xFF2F6B4F.toInt())
                .build()
        }
    }
}
