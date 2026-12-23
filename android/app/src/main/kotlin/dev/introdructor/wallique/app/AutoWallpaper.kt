package `dev`.introdructor.wallique.app

import android.app.ActivityManager
import android.app.WallpaperManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.os.Build
import android.os.PowerManager
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.NetworkType
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import org.json.JSONArray
import java.io.File
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.concurrent.TimeUnit

/**
 * Changes the wallpaper every few hours, also while the app is closed.
 *
 * The app fills the queue with picture addresses in a shuffled order. Here they
 * are used one after the other, and shuffled again once all have been shown.
 */
object AutoWallpaper {
    private const val WORK = "auto_wallpaper"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences("auto_wallpaper", Context.MODE_PRIVATE)

    private fun strings(json: String?): List<String> {
        val array = JSONArray(json ?: "[]")
        return List(array.length()) { array.getString(it) }
    }

    fun state(context: Context): Map<String, Any?> {
        val p = prefs(context)
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        val activities = context.getSystemService(Context.ACTIVITY_SERVICE) as ActivityManager
        return mapOf(
            "on" to p.getBoolean("on", false),
            "source" to p.getString("source", "all"),
            "categories" to strings(p.getString("categories", null)),
            "hours" to p.getInt("hours", 6),
            "which" to p.getInt("which", 3),
            "wifi" to p.getBoolean("wifi", true),
            "queue" to strings(p.getString("queue", null)),
            "pos" to p.getInt("pos", 0),
            "now" to p.getString("now", null),
            "nextAt" to p.getLong("nextAt", 0),
            "resetsLock" to PhoneWindow.keepsClock,
            "maker" to Build.MANUFACTURER.lowercase(),
            "unrestricted" to power.isIgnoringBatteryOptimizations(context.packageName),
            "restricted" to (Build.VERSION.SDK_INT >= 28 && activities.isBackgroundRestricted),
        )
    }

    @Synchronized
    fun save(context: Context, values: Map<String, Any?>) {
        val p = prefs(context)
        val queue = JSONArray(values["queue"] as List<*>).toString()
        // with the same queue the place in it is known best here, as the
        // wallpaper may have changed in the meantime
        val pos = if (queue == p.getString("queue", null)) p.getInt("pos", 0) else values["pos"] as Int
        p.edit()
            .putBoolean("on", values["on"] as Boolean)
            .putString("source", values["source"] as String)
            .putString("categories", JSONArray(values["categories"] as List<*>).toString())
            .putInt("hours", values["hours"] as Int)
            .putInt("which", values["which"] as Int)
            .putBoolean("wifi", values["wifi"] as Boolean)
            .putString("queue", queue)
            .putInt("pos", pos)
            .apply()
        if (values["restart"] == true) schedule(context)
    }

    /** Starts counting from now, or stops when it is switched off. */
    private fun schedule(context: Context) {
        val p = prefs(context)
        val work = WorkManager.getInstance(context)
        if (!p.getBoolean("on", false)) {
            work.cancelUniqueWork(WORK)
            p.edit().putLong("nextAt", 0).apply()
            return
        }
        val hours = p.getInt("hours", 6).toLong()
        val network =
            if (p.getBoolean("wifi", true)) NetworkType.UNMETERED else NetworkType.CONNECTED
        val request = PeriodicWorkRequest.Builder(
            AutoWallpaperWorker::class.java, hours, TimeUnit.HOURS
        )
            .setInitialDelay(hours, TimeUnit.HOURS)
            .setConstraints(Constraints.Builder().setRequiredNetworkType(network).build())
            .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 10, TimeUnit.MINUTES)
            .build()
        work.enqueueUniquePeriodicWork(
            WORK, ExistingPeriodicWorkPolicy.CANCEL_AND_REENQUEUE, request
        )
        countFromNow(context)
    }

    fun countFromNow(context: Context) {
        val p = prefs(context)
        val wait = TimeUnit.HOURS.toMillis(p.getInt("hours", 6).toLong())
        p.edit().putLong("nextAt", System.currentTimeMillis() + wait).apply()
    }

    /**
     * Sets [file] on the home screen (1), the lock screen (2) or both (3).
     *
     * One call for both makes Android throw the separate lock screen wallpaper
     * away, so the two screens are set one after the other.
     */
    fun put(context: Context, file: File, which: Int) {
        val manager = WallpaperManager.getInstance(context)
        val both = WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
        val screens = if (which == both) {
            listOf(WallpaperManager.FLAG_SYSTEM, WallpaperManager.FLAG_LOCK)
        } else {
            listOf(which)
        }
        for (screen in screens) {
            file.inputStream().use { manager.setStream(it, null, true, screen) }
        }
    }

    /** The button in the app: changes at once and starts counting again. */
    fun changeNow(context: Context): Boolean {
        val changed = next(context)
        if (changed) schedule(context)
        return changed
    }

    /**
     * Puts up the next picture. Broken ones are skipped.
     * Throws an [IOException] when the connection fails, to try again later.
     */
    @Synchronized
    fun next(context: Context): Boolean {
        val p = prefs(context)
        val file = File(context.cacheDir, "auto_wallpaper")
        try {
            repeat(4) {
                val url = take(p) ?: return false
                if (download(url, file)) {
                    put(context, file, p.getInt("which", 3))
                    p.edit().putInt("pos", p.getInt("pos", 0) + 1).putString("now", url).apply()
                    return true
                }
                p.edit().putInt("pos", p.getInt("pos", 0) + 1).apply()
            }
            return false
        } finally {
            file.delete()
        }
    }

    private fun take(p: SharedPreferences): String? {
        var queue = strings(p.getString("queue", null))
        if (queue.isEmpty()) return null
        val pos = p.getInt("pos", 0)
        if (pos < queue.size) return queue[pos]
        // all shown: shuffle again, without the same picture twice in a row
        queue = queue.shuffled()
        if (queue.size > 1 && queue.first() == p.getString("now", null)) {
            queue = queue.drop(1) + queue.first()
        }
        p.edit().putString("queue", JSONArray(queue).toString()).putInt("pos", 0).apply()
        return queue.first()
    }

    /** False when the picture is gone or is not a picture. */
    private fun download(url: String, file: File): Boolean {
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.connectTimeout = 20_000
        connection.readTimeout = 30_000
        try {
            val code = connection.responseCode
            if (code == 404 || code == 410) return false
            if (code != 200) throw IOException("Server answered $code")
            connection.inputStream.use { from -> file.outputStream().use { from.copyTo(it) } }
        } finally {
            connection.disconnect()
        }
        val size = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(file.path, size)
        return size.outWidth > 0
    }
}

class AutoWallpaperWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        try {
            AutoWallpaper.next(applicationContext)
        } catch (e: IOException) {
            if (runAttemptCount < 4) return Result.retry()
        }
        AutoWallpaper.countFromNow(applicationContext)
        return Result.success()
    }
}
