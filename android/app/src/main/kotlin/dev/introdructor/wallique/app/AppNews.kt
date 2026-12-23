package `dev`.introdructor.wallique.app

import android.app.Notification
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.work.BackoffPolicy
import androidx.work.Data
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequest
import androidx.work.WorkManager
import androidx.work.Worker
import androidx.work.WorkerParameters
import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage
import org.json.JSONObject
import java.io.IOException
import java.util.concurrent.TimeUnit

/** What the admin app sends, apart from new wallpapers: updates, categories and more. */
object AppNews {
    const val CATEGORY = "category"
    const val NOTE = "note" // the notification that was tapped
    private const val CHANNEL = "news"

    fun receive(context: Context, news: Map<String, String>) {
        if (!NewWallpapers.isOn(context)) return
        val request = OneTimeWorkRequest.Builder(AppNewsWorker::class.java)
            .setInputData(Data.Builder().putAll(news).build())
            .setConstraints(NewWallpapers.online())
            .setBackoffCriteria(BackoffPolicy.EXPONENTIAL, 1, TimeUnit.MINUTES)
            .build()
        // the same message can come in twice when the connection was poor
        WorkManager.getInstance(context)
            .enqueueUniqueWork("news_${news["id"]}", ExistingWorkPolicy.KEEP, request)
    }

    /** Throws an [IOException] without a connection, unless this is the [last] try. */
    fun tell(context: Context, news: Data, last: Boolean) {
        if (!NewWallpapers.isOn(context)) return
        val title = news.getString("title") ?: return
        val text = news.getString("text") ?: return
        val update = news.getString("update")
        if (update != null && !isOlder(context, update)) return
        val category = news.getString(CATEGORY)
        val walls: List<JSONObject> = if (category == null) emptyList() else try {
            inCategory(category, news.getString(NewWallpapers.VERSION))
        } catch (e: IOException) {
            if (!last) throw e
            emptyList()
        }

        val note = 1000 + (news.getString("id").hashCode() and 0xFFFFFF)
        val toStore = news.getString("opens") == "store"
        val intent = if (toStore) {
            Intent(
                Intent.ACTION_VIEW,
                Uri.parse("https://play.google.com/store/apps/details?id=${context.packageName}")
            ).setFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        } else {
            Intent(context, MainActivity::class.java)
                .setFlags(
                    Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP or
                        Intent.FLAG_ACTIVITY_CLEAR_TOP
                )
                .putExtra(NOTE, note)
                .putExtra(CATEGORY, category)
        }
        val open = PendingIntent.getActivity(
            context, note, intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = NewWallpapers.builder(context, CHANNEL, "News and updates", title, text)
            .setStyle(Notification.BigTextStyle().bigText(text))
            .setOnlyAlertOnce(true)
            .setContentIntent(open)
        NewWallpapers.show(builder, walls)
        if (update != null) builder.addAction(NewWallpapers.action(context, "Update", open))
        else if (category != null) builder.addAction(NewWallpapers.action(context, "Open", open))
        NewWallpapers.manager(context).notify(note, builder.build())
    }

    private fun inCategory(category: String, version: String?): List<JSONObject> {
        val list = NewWallpapers.list(version) ?: return emptyList()
        return (0 until list.length()).map { list.getJSONObject(it) }
            .filter { it.optString("collections") == category }
    }

    /** Whether this phone has a version from before [version], such as 1.2.1. */
    private fun isOlder(context: Context, version: String): Boolean {
        fun parts(name: String) = name.split(".").map { it.toIntOrNull() ?: 0 }
        val here = parts(
            context.packageManager.getPackageInfo(context.packageName, 0).versionName ?: return true
        )
        val there = parts(version)
        for (i in 0 until maxOf(here.size, there.size)) {
            val a = here.getOrElse(i) { 0 }
            val b = there.getOrElse(i) { 0 }
            if (a != b) return a < b
        }
        return false
    }
}

class AppNewsWorker(context: Context, params: WorkerParameters) : Worker(context, params) {
    override fun doWork(): Result {
        try {
            AppNews.tell(applicationContext, inputData, runAttemptCount >= 3)
        } catch (e: IOException) {
            return Result.retry()
        }
        return Result.success()
    }
}

class PushService : FirebaseMessagingService() {
    override fun onMessageReceived(message: RemoteMessage) {
        val data = message.data
        if (data["kind"] == "news") AppNews.receive(applicationContext, data)
        else NewWallpapers.checkNow(applicationContext, data[NewWallpapers.VERSION])
    }

    // A new address for this phone does not follow anything yet.
    override fun onNewToken(token: String) {
        if (NewWallpapers.isOn(applicationContext)) NewWallpapers.follow(true)
    }
}
