package id.beres.beres

import android.content.ContentValues
import android.content.Intent
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import android.media.MediaPlayer
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var player: MediaPlayer? = null
    private var steps: StepCounter? = null
    private var tilt: Tilt? = null
    private var notifyPermission: ((Int, IntArray) -> Boolean)? = null
    private var locationPermission: ((Int, IntArray) -> Boolean)? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        configureShare(flutterEngine)
        steps = StepCounter(this, flutterEngine.dartExecutor.binaryMessenger)
        tilt = Tilt(this, flutterEngine.dartExecutor.binaryMessenger)
        notifyPermission = Reminders.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        locationPermission = LocationBridge.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        // Suara latar Fokus: satu file OGG yang diulang terus (MediaPlayer mengulang OGG tanpa jeda).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "beres/ambient").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "play" -> {
                        val asset = call.argument<String>("asset")!!
                        val volume = (call.argument<Double>("volume") ?: 0.0).toFloat()
                        releasePlayer()
                        val key = FlutterInjector.instance().flutterLoader().getLookupKeyForAsset(asset)
                        val fd = assets.openFd(key)
                        val p = MediaPlayer()
                        p.setAudioAttributes(
                            AudioAttributes.Builder()
                                .setUsage(AudioAttributes.USAGE_MEDIA)
                                .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                                .build(),
                        )
                        p.setDataSource(fd.fileDescriptor, fd.startOffset, fd.length)
                        fd.close()
                        p.isLooping = true
                        p.setVolume(volume, volume)
                        p.prepare()
                        p.start()
                        player = p
                        result.success(null)
                    }
                    "setVolume" -> {
                        val v = (call.argument<Double>("volume") ?: 0.0).toFloat()
                        player?.setVolume(v, v)
                        result.success(null)
                    }
                    "stop" -> {
                        releasePlayer()
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                releasePlayer()
                result.error("ambient", e.message, null)
            }
        }
    }

    /** Simpan gambar recap ke Galeri (Pictures/Beres) dan bagikan lewat lembar bagikan Android. */
    private fun configureShare(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "beres/share").setMethodCallHandler { call, result ->
            try {
                when (call.method) {
                    "saveImage" -> {
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                            result.error("old_android", "Butuh Android 10", null)
                            return@setMethodCallHandler
                        }
                        val bytes = call.argument<ByteArray>("bytes")!!
                        val name = call.argument<String>("name") ?: "beres"
                        val values = ContentValues().apply {
                            put(MediaStore.Images.Media.DISPLAY_NAME, "$name.png")
                            put(MediaStore.Images.Media.MIME_TYPE, "image/png")
                            put(MediaStore.Images.Media.RELATIVE_PATH, "Pictures/Beres")
                            put(MediaStore.Images.Media.IS_PENDING, 1)
                        }
                        val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values)!!
                        contentResolver.openOutputStream(uri)!!.use { it.write(bytes) }
                        values.clear()
                        values.put(MediaStore.Images.Media.IS_PENDING, 0)
                        contentResolver.update(uri, values, null, null)
                        result.success(uri.toString())
                    }
                    "shareImage" -> {
                        val uri = Uri.parse(call.argument<String>("uri")!!)
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "image/png"
                            putExtra(Intent.EXTRA_STREAM, uri)
                            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        }
                        startActivity(Intent.createChooser(send, "Bagikan recap"))
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            } catch (e: Exception) {
                result.error("share", e.message, null)
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "beres/widget").setMethodCallHandler { call, result ->
            try {
                if (call.method != "update") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                BeresWidget.save(
                    this,
                    call.argument<String>("date") ?: "",
                    call.argument<String>("theme") ?: "mekar",
                    call.argument<String>("title") ?: "",
                    call.argument<List<String>>("lines") ?: emptyList(),
                    (call.argument<Number>("ink") ?: 0).toLong().toInt(),
                    (call.argument<Number>("muted") ?: 0).toLong().toInt(),
                    call.argument<ByteArray>("png"),
                )
                result.success(null)
            } catch (e: Exception) {
                result.error("widget", e.message, null)
            }
        }
    }

    private fun releasePlayer() {
        player?.let {
            try {
                it.stop()
            } catch (_: IllegalStateException) {
            }
            it.release()
        }
        player = null
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        if (steps?.onPermissionResult(requestCode, grantResults) != true && notifyPermission?.invoke(requestCode, grantResults) != true &&
            locationPermission?.invoke(requestCode, grantResults) != true
        ) {
            super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        }
    }

    override fun onDestroy() {
        steps?.detach()
        tilt?.stop()
        releasePlayer()
        super.onDestroy()
    }
}
