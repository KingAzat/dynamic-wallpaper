// WallpaperPlugin.kt
// ─────────────────────────────────────────────────────────────────────────────
// Bridges Flutter's MethodChannel to:
//   1. WallpaperManager  — set the actual device wallpaper
//   2. WorkManager       — schedule/cancel the periodic wallpaper job
//   3. Settings Intent   — open battery optimization exemption dialog
//
// WHY WallpaperManager over Live Wallpaper Service?
// Live Wallpaper is an OpenGL service that renders continuously. It's ideal
// for animated/interactive wallpapers but overkill here: it burns more battery,
// requires a separate APK component, and is harder to distribute inside a
// Flutter app. WallpaperManager.setBitmap() is the standard API for static
// image wallpapers, supports both home/lock screens since API 24, and is
// extremely battery-efficient (no background rendering loop).
//
// WHY WorkManager over AlarmManager?
// AlarmManager on Android 8+ requires a wakelock and gets increasingly
// restricted. WorkManager is the Jetpack-recommended solution; it:
//   · Survives app force-stops (if user hasn't explicitly stopped it)
//   · Handles Doze mode gracefully (runs when device exits Doze)
//   · Automatically re-enqueues after an app update
//   · Provides battery-aware scheduling
//   · Is simpler to use correctly than raw AlarmManager
// ─────────────────────────────────────────────────────────────────────────────

package com.wallpaperchanger.app

import android.app.WallpaperManager
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.ColorMatrix
import android.graphics.ColorMatrixColorFilter
import android.graphics.Paint
import android.net.Uri
import android.os.Build
import android.provider.Settings
import android.util.Log
import androidx.work.*
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.TimeUnit

class WallpaperPlugin(
    private val activity: FlutterActivity
) : MethodChannel.MethodCallHandler {

    companion object {
        private const val TAG = "WallpaperPlugin"
        private const val CHANNEL = "com.wallpaperchanger.app/wallpaper"
        private const val WORK_NAME = "wallpaper_changer_work"

        fun register(activity: FlutterActivity, flutterEngine: FlutterEngine) {
            val channel = MethodChannel(
                flutterEngine.dartExecutor.binaryMessenger, CHANNEL
            )
            channel.setMethodCallHandler(WallpaperPlugin(activity))
        }
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {

            // ── Set wallpaper immediately ──────────────────────────────────
            "setWallpaper" -> {
                val imagePath = call.argument<String>("imagePath") ?: run {
                    result.error("INVALID_ARG", "imagePath is null", null)
                    return
                }
                val target = call.argument<String>("target") ?: "both"
                val dim = call.argument<Boolean>("dim") ?: false

                // Run on a background thread to avoid blocking the UI
                Thread {
                    val success = applyWallpaper(imagePath, target, dim)
                    activity.runOnUiThread {
                        result.success(success)
                    }
                }.start()
            }

            // ── Schedule / update periodic work ────────────────────────────
            "scheduleWork" -> {
                val intervalSeconds =
                    call.argument<Int>("intervalSeconds") ?: 3600
                val enabled = call.argument<Boolean>("enabled") ?: true

                if (enabled) {
                    schedulePeriodicWork(
                        activity.applicationContext,
                        intervalSeconds.toLong()
                    )
                } else {
                    cancelWork(activity.applicationContext)
                }
                result.success(null)
            }

            // ── Cancel all scheduled work ──────────────────────────────────
            "cancelWork" -> {
                cancelWork(activity.applicationContext)
                result.success(null)
            }

            // ── Request battery optimization exemption ─────────────────────
            "requestBatteryExemption" -> {
                requestBatteryExemption()
                result.success(null)
            }

            else -> result.notImplemented()
        }
    }

    // ── Wallpaper application ──────────────────────────────────────────────

    private fun applyWallpaper(
        imagePath: String,
        target: String, // "home" | "lock" | "both"
        dim: Boolean
    ): Boolean {
        return try {
            val file = File(imagePath)
            if (!file.exists()) {
                Log.e(TAG, "Image file not found: $imagePath")
                return false
            }

            // Decode with inSampleSize to avoid OOM on large images
            val options = BitmapFactory.Options().apply {
                inJustDecodeBounds = true
            }
            BitmapFactory.decodeFile(imagePath, options)

            val screenWidth = activity.resources.displayMetrics.widthPixels
            val screenHeight = activity.resources.displayMetrics.heightPixels

            options.inSampleSize =
                calculateInSampleSize(options, screenWidth, screenHeight)
            options.inJustDecodeBounds = false
            options.inPreferredConfig = Bitmap.Config.ARGB_8888

            var bitmap = BitmapFactory.decodeFile(imagePath, options)
                ?: return false

            // Scale/crop to exact screen dimensions (center-crop)
            bitmap = centerCropToScreen(bitmap, screenWidth, screenHeight)

            // Apply dim effect if requested (50% brightness reduction)
            if (dim) bitmap = applyDim(bitmap)

            val wm = WallpaperManager.getInstance(activity)

            when {
                Build.VERSION.SDK_INT >= Build.VERSION_CODES.N -> {
                    // API 24+ supports setting home and lock independently
                    val flag = when (target) {
                        "home" -> WallpaperManager.FLAG_SYSTEM
                        "lock" -> WallpaperManager.FLAG_LOCK
                        else -> WallpaperManager.FLAG_SYSTEM or WallpaperManager.FLAG_LOCK
                    }
                    wm.setBitmap(bitmap, null, true, flag)
                }
                else -> {
                    // Older API: sets both screens (only supported option)
                    wm.setBitmap(bitmap)
                }
            }

            bitmap.recycle()
            Log.d(TAG, "Wallpaper applied: $imagePath → $target")
            true
        } catch (e: Exception) {
            Log.e(TAG, "Error applying wallpaper", e)
            false
        }
    }

    // ── Bitmap utilities ───────────────────────────────────────────────────

    /** Calculates an appropriate inSampleSize to avoid loading full-res images */
    private fun calculateInSampleSize(
        options: BitmapFactory.Options,
        reqWidth: Int,
        reqHeight: Int
    ): Int {
        val (height, width) = options.outHeight to options.outWidth
        var inSampleSize = 1
        if (height > reqHeight || width > reqWidth) {
            val halfHeight = height / 2
            val halfWidth = width / 2
            while (halfHeight / inSampleSize >= reqHeight &&
                halfWidth / inSampleSize >= reqWidth
            ) {
                inSampleSize *= 2
            }
        }
        return inSampleSize
    }

    /** Center-crops the bitmap to exactly (targetW x targetH) */
    private fun centerCropToScreen(
        src: Bitmap,
        targetW: Int,
        targetH: Int
    ): Bitmap {
        val srcW = src.width.toFloat()
        val srcH = src.height.toFloat()
        val targetRatio = targetW.toFloat() / targetH
        val srcRatio = srcW / srcH

        val (cropW, cropH) = if (srcRatio > targetRatio) {
            // Source is wider — crop sides
            (srcH * targetRatio).toInt() to srcH.toInt()
        } else {
            // Source is taller — crop top/bottom
            srcW.toInt() to (srcW / targetRatio).toInt()
        }

        val startX = (srcW.toInt() - cropW) / 2
        val startY = (srcH.toInt() - cropH) / 2

        val cropped = Bitmap.createBitmap(src, startX, startY, cropW, cropH)
        val scaled =
            Bitmap.createScaledBitmap(cropped, targetW, targetH, true)

        if (cropped != src) cropped.recycle()
        return scaled
    }

    /** Reduces bitmap brightness by 50% to simulate dim mode */
    private fun applyDim(src: Bitmap): Bitmap {
        val dimmed =
            Bitmap.createBitmap(src.width, src.height, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(dimmed)
        val paint = Paint().apply {
            colorFilter = ColorMatrixColorFilter(ColorMatrix().apply {
                setScale(0.5f, 0.5f, 0.5f, 1.0f)
            })
        }
        canvas.drawBitmap(src, 0f, 0f, paint)
        src.recycle()
        return dimmed
    }

    // ── WorkManager scheduling ─────────────────────────────────────────────

    /** Schedules (or replaces) the periodic wallpaper worker */
    private fun schedulePeriodicWork(context: Context, intervalSeconds: Long) {
        // WorkManager minimum interval is 15 minutes on Android. For shorter
        // intervals we use a chained one-time work that re-enqueues itself.
        // For intervals ≥ 15 minutes we use the efficient periodic API.

        val fifteenMin = TimeUnit.MINUTES.toSeconds(15)

        if (intervalSeconds >= fifteenMin) {
            // Preferred: use PeriodicWorkRequest (most battery efficient)
            val request = PeriodicWorkRequestBuilder<WallpaperWorker>(
                intervalSeconds, TimeUnit.SECONDS
            )
                .setConstraints(
                    Constraints.Builder()
                        .setRequiresBatteryNotLow(false)
                        .build()
                )
                .addTag(WORK_NAME)
                .build()

            WorkManager.getInstance(context).enqueueUniquePeriodicWork(
                WORK_NAME,
                ExistingPeriodicWorkPolicy.UPDATE,
                request
            )
            Log.d(TAG, "Periodic work scheduled: every ${intervalSeconds}s")
        } else {
            // Fallback for short intervals (< 15 min):
            // Schedule a one-shot delayed task; WallpaperWorker re-enqueues itself.
            scheduleOneShot(context, intervalSeconds)
            Log.d(TAG, "One-shot work scheduled: in ${intervalSeconds}s")
        }
    }

    /** Schedules a single delayed one-time work request */
    fun scheduleOneShot(context: Context, delaySeconds: Long) {
        val request = OneTimeWorkRequestBuilder<WallpaperWorker>()
            .setInitialDelay(delaySeconds, TimeUnit.SECONDS)
            .addTag(WORK_NAME)
            .build()

        WorkManager.getInstance(context).enqueueUniqueWork(
            WORK_NAME,
            ExistingWorkPolicy.REPLACE,
            request
        )
    }

    private fun cancelWork(context: Context) {
        WorkManager.getInstance(context).cancelUniqueWork(WORK_NAME)
        WorkManager.getInstance(context).cancelAllWorkByTag(WORK_NAME)
        Log.d(TAG, "Wallpaper work cancelled")
    }

    // ── Battery optimization ───────────────────────────────────────────────

    private fun requestBatteryExemption() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            try {
                val intent = Intent(
                    Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS
                ).apply {
                    data = Uri.parse("package:${activity.packageName}")
                }
                activity.startActivity(intent)
            } catch (e: Exception) {
                // Fallback: open general battery settings
                activity.startActivity(
                    Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                )
            }
        }
    }
}
