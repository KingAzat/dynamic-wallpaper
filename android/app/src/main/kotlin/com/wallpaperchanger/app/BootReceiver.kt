// BootReceiver.kt
// ─────────────────────────────────────────────────────────────────────────────
// Receives BOOT_COMPLETED broadcast and re-registers the periodic WorkManager
// job so the wallpaper keeps changing after device restarts.
//
// Android clears WorkManager's enqueue state after a factory reset, but
// BOOT_COMPLETED fires reliably after normal reboots and OTA updates.
// ─────────────────────────────────────────────────────────────────────────────

package com.wallpaperchanger.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import androidx.work.*
import java.util.concurrent.TimeUnit

class BootReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "BootReceiver"
        private const val WORK_NAME = "wallpaper_changer_work"
        private const val PREFS_NAME = "FlutterSharedPreferences"

        // Keys matching WallpaperWorker.kt and StorageService.dart
        private const val KEY_ACTIVE_ALBUM_ID = "flutter.dw_active_album_id"
        private const val KEY_INTERVAL_SECONDS = "flutter.dw_interval_seconds"
        private const val KEY_AUTOMATION_PAUSED = "flutter.dw_automation_paused"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return

        // Only handle boot / package-replaced events
        if (action !in listOf(
                Intent.ACTION_BOOT_COMPLETED,
                Intent.ACTION_MY_PACKAGE_REPLACED,
                "android.intent.action.QUICKBOOT_POWERON"
            )
        ) return

        Log.d(TAG, "onReceive: $action")

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        // Don't restart if no album was active or automation is paused
        val activeAlbumId = prefs.getString(KEY_ACTIVE_ALBUM_ID, null)
        val paused = prefs.getBoolean(KEY_AUTOMATION_PAUSED, false)

        if (activeAlbumId.isNullOrEmpty() || paused) {
            Log.d(TAG, "No active album or automation paused — skipping reschedule")
            return
        }

        val intervalSeconds = prefs.getInt(KEY_INTERVAL_SECONDS, 3600).toLong()
        val fifteenMin = TimeUnit.MINUTES.toSeconds(15)

        if (intervalSeconds >= fifteenMin) {
            // Re-register the periodic work
            val request = PeriodicWorkRequestBuilder<WallpaperWorker>(
                intervalSeconds, TimeUnit.SECONDS
            )
                .addTag(WORK_NAME)
                .build()

            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                WORK_NAME,
                ExistingPeriodicWorkPolicy.UPDATE,
                request
            )
            Log.d(TAG, "Periodic work re-registered after boot ($intervalSeconds s)")
        } else {
            // Re-register one-shot for short intervals
            val request = OneTimeWorkRequestBuilder<WallpaperWorker>()
                .setInitialDelay(intervalSeconds, TimeUnit.SECONDS)
                .addTag(WORK_NAME)
                .build()

            WorkManager.getInstance(context).enqueueUniqueWork(
                WORK_NAME,
                ExistingWorkPolicy.REPLACE,
                request
            )
            Log.d(TAG, "One-shot work re-registered after boot ($intervalSeconds s)")
        }
    }
}
