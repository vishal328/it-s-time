package com.vibra.social

import android.app.NotificationChannel
import android.app.NotificationManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Matrix
import android.media.ExifInterface
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.view.View
import android.view.ViewTreeObserver
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.ByteArrayOutputStream
import java.util.TimeZone
import java.util.concurrent.Executors
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private val photos by lazy { PhotoActions(this, worker, main) }

    /** True once the Flutter launch intro shows its first frame (the splash's twin), or after a safety timeout. */
    @Volatile private var introShown = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        holdSplashForIntro()
        createChannels()
    }

    /** Android 12+ keeps its splash until the launch intro (lib/core/ui/launch_intro.dart) has drawn the same
     *  "v." underneath, then removes it at once (no fade), so the intro's morph is seen from its start. */
    private fun holdSplashForIntro() {
        if (Build.VERSION.SDK_INT < 31) return
        splashScreen.setOnExitAnimationListener { view -> view.remove() }
        val content = findViewById<View>(android.R.id.content)
        content.viewTreeObserver.addOnPreDrawListener(object : ViewTreeObserver.OnPreDrawListener {
            override fun onPreDraw(): Boolean {
                if (!introShown) return false
                content.viewTreeObserver.removeOnPreDrawListener(this)
                return true
            }
        })
        // Never stuck on the splash: go on after 2 s whatever happens.
        main.postDelayed({ showIntro(content) }, 2000)
    }

    private fun showIntro(content: View) {
        if (introShown) return
        introShown = true
        content.invalidate()
    }

    override fun onStart() {
        super.onStart()
        ConversationNotifications.visible = true
    }

    override fun onStop() {
        ConversationNotifications.visible = false
        super.onStop()
    }

    /** The notification categories people can switch off one by one in Android settings. The ids match
     *  androidChannel() in the backend's push-sender.ts; FCM uses "activity" when a push names none. */
    private fun createChannels() {
        if (Build.VERSION.SDK_INT < 26) return
        val manager = getSystemService(NotificationManager::class.java) ?: return
        fun channel(id: String, name: Int, desc: Int, importance: Int) =
            NotificationChannel(id, getString(name), importance).apply { description = getString(desc) }
        manager.createNotificationChannels(
            listOf(
                channel("messages", R.string.channel_messages, R.string.channel_messages_desc, NotificationManager.IMPORTANCE_HIGH),
                channel("activity", R.string.channel_activity, R.string.channel_activity_desc, NotificationManager.IMPORTANCE_DEFAULT),
                channel("reminders", R.string.channel_reminders, R.string.channel_reminders_desc, NotificationManager.IMPORTANCE_DEFAULT),
                // AN-01: Live Updates make no sound; Android 16 promotes them (not allowed on a MIN channel).
                channel(LiveUpdates.CHANNEL, R.string.channel_live, R.string.channel_live_desc, NotificationManager.IMPORTANCE_DEFAULT)
                    .apply { setSound(null, null); enableVibration(false); setShowBadge(false) },
            ),
        )
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        photos.onPermissionResult(requestCode, grantResults)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // vibra/splash: the launch intro's first frame is up; the native splash can go.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vibra/splash").setMethodCallHandler { call, result ->
            if (call.method != "introShown") return@setMethodCallHandler result.notImplemented()
            showIntro(findViewById(android.R.id.content))
            result.success(null)
        }
        // vibra/device: the phone's IANA time zone (e.g. Asia/Kolkata) for local-time pushes.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vibra/device").setMethodCallHandler { call, result ->
            if (call.method == "timezone") result.success(TimeZone.getDefault().id) else result.notImplemented()
        }
        // vibra/live: Live Updates (AN-01, live_activities.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vibra/live").setMethodCallHandler { call, result ->
            @Suppress("UNCHECKED_CAST")
            val args = call.arguments as Map<String, Any?>
            when (call.method) {
                "show" -> { LiveUpdates.show(this, args); result.success(null) }
                "end" -> { LiveUpdates.end(this, args["kind"] as String); result.success(null) }
                else -> result.notImplemented()
            }
        }
        // vibra/notify: a chat read in the app takes its notification away (AN-03).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vibra/notify").setMethodCallHandler { call, result ->
            if (call.method != "clearChat") return@setMethodCallHandler result.notImplemented()
            call.argument<String>("chatId")?.let { ConversationNotifications.clear(this, it) }
            result.success(null)
        }
        // vibra/widgets: home-screen widgets (AN-02, home_widgets.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vibra/widgets").setMethodCallHandler { call, result ->
            when (call.method) {
                "update" -> {
                    @Suppress("UNCHECKED_CAST")
                    val args = call.arguments as Map<String, Any?>
                    worker.execute {
                        runCatching { HomeWidgets.update(this, args) }
                        main.post { result.success(null) }
                    }
                }
                "clear" -> worker.execute {
                    HomeWidgets.clear(this)
                    main.post { result.success(null) }
                }
                else -> result.notImplemented()
            }
        }
        // vibra/photo: save a chat photo to the gallery, or share it (lib/core/media/photo_actions.dart).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vibra/photo").setMethodCallHandler { call, result ->
            val path = call.argument<String>("path") ?: return@setMethodCallHandler result.error("FAILED", "no path", null)
            val mime = call.argument<String>("mime") ?: "image/webp"
            when (call.method) {
                "save" -> photos.save(path, mime, result)
                "share" -> photos.share(path, mime, result)
                else -> result.notImplemented()
            }
        }
        // vibra/image: resize a photo and encode it (WebP or JPEG) under a size limit (lib/core/media).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "vibra/image").setMethodCallHandler { call, result ->
            if (call.method != "encode") return@setMethodCallHandler result.notImplemented()
            val path = call.argument<String>("path")!!
            val maxSide = call.argument<Int>("maxSide")!!
            val maxBytes = call.argument<Int>("maxBytes")!!
            val jpeg = call.argument<String>("format") == "jpeg"
            worker.execute {
                try {
                    val encoded = WebpEncoder.encode(path, maxSide, maxBytes, jpeg)
                    main.post { result.success(encoded) }
                } catch (e: WebpEncoder.Failure) {
                    main.post { result.error(e.code, e.message, null) }
                } catch (e: Throwable) {
                    main.post { result.error("ENCODE_FAILED", e.message, null) }
                }
            }
        }
    }
}

/** Decodes (downsampled, EXIF-rotated), scales the longest side to maxSide, and lowers WebP (or JPEG)
 *  quality (then the size) until the file fits in maxBytes. */
object WebpEncoder {
    class Failure(val code: String, message: String) : Exception(message)

    private val qualities = listOf(85, 75, 65, 55, 45, 35)

    fun encode(path: String, maxSide: Int, maxBytes: Int, jpeg: Boolean = false): Map<String, Any> {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        if (bounds.outWidth <= 0 || bounds.outHeight <= 0) throw Failure("NOT_AN_IMAGE", "Not an image")

        var sample = 1
        while (max(bounds.outWidth, bounds.outHeight) / (sample * 2) >= maxSide) sample *= 2
        val decoded = BitmapFactory.decodeFile(path, BitmapFactory.Options().apply { inSampleSize = sample })
            ?: throw Failure("NOT_AN_IMAGE", "Could not decode the image")
        val upright = rotateUpright(decoded, path)

        val format = if (jpeg) Bitmap.CompressFormat.JPEG else if (Build.VERSION.SDK_INT >= 30) Bitmap.CompressFormat.WEBP_LOSSY else @Suppress("DEPRECATION") Bitmap.CompressFormat.WEBP
        var side = maxSide
        while (side >= 320) {
            val scale = min(1f, side.toFloat() / max(upright.width, upright.height))
            val scaled = Bitmap.createScaledBitmap(
                upright, (upright.width * scale).roundToInt().coerceAtLeast(1), (upright.height * scale).roundToInt().coerceAtLeast(1), true,
            )
            for (quality in qualities) {
                val out = ByteArrayOutputStream()
                scaled.compress(format, quality, out)
                if (out.size() <= maxBytes) {
                    return mapOf("bytes" to out.toByteArray(), "width" to scaled.width, "height" to scaled.height, "quality" to quality)
                }
            }
            side = (side * 0.8).toInt()
        }
        throw Failure("TOO_LARGE", "Could not make the image small enough")
    }

    private fun rotateUpright(bitmap: Bitmap, path: String): Bitmap {
        val degrees = when (ExifInterface(path).getAttributeInt(ExifInterface.TAG_ORIENTATION, ExifInterface.ORIENTATION_NORMAL)) {
            ExifInterface.ORIENTATION_ROTATE_90 -> 90f
            ExifInterface.ORIENTATION_ROTATE_180 -> 180f
            ExifInterface.ORIENTATION_ROTATE_270 -> 270f
            else -> 0f
        }
        if (degrees == 0f) return bitmap
        return Bitmap.createBitmap(bitmap, 0, 0, bitmap.width, bitmap.height, Matrix().apply { postRotate(degrees) }, true)
    }
}
