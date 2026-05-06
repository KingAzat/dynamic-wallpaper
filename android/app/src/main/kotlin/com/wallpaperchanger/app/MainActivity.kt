// MainActivity.kt
// Standard Flutter activity. Registers our custom WallpaperPlugin channel.

package com.wallpaperchanger.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Register the MethodChannel plugin that handles:
        // · setWallpaper  — immediately apply a wallpaper image
        // · scheduleWork  — register/update the WorkManager periodic job
        // · cancelWork    — cancel the periodic job
        // · requestBatteryExemption — open battery optimization settings
        WallpaperPlugin.register(this, flutterEngine)
    }
}
