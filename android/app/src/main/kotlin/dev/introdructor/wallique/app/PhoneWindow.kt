package `dev`.introdructor.wallique.app

import android.app.WallpaperManager
import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.net.Uri
import android.os.Build
import androidx.core.content.FileProvider
import java.io.File

/**
 * The phone's own window for setting a wallpaper. Every maker has a different
 * one and some phones have none, so it is looked up instead of taken for granted.
 */
object PhoneWindow {
    // These start over with a plain clock when an app sets the picture by
    // itself. Their own window keeps the clock and the widgets.
    private val keepers = setOf("oppo", "oneplus", "realme")

    /** True where only the phone's own window leaves the lock screen as it is. */
    val keepsClock: Boolean get() = Build.MANUFACTURER.lowercase() in keepers

    /** What the app needs to know before it offers the window. */
    fun state(context: Context): Map<String, Any> = mapOf(
        "available" to (intentFor(context, uriOf(context, "test.png")) != null),
        "keepsClock" to keepsClock,
    )

    /** Opens the window with the picture at [path], or gives null without one. */
    fun intent(context: Context, path: String): Intent? {
        val picture = File(path)
        // other apps go by the ending to see that it is a picture
        val ending = picture.extension.lowercase()
            .takeIf { it in setOf("png", "jpg", "jpeg", "webp") } ?: "png"
        // a copy, as the original may be cleaned up while the window is open
        val copy = File(ShareCard.folder(context), "set_${System.currentTimeMillis()}.$ending")
        picture.copyTo(copy)
        return intentFor(context, uriOf(context, copy.name))
    }

    private fun uriOf(context: Context, name: String): Uri = FileProvider.getUriForFile(
        context, "${context.packageName}.share", File(ShareCard.folder(context), name)
    )

    private fun intentFor(context: Context, uri: Uri): Intent? {
        val attach = Intent(Intent.ACTION_ATTACH_DATA)
            .addCategory(Intent.CATEGORY_DEFAULT)
            .setDataAndType(uri, "image/*")
            .putExtra("mimeType", "image/*")
        val found = context.packageManager.queryIntentActivities(attach, 0)
            .map { it.activityInfo }
            .filter { it.exported }

        // first the phone's own wallpaper app
        val own = found.firstOrNull {
            "wallpaper" in it.packageName.lowercase() &&
                it.applicationInfo.flags and ApplicationInfo.FLAG_SYSTEM != 0
        }
        if (own != null) {
            return readable(attach.setClassName(own.packageName, own.name), uri)
        }

        // then the window Android itself knows about
        try {
            val crop = WallpaperManager.getInstance(context).getCropAndSetWallpaperIntent(uri)
            if (crop.resolveActivity(context.packageManager) != null) return readable(crop, uri)
        } catch (e: IllegalArgumentException) {
            // this phone has none
        }

        // then a choice of what can set wallpapers, such as the gallery
        val any = found.any { "wallpaper" in (it.packageName + it.name).lowercase() }
        if (!any) return null
        return Intent.createChooser(readable(attach, uri), null)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }

    /** Lets the window read this one picture. */
    private fun readable(intent: Intent, uri: Uri): Intent {
        intent.clipData = ClipData.newRawUri(null, uri)
        return intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
}
