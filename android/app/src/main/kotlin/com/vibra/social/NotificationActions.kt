package com.vibra.social

import android.app.RemoteInput
import android.content.BroadcastReceiver
import android.content.Context
import android.content.ComponentName
import android.content.Intent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.os.Build
import android.os.Handler
import android.os.PersistableBundle
import android.os.Looper
import android.util.Log
import io.flutter.FlutterInjector
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.embedding.engine.dart.DartExecutor
import io.flutter.plugin.common.MethodChannel

/**
 * Reply, ❤️ and Mark as read on a message notification (ConversationNotifications.actions). The work is
 * the app's own Dart code (lib/notification_action_main.dart: the same login, token refresh and API as
 * the app; entry point notificationActionMain in lib/main.dart), run in a small engine of its own that
 * ends with the job, so it works whether Vibra is open in the background or not running at all. The
 * notification is then updated with the result.
 *
 * The receiver only hands the press to an expedited job (NotificationActionJob): a receiver's app can be
 * frozen in the background mid-way (seen on vivo, Android 16), a running job's can't.
 */
class NotificationActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val pressed = intent.getStringExtra("action") ?: return
        val chatId = intent.getStringExtra("chatId") ?: return
        // "Send a flame" on the streak's Live Update is a reply of one flame.
        val flame = pressed == NotificationActions.ACTION_FLAME
        val action = if (flame) "reply" else pressed
        val text = if (flame) NotificationActions.FLAME else if (action == "reply") {
            RemoteInput.getResultsFromIntent(intent)?.getCharSequence(NotificationActions.KEY_REPLY)?.toString()?.trim()
        } else null
        if (action == "reply" && text.isNullOrEmpty()) return
        val extras = PersistableBundle().apply {
            putString("action", action)
            putString("chatId", chatId)
            putString("messageId", intent.getStringExtra("messageId"))
            putString("text", text)
            putString("from", if (flame) "live" else "notification")
        }
        NotificationActionJob.schedule(context.applicationContext, extras)
    }
}

/** Runs one press (see NotificationActionReceiver), then redraws the chat's notification. */
class NotificationActionJob : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        val extras = params.extras
        val action = extras.getString("action") ?: return false
        val chatId = extras.getString("chatId") ?: return false
        val text = extras.getString("text")
        val job = mapOf("action" to action, "chatId" to chatId, "messageId" to extras.getString("messageId"), "text" to text)
        val app = applicationContext
        NotificationActions.run(app, job) { result ->
            // Off the main thread: redrawing may read the sender's avatar from disk.
            Thread {
                runCatching {
                    if (extras.getString("from") == "live") LiveUpdates.afterFlame(app, result)
                    else ConversationNotifications.afterAction(app, chatId, action, text, result)
                }
                jobFinished(params, false)
            }.start()
        }
        return true
    }

    // The phone stopped it (rare for an expedited job): the reply, if any, waits in the outbox or is lost
    // with a "couldn't send" note on the next press; nothing to retry here.
    override fun onStopJob(params: JobParameters): Boolean = false

    companion object {
        fun schedule(context: Context, extras: PersistableBundle) {
            val scheduler = context.getSystemService(JobScheduler::class.java) ?: return
            val id = "${extras.getString("chatId")}:${extras.getString("action")}:${System.nanoTime()}".hashCode()
            fun builder() = JobInfo.Builder(id, ComponentName(context, NotificationActionJob::class.java)).setExtras(extras)
            // Expedited (Android 12+): starts at once and keeps the app awake while it runs. Out of quota,
            // or on older phones: as soon as possible.
            val expedited = Build.VERSION.SDK_INT >= 31 &&
                runCatching { scheduler.schedule(builder().setExpedited(true).build()) == JobScheduler.RESULT_SUCCESS }.getOrDefault(false)
            if (!expedited) scheduler.schedule(builder().setOverrideDeadline(0).build())
        }
    }
}

object NotificationActions {
    /** The reply's text in the RemoteInput results. */
    const val KEY_REPLY = "reply_text"

    /** The ❤️ button (one of the server's config.chat.reactions). */
    const val REACTION = "❤️"

    /** "Send a flame" on the streak's Live Update, and the message it sends. */
    const val ACTION_FLAME = "flame"
    const val FLAME = "\uD83D\uDD25"

    private const val TAG = "Vibra"
    private const val CHANNEL = "vibra/notification_action"
    /** In lib/main.dart: an entry point outside the main library isn't in the build. */
    private const val ENTRY_FUNCTION = "notificationActionMain"

    /** A job that takes longer counts as failed (the note says to open the chat). */
    private const val TIMEOUT_MS = 30_000L

    /** Runs [job] in the app's Dart code; [done] gets sent, queued, done or failed, exactly once. */
    fun run(context: Context, job: Map<String, Any?>, done: (String) -> Unit) {
        val main = Handler(Looper.getMainLooper())
        // Everything below runs on the main thread, so these need no locking.
        var finished = false
        var engine: FlutterEngine? = null
        fun finish(result: String) {
            if (finished) return
            finished = true
            done(result)
            main.post {
                engine?.destroy()
                engine = null
            }
        }
        // First, so even an engine that fails to start ends the job (the notification stops spinning).
        main.postDelayed({
            if (!finished) Log.w(TAG, "notification action timed out")
            finish("failed")
        }, TIMEOUT_MS)
        main.post {
            try {
                val loader = FlutterInjector.instance().flutterLoader()
                loader.startInitialization(context)
                loader.ensureInitializationCompleteAsync(context, null, main) {
                    try {
                        val started = FlutterEngine(context)
                        engine = started
                        MethodChannel(started.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
                            when (call.method) {
                                "job" -> result.success(job)
                                "done" -> {
                                    result.success(null)
                                    finish((call.arguments as? Map<*, *>)?.get("result") as? String ?: "failed")
                                }
                                else -> result.notImplemented()
                            }
                        }
                        started.dartExecutor.executeDartEntrypoint(
                            DartExecutor.DartEntrypoint(loader.findAppBundlePath(), ENTRY_FUNCTION),
                        )
                    } catch (e: Exception) {
                        Log.w(TAG, "notification action engine failed", e)
                        finish("failed")
                    }
                }
            } catch (e: Exception) {
                Log.w(TAG, "notification action could not start", e)
                finish("failed")
            }
        }
    }
}
