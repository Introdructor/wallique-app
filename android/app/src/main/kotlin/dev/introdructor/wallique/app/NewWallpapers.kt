package `dev`.introdructor.wallique.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Rect
import android.os.Build
import androidx.work.BackoffPolicy
import androidx.work.Constraints
import androidx.work.Data
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.NetworkType
import androidx.work.OneTimeWorkRequest
import androidx.work.PeriodicWorkRequest
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.google.firebase.messaging.FirebaseMessaging
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.Calendar
import java.util.concurrent.TimeUnit
import kotlin.math.max

/**
 * Tells about new wallpapers, with all of them in one notification. A push from
 * the admin app makes it look at the list; it also looks once a day by itself,
 * for phones a push does not reach. The app marks what it has shown as known.
 */
object NewWallpapers {
    const val OPEN = "new_wallpapers" // addresses of the pictures to open
    const val SET = "set_wallpaper"
    private const val WORK = "new_wallpapers"
    private const val CHANNEL = "new_wallpapers"
    private const val ID = 1
    const val VERSION = "version"
    private const val NOW = "new_wallpapers_now"
    private const val TOPIC = "new_wallpapers"
    private const val LISTS = "https://raw.githubusercontent.com/Introdructor/wallique_json"

    private fun prefs(context: Context): SharedPreferences =
        context.getSharedPreferences("new_wallpapers", Context.MODE_PRIVATE)

    private fun manager(context: Context) =
        context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

    fun allowed(context: Context) = manager(context).areNotificationsEnabled()

    fun isOn(context: Context) = prefs(context).getBoolean("on", false) && allowed(context)

    fun turn(context: Context, on: Boolean) {
        prefs(context).edit().putBoolean("on", on).apply()
        follow(on)
        val work = WorkManager.getInstance(context)
        if (!on) {
            work.cancelUniqueWork(NOW)
            work.cancelUniqueWork(WORK)
            return
        }
        // first at ten in the morning, then about every 24 hours
        val ten = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 10)
            set(Calendar.MINUTE, 0)
            if (timeInMillis <= System.currentTimeMillis()) add(Calendar.DAY_OF_YEAR, 1)
        }
        val request = PeriodicWorkRequest.Builder(
            NewWallpapersWorker::class.java, 24, TimeUnit.HOURS
        )
            .setInitialDelay(
                ten.timeInMillis - System.currentTimeMillis(), TimeUnit.MILLISECONDS
            )
            .setConstraints(online())
            .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 10, TimeUnit.MINUTES)
            .build()
        work.enqueueUniquePeriodicWork(WORK, ExistingPeriodicWorkPolicy.KEEP, request)
    }

    private fun online() =
        Constraints.Builder().setRequiredNetworkType(NetworkType.CONNECTED).build()

    /** Pushes only reach phones that follow the topic. Asking again is harmless. */
    fun follow(on: Boolean) {
        val messaging = FirebaseMessaging.getInstance()
        messaging.isAutoInitEnabled = on
        if (on) messaging.subscribeToTopic(TOPIC) else messaging.unsubscribeFromTopic(TOPIC)
    }

    /** A push came in. [version] is the list that has the new wallpapers. */
    fun checkNow(context: Context, version: String?) {
        if (!isOn(context)) return
        val request = OneTimeWorkRequest.Builder(NewWallpapersWorker::class.java)
            .setInputData(Data.Builder().putString(VERSION, version).build())
            .setConstraints(online())
            .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 1, TimeUnit.MINUTES)
            .build()
        WorkManager.getInstance(context)
            .enqueueUniqueWork(NOW, ExistingWorkPolicy.REPLACE, request)
    }

    fun dismiss(context: Context) = manager(context).cancel(ID)

    // Known by address and also by name, as a picture may move to another place.
    private fun nameOf(wall: JSONObject) =
        "${wall.optString("name")}|${wall.optString("collections")}".lowercase()

    private fun remember(context: Context, list: JSONArray) {
        val known = HashSet<String>()
        for (i in 0 until list.length()) {
            val wall = list.getJSONObject(i)
            known.add(wall.optString("url"))
            known.add(nameOf(wall))
        }
        prefs(context).edit().putStringSet("known", known).apply()
    }

    /** The app has this list on screen, so nothing in it is news any more. */
    @Synchronized
    fun seen(context: Context, list: String) {
        try {
            remember(context, JSONArray(list))
        } catch (e: JSONException) {
        }
    }

    /** Throws an [IOException] when the connection fails, to try again later. */
    @Synchronized
    fun check(context: Context, version: String?) {
        if (!isOn(context)) return
        // the usual address can be five minutes behind
        val from = version?.takeIf { it.matches(Regex("[0-9a-f]{40}")) } ?: "wallique"
        val list = try {
            JSONArray(String(read("$LISTS/$from/wallique.json")))
        } catch (e: JSONException) {
            return
        }
        if (list.length() == 0) return
        val known = prefs(context).getStringSet("known", null)
        if (known != null) {
            val fresh = (0 until list.length()).map { list.getJSONObject(it) }
                .filter { it.optString("url") !in known && nameOf(it) !in known }
            if (fresh.isNotEmpty()) tell(context, fresh)
        }
        remember(context, list)
    }

    private fun tell(context: Context, walls: List<JSONObject>) {
        val pictures = walls.take(4).mapNotNull {
            try {
                decode(read(it.optString("thumbnail").ifEmpty { it.getString("url") }))
            } catch (e: Exception) {
                null // the words are enough then
            }
        }
        val first = walls.first().optString("name")
        val title = if (walls.size == 1) first else "${walls.size} new wallpapers"
        val second = walls.getOrNull(1)?.optString("name")
        val text = when (walls.size) {
            1 -> "New in ${walls.first().optString("collections")}"
            2 -> "$first and $second"
            else -> "$first, $second and ${walls.size - 2} more"
        }

        val builder = if (Build.VERSION.SDK_INT >= 26) {
            val channel = NotificationChannel(
                CHANNEL, "New wallpapers", NotificationManager.IMPORTANCE_DEFAULT
            )
            channel.setSound(null, null)
            channel.enableVibration(false)
            manager(context).createNotificationChannel(channel)
            Notification.Builder(context, CHANNEL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(context)
        }
        builder.setSmallIcon(R.drawable.ic_new_wallpaper)
            .setColor(0xFFF80759.toInt())
            .setContentTitle(title)
            .setContentText(text)
            .setAutoCancel(true)
            .setContentIntent(open(context, walls, false))
        if (pictures.isNotEmpty()) {
            builder.setLargeIcon(row(pictures.take(1), 256, 256))
            builder.setStyle(
                Notification.BigPictureStyle()
                    .bigPicture(row(pictures, 1000, 500))
                    .bigLargeIcon(null as Bitmap?)
            )
        }
        if (walls.size == 1) {
            builder.addAction(action(context, "Open", open(context, walls, false)))
            builder.addAction(action(context, "Set wallpaper", open(context, walls, true)))
        } else {
            builder.addAction(action(context, "See all", open(context, walls, false)))
        }
        manager(context).notify(ID, builder.build())
    }

    private fun action(context: Context, label: String, intent: PendingIntent) =
        Notification.Action.Builder(
            android.graphics.drawable.Icon.createWithResource(
                context, R.drawable.ic_new_wallpaper
            ), label, intent
        ).build()

    private fun open(context: Context, walls: List<JSONObject>, set: Boolean): PendingIntent {
        val intent = Intent(context, MainActivity::class.java)
            .setFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            )
            .putExtra(OPEN, walls.take(200).map { it.optString("url") }.toTypedArray())
            .putExtra(SET, set)
        return PendingIntent.getActivity(
            context, if (set) 2 else 1, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun read(url: String): ByteArray {
        val connection = URL(url).openConnection() as HttpURLConnection
        connection.connectTimeout = 20_000
        connection.readTimeout = 30_000
        try {
            if (connection.responseCode != 200) {
                throw IOException("Server answered ${connection.responseCode}")
            }
            return connection.inputStream.use { it.readBytes() }
        } finally {
            connection.disconnect()
        }
    }

    // Some wallpapers have no small picture, so big ones are read at a lower size.
    private fun decode(bytes: ByteArray): Bitmap? {
        val options = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
        options.inJustDecodeBounds = false
        options.inSampleSize = max(1, options.outWidth / 540)
        return BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
    }

    /** The pictures side by side, each filling its own part. */
    private fun row(pictures: List<Bitmap>, width: Int, height: Int): Bitmap {
        val gap = 8
        val result = Bitmap.createBitmap(width, height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(result)
        val paint = Paint(Paint.FILTER_BITMAP_FLAG)
        val each = (width - gap * (pictures.size - 1)) / pictures.size
        pictures.forEachIndexed { i, picture ->
            val scale = max(each / picture.width.toFloat(), height / picture.height.toFloat())
            val w = (each / scale).toInt().coerceIn(1, picture.width)
            val h = (height / scale).toInt().coerceIn(1, picture.height)
            val left = (picture.width - w) / 2
            // most wallpapers have their subject a little below the middle
            val top = ((picture.height - h) * 0.6f).toInt()
            val x = i * (each + gap)
            canvas.drawBitmap(
                picture, Rect(left, top, left + w, top + h), Rect(x, 0, x + each, height), paint
            )
        }
        return result
    }
}

class NewWallpapersWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        try {
            NewWallpapers.check(
                applicationContext, inputData.getString(NewWallpapers.VERSION)
            )
        } catch (e: IOException) {
            if (runAttemptCount < 4) return Result.retry()
        }
        return Result.success()
    }
}

class PushService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        NewWallpapers.checkNow(applicationContext, message.data[NewWallpapers.VERSION])
    }

    // A new address for this phone does not follow anything yet.
    override fun onNewToken(token: String) {
        if (NewWallpapers.isOn(applicationContext)) NewWallpapers.follow(true)
    }
}
