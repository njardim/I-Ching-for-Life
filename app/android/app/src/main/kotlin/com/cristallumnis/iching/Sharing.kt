package com.cristallumnis.iching

import android.app.Activity
import android.content.ClipData
import android.content.Intent
import android.os.Handler
import android.os.Looper
import androidx.core.content.FileProvider
import java.io.File

/**
 * Gives a text or a picture to the app that the user chooses on the page of the system.
 *
 * Android passes a picture as a file, which only the chosen app may read. Some apps read it a
 * little after the user is back here, so it is deleted [KEPT] after that, and always when the app
 * starts.
 */
internal class Sharing(private val activity: Activity) {
    private val folder = File(activity.cacheDir, "share")
    private val timer = Handler(Looper.getMainLooper())
    private val forget = Runnable { folder.deleteRecursively() }

    init {
        forget()
    }

    /** Deletes the pictures given before. */
    fun forget() = forget.run()

    fun text(text: String) =
        open(Intent(Intent.ACTION_SEND).setType("text/plain").putExtra(Intent.EXTRA_TEXT, text))

    fun image(png: ByteArray) {
        timer.removeCallbacks(forget)
        // A folder for each, so that a second picture never changes the first.
        val file = File(folder, "${System.nanoTime()}/i-ching.png")
        file.parentFile!!.mkdirs()
        file.writeBytes(png)
        val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.share", file)
        open(
            Intent(Intent.ACTION_SEND)
                .setType("image/png")
                .putExtra(Intent.EXTRA_STREAM, uri)
                .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                .apply { clipData = ClipData.newRawUri(null, uri) },
        )
    }

    /** The user is back in the app. */
    fun returned() {
        timer.removeCallbacks(forget)
        timer.postDelayed(forget, KEPT)
    }

    fun release() = timer.removeCallbacks(forget)

    private fun open(intent: Intent) = activity.startActivity(Intent.createChooser(intent, null))

    private companion object {
        const val KEPT = 5 * 60 * 1000L
    }
}
