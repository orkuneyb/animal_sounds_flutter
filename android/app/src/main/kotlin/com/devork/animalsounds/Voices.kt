package com.devork.animalsounds

import android.app.Activity
import com.google.android.play.core.splitcompat.SplitCompat
import com.google.android.play.core.splitinstall.SplitInstallManager
import com.google.android.play.core.splitinstall.SplitInstallManagerFactory
import com.google.android.play.core.splitinstall.SplitInstallRequest
import com.google.android.play.core.splitinstall.SplitInstallStateUpdatedListener
import com.google.android.play.core.splitinstall.model.SplitInstallSessionStatus
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.Locale

/**
 * The recorded voice, one folder `voice#lang_<language>` of the assets for each
 * language. Google Play puts every such folder into a package of its own and
 * gives a phone only those of its languages; an APK holds all of them.
 *
 * A language that is not on the phone is asked for in the background. Nobody
 * sees that: until it is there, without a network or without Google Play, the
 * app reads with the voice of the phone.
 */
class Voices(private val activity: Activity, messenger: BinaryMessenger) {
    private val channel = MethodChannel(messenger, "com.devork.animalsounds/voices")
    private val asked = mutableSetOf<String>()
    private val unpacked = mutableSetOf<String>()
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
            val language = call.argument<String>("language").orEmpty()
            when (call.method) {
                "index" -> result.success(read(language, "index.json")?.toString(Charsets.UTF_8))
                "file" -> result.success(unpack(language, call.argument<String>("name").orEmpty()))
                "fetch" -> {
                    fetch(language)
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun read(language: String, name: String): ByteArray? =
        open(language, name) ?: run {
            // The web view of an ad makes Android list the assets anew, and
            // what came after the app was installed is not on that list.
            SplitCompat.installActivity(activity)
            open(language, name)
        }

    private fun open(language: String, name: String): ByteArray? = try {
        activity.assets.open("voice#lang_$language/$name").use { it.readBytes() }
    } catch (e: IOException) {
        null
    }

    /** The player wants a file. Written anew once in every run, an update may have changed it. */
    private fun unpack(language: String, name: String): String? {
        val file = File(activity.cacheDir, "voice/$language/$name")
        if (file.path in unpacked && file.exists()) return file.path
        val sound = read(language, name) ?: return null
        return try {
            file.parentFile?.mkdirs()
            file.writeBytes(sound)
            unpacked += file.path
            file.path
        } catch (e: IOException) {
            null
        }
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
            // No network, or not from Google Play: the next start tries again.
            .addOnFailureListener { asked -= language }
    }

    private fun arrived() {
        SplitCompat.installActivity(activity)
        channel.invokeMethod("arrived", null)
    }

    fun dispose() {
        splits?.unregisterListener(listener)
        channel.setMethodCallHandler(null)
    }
}
