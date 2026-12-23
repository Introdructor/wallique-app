package `dev`.introdructor.wallique.app

import android.content.ClipData
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import androidx.core.content.FileProvider
import java.io.File
import java.io.IOException
import java.util.concurrent.TimeUnit

/** Lets other apps read the pictures handed to them, and nothing else. */
class ShareProvider : FileProvider()

object ShareCard {
    /** For pictures that other apps may read; those from yesterday are removed. */
    fun folder(context: Context): File {
        val folder = File(context.cacheDir, "share").apply { mkdirs() }
        // the app that got an older one may still be reading it
        val old = System.currentTimeMillis() - TimeUnit.DAYS.toMillis(1)
        folder.listFiles()?.filter { it.lastModified() < old }?.forEach { it.delete() }
        return folder
    }

    /** Saves the card and gives the intent that opens the share menu. */
    fun intent(context: Context, picture: ByteArray, text: String): Intent {
        val file = File(folder(context), "wallique_${System.currentTimeMillis()}.jpg")
        val card = BitmapFactory.decodeByteArray(picture, 0, picture.size)
            ?: throw IOException("Not a picture")
        file.outputStream().use { card.compress(Bitmap.CompressFormat.JPEG, 93, it) }
        card.recycle()

        val uri = FileProvider.getUriForFile(context, "${context.packageName}.share", file)
        val send = Intent(Intent.ACTION_SEND)
            .setType("image/jpeg")
            .putExtra(Intent.EXTRA_STREAM, uri)
            .putExtra(Intent.EXTRA_TEXT, text)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        send.clipData = ClipData.newRawUri(null, uri) // also shows it in the menu
        return Intent.createChooser(send, null)
            .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
    }
}
