package id.beres.beres

import android.media.AudioAttributes
import android.media.MediaPlayer
import io.flutter.FlutterInjector
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var player: MediaPlayer? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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

    override fun onDestroy() {
        releasePlayer()
        super.onDestroy()
    }
}
