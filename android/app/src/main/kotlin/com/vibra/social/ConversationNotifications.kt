package com.vibra.social

import android.Manifest
import android.app.Notification
import android.app.NotificationManager
import android.app.Person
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
 * can be made a priority conversation and opens from the shortcut.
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
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val chatId = data["chatId"] ?: return
        val name = data["senderName"] ?: data["title"] ?: return
        val text = data["text"] ?: data["body"] ?: ""
        val route = data["route"] ?: "/chats/$chatId"
        val isChat = data["type"] == "chat.message"
        val avatar = data["senderAvatar"]?.let { avatar(context, it) }
        val icon = avatar?.let { Icon.createWithBitmap(it) }
        val history = remember(context, chatId, text)

        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, "messages")
        else @Suppress("DEPRECATION") Notification.Builder(context)
        builder
            .setSmallIcon(R.drawable.ic_stat_vibra)
            .setColor(context.getColor(R.color.vibra_notification))
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setAutoCancel(true)
            .setShowWhen(true)
            .setWhen(history.lastOrNull()?.second ?: System.currentTimeMillis())
            .setContentIntent(LiveUpdates.openIntent(context, route, chatId.hashCode()))
        if (icon != null) builder.setLargeIcon(icon)

        if (Build.VERSION.SDK_INT >= 28) {
            val me = Person.Builder().setName(context.getString(R.string.notification_you)).setKey("me").build()
            val sender = Person.Builder().setName(name).setKey(data["senderId"] ?: name).apply { if (icon != null) setIcon(icon) }.build()
            val style = Notification.MessagingStyle(me)
            history.forEach { (t, at) -> style.addMessage(Notification.MessagingStyle.Message(t, at, sender)) }
            builder.setStyle(style)
            if (isChat && Build.VERSION.SDK_INT >= 30) {
                shortcut(context, chatId, name, route, sender, icon)
                builder.setShortcutId(tag(chatId)).setLocusId(LocusId(tag(chatId)))
            }
        } else {
            @Suppress("DEPRECATION")
            val style = Notification.MessagingStyle(context.getString(R.string.notification_you))
            @Suppress("DEPRECATION")
            history.forEach { (t, at) -> style.addMessage(t, at, name) }
            builder.setStyle(style).setContentTitle(name).setContentText(text)
        }
        manager.notify(tag(chatId), 0, builder.build())
    }

    /** The chat was read in the app: its notification and the messages kept for it go. */
    fun clear(context: Context, chatId: String) {
        context.getSystemService(NotificationManager::class.java)?.cancel(tag(chatId), 0)
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(chatId).apply()
    }

    /** The chat's recent messages (newest last), with this one added. */
    private fun remember(context: Context, chatId: String, text: String): List<Pair<String, Long>> {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val now = System.currentTimeMillis()
        val old = runCatching { JSONArray(prefs.getString(chatId, "[]")) }.getOrDefault(JSONArray())
        val list = (0 until old.length()).map { old.getJSONObject(it) }
            .map { it.getString("t") to it.getLong("at") }
            .filter { now - it.second < KEEP_MS }
            .plus(text to now)
            .takeLast(KEEP)
        prefs.edit().putString(chatId, JSONArray(list.map { JSONObject().put("t", it.first).put("at", it.second) }).toString()).apply()
        return list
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

    /** The sender's avatar PNG (GET /avatar.png), kept on disk: the same options draw the same face. */
    private fun avatar(context: Context, url: String): Bitmap? {
        val dir = File(context.cacheDir, "avatars").apply { mkdirs() }
        val name = MessageDigest.getInstance("SHA-1").digest(url.toByteArray()).joinToString("") { "%02x".format(it) }
        val file = File(dir, "$name.png")
        if (!file.exists()) {
            if (!url.startsWith("https://")) return null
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
