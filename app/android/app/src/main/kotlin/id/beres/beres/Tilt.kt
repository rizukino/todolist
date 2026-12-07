package id.beres.beres

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import kotlin.math.atan2

/** Kemiringan HP (kiri/kanan) untuk wadah air. Hanya aktif selama layar wadah terbuka. */
class Tilt(context: Context, messenger: BinaryMessenger) : SensorEventListener {
    private val sensors = context.getSystemService(Context.SENSOR_SERVICE) as SensorManager
    private val channel = MethodChannel(messenger, "beres/tilt")
    private var last = 0L

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "start" -> {
                    val s = sensors.getDefaultSensor(Sensor.TYPE_GRAVITY) ?: sensors.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)
                    if (s == null) {
                        result.success(false)
                    } else {
                        sensors.unregisterListener(this)
                        sensors.registerListener(this, s, SensorManager.SENSOR_DELAY_GAME)
                        result.success(true)
                    }
                }
                "stop" -> {
                    stop()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    fun stop() = sensors.unregisterListener(this)

    override fun onSensorChanged(e: SensorEvent) {
        val now = System.currentTimeMillis()
        if (now - last < 30) return
        last = now
        // Sudut miring layar (radian): 0 saat tegak, positif saat HP dimiringkan ke kanan.
        channel.invokeMethod("tilt", atan2(-e.values[0].toDouble(), e.values[1].toDouble()))
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
