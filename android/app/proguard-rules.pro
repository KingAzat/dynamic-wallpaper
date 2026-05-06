# proguard-rules.pro
# Keep WorkManager Worker classes — required so WorkManager can instantiate them
# via reflection after minification.
-keep class com.wallpaperchanger.app.WallpaperWorker { *; }
-keep class com.wallpaperchanger.app.BootReceiver { *; }
-keep class com.wallpaperchanger.app.WallpaperPlugin { *; }

# WorkManager internal rules
-keep class androidx.work.** { *; }
-dontwarn androidx.work.**

# Flutter
-keep class io.flutter.** { *; }
-dontwarn io.flutter.**

# Kotlin
-keep class kotlin.** { *; }
-dontwarn kotlin.**
