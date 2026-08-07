package io.trtc.uikit.videochat.page.call.gift

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import java.io.File
import java.io.FileOutputStream
import java.net.URL
import java.security.MessageDigest
import kotlin.concurrent.thread

/**
 * Downloads remote gift effect resources (MP4) into the app cache dir and returns the
 * local file path. Cached by URL hash so the same gift plays instantly the second time.
 *
 * Playing a local file is the recommended path for TCEffectPlayer — its internal online
 * download can fail with FILE_ERROR(-10006), so we download explicitly.
 */
object GiftResourceLoader {

    private const val TAG = "VideoGift_ResourceLoader"
    private val mainHandler = Handler(Looper.getMainLooper())

    /**
     * Ensure [url] is available locally, then invoke [callback] on the main thread with
     * the local absolute path, or null on failure.
     */
    fun load(context: Context, url: String, callback: (String?) -> Unit) {
        val localFile = localFileFor(context, url)
        if (localFile.exists() && localFile.length() > 0) {
            Log.i(TAG, "load: cache hit -> ${localFile.absolutePath}")
            mainHandler.post { callback(localFile.absolutePath) }
            return
        }
        thread {
            val path = try {
                download(url, localFile)
                localFile.absolutePath
            } catch (e: Exception) {
                Log.e(TAG, "load: download failed for $url", e)
                localFile.delete()
                null
            }
            mainHandler.post { callback(path) }
        }
    }

    private fun download(url: String, dest: File) {
        Log.i(TAG, "download: start $url")
        dest.parentFile?.mkdirs()
        val tmp = File(dest.absolutePath + ".tmp")
        URL(url).openStream().use { input ->
            FileOutputStream(tmp).use { output ->
                input.copyTo(output)
            }
        }
        if (!tmp.renameTo(dest)) {
            tmp.copyTo(dest, overwrite = true)
            tmp.delete()
        }
        Log.i(TAG, "download: done ${dest.absolutePath}, size=${dest.length()}")
    }

    private fun localFileFor(context: Context, url: String): File {
        val dir = File(context.cacheDir, "gift_effects")
        val ext = url.substringAfterLast('.', "mp4").substringBefore('?')
        return File(dir, "gift_${md5(url)}.$ext")
    }

    private fun md5(text: String): String {
        val digest = MessageDigest.getInstance("MD5").digest(text.toByteArray())
        return digest.joinToString("") { "%02x".format(it) }
    }
}
