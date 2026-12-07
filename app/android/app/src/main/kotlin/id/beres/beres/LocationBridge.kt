package id.beres.beres

import android.Manifest
import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import android.location.Geocoder
import android.location.Location
import android.location.LocationManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

/**
 * Lokasi perkiraan (setingkat kota, tanpa GPS presisi) untuk cuaca di pemandangan. Nama kota dari Geocoder bawaan HP.
 * Izin hanya diminta saat user mengetuk "Pakai lokasi HP".
 */
object LocationBridge {
    const val REQUEST = 4209

    private fun granted(c: Context) =
        c.checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) == PackageManager.PERMISSION_GRANTED

    fun attach(activity: Activity, messenger: BinaryMessenger): (Int, IntArray) -> Boolean {
        var pending: MethodChannel.Result? = null
        MethodChannel(messenger, "beres/location").setMethodCallHandler { call, result ->
            when (call.method) {
                "granted" -> result.success(granted(activity))
                "request" -> {
                    if (granted(activity)) {
                        result.success(true)
                    } else {
                        pending?.success(false)
                        pending = result
                        activity.requestPermissions(arrayOf(Manifest.permission.ACCESS_COARSE_LOCATION), REQUEST)
                    }
                }
                "current" -> current(activity, result)
                else -> result.notImplemented()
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

    @Suppress("MissingPermission")
    private fun current(c: Context, result: MethodChannel.Result) {
        if (!granted(c)) {
            result.success(null)
            return
        }
        val lm = c.getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val main = Handler(Looper.getMainLooper())
        var done = false
        val finish = { loc: Location? ->
            if (!done) {
                done = true
                if (loc == null) {
                    result.success(null)
                } else {
                    Thread {
                        val place = cityName(c, loc)
                        main.post { result.success(mapOf("lat" to loc.latitude, "lon" to loc.longitude, "place" to place)) }
                    }.start()
                }
            }
        }
        val last = listOf(LocationManager.NETWORK_PROVIDER, LocationManager.PASSIVE_PROVIDER, LocationManager.GPS_PROVIDER)
            .mapNotNull { p -> try { lm.getLastKnownLocation(p) } catch (_: Exception) { null } }
            .maxByOrNull { it.time }
        val stale = last == null || System.currentTimeMillis() - last.time > 30 * 60 * 1000
        val provider = when {
            lm.isProviderEnabled(LocationManager.NETWORK_PROVIDER) -> LocationManager.NETWORK_PROVIDER
            else -> null
        }
        if (!stale || provider == null || Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            finish(last)
            return
        }
        main.postDelayed({ finish(last) }, 12_000)
        try {
            lm.getCurrentLocation(provider, null, c.mainExecutor) { loc -> finish(loc ?: last) }
        } catch (_: Exception) {
            finish(last)
        }
    }

    /** "Kota Bandung" -> "Bandung". Null kalau HP tidak punya Geocoder atau tanpa internet. */
    private fun cityName(c: Context, loc: Location): String? {
        if (!Geocoder.isPresent()) return null
        return try {
            @Suppress("DEPRECATION")
            val a = Geocoder(c, Locale("id", "ID")).getFromLocation(loc.latitude, loc.longitude, 1)?.firstOrNull() ?: return null
            (a.subAdminArea ?: a.locality ?: a.adminArea)
                ?.replace(Regex("^(Kota|Kabupaten|Kab\\.)\\s+"), "")
                ?.trim()
        } catch (_: Exception) {
            null
        }
    }
}
