package com.devork.animalsounds

import android.app.Activity
import android.media.MediaPlayer
import com.google.android.play.core.splitcompat.SplitCompat
import com.google.android.play.core.splitinstall.SplitInstallManager
import com.google.android.play.core.splitinstall.SplitInstallManagerFactory
import com.google.android.play.core.splitinstall.SplitInstallRequest
import com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener
import com.google.android.play.core.splitinstall.model.SplitInstallSessionStatus
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.IOException
import java.util.Locale

/**
 * The recorded voice, one folder `voice#lang_<language>` of the assets for each
 * language. Google Play puts every such folder into a package of its own and
 * gives a phone only those of its languages; an APK holds all of them.
 *
 * A language that is not on the phone, because a parent chose it in the app, is
 * asked for in the background. Nobody sees that: until it is there, without a
 * network or without Google Play, the app reads with the voice of the phone.
 *
 * A recording is played where it lies in the package. That needs files which
 * are not compressed there, see `noCompress` in `build.gradle`.
 */
class Voices(private val activity: Activity, messenger: BinaryMessenger) {
    /** One recording that is played, and who waits for its end. */
    private class Reading(val id: Int, val player: MediaPlayer, val answer: MethodChannel.Result)

    private val channel = MethodChannel(messenger, "com.devork.animalsounds/voices")
    private var reading: Reading? = null
    private val focus = SoundFocus(activity) { end(reading, STOPPED) }

    /** The languages that Google Play was asked for and has not refused. */
    private val asked = mutableSetOf<String>()
    private var splits: SplitInstallManager? = null

    private val listener = SplitInstallStateUpdatedListener { state ->
        when (state.status()) {
            SplitInstallSessionStatus.INSTALLED -> arrived()
            // Large, and the phone is on mobile data: Google Play would have to
            // ask. A child is no one to ask, so it may take its time instead.
            SplitInstallSessionStatus.REQUIRES_USER_CONFIRMATION -> {
                splits?.cancelInstall(state.sessionId())
                splits?.deferredLanguageInstall(state.languages().map(Locale::forLanguageTag))
            }
            SplitInstallSessionStatus.FAILED -> asked.removeAll(state.languages().toSet())
            else -> Unit
        }
    }

    init {
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "index" -> result.success(index(call.argument<String>("language").orEmpty()))
                "fetch" -> {
                    fetch(call.argument<String>("language").orEmpty())
                    result.success(null)
                }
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
    fun dispose() {
        end(reading, STOPPED)
        splits?.unregisterListener(listener)
        channel.setMethodCallHandler(null)
    }

    private fun folder(language: String) = "voice#lang_$language"

    private fun index(language: String): String? = try {
        opened { activity.assets.open("${folder(language)}/index.json") }
            .use { it.readBytes().toString(Charsets.UTF_8) }
    } catch (e: IOException) {
        null
    }

    /**
     * What [open] opens among the assets. A folder that came after the app was
     * installed is not among them by itself until Google Play has made it a part
     * of the app, and the web view of an ad makes Android list them anew without
     * it. Added only when missed: at every start it would cost time.
     */
    private fun <T> opened(open: () -> T): T = try {
        open()
    } catch (e: IOException) {
        addArrived()
        open()
    }

    private fun addArrived() {
        SplitCompat.install(activity)
        SplitCompat.installActivity(activity)
    }

    private fun fetch(language: String) {
        if (language.isEmpty() || !asked.add(language)) return
        val manager = splits ?: SplitInstallManagerFactory.create(activity).also {
            splits = it
            it.registerListener(listener)
        }
        val request = SplitInstallRequest.newBuilder()
            .addLanguage(Locale.forLanguageTag(language))
            .build()
        manager.startInstall(request)
            // 0 stands for a language that is on the phone already.
            .addOnSuccessListener { session -> if (session == 0) arrived() }
            // No network, or not from Google Play: asked for again another time.
            .addOnFailureListener { asked -= language }
    }

    private fun arrived() {
        addArrived()
        channel.invokeMethod("arrived", null)
    }

    /** Answers when the recording is over: [ENDED], [STOPPED], or [FAILED] if nobody heard it. */
    private fun play(id: Int, path: String, volume: Float, answer: MethodChannel.Result) {
        end(reading, STOPPED)
        val player = MediaPlayer()
        val mine = Reading(id, player, answer)
        reading = mine
        try {
            player.setAudioAttributes(SoundFocus.ATTRIBUTES)
            player.setVolume(volume, volume)
            player.setOnCompletionListener { end(mine, ENDED) }
            player.setOnErrorListener { _, _, _ ->
                end(mine, FAILED)
                true
            }
            player.setOnPreparedListener { if (reading === mine) begin(mine) }
            opened { activity.assets.openFd(path) }
                .use { player.setDataSource(it.fileDescriptor, it.startOffset, it.length) }
            player.prepareAsync()
        } catch (e: Exception) {
            // Whatever a device has against the file, the voice of the phone can still read.
            end(mine, FAILED)
        }
    }

    private fun begin(mine: Reading) {
        // Refused during a call: silent, as with every other sound of the app.
        if (focus.take()) mine.player.start() else end(mine, STOPPED)
    }

    private fun end(which: Reading?, how: String) {
        if (which == null || which !== reading) return
        reading = null
        which.player.release()
        focus.leave()
        which.answer.success(how)
    }

    private companion object {
        const val ENDED = "ended"
        const val STOPPED = "stopped"
        const val FAILED = "failed"
    }
}
