package com.its.time

import android.content.ContentUris
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.nio.ByteBuffer
import kotlin.concurrent.thread

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The app-scoped Android ID: the same after a reinstall (per signing
        // key), so the cloud backup finds its data again.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "its_time/device_id")
            .setMethodCallHandler { call, result ->
                if (call.method == "androidId") {
                    result.success(
                        Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID)
                    )
                } else {
                    result.notImplemented()
                }
            }
        // "Start from the best part": the alarm plugin plays a file from its
        // start, so the app makes a copy that begins at the chosen point.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "its_time/trim_audio")
            .setMethodCallHandler { call, result ->
                if (call.method != "trim") {
                    result.notImplemented()
                    return@setMethodCallHandler
                }
                val input = call.argument<String>("input")
                val output = call.argument<String>("output")
                val startMs = call.argument<Number>("startMs")?.toLong() ?: 0L
                if (input == null || output == null) {
                    result.success(null)
                    return@setMethodCallHandler
                }
                val main = Handler(Looper.getMainLooper())
                thread(name = "trim-audio") {
                    val path = AudioTrim.copyFrom(input, output, startMs * 1000)
                    main.post { result.success(path) }
                }
            }
        // "Choose from your music": the phone's songs, listed in the app.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "its_time/device_music")
            .setMethodCallHandler { call, result ->
                val main = Handler(Looper.getMainLooper())
                when (call.method) {
                    "songs" -> thread(name = "device-music") {
                        val songs = try {
                            DeviceMusic.songs(this)
                        } catch (e: Exception) {
                            null
                        }
                        main.post {
                            if (songs == null) result.error("songs", "Couldn't read music", null)
                            else result.success(songs)
                        }
                    }
                    "copy" -> {
                        val uri = call.argument<String>("uri")
                        val output = call.argument<String>("output")
                        if (uri == null || output == null) {
                            result.success(null)
                            return@setMethodCallHandler
                        }
                        thread(name = "device-music-copy") {
                            val path = DeviceMusic.copy(this, uri, output)
                            main.post { result.success(path) }
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}

/** Songs from MediaStore (needs READ_MEDIA_AUDIO, or READ_EXTERNAL_STORAGE
 *  before Android 13), and copying one into the app. */
object DeviceMusic {
    fun songs(context: android.content.Context): List<Map<String, Any?>> {
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val projection = arrayOf(
            MediaStore.Audio.Media._ID,
            MediaStore.Audio.Media.TITLE,
            MediaStore.Audio.Media.ARTIST,
            MediaStore.Audio.Media.DURATION,
            MediaStore.Audio.Media.DISPLAY_NAME,
        )
        val out = mutableListOf<Map<String, Any?>>()
        context.contentResolver.query(
            collection,
            projection,
            "${MediaStore.Audio.Media.IS_MUSIC} != 0",
            null,
            "${MediaStore.Audio.Media.TITLE} COLLATE NOCASE ASC",
        )?.use { c ->
            val id = c.getColumnIndexOrThrow(MediaStore.Audio.Media._ID)
            val title = c.getColumnIndexOrThrow(MediaStore.Audio.Media.TITLE)
            val artist = c.getColumnIndexOrThrow(MediaStore.Audio.Media.ARTIST)
            val duration = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DURATION)
            val name = c.getColumnIndexOrThrow(MediaStore.Audio.Media.DISPLAY_NAME)
            while (c.moveToNext()) {
                val songId = c.getLong(id)
                out.add(
                    mapOf(
                        "id" to songId.toString(),
                        "title" to c.getString(title),
                        "artist" to c.getString(artist),
                        "durationMs" to c.getLong(duration),
                        "fileName" to c.getString(name),
                        "uri" to ContentUris.withAppendedId(collection, songId).toString(),
                    ),
                )
            }
        }
        return out
    }

    /** Copies [uri] to [outputBase] plus the song's own extension. */
    fun copy(context: android.content.Context, uri: String, outputBase: String): String? {
        val source = android.net.Uri.parse(uri)
        val resolver = context.contentResolver
        var ext = "mp3"
        resolver.query(source, arrayOf(MediaStore.Audio.Media.DISPLAY_NAME), null, null, null)
            ?.use { c ->
                if (c.moveToFirst()) {
                    val name = c.getString(0) ?: ""
                    val dot = name.lastIndexOf('.')
                    if (dot > 0 && dot < name.length - 1) ext = name.substring(dot + 1).lowercase()
                }
            }
        val output = File("$outputBase.$ext")
        return try {
            output.parentFile?.mkdirs()
            resolver.openInputStream(source)?.use { input ->
                output.outputStream().use { input.copyTo(it) }
            } ?: return null
            output.path
        } catch (e: Exception) {
            output.delete()
            null
        }
    }
}

/** Copies the audio of [input] from [startUs], without re-encoding, to
 *  [outputBase] plus an extension that fits the format: AAC (M4A, AAC) to
 *  .m4a, MP3 to .mp3 (whole frames) and PCM WAV to .wav. Returns the path
 *  written, or null when the format can't be cut this way (the alarm then
 *  plays the song from its start). */
object AudioTrim {
    fun copyFrom(input: String, outputBase: String, startUs: Long): String? {
        val extractor = MediaExtractor()
        try {
            extractor.setDataSource(input)
            var track = -1
            var format: MediaFormat? = null
            for (i in 0 until extractor.trackCount) {
                val f = extractor.getTrackFormat(i)
                if (f.getString(MediaFormat.KEY_MIME)?.startsWith("audio/") == true) {
                    track = i
                    format = f
                    break
                }
            }
            if (track < 0 || format == null) return null
            extractor.selectTrack(track)
            extractor.seekTo(startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
            File(outputBase).parentFile?.mkdirs()
            return when (format.getString(MediaFormat.KEY_MIME)) {
                MediaFormat.MIMETYPE_AUDIO_AAC -> toM4a(extractor, format, "$outputBase.m4a")
                MediaFormat.MIMETYPE_AUDIO_MPEG -> rawFrames(extractor, format, "$outputBase.mp3")
                MediaFormat.MIMETYPE_AUDIO_RAW -> toWav(extractor, format, "$outputBase.wav")
                else -> null
            }
        } catch (e: Exception) {
            return null
        } finally {
            extractor.release()
        }
    }

    private fun bufferFor(format: MediaFormat): ByteBuffer = ByteBuffer.allocate(
        if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
            maxOf(format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE), 1 shl 16)
        } else {
            1 shl 20
        },
    )

    private fun toM4a(extractor: MediaExtractor, format: MediaFormat, output: String): String? {
        val muxer = MediaMuxer(output, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
        try {
            val outTrack = muxer.addTrack(format)
            muxer.start()
            val buffer = bufferFor(format)
            val info = MediaCodec.BufferInfo()
            val base = extractor.sampleTime.coerceAtLeast(0)
            var wrote = false
            while (true) {
                info.size = extractor.readSampleData(buffer, 0)
                if (info.size < 0) break
                info.offset = 0
                info.presentationTimeUs = extractor.sampleTime - base
                info.flags = if (extractor.sampleFlags and MediaExtractor.SAMPLE_FLAG_SYNC != 0) {
                    MediaCodec.BUFFER_FLAG_KEY_FRAME
                } else {
                    0
                }
                muxer.writeSampleData(outTrack, buffer, info)
                wrote = true
                extractor.advance()
            }
            muxer.stop()
            return if (wrote) output else null.also { File(output).delete() }
        } catch (e: Exception) {
            File(output).delete()
            return null
        } finally {
            try {
                muxer.release()
            } catch (_: Exception) {
            }
        }
    }

    /** MP3 frames carry their own headers, so whole frames copied in order
     *  are a valid file. */
    private fun rawFrames(extractor: MediaExtractor, format: MediaFormat, output: String): String? {
        val buffer = bufferFor(format)
        var wrote = false
        File(output).outputStream().buffered().use { out ->
            val bytes = ByteArray(buffer.capacity())
            while (true) {
                buffer.clear()
                val n = extractor.readSampleData(buffer, 0)
                if (n < 0) break
                buffer.get(bytes, 0, n)
                out.write(bytes, 0, n)
                wrote = true
                extractor.advance()
            }
        }
        return if (wrote) output else null.also { File(output).delete() }
    }

    /** 16-bit PCM WAV: a new header, then the samples from the start point. */
    private fun toWav(extractor: MediaExtractor, format: MediaFormat, output: String): String? {
        val rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
        val channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
        val pcm = File("$output.pcm")
        val buffer = bufferFor(format)
        var total = 0L
        pcm.outputStream().buffered().use { out ->
            val bytes = ByteArray(buffer.capacity())
            while (true) {
                buffer.clear()
                val n = extractor.readSampleData(buffer, 0)
                if (n < 0) break
                buffer.get(bytes, 0, n)
                out.write(bytes, 0, n)
                total += n
                extractor.advance()
            }
        }
        if (total == 0L) {
            pcm.delete()
            return null
        }
        File(output).outputStream().buffered().use { out ->
            val h = ByteBuffer.allocate(44).order(java.nio.ByteOrder.LITTLE_ENDIAN)
            h.put("RIFF".toByteArray()).putInt((36 + total).toInt()).put("WAVE".toByteArray())
            h.put("fmt ".toByteArray()).putInt(16).putShort(1).putShort(channels.toShort())
            h.putInt(rate).putInt(rate * channels * 2).putShort((channels * 2).toShort())
            h.putShort(16).put("data".toByteArray()).putInt(total.toInt())
            out.write(h.array())
            pcm.inputStream().use { it.copyTo(out) }
        }
        pcm.delete()
        return output
    }
}
