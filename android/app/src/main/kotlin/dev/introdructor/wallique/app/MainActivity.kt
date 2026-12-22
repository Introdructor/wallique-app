package `dev`.introdructor.wallique.app

import android.app.WallpaperManager
import android.content.Context
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import java.io.File
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    // A new wallpaper changes the system colours, and Android then rebuilds the
    // activity. Keeping one engine lets the app carry on where it was.
    override fun provideFlutterEngine(context: Context): FlutterEngine {
        val cache = FlutterEngineCache.getInstance()
        return cache.get("main")
            ?: FlutterEngine(context.applicationContext).also { cache.put("main", it) }
    }

    override fun shouldDestroyEngineWithHost() = false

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
                    } catch (e: Throwable) {
                        runOnUiThread { result.error("wallpaper", e.message, null) }
                    }
                }
            }
    }
}
