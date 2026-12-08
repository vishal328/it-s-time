package com.vibra.social

import android.content.Context
import android.content.Intent
import android.content.LocusId
import android.content.pm.ShortcutInfo
import android.content.pm.ShortcutManager
import android.graphics.BitmapFactory
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.app.Person
import org.json.JSONObject
import java.io.File

/**
 * AN-04: app shortcuts (long-press the icon): Vibe Match, New post and the two most recent chats with
 * their faces, from the snapshot the app sends (home_widgets.dart). Chat shortcuts share their id with
 * the conversation shortcuts of AN-03 (chat-<id>), so a chat is one shortcut whichever made it.
 */
object AppShortcuts {
    private const val PREFS = "vibra_app_shortcuts"

    fun update(context: Context, snapshot: JSONObject, avatarDir: File) {
        if (Build.VERSION.SDK_INT < 25) return
        val manager = context.getSystemService(ShortcutManager::class.java) ?: return
        val list = snapshot.optJSONArray("shortcuts") ?: return
        val infos = (0 until list.length()).map { list.getJSONObject(it) }.mapIndexed { rank, s ->
            val route = s.getString("route")
            val builder = ShortcutInfo.Builder(context, s.getString("id"))
                .setShortLabel(s.getString("label"))
                .setRank(rank)
                .setIntent(Intent(Intent.ACTION_VIEW, Uri.parse("vibra://app$route"), context, MainActivity::class.java))
            val person = s.optString("person").takeIf { it.isNotEmpty() }
            val face = person?.let { File(avatarDir, "$it.png") }?.takeIf { it.exists() }?.let { BitmapFactory.decodeFile(it.path) }
            builder.setIcon(
                when {
                    face != null -> Icon.createWithBitmap(face)
                    s.optString("icon") == "post" -> Icon.createWithResource(context, R.drawable.ic_shortcut_post)
                    s.optString("icon") == "match" -> Icon.createWithResource(context, R.drawable.ic_shortcut_match)
                    else -> Icon.createWithResource(context, R.mipmap.ic_launcher)
                },
            )
            if (person != null && Build.VERSION.SDK_INT >= 30) {
                val p = Person.Builder().setName(s.getString("label")).setKey(person)
                    .apply { if (face != null) setIcon(Icon.createWithBitmap(face)) }.build()
                builder.setLongLived(true).setPerson(p).setLocusId(LocusId(s.getString("id")))
                    .setCategories(setOf(ShortcutInfo.SHORTCUT_CATEGORY_CONVERSATION))
            }
            builder.build()
        }
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val before = prefs.getStringSet("ids", emptySet()) ?: emptySet()
        val now = infos.map { it.id }.toSet()
        runCatching {
            // Shortcuts no longer wanted go (a chat's conversation shortcut stays long-lived for the system).
            (before - now).takeIf { it.isNotEmpty() }?.let { manager.removeDynamicShortcuts(it.toList()) }
            if (Build.VERSION.SDK_INT >= 30) infos.forEach { manager.pushDynamicShortcut(it) }
            else manager.addDynamicShortcuts(infos)
        }
        prefs.edit().putStringSet("ids", now).apply()
    }

    fun clear(context: Context) {
        if (Build.VERSION.SDK_INT < 25) return
        context.getSystemService(ShortcutManager::class.java)?.removeAllDynamicShortcuts()
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().clear().apply()
    }
}
