package com.devork.animalsounds

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Build
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel

/**
 * The right to be heard, for one sound. A call, or something else that plays,
 * takes it away for good: a sound of this app never goes on by itself. For a
 * short tone the system lowers the sound instead, and [onLost] is not told.
 */
class SoundFocus(context: Context, private val onLost: () -> Unit) {
    private val audio = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val listener = AudioManager.OnAudioFocusChangeListener { change ->
        if (change == AudioManager.AUDIOFOCUS_LOSS || change == AudioManager.AUDIOFOCUS_LOSS_TRANSIENT) {
            leave()
            onLost()
        }
    }
    private val request: AudioFocusRequest? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN)
                .setAudioAttributes(ATTRIBUTES)
                .setOnAudioFocusChangeListener(listener)
                .build()
        } else {
            null
        }

    /** False while the phone rings or is in a call. */
    fun take(): Boolean {
        val granted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audio.requestAudioFocus(request!!)
        } else {
            @Suppress("DEPRECATION")
            audio.requestAudioFocus(listener, AudioManager.STREAM_MUSIC, AudioManager.AUDIOFOCUS_GAIN)
        }
        return granted == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
    }

    fun leave() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            audio.abandonAudioFocusRequest(request!!)
        } else {
            @Suppress("DEPRECATION")
            audio.abandonAudioFocus(listener)
        }
    }

    companion object {
        /** The same as those of the plugin that plays the animals. */
        val ATTRIBUTES: AudioAttributes = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_MEDIA)
            .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
            .build()
    }
}

/** Gives the focus to sounds that are played from Dart, see `sound_focus.dart`. */
class SoundFocusChannel(private val context: Context, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.devork.animalsounds/focus")
    private val held = mutableMapOf<Int, SoundFocus>()

    init {
        channel.setMethodCallHandler { call, result ->
            val id = call.arguments as Int
            when (call.method) {
                "take" -> result.success(take(id))
                "leave" -> {
                    held.remove(id)?.leave()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun take(id: Int): Boolean {
        val focus = SoundFocus(context) {
            held.remove(id)
            channel.invokeMethod("lost", id)
        }
        val granted = focus.take()
        if (granted) held[id] = focus
        return granted
    }

    fun dispose() {
        held.values.forEach { it.leave() }
        held.clear()
    }
}
