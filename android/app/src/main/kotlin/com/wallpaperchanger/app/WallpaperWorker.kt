// WallpaperWorker.kt
// ─────────────────────────────────────────────────────────────────────────────
// WorkManager Worker executed in the background to change the device wallpaper.
//
// This runs entirely in Kotlin — no Flutter/Dart context needed — making it
// reliable even when the app is completely stopped.
//
// Data flow:
//   Flutter saves settings → SharedPreferences
//   WallpaperWorker reads ← SharedPreferences
//   WallpaperWorker calls → WallpaperManager (Android API)
// ─────────────────────────────────────────────────────────────────────────────

package com.wallpaperchanger.app

import android.app.WallpaperManager
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.os.Build
import android.util.Log
import androidx.work.*
import java.io.File
import java.util.concurrent.TimeUnit

class WallpaperWorker(
    context: Context,
    workerParams: WorkerParameters
) : Worker(context, workerParams) {

    companion object {
        private const val TAG = "WallpaperWorker"
        private const val WORK_NAME = "wallpaper_changer_work"

        // SharedPreferences file name — Flutter's shared_preferences plugin
        // uses the package name as the file name, so we match it here.
        private const val PREFS_NAME = "FlutterSharedPreferences"

        // Keys — MUST match StorageService._Keys in Dart
        private const val KEY_IMAGE_PATHS = "flutter.dw_active_image_paths"
        private const val KEY_CURRENT_INDEX = "flutter.dw_current_index"
        private const val KEY_INTERVAL_SECONDS = "flutter.dw_interval_seconds"
        private const val KEY_SHUFFLE = "flutter.dw_shuffle_enabled"
        private const val KEY_DIM = "flutter.dw_dim_enabled"
        private const val KEY_TARGET = "flutter.dw_wallpaper_target"
        private const val KEY_ACTIVE_ALBUM_ID = "flutter.dw_active_album_id"
        private const val KEY_AUTOMATION_PAUSED = "flutter.dw_automation_paused"
    }

    override fun doWork(): Result {
        Log.d(TAG, "WallpaperWorker started")

        val prefs = applicationContext.getSharedPreferences(
            PREFS_NAME, Context.MODE_PRIVATE
        )

        // Stop early if automation is paused by the user
        if (prefs.getBoolean(KEY_AUTOMATION_PAUSED, false)) {
            Log.d(TAG, "Automation is paused — skipping")
            return Result.success()
        }

        // Stop if no active album is set
        val activeAlbumId = prefs.getString(KEY_ACTIVE_ALBUM_ID, null)
        if (activeAlbumId.isNullOrEmpty()) {
            Log.d(TAG, "No active album — skipping")
            return Result.success()
        }

        // Load image paths (pipe-delimited to avoid issues with commas in paths)
        val pathsRaw = prefs.getString(KEY_IMAGE_PATHS, "") ?: ""
        val paths = pathsRaw.split("|").filter { it.isNotBlank() }

        if (paths.isEmpty()) {
            Log.d(TAG, "No images in active album — skipping")
            return Result.success()
        }

        // Determine which image to apply
        val shuffle = prefs.getBoolean(KEY_SHUFFLE, false)
        
        // IMPORTANT: Flutter's shared_preferences stores 'int' as 'Long' on Android.
        // Using getInt() will fail or return default if the value was saved by Dart.
        var currentIndex = prefs.getLong(KEY_CURRENT_INDEX, 0L).toInt()

        val imagePath = if (shuffle) {
            paths[(System.currentTimeMillis() % paths.size).toInt()]
        } else {
            paths[currentIndex % paths.size]
        }

        // Advance index for next run (sequential mode only)
        if (!shuffle) {
            currentIndex = (currentIndex + 1) % paths.size
            prefs.edit().putLong(KEY_CURRENT_INDEX, currentIndex.toLong()).apply()
        }

        val target = prefs.getString(KEY_TARGET, "both") ?: "both"
        val dim = prefs.getBoolean(KEY_DIM, false)
        val intervalSeconds = prefs.getLong(KEY_INTERVAL_SECONDS, 3600L)

        Log.d(TAG, "Config: shuffle=$shuffle, index=$currentIndex, interval=${intervalSeconds}s, target=$target, dim=$dim")

        // Apply the wallpaper
        val success = applyWallpaper(imagePath, target, dim)
        Log.d(TAG, "Wallpaper applied: $success — path: $imagePath")

        // For intervals < 15 minutes we must re-enqueue ourselves
        // (WorkManager's minimum periodic interval is 15 min)
        if (intervalSeconds < TimeUnit.MINUTES.toSeconds(15)) {
            rescheduleOneShot(intervalSeconds)
        }

        return if (success) Result.success() else Result.retry()
    }

    // ── Wallpaper application ──────────────────────────────────────────────

    private fun applyWallpaper(
        imagePath: String,
        target: String,
        dim: Boolean
    ): Boolean {
        return try {
            val file = File(imagePath)
            if (!file.exists()) {
                Log.e(TAG, "Image not found: $imagePath")
                return false
            }

            // 1. Measure image dimensions without loading pixels
            val sizeOptions = BitmapFactory.Options().apply {
                inJustDecodeBounds = true
            }
            BitmapFactory.decodeFile(imagePath, sizeOptions)

            val dm = applicationContext.resources.displayMetrics
            val screenW = dm.widthPixels
            val screenH = dm.heightPixels

            // 2. Calculate subsample to limit memory usage
            val decodeOptions = BitmapFactory.Options().apply {
                inSampleSize = calcSampleSize(sizeOptions, screenW, screenH)
                inPreferredConfig = Bitmap.Config.ARGB_8888
            }

            var bmp = BitmapFactory.decodeFile(imagePath, decodeOptions)
                ?: return false

            // 3. Center-crop to exact screen resolution
            bmp = centerCrop(bmp, screenW, screenH)

            // 4. Optional dim effect
            if (dim) bmp = applyDim(bmp)

            // 5. Set wallpaper via WallpaperManager
            val wm = WallpaperManager.getInstance(applicationContext)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                val flags = when (target) {
                    "home" -> WallpaperManager.FLAG_SYSTEM
                    "lock" -> WallpaperManager.FLAG_LOCK
                    else -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                }
                wm.setBitmap(bmp, null, true, flags)
            } else {
                wm.setBitmap(bmp)
            }

            bmp.recycle()
            true
        } catch (e: Exception) {
            Log.e(TAG, "applyWallpaper failed", e)
            false
        }
    }

    private fun calcSampleSize(
        opts: BitmapFactory.Options,
        reqW: Int,
        reqH: Int
    ): Int {
        var sample = 1
        val h = opts.outHeight
        val w = opts.outWidth
        if (h > reqH || w > reqW) {
            val hHalf = h / 2
            val wHalf = w / 2
            while (hHalf / sample >= reqH && wHalf / sample >= reqW) {
                sample *= 2
            }
        }
        return sample
    }

    private fun centerCrop(src: Bitmap, tw: Int, th: Int): Bitmap {
        val sw = src.width.toFloat()
        val sh = src.height.toFloat()
        val targetR = tw.toFloat() / th
        val srcR = sw / sh
        val (cw, ch) = if (srcR > targetR)
            (sh * targetR).toInt() to sh.toInt()
        else
            sw.toInt() to (sw / targetR).toInt()
        val sx = ((sw - cw) / 2).toInt()
        val sy = ((sh - ch) / 2).toInt()
        val cropped = Bitmap.createBitmap(src, sx, sy, cw, ch)
        val scaled = Bitmap.createScaledBitmap(cropped, tw, th, true)
        if (cropped != src) cropped.recycle()
        return scaled
    }

    private fun applyDim(src: Bitmap): Bitmap {
        val out = Bitmap.createBitmap(src.width, src.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(out)
        val paint = Paint().apply {
            colorFilter = ColorMatrixColorFilter(ColorMatrix().apply {
                setScale(0.5f, 0.5f, 0.5f, 1f)
            })
        }
        canvas.drawBitmap(src, 0f, 0f, paint)
        src.recycle()
        return out
    }

    // ── Self-rescheduling for short intervals ──────────────────────────────

    private fun rescheduleOneShot(delaySeconds: Long) {
        val request = OneTimeWorkRequestBuilder<WallpaperWorker>()
            .setInitialDelay(delaySeconds, TimeUnit.SECONDS)
            .addTag(WORK_NAME)
            .build()
        WorkManager.getInstance(applicationContext).enqueueUniqueWork(
            WORK_NAME,
            ExistingWorkPolicy.REPLACE,
            request
        )
        Log.d(TAG, "Re-enqueued one-shot work in ${delaySeconds}s")
    }
}
