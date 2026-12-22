package `dev`.introdructor.wallique.app

import android.app.WallpaperManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/wallpaper")
            .setMethodCallHandler { call, result ->
                val path = call.argument<String>("path")!!
                val which = call.argument<Int>("which")!!
                thread {
                    try {
                        File(path).inputStream().use {
                            WallpaperManager.getInstance(applicationContext).setStream(it, null, true, which)
                        }
                        runOnUiThread { result.success(null) }
                    } catch (e: Exception) {
                        runOnUiThread { result.error("wallpaper", e.message, null) }
                    }
                }
            }
    }
}
