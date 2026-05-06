// services/wallpaper_service.dart
//
// WHY WallpaperManager OVER Live Wallpaper Service?
// ─────────────────────────────────────────────────
// Live Wallpaper requires a separate .apk / service declaration and is complex
// to package inside a Flutter app. It also consumes significantly more battery
// because it runs an OpenGL surface continuously.
//
// WallpaperManager.getInstance().setBitmap() (or setStream()) is the
// standard, battery-efficient, officially supported API for setting a static
// wallpaper image on Android. It works on API 26+ without extra permissions
// (SET_WALLPAPER is a normal permission, automatically granted).
//
// For the periodic trigger we use Android WorkManager (see WallpaperWorker.kt)
// which is Doze-mode aware and survives device restarts without a persistent
// foreground notification on API 26+.

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../models/album.dart';

class WallpaperService {
  WallpaperService._();
  static final WallpaperService instance = WallpaperService._();

  /// MethodChannel declared in WallpaperPlugin.kt
  static const _channel = MethodChannel('com.wallpaperchanger.app/wallpaper');

  /// Immediately apply [imagePath] as wallpaper.
  /// [target]: "home" | "lock" | "both"
  Future<bool> setWallpaper({
    required String imagePath,
    required WallpaperTarget target,
    bool dim = false,
  }) async {
    if (kIsWeb) return true; // Mock success on web
    try {
      final result = await _channel.invokeMethod<bool>('setWallpaper', {
        'imagePath': imagePath,
        'target': target.name,
        'dim': dim,
      });
      return result ?? false;
    } on PlatformException catch (e) {
      // Log the error; don't crash the app
      print('[WallpaperService] setWallpaper error: ${e.message}');
      return false;
    }
  }

  /// Ask the native side to schedule WorkManager for the active album.
  Future<void> scheduleWork({
    required int intervalSeconds,
    required bool enabled,
  }) async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('scheduleWork', {
        'intervalSeconds': intervalSeconds,
        'enabled': enabled,
      });
    } on PlatformException catch (e) {
      print('[WallpaperService] scheduleWork error: ${e.message}');
    }
  }

  /// Cancel all scheduled wallpaper work.
  Future<void> cancelWork() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('cancelWork');
    } on PlatformException catch (e) {
      print('[WallpaperService] cancelWork error: ${e.message}');
    }
  }

  /// Request the native layer to check & request battery optimization exemption.
  Future<void> requestBatteryOptimizationExemption() async {
    if (kIsWeb) return;
    try {
      await _channel.invokeMethod('requestBatteryExemption');
    } catch (_) {}
  }
}
