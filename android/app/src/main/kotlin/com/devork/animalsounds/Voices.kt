package com.devork.animalsounds

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.IOException

/**
 * The recorded voice, one folder `voice#lang_<language>` of the assets for each
 * language. Google Play puts every such folder into a package of its own and
 * gives a phone only those of its languages; an APK holds all of them.
 *
 * Without the folder of a language there is no index, and the app reads with
 * the voice of the phone. Google Play brings the folder when the phone gets a
 * new language; the app finds it when it is started the next time.
 *
 * A recording is played where it lies in the package. That needs files which
 * are not compressed there, see `noCompress` in `build.gradle`.
 */
class Voices(private val context: Context, messenger: BinaryMessenger) {
    /** One recording that is played, and who waits for its end. */
    private class Reading(val id: Int, val player: MediaPlayer, val answer: MethodChannel.Result)

    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager

    /** The same as for the sounds of the animals: the system lowers it for a short tone. */
    private val attributes = AudioAttributes.Builder()
        .setUsage(AudioAttributes.USAGE_MEDIA)
        .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
        .build()
    private var reading: Reading? = null

    /** A call, or something else that plays. */
    private val onFocus = AudioManager.OnAudioFocusChangeListener { change ->
        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
            end(reading, STOPPED)
        }
    }
    private val focus: AudioFocusRequest? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(attributes)
                .setOnAudioFocusChangeListener(onFocus)
                .build()
        } else {
            null
        }

    init {
        MethodChannel(messenger, "com.devork.animalsounds/voices").setMethodCallHandler { call, result ->
            when (call.method) {
                "index" -> result.success(index(call.argument<String>("language").orEmpty()))
                "play" -> play(
                    call.argument<Int>("id") ?: 0,
                    "${folder(call.argument<String>("language").orEmpty())}/${call.argument<String>("name")}",
                    (call.argument<Double>("volume") ?: 1.0).toFloat(),
                    result,
                )
                "stop" -> {
                    // Only its own: another page may be read by now.
                    if (reading?.id == call.argument<Int>("id")) end(reading, STOPPED)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    /** Silent for good, when the screen of the app is gone. */
    fun dispose() = end(reading, STOPPED)

    private fun folder(language: String) = "voice#lang_$language"

    private fun index(language: String): String? = try {
        context.assets.open("${folder(language)}/index.json").use { it.readBytes().toString(Charsets.UTF_8) }
    } catch (e: IOException) {
        null
    }

    /** Answers when the recording is over: [ENDED], [STOPPED], or [FAILED] if nobody heard it. */
    private fun play(id: Int, path: String, volume: Float, answer: MethodChannel.Result) {
        end(reading, STOPPED)
        val player = MediaPlayer()
        val mine = Reading(id, player, answer)
        reading = mine
        try {
            player.setAudioAttributes(attributes)
            player.setVolume(volume, volume)
            player.setOnCompletionListener { end(mine, ENDED) }
            player.setOnErrorListener { _, _, _ ->
                end(mine, FAILED)
                true
            }
            player.setOnPreparedListener { if (reading === mine) begin(mine) }
            context.assets.openFd(path).use { player.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            player.prepareAsync()
        } catch (e: Exception) {
            // Whatever a device has against the file, the voice of the phone can still read.
            end(mine, FAILED)
        }
    }

    private fun begin(mine: Reading) {
        // Refused during a call: silent, as with every other sound of the app.
        if (requestFocus()) mine.player.start() else end(mine, STOPPED)
    }

    private fun end(which: Reading?, how: String) {
        if (which == null || which !== reading) return
        reading = null
        which.player.release()
        leaveFocus()
        which.answer.success(how)
    }

    private fun requestFocus(): Boolean {
        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audio.requestAudioFocus(focus!!)
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(onFocus, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        }
        return granted == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    private fun leaveFocus() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audio.abandonAudioFocusRequest(focus!!)
        } else {
            @Suppress("DEPRECATION")
            audio.abandonAudioFocus(onFocus)
        }
    }

    private companion object {
        const val ENDED = "ended"
        const val STOPPED = "stopped"
        const val FAILED = "failed"
    }
}
