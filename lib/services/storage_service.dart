// services/storage_service.dart
// Central persistence layer. All reads/writes go through this class.
// Uses SharedPreferences for reliability and cross-layer access (Dart + Kotlin).

import 'package:shared_preferences/shared_preferences.dart';

import '../models/album.dart';
import '../models/app_settings.dart';
import '../models/schedule_rule.dart';

class _Keys {
  static const albums = 'dw_albums';
  static const settings = 'dw_settings';
  static const scheduleRules = 'dw_schedule_rules';
  static const activeAlbumId = 'dw_active_album_id';
  static const activeImagePaths = 'dw_active_image_paths';
  static const currentIndex = 'dw_current_index';
  static const intervalSeconds = 'dw_interval_seconds';
  static const shuffleEnabled = 'dw_shuffle_enabled';
  static const dimEnabled = 'dw_dim_enabled';
  static const wallpaperTarget = 'dw_wallpaper_target';
  static const automationPaused = 'dw_automation_paused';
}

class StorageService {
  StorageService._();
  static final StorageService instance = StorageService._();
  late SharedPreferences _prefs;

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  List<Album> loadAlbums() {
    final raw = _prefs.getString(_Keys.albums);
    if (raw == null || raw.isEmpty) return [];
    try { return albumsFromJson(raw); } catch (_) { return []; }
  }

  Future<void> saveAlbums(List<Album> albums) async {
    await _prefs.setString(_Keys.albums, albumsToJson(albums));
  }

  List<ScheduleRule> loadScheduleRules() {
    final raw = _prefs.getString(_Keys.scheduleRules);
    if (raw == null || raw.isEmpty) return [];
    try { return scheduleRulesFromJson(raw); } catch (_) { return []; }
  }

  Future<void> saveScheduleRules(List<ScheduleRule> rules) async {
    await _prefs.setString(_Keys.scheduleRules, scheduleRulesToJson(rules));
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(_Keys.settings);
    if (raw == null || raw.isEmpty) return AppSettings();
    try { return settingsFromJson(raw); } catch (_) { return AppSettings(); }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _prefs.setString(_Keys.settings, settingsToJson(settings));
  }

  Future<void> syncActiveAlbumToNative(Album? album) async {
    if (album == null) {
      await _prefs.remove(_Keys.activeAlbumId);
      await _prefs.remove(_Keys.activeImagePaths);
      await _prefs.setInt(_Keys.currentIndex, 0);
      await _prefs.setInt(_Keys.intervalSeconds, 3600);
      await _prefs.setBool(_Keys.shuffleEnabled, false);
      await _prefs.setBool(_Keys.dimEnabled, false);
      await _prefs.setString(_Keys.wallpaperTarget, 'both');
    } else {
      await _prefs.setString(_Keys.activeAlbumId, album.id);
      await _prefs.setString(_Keys.activeImagePaths, album.imagePaths.join('|'));
      await _prefs.setInt(_Keys.currentIndex, album.currentIndex);
      await _prefs.setInt(_Keys.intervalSeconds, album.intervalSeconds);
      await _prefs.setBool(_Keys.shuffleEnabled, album.shuffleEnabled);
      await _prefs.setBool(_Keys.dimEnabled, album.dimEnabled);
      await _prefs.setString(_Keys.wallpaperTarget, album.target.name);
    }
  }

  Future<void> saveCurrentIndex(int index) async {
    await _prefs.setInt(_Keys.currentIndex, index);
  }

  int loadCurrentIndex() => _prefs.getInt(_Keys.currentIndex) ?? 0;

  Future<void> saveAutomationPaused(bool paused) async {
    await _prefs.setBool(_Keys.automationPaused, paused);
  }
}
