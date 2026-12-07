package id.beres.beres

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * Langkah kaki dari sensor penghitung langkah HP (tanpa GPS). Sensor ini memberi total langkah sejak HP
 * dinyalakan; Beres menyimpan pembacaannya sendiri untuk menghitung langkah hari ini.
 */
class StepCounter(private val activity: Activity, messenger: BinaryMessenger) {
    private val sensors = activity.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private var pendingPermission: MethodChannel.Result? = null
    private val channel = MethodChannel(messenger, "beres/steps")

    /**
     * Pendengar yang tetap terpasang selama Beres terbuka. Banyak HP hanya menghitung langkah selama ada aplikasi
     * yang mendengarkan sensornya, jadi membaca sekali lalu melepasnya membuat hitungan tidak pernah naik.
     */
    private var live: SensorEventListener? = null

    init {
        StepService.listener = { date, steps -> channel.invokeMethod("day", mapOf("date" to date, "steps" to steps)) }
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "available" -> result.success(sensor() != null)
                "granted" -> result.success(granted())
                "request" -> request(result)
                "read" -> read(result)
                "start" -> result.success(start())
                "bgStart" -> {
                    if (sensor() == null || !granted()) {
                        result.success(false)
                    } else {
                        try {
                            StepService.start(activity, call.argument<Int>("seed") ?: 0)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                }
                "bgStop" -> {
                    StepService.stop(activity)
                    result.success(null)
                }
                "bgHistory" -> result.success(StepService.history(activity))
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Pasang pendengar tetap; setiap pembacaan baru dikirim ke Dart lewat "steps". */
    private fun start(): Boolean {
        val s = sensor() ?: return false
        if (!granted()) return false
        if (live != null) return true
        val l = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) {
                channel.invokeMethod("steps", e.values[0].toDouble())
            }
            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }
        live = l
        // Batching maksimal 10 detik supaya hemat baterai; nilai awal datang segera setelah terpasang.
        sensors.registerListener(l, s, SensorManager.SENSOR_DELAY_NORMAL, 10_000_000)
        return true
    }

    /** Activity ditutup: lepas sensor dan berhenti menerima kabar dari layanan latar. */
    fun detach() {
        StepService.listener = null
        stop()
    }

    fun stop() {
        live?.let { sensors.unregisterListener(it) }
        live = null
    }

    private fun sensor(): Sensor? = sensors.getDefaultSensor(Sensor.TYPE_STEP_COUNTER)

    private fun granted(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.Q ||
            activity.checkSelfPermission(Manifest.permission.ACTIVITY_RECOGNITION) == PackageManager.PERMISSION_GRANTED

    private fun request(result: MethodChannel.Result) {
        if (granted()) {
            result.success(true)
            return
        }
        pendingPermission?.success(false)
        pendingPermission = result
        activity.requestPermissions(arrayOf(Manifest.permission.ACTIVITY_RECOGNITION), REQUEST)
    }

    /** Dipanggil MainActivity setelah dialog izin ditutup. */
    fun onPermissionResult(code: Int, grants: IntArray): Boolean {
        if (code != REQUEST) return false
        pendingPermission?.success(grants.isNotEmpty() && grants[0] == PackageManager.PERMISSION_GRANTED)
        pendingPermission = null
        return true
    }

    /** Satu pembacaan; null kalau sensornya tidak ada, izinnya belum diberi, atau tidak menjawab dalam 3 detik. */
    private fun read(result: MethodChannel.Result) {
        val s = sensor()
        if (s == null || !granted()) {
            result.success(null)
            return
        }
        val handler = Handler(Looper.getMainLooper())
        var done = false
        lateinit var listener: SensorEventListener
        val finish = { value: Double? ->
            if (!done) {
                done = true
                sensors.unregisterListener(listener)
                result.success(value)
            }
        }
        listener = object : SensorEventListener {
            override fun onSensorChanged(e: SensorEvent) = finish(e.values[0].toDouble())
            override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
        }
        sensors.registerListener(listener, s, SensorManager.SENSOR_DELAY_NORMAL)
        handler.postDelayed({ finish(null) }, 3000)
    }

    companion object {
        const val REQUEST = 4207
    }
}
