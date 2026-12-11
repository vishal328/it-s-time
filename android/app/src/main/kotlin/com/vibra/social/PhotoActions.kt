package com.vibra.social

import android.Manifest
import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executor

/** Chat photos: saved to Pictures/Vibra (MediaStore, no permission on Android 10+), or shared through
 *  the app's FileProvider (only the cache's shared/ folder). Errors: NO_ACCESS, FAILED. */
class PhotoActions(private val activity: Activity, private val worker: Executor, private val main: Handler) {
    private var waiting: Triple<String, String, MethodChannel.Result>? = null

    fun save(path: String, mime: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT < 29 &&
            activity.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED
        ) {
            waiting?.third?.error("FAILED", "replaced", null)
            waiting = Triple(path, mime, result)
            activity.requestPermissions(arrayOf(Manifest.permission.WRITE_EXTERNAL_STORAGE), REQUEST)
            return
        }
        worker.execute {
            try {
                write(File(path), mime)
                main.post { result.success(null) }
            } catch (e: Throwable) {
                main.post { result.error("FAILED", e.message, null) }
            }
        }
    }

    fun onPermissionResult(requestCode: Int, grants: IntArray) {
        if (requestCode != REQUEST) return
        val (path, mime, result) = waiting ?: return
        waiting = null
        if (grants.firstOrNull() == PackageManager.PERMISSION_GRANTED) save(path, mime, result)
        else result.error("NO_ACCESS", "storage permission refused", null)
    }

    private fun write(file: File, mime: String) {
        val name = "Vibra_${System.currentTimeMillis()}.${file.extension.ifEmpty { "webp" }}"
        if (Build.VERSION.SDK_INT >= 29) {
            val resolver = activity.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, name)
                put(MediaStore.Images.Media.MIME_TYPE, mime)
                put(MediaStore.Images.Media.RELATIVE_PATH, "${Environment.DIRECTORY_PICTURES}/Vibra")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val uri = resolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, values) ?: error("no media uri")
            try {
                resolver.openOutputStream(uri)!!.use { out -> file.inputStream().use { it.copyTo(out) } }
                values.clear()
                values.put(MediaStore.Images.Media.IS_PENDING, 0)
                resolver.update(uri, values, null, null)
            } catch (e: Throwable) {
                resolver.delete(uri, null, null)
                throw e
            }
        } else {
            @Suppress("DEPRECATION")
            val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "Vibra")
            dir.mkdirs()
            val target = File(dir, name)
            file.copyTo(target, overwrite = true)
            MediaScannerConnection.scanFile(activity, arrayOf(target.path), arrayOf(mime), null)
        }
    }

    fun share(path: String, mime: String, result: MethodChannel.Result) {
        try {
            val uri = FileProvider.getUriForFile(activity, "${activity.packageName}.vibra.share", File(path))
            val send = Intent(Intent.ACTION_SEND).apply {
                type = mime
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            activity.startActivity(Intent.createChooser(send, null))
            result.success(null)
        } catch (e: Throwable) {
            result.error("FAILED", e.message, null)
        }
    }

    private companion object {
        const val REQUEST = 4207
    }
}
