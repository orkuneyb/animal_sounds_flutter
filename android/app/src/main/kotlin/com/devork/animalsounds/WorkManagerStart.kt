package com.devork.animalsounds

import android.content.Context
import android.database.sqlite.SQLiteException
import android.util.Log
import androidx.startup.Initializer
import androidx.work.Configuration
import androidx.work.WorkManager
import java.util.concurrent.Executor
import java.util.concurrent.Executors

/**
 * Starts WorkManager, which Google's ads use and the app does not, so that its
 * database cannot end the app.
 *
 * WorkManager opens the database at every start of the app. On a phone without
 * any room that fails on a thread of its own, and the app closed at every start.
 * Named in AndroidManifest.xml in place of WorkManager's own initializer.
 */
class WorkManagerStart : Initializer<WorkManager> {
    override fun create(context: Context): WorkManager {
        val configuration = Configuration.Builder()
            .setTaskExecutor(withoutDatabase(Executors.newFixedThreadPool(2)))
            .build()
        WorkManager.initialize(context, configuration)
        return WorkManager.getInstance(context)
    }

    override fun dependencies(): List<Class<out Initializer<*>>> = emptyList()

    /** Work that fails for its database is left out; every other fault still ends the app. */
    private fun withoutDatabase(threads: Executor) = Executor { work ->
        threads.execute {
            try {
                work.run()
            } catch (e: RuntimeException) {
                // WorkManager wraps some of them in an IllegalStateException.
                if (e !is SQLiteException && e.cause !is SQLiteException) throw e
                Log.w("AnimalSounds", "WorkManager has no database, its work is left out", e)
            }
        }
    }
}
