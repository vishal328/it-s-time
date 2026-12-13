package com.vibra.social

import android.Manifest
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Person
import android.app.RemoteInput
import android.content.Context
import android.content.Intent
import android.content.LocusId
import android.content.pm.PackageManager
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import com.google.firebase.messaging.RemoteMessage
import io.flutter.plugins.firebase.messaging.FlutterFirebaseMessagingService
import org.json.JSONArray
import org.json.JSONObject
import java.io.File
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest

/**
 * AN-03: message pushes the app draws itself (the server sends them as data to apps that said
 * chatNotifications). A conversation notification: the sender's face and name, the chat's recent
 * messages, and on Android 11+ a conversation shortcut, so the chat shows in the Conversations section,
 * can be made a priority conversation and opens from the shortcut. With the server's actions, Reply,
 * ❤️ and Mark as read (NotificationActions.kt); a reply joins the conversation in the notification.
 * Everything else still goes to the Flutter plugin as before.
 */
class ChatNotificationService : FlutterFirebaseMessagingService() {
    override fun onMessageReceived(remoteMessage: RemoteMessage) {
        super.onMessageReceived(remoteMessage)
        val data = remoteMessage.data
        if (remoteMessage.notification != null || data["title"] == null) return
        if (data["type"] != "chat.message" && data["type"] != "chat.request") return
        // In the app, the in-app toast shows it (push_service.dart), as for every other push.
        if (ConversationNotifications.appInFront()) return
        runCatching { ConversationNotifications.show(this, data) }
    }
}

object ConversationNotifications {
    private const val PREFS = "vibra_chat_notifications"
    private const val KEEP = 6
    private const val KEEP_MS = 24L * 60 * 60 * 1000

    /** Set by MainActivity's onStart and onStop: whether Vibra is on screen. */
    @Volatile
    var visible = false

    // Not the process importance: while Android delivers a high-priority push it lifts the app to the
    // foreground for a moment, so that check said "in the app" for every message push and none showed.
    fun appInFront(): Boolean = visible

    private fun tag(chatId: String) = "chat-$chatId"

    fun show(context: Context, data: Map<String, String>) {
        val chatId = data["chatId"] ?: return
        if (data["senderName"] == null && data["title"] == null) return
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        prefs.edit().putString(dataKey(chatId), JSONObject(data as Map<*, *>).toString()).apply()
        remember(context, chatId, data["text"] ?: data["body"] ?: "", mine = false)
        // An active conversation (the server's "live": you wrote in this chat in the last minutes) goes
        // in the phone's pill (an Android 16 Live Update); anything else is a normal notification.
        if ((data["live"] == "1" || liveChat(context) == chatId) && Build.VERSION.SDK_INT >= 36) {
            val before = liveChat(context)
            if (before != null && before != chatId) render(context, before, alert = false) // the old one back to a notification
            context.getSystemService(NotificationManager::class.java)?.cancel(tag(chatId), 0)
            prefs.edit().putString(KEY_LIVE, chatId).apply()
            renderLive(context, chatId, alert = true)
        } else {
            render(context, chatId, alert = true)
        }
    }

    private const val KEY_LIVE = "live_chat"
    private const val LIVE_ID = 7103
    /** The pill goes after this long without a new message. */
    private const val LIVE_MS = 10L * 60 * 1000

    /** The chat in the pill now, if any. */
    private fun liveChat(context: Context): String? =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_LIVE, null)

    /**
     * The chat in the pill: the person's face and name, their last messages (and your replies), and
     * Reply / heart / Mark as read. Not MessagingStyle: Android 16 only promotes big text, progress and
     * call notifications to the pill. The short text beside the pill's icon is their first name.
     */
    private fun renderLive(context: Context, chatId: String, alert: Boolean, note: String? = null) {
        if (Build.VERSION.SDK_INT < 36) return render(context, chatId, alert, note)
        if (context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val saved = runCatching { JSONObject(prefs.getString(dataKey(chatId), null) ?: return) }.getOrNull() ?: return
        val data = saved.keys().asSequence().associateWith { saved.optString(it) }
        val name = data["senderName"] ?: data["title"] ?: return
        val route = data["route"] ?: "/chats/$chatId"
        val you = context.getString(R.string.notification_you)
        val history = history(context, chatId).takeLast(4)
        val last = history.lastOrNull()
        val lines = history.joinToString("\n") { "${if (it.mine) you else name}: ${it.text}" }
        val builder = Notification.Builder(context, "messages")
            .setSmallIcon(R.drawable.ic_stat_vibra)
            .setColor(context.getColor(R.color.vibra_notification))
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setContentTitle(name)
            .setContentText(last?.let { if (it.mine) "$you: ${it.text}" else it.text } ?: "")
            .setStyle(Notification.BigTextStyle().bigText(lines))
            .setOngoing(true)
            .setOnlyAlertOnce(!alert)
            .setShowWhen(true)
            .setWhen(last?.at ?: System.currentTimeMillis())
            .setTimeoutAfter(LIVE_MS)
            .setVisibility(Notification.VISIBILITY_PRIVATE)
            .setContentIntent(LiveUpdates.openIntent(context, route, chatId.hashCode()))
            .setShortCriticalText(name.substringBefore(' ').take(12))
            .addExtras(android.os.Bundle().apply { putBoolean("android.requestPromotedOngoing", true) })
        // The person's face, round, as the pill's icon (where the phone draws it in colour) and the card's.
        val face = data["avatarFile"]?.let { BitmapFactory.decodeFile(it) } ?: data["senderAvatar"]?.let { avatar(context, it) }
        face?.let { round(it) }?.let {
            val face = Icon.createWithBitmap(it)
            builder.setLargeIcon(face).setSmallIcon(face)
        }
        if (note != null) builder.setSubText(note)
        actions(context, chatId, data).forEach { builder.addAction(it) }
        manager.notify(LIVE_ID, builder.build())
    }

    /** [bitmap] cut to a circle (avatars come square). */
    private fun round(bitmap: Bitmap): Bitmap {
        val size = minOf(bitmap.width, bitmap.height)
        val out = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = android.graphics.Canvas(out)
        val paint = android.graphics.Paint(android.graphics.Paint.ANTI_ALIAS_FLAG)
        canvas.drawCircle(size / 2f, size / 2f, size / 2f, paint)
        paint.xfermode = android.graphics.PorterDuffXfermode(android.graphics.PorterDuff.Mode.SRC_IN)
        canvas.drawBitmap(bitmap, ((size - bitmap.width) / 2f), ((size - bitmap.height) / 2f), paint)
        return out
    }

    /**
     * The chat that was on screen when the app was left (live_activities.dart): into the pill at once,
     * with its last messages; a new message in it updates the pill (show). Android 16 only: older
     * phones have no pill, and a notification for a chat you just read would be noise.
     */
    fun showFromApp(context: Context, args: Map<String, Any?>) {
        if (Build.VERSION.SDK_INT < 36) return
        val chatId = args["chatId"] as String? ?: return
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val data = JSONObject()
            .put("chatId", chatId)
            .put("type", "chat.message")
            .put("senderName", args["title"] as String)
            .put("route", args["route"] as String? ?: "/chats/$chatId")
            .put("actions", "reply,react,read")
        (args["messageId"] as String?)?.let { data.put("messageId", it) }
        // The avatar the app drew, kept with the chat's data.
        (args["avatar"] as ByteArray?)?.let { bytes ->
            val file = File(File(context.cacheDir, "avatars").apply { mkdirs() }, "chat-$chatId.png")
            runCatching { file.writeBytes(bytes) }.onSuccess { data.put("avatarFile", file.path) }
        }
        val now = System.currentTimeMillis()
        @Suppress("UNCHECKED_CAST")
        val lines = (args["lines"] as List<Map<String, Any?>>?).orEmpty()
        val history = JSONArray(lines.mapIndexed { i, l ->
            JSONObject().put("t", l["t"] as String? ?: "").put("at", now - (lines.size - i) * 1000L).apply { if (l["m"] == true) put("m", true) }
        })
        val before = liveChat(context)
        if (before != null && before != chatId) endLive(context, before)
        prefs.edit()
            .putString(dataKey(chatId), data.toString())
            .putString(chatId, history.toString())
            .putString(KEY_LIVE, chatId)
            .apply()
        context.getSystemService(NotificationManager::class.java)?.cancel(tag(chatId), 0)
        renderLive(context, chatId, alert = false)
    }

    /** Back in the app: the chat leaves the pill (the app shows it). */
    fun endLiveFromApp(context: Context) {
        liveChat(context)?.let { endLive(context, it) }
    }

    /** Takes the chat out of the pill. */
    private fun endLive(context: Context, chatId: String) {
        if (liveChat(context) != chatId) return
        context.getSystemService(NotificationManager::class.java)?.cancel(LIVE_ID)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(KEY_LIVE).apply()
    }

    /**
     * After a button: a reply joins the conversation (with a note when it waits for a connection or
     * failed); ❤️ and Mark as read are done with the chat, so its notification goes.
     */
    fun afterAction(context: Context, chatId: String, action: String, text: String?, result: String) {
        val draw = { alert: Boolean, note: String? ->
            if (liveChat(context) == chatId) renderLive(context, chatId, alert, note) else render(context, chatId, alert, note)
        }
        when {
            action != "reply" -> if (result == "done") clear(context, chatId)
            result == "sent" -> {
                remember(context, chatId, text ?: "", mine = true)
                draw(false, null)
            }
            result == "queued" -> {
                remember(context, chatId, text ?: "", mine = true)
                draw(false, context.getString(R.string.notification_send_later))
            }
            else -> draw(false, context.getString(R.string.notification_send_failed))
        }
    }

    private fun dataKey(chatId: String) = "data:$chatId"

    /** Draws the chat's notification from the last push and the messages kept for it. */
    private fun render(context: Context, chatId: String, alert: Boolean, note: String? = null) {
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val saved = runCatching { JSONObject(prefs.getString(dataKey(chatId), null) ?: return) }.getOrNull() ?: return
        val data = saved.keys().asSequence().associateWith { saved.optString(it) }
        val name = data["senderName"] ?: data["title"] ?: return
        val text = data["text"] ?: data["body"] ?: ""
        val route = data["route"] ?: "/chats/$chatId"
        val isChat = data["type"] == "chat.message"
        val avatar = data["senderAvatar"]?.let { avatar(context, it) }
        val icon = avatar?.let { Icon.createWithBitmap(it) }
        val history = history(context, chatId)

        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, "messages")
        else @Suppress("DEPRECATION") Notification.Builder(context)
        builder
            .setSmallIcon(R.drawable.ic_stat_vibra)
            .setColor(context.getColor(R.color.vibra_notification))
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setAutoCancel(true)
            .setOnlyAlertOnce(!alert)
            .setShowWhen(true)
            .setWhen(history.lastOrNull()?.at ?: System.currentTimeMillis())
            .setContentIntent(LiveUpdates.openIntent(context, route, chatId.hashCode()))
        if (icon != null) builder.setLargeIcon(icon)
        if (note != null) builder.setSubText(note)
        if (isChat) actions(context, chatId, data).forEach { builder.addAction(it) }

        if (Build.VERSION.SDK_INT >= 28) {
            val me = Person.Builder().setName(context.getString(R.string.notification_you)).setKey("me").build()
            val sender = Person.Builder().setName(name).setKey(data["senderId"] ?: name).apply { if (icon != null) setIcon(icon) }.build()
            val style = Notification.MessagingStyle(me)
            // A null person is you (a reply sent from the notification).
            history.forEach { style.addMessage(Notification.MessagingStyle.Message(it.text, it.at, if (it.mine) null else sender)) }
            builder.setStyle(style)
            if (isChat && Build.VERSION.SDK_INT >= 30) {
                shortcut(context, chatId, name, route, sender, icon)
                builder.setShortcutId(tag(chatId)).setLocusId(LocusId(tag(chatId)))
            }
        } else {
            @Suppress("DEPRECATION")
            val style = Notification.MessagingStyle(context.getString(R.string.notification_you))
            @Suppress("DEPRECATION")
            history.forEach { style.addMessage(it.text, it.at, if (it.mine) null else name) }
            builder.setStyle(style).setContentTitle(name).setContentText(text)
        }
        manager.notify(tag(chatId), 0, builder.build())
    }

    /** The chat was read in the app: its notification and the messages kept for it go. */
    fun clear(context: Context, chatId: String) {
        endLive(context, chatId)
        context.getSystemService(NotificationManager::class.java)?.cancel(tag(chatId), 0)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(chatId).remove(dataKey(chatId)).apply()
    }

    /** Reply, ❤️ and Mark as read, as the push asked for (data "actions": reply,react,read). */
    private fun actions(context: Context, chatId: String, data: Map<String, String>): List<Notification.Action> {
        val wanted = data["actions"]?.split(',')?.toSet() ?: return emptyList()
        val icon = Icon.createWithResource(context, R.drawable.ic_stat_vibra)
        val list = mutableListOf<Notification.Action>()
        if ("reply" in wanted) {
            val input = RemoteInput.Builder(NotificationActions.KEY_REPLY)
                .setLabel(context.getString(R.string.notification_reply))
                .build()
            list += Notification.Action.Builder(icon, context.getString(R.string.notification_reply), actionIntent(context, "reply", chatId, data, mutable = true))
                .addRemoteInput(input)
                // Smart replies the phone suggests on its own (on-device).
                .setAllowGeneratedReplies(true)
                .apply { if (Build.VERSION.SDK_INT >= 28) setSemanticAction(Notification.Action.SEMANTIC_ACTION_REPLY) }
                .build()
        }
        if ("react" in wanted && data["messageId"] != null) {
            list += Notification.Action.Builder(icon, NotificationActions.REACTION, actionIntent(context, "react", chatId, data))
                .apply { if (Build.VERSION.SDK_INT >= 28) setSemanticAction(Notification.Action.SEMANTIC_ACTION_THUMBS_UP) }
                .apply { if (Build.VERSION.SDK_INT >= 29) setContextual(false) }
                .build()
        }
        if ("read" in wanted) {
            list += Notification.Action.Builder(icon, context.getString(R.string.notification_read), actionIntent(context, "read", chatId, data))
                .apply { if (Build.VERSION.SDK_INT >= 28) setSemanticAction(Notification.Action.SEMANTIC_ACTION_MARK_AS_READ) }
                .build()
        }
        return list
    }

    private fun actionIntent(context: Context, action: String, chatId: String, data: Map<String, String>, mutable: Boolean = false): PendingIntent {
        val intent = Intent(context, NotificationActionReceiver::class.java).apply {
            this.action = "com.vibra.social.NOTIFICATION_ACTION.$action"
            putExtra("action", action)
            putExtra("chatId", chatId)
            putExtra("messageId", data["messageId"])
        }
        // A reply's text is filled in by the system, so that one must stay mutable.
        val flags = PendingIntent.FLAG_UPDATE_CURRENT or
            if (mutable && Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else PendingIntent.FLAG_IMMUTABLE
        return PendingIntent.getBroadcast(context, "$chatId:$action".hashCode(), intent, flags)
    }

    private data class Line(val text: String, val at: Long, val mine: Boolean)

    /** The chat's recent messages (newest last), from the last day. */
    private fun history(context: Context, chatId: String): List<Line> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        val old = runCatching { JSONArray(prefs.getString(chatId, "[]")) }.getOrDefault(JSONArray())
        return (0 until old.length()).map { old.getJSONObject(it) }
            .map { Line(it.getString("t"), it.getLong("at"), it.optBoolean("m")) }
            .filter { now - it.at < KEEP_MS }
    }

    /** Adds a message (theirs, or [mine]: a reply from the notification) to the chat's recent ones. */
    private fun remember(context: Context, chatId: String, text: String, mine: Boolean) {
        val list = (history(context, chatId) + Line(text, System.currentTimeMillis(), mine)).takeLast(KEEP)
        val json = JSONArray(list.map { JSONObject().put("t", it.text).put("at", it.at).apply { if (it.mine) put("m", true) } })
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(chatId, json.toString()).apply()
    }

    /** A long-lived conversation shortcut (Android 11+): the Conversations section and priority. */
    private fun shortcut(context: Context, chatId: String, name: String, route: String, person: Person, icon: Icon?) {
        if (Build.VERSION.SDK_INT < 30) return
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        val info = ShortcutInfo.Builder(context, tag(chatId))
            .setShortLabel(name)
            .setLongLived(true)
            .setPerson(person)
            .setLocusId(LocusId(tag(chatId)))
            .setCategories(setOf(ShortcutInfo.SHORTCUT_CATEGORY_CONVERSATION))
            .setIntent(Intent(Intent.ACTION_VIEW, Uri.parse("vibra://app$route"), context, MainActivity::class.java))
            .apply { setIcon(icon ?: Icon.createWithResource(context, R.mipmap.ic_launcher)) }
            .build()
        runCatching { manager.pushDynamicShortcut(info) }
    }

    private fun debuggable(context: Context) =
        (context.applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0

    /** The sender's avatar PNG (GET /avatar.png), kept on disk: the same options draw the same face. */
    private fun avatar(context: Context, url: String): Bitmap? {
        val dir = File(context.cacheDir, "avatars").apply { mkdirs() }
        val name = MessageDigest.getInstance("SHA-1").digest(url.toByteArray()).joinToString("") { "%02x".format(it) }
        val file = File(dir, "$name.png")
        if (!file.exists()) {
            // HTTPS only; debug builds may also use the local API (adb reverse to localhost).
            if (!url.startsWith("https://") && !(debuggable(context) && url.startsWith("http://localhost:"))) return null
            val connection = (URL(url).openConnection() as HttpURLConnection).apply {
                connectTimeout = 4000
                readTimeout = 4000
            }
            try {
                if (connection.responseCode != 200) return null
                val bytes = connection.inputStream.use { it.readBytes() }
                if (bytes.size > 512 * 1024) return null
                file.writeBytes(bytes)
            } catch (_: Exception) {
                return null
            } finally {
                connection.disconnect()
            }
        }
        return BitmapFactory.decodeFile(file.path)
    }
}
