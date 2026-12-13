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

    private fun id(kind: String) = when (kind) {
        "streak" -> 7101
        else -> 7102
    }

    fun show(context: Context, args: Map<String, Any?>) {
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
        val avatar = args["avatar"] as ByteArray?
        val now = System.currentTimeMillis()
        if (endsAt != null && endsAt <= now) return end(context, kind)

        val builder = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(context, CHANNEL)
        else @Suppress("DEPRECATION") Notification.Builder(context)
        builder
            .setSmallIcon(if (kind == "streak") R.drawable.ic_stat_flame else R.drawable.ic_stat_vibra)
            .setColor(if (kind == "streak") FLAME else context.getColor(R.color.vibra_notification))
            .setContentTitle(title)
            .setContentText(body)
            .setStyle(Notification.BigTextStyle().bigText(body))
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .setCategory(if (kind == "streak") Notification.CATEGORY_REMINDER else Notification.CATEGORY_SOCIAL)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
            .setContentIntent(openApp(context, route, id(kind)))
        if (avatar != null) {
            BitmapFactory.decodeByteArray(avatar, 0, avatar.size)?.let { builder.setLargeIcon(Icon.createWithBitmap(it)) }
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

    /** Whether the phone's status bar chip shows a running countdown on its own (Google's Android). */
    private fun drawsCountdown() = Build.MANUFACTURER.equals("Google", ignoreCase = true)

    fun end(context: Context, kind: String) {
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
