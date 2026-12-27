package com.devork.animalsounds

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException

/**
 * The recorded voice, one folder `voice#lang_<language>` of the assets for each
 * language. Google Play puts every such folder into a package of its own and
 * gives a phone only those of its languages; an APK holds all of them.
 *
 * Without the folder of a language the answer is null, and the app reads with
 * the voice of the phone. Google Play brings the folder when the phone gets a
 * new language; the app finds it when it is started the next time.
 */
class Voices(private val context: Context, messenger: BinaryMessenger) {
    private val unpacked = mutableSetOf<String>()

    init {
        MethodChannel(messenger, "com.devork.animalsounds/voices").setMethodCallHandler { call, result ->
            val language = call.argument<String>("language").orEmpty()
            when (call.method) {
                "index" -> result.success(read(language, "index.json")?.toString(Charsets.UTF_8))
                "file" -> result.success(unpack(language, call.argument<String>("name").orEmpty()))
                else -> result.notImplemented()
            }
        }
    }

    private fun read(language: String, name: String): ByteArray? = try {
        context.assets.open("voice#lang_$language/$name").use { it.readBytes() }
    } catch (e: IOException) {
        null
    }

    /** The player wants a file. Written anew once in every run, an update may have changed it. */
    private fun unpack(language: String, name: String): String? {
        val file = File(context.cacheDir, "voice/$language/$name")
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
}
