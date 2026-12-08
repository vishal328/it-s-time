package com.vibra.social

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * AN-02: home-screen widgets. The app sends a snapshot (home_widgets.dart) that is kept in the app's
 * files; the widgets draw from it and redraw when a new one arrives. Taps open vibra://app/<route>.
 */
object HomeWidgets {
    private fun dir(context: Context) = File(context.filesDir, "widgets").apply { mkdirs() }
    private fun snapshotFile(context: Context) = File(dir(context), "snapshot.json")

    fun update(context: Context, args: Map<String, Any?>) {
        val folder = dir(context)
        @Suppress("UNCHECKED_CAST")
        val avatars = args["avatars"] as? Map<String, ByteArray> ?: emptyMap()
        avatars.forEach { (id, bytes) -> File(folder, "$id.png").writeBytes(bytes) }
        // Pictures of people no longer shown go.
        folder.listFiles { f -> f.name.endsWith(".png") && f.nameWithoutExtension !in avatars.keys }?.forEach { it.delete() }
        val json = JSONObject(args.filterKeys { it != "avatars" })
        snapshotFile(context).writeText(json.toString())
        redraw(context)
        runCatching { AppShortcuts.update(context, json, folder) }
    }

    fun clear(context: Context) {
        dir(context).deleteRecursively()
        redraw(context)
        AppShortcuts.clear(context)
    }

    fun read(context: Context): JSONObject? =
        snapshotFile(context).takeIf { it.exists() }?.let { runCatching { JSONObject(it.readText()) }.getOrNull() }

    private fun redraw(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (cls in listOf(PicksWidget::class.java, ChatsWidget::class.java)) {
            val ids = manager.getAppWidgetIds(ComponentName(context, cls))
            if (ids.isNotEmpty()) {
                context.sendBroadcast(
                    Intent(context, cls).setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                        .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids),
                )
            }
        }
    }

    fun avatar(context: Context, views: RemoteViews, viewId: Int, personId: String) {
        val file = File(dir(context), "$personId.png")
        val bitmap = if (file.exists()) BitmapFactory.decodeFile(file.path) else null
        if (bitmap != null) views.setImageViewBitmap(viewId, bitmap) else views.setImageViewResource(viewId, R.drawable.widget_avatar_empty)
    }

    /** Opens the app; with a route, as the deep link vibra://app/<route>. */
    fun open(context: Context, route: String?, request: Int): PendingIntent {
        val intent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            if (route != null) {
                action = Intent.ACTION_VIEW
                data = Uri.parse("vibra://app$route")
            }
        }
        return PendingIntent.getActivity(context, request, intent, PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE)
    }

    fun rows(json: JSONObject?, key: String): List<JSONObject> {
        val array = json?.optJSONArray(key) ?: JSONArray()
        return (0 until array.length()).map { array.getJSONObject(it) }
    }

    fun text(json: JSONObject?, key: String, fallback: String): String =
        json?.optJSONObject("strings")?.optString(key)?.takeIf { it.isNotEmpty() } ?: fallback
}

/** Today's picks: up to five people who share your tags; the header opens Discover. */
class PicksWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val snapshot = HomeWidgets.read(context)
        val picks = HomeWidgets.rows(snapshot, "picks")
        val views = RemoteViews(context.packageName, R.layout.widget_picks)
        views.setTextViewText(R.id.title, HomeWidgets.text(snapshot, "picksTitle", context.getString(R.string.widget_picks_label)))
        views.setOnClickPendingIntent(R.id.widget_root, HomeWidgets.open(context, "/", 7200))
        val slots = listOf(R.id.pick_0, R.id.pick_1, R.id.pick_2, R.id.pick_3, R.id.pick_4)
        val avatars = listOf(R.id.pick_0_avatar, R.id.pick_1_avatar, R.id.pick_2_avatar, R.id.pick_3_avatar, R.id.pick_4_avatar)
        val online = listOf(R.id.pick_0_online, R.id.pick_1_online, R.id.pick_2_online, R.id.pick_3_online, R.id.pick_4_online)
        val names = listOf(R.id.pick_0_name, R.id.pick_1_name, R.id.pick_2_name, R.id.pick_3_name, R.id.pick_4_name)
        slots.forEachIndexed { i, slot ->
            val p = picks.getOrNull(i)
            views.setViewVisibility(slot, if (p == null) View.GONE else View.VISIBLE)
            if (p == null) return@forEachIndexed
            HomeWidgets.avatar(context, views, avatars[i], p.getString("id"))
            views.setViewVisibility(online[i], if (p.optBoolean("online")) View.VISIBLE else View.GONE)
            views.setTextViewText(names[i], p.optString("name"))
            views.setContentDescription(slot, p.optString("name"))
            views.setOnClickPendingIntent(slot, HomeWidgets.open(context, p.optString("route"), 7201 + i))
        }
        views.setViewVisibility(R.id.people, if (picks.isEmpty()) View.GONE else View.VISIBLE)
        views.setViewVisibility(R.id.empty, if (picks.isEmpty()) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.empty, HomeWidgets.text(snapshot, "picksEmpty", context.getString(R.string.widget_picks_desc)))
        manager.updateAppWidget(ids, views)
    }
}

/** Chats: unread first, with streaks; the header opens the chat list. */
class ChatsWidget : AppWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val snapshot = HomeWidgets.read(context)
        val chats = HomeWidgets.rows(snapshot, "chats")
        val unread = snapshot?.optInt("unreadChats") ?: 0
        val views = RemoteViews(context.packageName, R.layout.widget_chats)
        views.setTextViewText(R.id.title, HomeWidgets.text(snapshot, "chatsTitle", context.getString(R.string.widget_chats_label)))
        views.setViewVisibility(R.id.unread, if (unread > 0) View.VISIBLE else View.GONE)
        views.setTextViewText(R.id.unread, HomeWidgets.text(snapshot, "unread", "$unread"))
        views.setOnClickPendingIntent(R.id.widget_root, HomeWidgets.open(context, "/chats", 7300))
        val rows = listOf(R.id.chat_0, R.id.chat_1, R.id.chat_2)
        val avatars = listOf(R.id.chat_0_avatar, R.id.chat_1_avatar, R.id.chat_2_avatar)
        val names = listOf(R.id.chat_0_name, R.id.chat_1_name, R.id.chat_2_name)
        val streaks = listOf(R.id.chat_0_streak, R.id.chat_1_streak, R.id.chat_2_streak)
        val days = listOf(R.id.chat_0_days, R.id.chat_1_days, R.id.chat_2_days)
        val badges = listOf(R.id.chat_0_unread, R.id.chat_1_unread, R.id.chat_2_unread)
        rows.forEachIndexed { i, row ->
            val c = chats.getOrNull(i)
            views.setViewVisibility(row, if (c == null) View.GONE else View.VISIBLE)
            if (c == null) return@forEachIndexed
            HomeWidgets.avatar(context, views, avatars[i], c.getString("id"))
            views.setTextViewText(names[i], c.optString("name"))
            val streak = c.optInt("streak")
            views.setViewVisibility(streaks[i], if (streak > 0) View.VISIBLE else View.GONE)
            views.setTextViewText(days[i], "$streak")
            val count = c.optInt("unread")
            views.setViewVisibility(badges[i], if (count > 0) View.VISIBLE else View.GONE)
            views.setTextViewText(badges[i], if (count > 99) "99+" else "$count")
            views.setOnClickPendingIntent(row, HomeWidgets.open(context, c.optString("route"), 7301 + i))
        }
        val chatOn = snapshot?.optBoolean("chatOn", true) ?: true
        views.setViewVisibility(R.id.empty, if (chats.isEmpty()) View.VISIBLE else View.GONE)
        views.setTextViewText(
            R.id.empty,
            if (snapshot == null || !chatOn) context.getString(R.string.widget_chats_desc)
            else HomeWidgets.text(snapshot, "chatsEmpty", context.getString(R.string.widget_chats_desc)),
        )
        manager.updateAppWidget(ids, views)
    }
}
