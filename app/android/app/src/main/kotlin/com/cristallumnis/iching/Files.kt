package com.cristallumnis.iching

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.provider.DocumentsContract
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.io.FileNotFoundException
import java.io.IOException
import java.io.InputStream

/**
 * Puts a file where the user chooses, on the page of the system, and reads one that they choose
 * there. The app sees that one file and nothing else, so it needs no permission.
 *
 * The page may show the clouds that the user has. The app of the cloud does the rest: this one has
 * no network.
 */
internal class Files(private val activity: Activity) {
    private var keeping: Pair<ByteArray, MethodChannel.Result>? = null
    private var picking: Pair<Int, MethodChannel.Result>? = null

    /** Answers whether the user chose a place and [file] is there. */
    fun keep(name: String, file: ByteArray, result: MethodChannel.Result) {
        keeping = file to result
        val page = Intent(Intent.ACTION_CREATE_DOCUMENT).putExtra(Intent.EXTRA_TITLE, name)
        if (!open(page, KEEP)) keeping = null
    }

    /** Answers with the file that the user chose, or null. One of more than [most] bytes fails. */
    fun pick(most: Int, result: MethodChannel.Result) {
        picking = most to result
        if (!open(Intent(Intent.ACTION_OPEN_DOCUMENT), PICK)) picking = null
    }

    private fun open(page: Intent, request: Int) = try {
        page.addCategory(Intent.CATEGORY_OPENABLE).setType("application/octet-stream")
        // Clouds and mail give our file other types.
        if (request == PICK) page.setType("*/*")
        @Suppress("DEPRECATION")
        activity.startActivityForResult(page, request)
        true
    } catch (_: ActivityNotFoundException) {
        (if (request == KEEP) keeping?.second else picking?.second)?.error("files", null, null)
        false
    }

    /** What the page of the system answered. */
    fun answered(request: Int, code: Int, place: Uri?) {
        val chosen = place.takeIf { code == Activity.RESULT_OK }
        when (request) {
            KEEP -> {
                val waiting = keeping
                keeping = null
                // Android closed the app meanwhile, and the page has already made an empty file.
                if (waiting == null) return chosen?.let { inBackground { remove(it) } } ?: Unit
                val (file, result) = waiting
                if (chosen == null) return result.success(false)
                answer(result) {
                    try {
                        write(chosen, file)
                    } catch (failure: Exception) {
                        // Half a backup must not look like one.
                        remove(chosen)
                        throw failure
                    }
                    true
                }
            }
            PICK -> {
                val (most, result) = picking ?: return
                picking = null
                if (chosen == null) return result.success(null)
                answer(result) {
                    activity.contentResolver.openInputStream(chosen)?.use { it.readAtMost(most) }
                        ?: throw FileNotFoundException()
                }
            }
        }
    }

    /** "t" empties an old file of the same name first: a shorter one would keep its end. */
    private fun write(place: Uri, file: ByteArray) =
        activity.contentResolver.openOutputStream(place, "wt")?.use { it.write(file) }
            ?: throw FileNotFoundException()

    private fun remove(place: Uri) {
        runCatching { DocumentsContract.deleteDocument(activity.contentResolver, place) }
    }

    private fun InputStream.readAtMost(most: Int): ByteArray {
        val all = ByteArrayOutputStream()
        val part = ByteArray(64 * 1024)
        while (true) {
            val length = read(part)
            if (length < 0) return all.toByteArray()
            all.write(part, 0, length)
            if (all.size() > most) throw TooLarge()
        }
    }

    /**
     * Does [work] away from the pages and answers with what it gives. Only the kind of failure is
     * said: a message could hold the name of a file.
     */
    private fun answer(result: MethodChannel.Result, work: () -> Any?) = inBackground {
        val answer = try {
            val value = work()
            fun() = result.success(value)
        } catch (_: TooLarge) {
            fun() = result.error("large", null, null)
        } catch (_: IOException) {
            fun() = result.error("files", null, null)
        } catch (_: RuntimeException) {
            // What other apps throw here when they cannot give or take a file.
            fun() = result.error("files", null, null)
        }
        activity.runOnUiThread(answer)
    }

    private fun inBackground(work: () -> Unit) {
        Thread(work).start()
    }

    private class TooLarge : IOException()

    private companion object {
        const val KEEP = 65
        const val PICK = 66
    }
}
