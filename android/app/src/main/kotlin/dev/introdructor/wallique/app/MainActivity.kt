package `dev`.introdructor.wallique.app

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.FlutterEngineCache
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors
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

    private fun answer(result: MethodChannel.Result, work: () -> Any?) {
        background.execute {
            try {
                val value = work()
                runOnUiThread { result.success(value) }
            } catch (e: Exception) {
                runOnUiThread { result.error("auto", e.message, null) }
            }
        }
    }

    // Answers false when the phone has no window of its own or refuses to open it.
    private fun openWindow(path: String, result: MethodChannel.Result) {
        thread {
            val window = try {
                PhoneWindow.intent(applicationContext, path)
            } catch (e: Exception) {
                null
            }
            runOnUiThread {
                val opened = window != null && try {
                    startActivity(window)
                    true
                } catch (e: Exception) {
                    false
                }
                result.success(opened)
            }
        }
    }

    // Many phones keep apps at 60 Hz unless they ask for more. This asks for the
    // fastest rate the screen has at its present size: 90, 120, 144 Hz or other.
    private fun useFastestScreen() {
        @Suppress("DEPRECATION")
        val screen = (if (Build.VERSION.SDK_INT >= 30) display else windowManager.defaultDisplay)
            ?: return
        val now = screen.mode
        val best = screen.supportedModes
            .filter { it.physicalWidth == now.physicalWidth && it.physicalHeight == now.physicalHeight }
            .maxByOrNull { it.refreshRate } ?: return
        val look = window.attributes
        if (look.preferredDisplayModeId == best.modeId) return
        look.preferredDisplayModeId = best.modeId
        window.attributes = look
    }

    override fun onResume() {
        super.onResume()
        useFastestScreen() // again, as the resolution can be changed in Settings
    }

    // Android gives a saved state back only when it closed the app by itself.
    private var closedBySystem = false

    override fun onCreate(savedInstanceState: Bundle?) {
        closedBySystem = savedInstanceState != null
        super.onCreate(savedInstanceState)
        // Android hands over the old intent again after it closed the app
        if (!closedBySystem) readNews(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        readNews(intent)
    }

    // A tapped notification, until the app asks for it.
    private var news: Map<String, Any?>? = null
    private var newsChannel: MethodChannel? = null
    private var asking: MethodChannel.Result? = null

    private fun readNews(intent: Intent?) {
        if (intent == null) return
        val note = intent.getIntExtra(AppNews.NOTE, 0)
        if (note != 0) NewWallpapers.manager(applicationContext).cancel(note)
        val urls = intent.getStringArrayExtra(NewWallpapers.OPEN)
        val category = intent.getStringExtra(AppNews.CATEGORY)
        if (urls == null && category == null) return
        news = mapOf(
            "urls" to (urls?.toList() ?: emptyList<String>()),
            "set" to intent.getBooleanExtra(NewWallpapers.SET, false),
            "category" to category
        )
        intent.removeExtra(NewWallpapers.OPEN)
        intent.removeExtra(AppNews.CATEGORY)
        if (urls != null) NewWallpapers.dismiss(applicationContext)
        newsChannel?.invokeMethod("open", null)
    }

    private fun turnNews(on: Boolean, result: MethodChannel.Result) {
        val permission = "android.permission.POST_NOTIFICATIONS"
        if (on && Build.VERSION.SDK_INT >= 33 &&
            checkSelfPermission(permission) != PackageManager.PERMISSION_GRANTED
        ) {
            asking?.success(false)
            asking = result
            requestPermissions(arrayOf(permission), ASK_NEWS)
            return
        }
        NewWallpapers.turn(applicationContext, on && NewWallpapers.allowed(applicationContext))
        result.success(NewWallpapers.isOn(applicationContext))
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != ASK_NEWS) return
        NewWallpapers.turn(applicationContext, NewWallpapers.allowed(applicationContext))
        asking?.success(NewWallpapers.isOn(applicationContext))
        asking = null
    }

    companion object {
        private const val ASK_NEWS = 71

        // The queue of wallpapers is long, so it is read and written here, one
        // task after the other, and never holds up the screen.
        private val background = Executors.newSingleThreadExecutor()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/app")
            .setMethodCallHandler { call, result ->
                if (call.method == "closedBySystem") result.success(closedBySystem)
                else result.notImplemented()
            }
        newsChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/news")
        newsChannel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "state" -> {
                    val on = NewWallpapers.isOn(applicationContext)
                    // also for people who said yes before there were pushes
                    if (on) NewWallpapers.follow(true)
                    result.success(on)
                }
                "turn" -> turnNews(call.arguments == true, result)
                "seen" -> {
                    val list = call.arguments as String
                    thread { NewWallpapers.seen(applicationContext, list) }
                    result.success(null)
                }
                "opened" -> {
                    result.success(news)
                    news = null
                }
                else -> result.notImplemented()
            }
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/share")
            .setMethodCallHandler { call, result ->
                val picture = call.argument<ByteArray>("picture")!!
                val text = call.argument<String>("text")!!
                thread {
                    try {
                        val menu = ShareCard.intent(applicationContext, picture, text)
                        runOnUiThread {
                            startActivity(menu)
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        runOnUiThread { result.error("share", e.message, null) }
                    }
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/wallpaper")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "window" -> answer(result) { PhoneWindow.state(applicationContext) }
                    "openWindow" -> openWindow(call.argument<String>("path")!!, result)
                    "set" -> {
                        val path = call.argument<String>("path")!!
                        val which = call.argument<Int>("which")!!
                        thread {
                            try {
                                AutoWallpaper.put(applicationContext, File(path), which)
                                runOnUiThread { result.success(null) }
                            } catch (e: Throwable) {
                                runOnUiThread { result.error("wallpaper", e.message, null) }
                            }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "wallique/auto")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "state" -> answer(result) { AutoWallpaper.state(applicationContext) }
                    "save" -> {
                        val values = call.arguments<Map<String, Any?>>()!!
                        answer(result) {
                            AutoWallpaper.save(applicationContext, values)
                            AutoWallpaper.state(applicationContext)
                        }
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
