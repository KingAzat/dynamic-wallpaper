# 📱 Dynamic Wallpaper — Flutter Android App

A production-ready Flutter app that automatically changes your Android wallpaper from custom photo albums.

---

## 🏗 Architecture Overview

```
┌─────────────────────────────────────────────────────────┐
│                    Flutter (Dart)                       │
│  UI → Provider → StorageService → MethodChannel        │
└─────────────────────────────────┬───────────────────────┘
                                  │ MethodChannel
┌─────────────────────────────────▼───────────────────────┐
│              Android Native (Kotlin)                    │
│  WallpaperPlugin → WorkManager → WallpaperWorker       │
│  BootReceiver (re-registers on reboot)                  │
│  WallpaperManager.setBitmap() (Android API)             │
└─────────────────────────────────────────────────────────┘
```

### Key Technical Decisions

| Choice | Why |
|---|---|
| **WallpaperManager** over Live Wallpaper | Battery-efficient, no rendering loop, standard API, works for static images |
| **WorkManager** over AlarmManager | Doze-mode aware, Jetpack-recommended, survives reboots, battery-optimized |
| **SharedPreferences** | Accessible from both Dart (via plugin) and Kotlin (native) — no IPC needed |
| **Native Kotlin Worker** | Runs when app is fully killed — no Dart/Flutter background isolate complexity |
| **Provider** | Lightweight, well-tested, simple for this scale |

---

## 📁 Project Structure

```
dynamic_wallpaper/
├── pubspec.yaml
├── lib/
│   ├── main.dart                          # Entry point + navigation
│   ├── models/
│   │   ├── album.dart                     # Album data model + JSON
│   │   └── app_settings.dart              # Global app settings
│   ├── services/
│   │   ├── storage_service.dart           # SharedPreferences persistence
│   │   └── wallpaper_service.dart         # MethodChannel bridge
│   ├── providers/
│   │   └── album_provider.dart            # State management (ChangeNotifier)
│   └── ui/
│       ├── theme/app_theme.dart           # Dark Material 3 theme
│       ├── screens/
│       │   ├── library_screen.dart        # Albums overview (screen 3)
│       │   ├── album_detail_screen.dart   # Album detail + photo grid (screen 1)
│       │   ├── scheduler_screen.dart      # Timeline scheduler (screen 2)
│       │   └── settings_screen.dart       # App settings
│       └── widgets/
│           ├── image_thumbnail_widget.dart
│           └── interval_selector_widget.dart
└── android/
    ├── build.gradle
    ├── settings.gradle
    ├── gradle.properties
    └── app/
        ├── build.gradle
        ├── proguard-rules.pro
        └── src/main/
            ├── AndroidManifest.xml        # Permissions + receivers
            ├── res/values/styles.xml
            └── kotlin/com/wallpaperchanger/app/
                ├── MainActivity.kt         # Flutter activity
                ├── WallpaperPlugin.kt      # MethodChannel handler
                ├── WallpaperWorker.kt      # Background WorkManager worker
                └── BootReceiver.kt         # Boot persistence receiver
```

---

## 🚀 Build Instructions

### Prerequisites

1. **Flutter SDK** (≥ 3.1.0): https://docs.flutter.dev/get-started/install
2. **Android SDK** with API 26+ tools
3. **Java 17** (for Gradle 8)
4. **Android NDK** (auto-installed with Flutter)

### Step 1: Verify Flutter setup
```bash
flutter doctor
# All checkmarks needed: Flutter, Android toolchain, Android Studio/cmdline-tools
```

### Step 2: Install dependencies
```bash
cd dynamic_wallpaper
flutter pub get
```

### Step 3: Connect Android device or start emulator
```bash
# List available devices
flutter devices

# Or start an emulator
flutter emulators --launch <emulator_id>
```

### Step 4: Run in debug mode
```bash
flutter run
```

### Step 5: Build release APK
```bash
flutter build apk --release

# Output location:
# build/app/outputs/flutter-apk/app-release.apk
```

### Step 6 (Optional): Build App Bundle for Play Store
```bash
flutter build appbundle --release
# Output: build/app/outputs/bundle/release/app-release.aab
```

### Step 7: Install directly on device
```bash
flutter install
# or
adb install build/app/outputs/flutter-apk/app-release.apk
```

---

## ⚙️ First-Run Setup

1. **Grant Photo Permission** — the app will request it when you first add photos
2. **Grant Battery Optimization Exemption** — go to Settings → Battery Optimization, tap the button, and select "Don't optimize" for this app. This ensures wallpapers change even in Doze mode.
3. **Create an Album** — tap the + button on the Library screen
4. **Add Photos** — tap "Add Photo" in the album detail screen
5. **Activate** — tap "Activate This Album" — wallpaper changes immediately!

---

## 🔋 Background Operation

The app uses Android **WorkManager** + a **BOOT_COMPLETED** receiver to keep running after:
- App is swiped away from recents
- Device is restarted
- App is updated

> **Note:** On some OEM Android skins (MIUI, One UI, ColorOS), aggressive battery management may still kill background work. The app includes a "Request Battery Exemption" setting to mitigate this.

---

## 🎨 Features

- ✅ Unlimited albums with unlimited photos
- ✅ Sequential or shuffle playback
- ✅ Interval from 30 seconds to 24 hours
- ✅ Apply to Home screen, Lock screen, or both
- ✅ Dim mode for night-friendly wallpapers
- ✅ Smart center-crop to fit any screen resolution
- ✅ Memory-optimized image loading (no OOM crashes)
- ✅ Persists through reboots
- ✅ Battery-efficient (WorkManager + Doze-aware)
- ✅ Material 3 dark UI matching cyberpunk mockup

---

## 🐛 Troubleshooting

| Issue | Solution |
|---|---|
| Wallpaper doesn't change in background | Grant battery optimization exemption in Settings |
| Photos don't appear | Grant "Photos and media" permission in Android Settings → Apps |
| WorkManager interval less than 15 min not working | On Android 8+, WorkManager enforces 15-min minimum for periodic work. Intervals < 15 min use one-shot chaining which may be delayed by the OS |
| Build fails with Gradle errors | Run `flutter clean && flutter pub get` then rebuild |
| `minSdkVersion` error | Ensure compileSdkVersion ≥ 34 in your Flutter SDK's local.properties |
