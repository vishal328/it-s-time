package com.vibra.social

import android.Manifest
import android.app.Notification
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.util.Base64
import org.json.JSONObject

/**
 * AN-01: Live Updates. An ongoing notification that Android 16 promotes to a chip in the status bar
 * and a card at the top of the lock screen and the shade (Samsung's Now Bar on One UI 8). Older
 * phones show it as a normal ongoing notification. Dart decides what is live (live_activities.dart);
 * this draws it. A countdown (streak) ticks down to [endsAt] and the phone removes it then.
 */
object LiveUpdates {
    const val CHANNEL = "live"

    /** Android 16's EXTRA_REQUEST_PROMOTED_ONGOING (API 36.1 constant; the extra works on 36). */
    private const val EXTRA_REQUEST_PROMOTED = "android.requestPromotedOngoing"
    /** AppColors.streakFlame. */
    private const val FLAME = 0xFFF97316.toInt()
    private const val MATCH_TIMEOUT_MS = 30L * 60 * 1000
    private const val SENT_SHOWN_MS = 6_000L

    private fun id(kind: String) = when (kind) {
        "streak" -> 7101
        else -> 7102
    }

    /** The streak card as last shown, so a button press can redraw it while the app isn't running. */
    private const val PREFS = "live_updates"
    private const val KEY_STREAK = "streak"

    fun show(context: Context, args: Map<String, Any?>) {
        // The chat on screen when the app was left: the chat's own pill (ConversationNotifications).
        if (args["kind"] == "chat") return ConversationNotifications.showFromApp(context, args)
        if (args["kind"] == "streak") remember(context, args)
        render(context, args, note = null)
    }

    /**
     * After "Send a flame" (NotificationActionJob): sent, a short "Flame sent" that goes away on its own
     * (the streak is safe); otherwise the card again with a note (sends when Vibra opens / open the chat).
     */
    fun afterFlame(context: Context, result: String) {
        val args = recall(context) ?: return
        if (result != "sent") {
            val note = context.getString(if (result == "queued") R.string.notification_send_later else R.string.notification_send_failed)
            return render(context, args, note)
        }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(KEY_STREAK).apply()
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
        else @Suppress("DEPRECATION") Notification.Builder(context)
        builder
            .setSmallIcon(R.drawable.ic_stat_flame)
            .setColor(FLAME)
            .setContentTitle(args["title"] as String)
            .setContentText(args["sentLabel"] as String? ?: "")
            .setOnlyAlertOnce(true)
            .setAutoCancel(true)
            .setShowWhen(false)
            .setCategory(Notification.CATEGORY_REMINDER)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openApp(context, args["route"] as String?, id("streak")))
        avatarIcon(args)?.let { builder.setLargeIcon(it) }
        if (Build.VERSION.SDK_INT >= 26) builder.setTimeoutAfter(SENT_SHOWN_MS)
        manager.notify(id("streak"), builder.build())
    }

    private fun render(context: Context, args: Map<String, Any?>, note: String?) {
        if (Build.VERSION.SDK_INT >= 33 &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
        ) return
        val manager = context.getSystemService(NotificationManager::class.java) ?: return
        val kind = args["kind"] as String
        val title = args["title"] as String
        val body = args["body"] as String
        val short = args["short"] as String
        val endsAt = (args["endsAt"] as Number?)?.toLong()
        val route = args["route"] as String?
        val chatId = args["chatId"] as String?
        val sendLabel = args["sendLabel"] as String?
        val openLabel = args["openLabel"] as String?
        val now = System.currentTimeMillis()
        if (endsAt != null && endsAt <= now) return end(context, kind)

        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
        else @Suppress("DEPRECATION") Notification.Builder(context)
        builder
            .setSmallIcon(if (kind == "streak") R.drawable.ic_stat_flame else R.drawable.ic_stat_vibra)
            .setColor(if (kind == "streak") FLAME else context.getColor(R.color.vibra_notification))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(style(context, args, body, endsAt, now))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(if (kind == "streak") Notification.CATEGORY_REMINDER else Notification.CATEGORY_SOCIAL)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openApp(context, route, id(kind)))
        avatarIcon(args)?.let { builder.setLargeIcon(it) }
        if (note != null) builder.setSubText(note)
        // The expanded card's buttons (the island opens into the card on long press or tap): a flame
        // sent from here keeps the streak without opening the app; or straight into the chat.
        // A match found: Say hi opens it in the app.
        if (kind == "match" && openLabel != null && args["searching"] != true) {
            builder.addAction(Notification.Action.Builder(null, openLabel, openApp(context, route, id(kind) + 1)).build())
        }
        if (kind == "streak" && chatId != null) {
            if (sendLabel != null) builder.addAction(Notification.Action.Builder(null, sendLabel, flameIntent(context, chatId)).build())
            if (openLabel != null) builder.addAction(Notification.Action.Builder(null, openLabel, openApp(context, route, id(kind) + 1)).build())
        }
        if (endsAt != null) {
            builder.setWhen(endsAt).setShowWhen(true).setUsesChronometer(true)
            if (Build.VERSION.SDK_INT >= 24) builder.setChronometerCountDown(true)
            if (Build.VERSION.SDK_INT >= 26) builder.setTimeoutAfter(endsAt - now)
        } else {
            builder.setShowWhen(false)
            if (Build.VERSION.SDK_INT >= 26) builder.setTimeoutAfter(MATCH_TIMEOUT_MS)
        }
        if (Build.VERSION.SDK_INT >= 36) {
            // The few characters the chip or island shows. Pixel's chip draws the countdown itself (short text
            // would replace it); the other brands' islands (vivo, Samsung's Now Bar, OPPO/OnePlus Live Alerts)
            // don't draw a countdown and showed just "Vibra", so they get the streak's day count beside the
            // flame. A match has no countdown: "Match" everywhere.
            if (endsAt == null || !drawsCountdown()) builder.setShortCriticalText(short)
            builder.addExtras(Bundle().apply { putBoolean(EXTRA_REQUEST_PROMOTED, true) })
        }
        manager.notify(id(kind), builder.build())
    }

    /**
     * Android 16's progress Live Update for a streak (the template the phone's pill and card draw
     * richly: a bar with a moving flame, like a delivery's): the bar is the last hours of the chat's
     * day, the flame moves towards the end, which is when the streak breaks. Older phones: big text.
     */
    private fun style(context: Context, args: Map<String, Any?>, body: String, endsAt: Long?, now: Long): Notification.Style {
        val startsAt = (args["startsAt"] as Number?)?.toLong()
        // Match search: a bar that keeps moving until someone is found.
        if (Build.VERSION.SDK_INT >= 36 && args["kind"] == "match" && args["searching"] == true) {
            return Notification.ProgressStyle()
                .setProgressIndeterminate(true)
                .setProgressSegments(listOf(Notification.ProgressStyle.Segment(100).setColor(context.getColor(R.color.vibra_notification))))
        }
        if (Build.VERSION.SDK_INT < 36 || args["kind"] != "streak" || startsAt == null || endsAt == null || endsAt <= startsAt) {
            return Notification.BigTextStyle().bigText(body)
        }
        val total = ((endsAt - startsAt) / 60_000).toInt().coerceAtLeast(1)
        val gone = ((now - startsAt) / 60_000).toInt().coerceIn(0, total)
        val flame = Icon.createWithResource(context, R.drawable.ic_stat_flame).setTint(FLAME)
        return Notification.ProgressStyle()
            .setStyledByProgress(false)
            .setProgressSegments(listOf(Notification.ProgressStyle.Segment(total).setColor(FLAME)))
            .setProgress(gone)
            .setProgressTrackerIcon(flame)
    }

    private fun flameIntent(context: Context, chatId: String): PendingIntent {
        val intent = Intent(context, NotificationActionReceiver::class.java).apply {
            putExtra("action", NotificationActions.ACTION_FLAME)
            putExtra("chatId", chatId)
        }
        return PendingIntent.getBroadcast(
            context, "$chatId:flame".hashCode(), intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun avatarIcon(args: Map<String, Any?>): Icon? {
        val avatar = args["avatar"] as ByteArray? ?: return null
        return BitmapFactory.decodeByteArray(avatar, 0, avatar.size)?.let { Icon.createWithBitmap(it) }
    }

    private fun remember(context: Context, args: Map<String, Any?>) {
        val json = JSONObject()
        for ((k, v) in args) {
            when (v) {
                is ByteArray -> json.put(k, Base64.encodeToString(v, Base64.NO_WRAP))
                null -> {}
                else -> json.put(k, v)
            }
        }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString(KEY_STREAK, json.toString()).apply()
    }

    private fun recall(context: Context): Map<String, Any?>? {
        val raw = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString(KEY_STREAK, null) ?: return null
        val json = runCatching { JSONObject(raw) }.getOrNull() ?: return null
        return json.keys().asSequence().associateWith { k ->
            when (k) {
                "avatar" -> runCatching { Base64.decode(json.getString(k), Base64.NO_WRAP) }.getOrNull()
                "endsAt", "startsAt" -> json.getLong(k)
                else -> json.get(k)
            }
        }
    }

    /** Whether the phone's status bar chip shows a running countdown on its own (Google's Android). */
    private fun drawsCountdown() = Build.MANUFACTURER.equals("Google", ignoreCase = true)

    fun end(context: Context, kind: String) {
        if (kind == "chat") return ConversationNotifications.endLiveFromApp(context)
        if (kind == "streak") context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().remove(KEY_STREAK).apply()
        context.getSystemService(NotificationManager::class.java)?.cancel(id(kind))
    }

    /** Opens the app; with a route, as the deep link vibra://app/<route> (go_router takes it). */
    fun openIntent(context: Context, route: String?, request: Int): PendingIntent = openApp(context, route, request)

    private fun openApp(context: Context, route: String?, request: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (route != null) {
                action = Intent.ACTION_VIEW
                data = Uri.parse("vibra://app$route")
            }
        }
        return PendingIntent.getActivity(
            context, request, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
