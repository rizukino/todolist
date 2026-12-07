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
        if (now - last < 16) return
        val x = e.values[0].toDouble()
        val y = e.values[1].toDouble()
        // HP tergeletak datar: arah gravitasi di layar tidak jelas, pakai sudut terakhir supaya air tidak bergetar.
        if (x * x + y * y < 2.5 * 2.5) return
        last = now
        // Sudut putar layar terhadap gravitasi (radian, -pi..pi): 0 tegak, positif diputar searah jarum jam, pi terbalik.
        channel.invokeMethod("tilt", atan2(-x, y))
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}
}
