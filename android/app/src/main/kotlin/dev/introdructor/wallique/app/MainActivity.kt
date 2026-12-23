package `dev`.introdructor.wallique.app

import android.app.WallpaperManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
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

    // Android gives a saved state back only when it closed the app by itself.
    private var closedBySystem = false

    override fun onCreate(savedInstanceState: Bundle?) {
        closedBySystem = savedInstanceState != null
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/app")
            .setMethodCallHandler { call, result ->
                if (call.method == "closedBySystem") result.success(closedBySystem)
                else result.notImplemented()
            }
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
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/auto")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "state" -> result.success(AutoWallpaper.state(applicationContext))
                    "save" -> {
                        AutoWallpaper.save(
                            applicationContext, call.arguments<Map<String, Any?>>()!!
                        )
                        result.success(AutoWallpaper.state(applicationContext))
                    }
                    "changeNow" -> thread {
                        val changed = try {
                            AutoWallpaper.changeNow(applicationContext)
                        } catch (e: Exception) {
                            false
                        }
                        runOnUiThread { result.success(changed) }
                    }
                    "settings" -> {
                        startActivity(
                            Intent(
                                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                                Uri.fromParts("package", packageName, null)
                            )
                        )
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
