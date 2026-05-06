// providers/album_provider.dart
// Manages albums, schedule rules, and app settings.

import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

import '../models/album.dart';
import '../models/app_settings.dart';
import '../models/schedule_rule.dart';
import '../services/storage_service.dart';
import '../services/wallpaper_service.dart';

const _uuid = Uuid();

class AlbumProvider extends ChangeNotifier {
  final StorageService _storage;
  final WallpaperService _wallpaper;

  AlbumProvider({
    StorageService? storageService,
    WallpaperService? wallpaperService,
  })  : _storage = storageService ?? StorageService.instance,
        _wallpaper = wallpaperService ?? WallpaperService.instance;

  List<Album> _albums = [];
  List<ScheduleRule> _rules = [];
  AppSettings _settings = AppSettings();
  bool _loading = true;

  List<Album> get albums => List.unmodifiable(_albums);
  List<ScheduleRule> get scheduleRules => List.unmodifiable(_rules);
  AppSettings get settings => _settings;
  bool get loading => _loading;

  Album? get activeAlbum {
    if (_settings.activeAlbumId == null) return null;
    try {
      return _albums.firstWhere((a) => a.id == _settings.activeAlbumId);
    } catch (_) {
      return null;
    }
  }

  int get totalPhotos => _albums.fold(0, (s, a) => s + a.imagePaths.length);
  int get enabledRulesCount => _rules.where((r) => r.enabled).length;

  // ── Init ──────────────────────────────────────────────────────────────────

  Future<void> load() async {
    _albums = _storage.loadAlbums();
    _rules = _storage.loadScheduleRules();
    _settings = _storage.loadSettings();
    _loading = false;
    notifyListeners();
  }

  // ── Album CRUD ────────────────────────────────────────────────────────────

  Future<Album> createAlbum(String name) async {
    final album = Album(id: _uuid.v4(), name: name);
    _albums.add(album);
    await _persistAlbums();
    notifyListeners();
    return album;
  }

  Future<void> renameAlbum(String albumId, String newName) async {
    final idx = _indexOf(albumId);
    if (idx < 0) return;
    _albums[idx] = _albums[idx].copyWith(name: newName);
    await _persistAlbums();
    notifyListeners();
  }

  Future<void> deleteAlbum(String albumId) async {
    final wasActive = _settings.activeAlbumId == albumId;
    _albums.removeWhere((a) => a.id == albumId);
    _rules.removeWhere((r) => r.albumId == albumId);
    if (wasActive) {
      _settings = _settings.copyWith(clearActiveAlbum: true);
      await _wallpaper.cancelWork();
      await _storage.syncActiveAlbumToNative(null);
    }
    await _persistAll();
    notifyListeners();

    // Delete physical files
    try {
      final appDir = await getApplicationDocumentsDirectory();
      final albumDir = Directory('${appDir.path}/albums/$albumId');
      if (await albumDir.exists()) {
        await albumDir.delete(recursive: true);
      }
    } catch (e) {
      debugPrint('Error deleting album directory: $e');
    }
  }

  // ── Images ────────────────────────────────────────────────────────────────

  Future<void> addImagesToAlbum(String albumId, List<String> paths) async {
    final idx = _indexOf(albumId);
    if (idx < 0) return;

    final appDir = await getApplicationDocumentsDirectory();
    final albumDir = Directory('${appDir.path}/albums/$albumId');
    if (!await albumDir.exists()) {
      await albumDir.create(recursive: true);
    }

    final album = _albums[idx];
    final List<String> newLocalPaths = [];

    for (final originalPath in paths) {
      final file = File(originalPath);
      if (await file.exists()) {
        final ext = p.extension(originalPath);
        final fileName = '${_uuid.v4()}$ext';
        final localPath = '${albumDir.path}/$fileName';
        await file.copy(localPath);
        newLocalPaths.add(localPath);
      }
    }

    // Combine existing paths with newly copied ones
    final newPaths = [...album.imagePaths, ...newLocalPaths];
    _albums[idx] = album.copyWith(imagePaths: newPaths);
    await _persistAlbums();
    if (_settings.activeAlbumId == albumId) {
      await _storage.syncActiveAlbumToNative(_albums[idx]);
    }
    notifyListeners();
  }

  Future<void> removeImageFromAlbum(String albumId, String path) async {
    final idx = _indexOf(albumId);
    if (idx < 0) return;
    final newPaths = _albums[idx].imagePaths.where((p) => p != path).toList();
    _albums[idx] = _albums[idx].copyWith(imagePaths: newPaths);
    await _persistAlbums();
    if (_settings.activeAlbumId == albumId) {
      await _storage.syncActiveAlbumToNative(_albums[idx]);
    }
    notifyListeners();

    // Delete physical file
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (e) {
      debugPrint('Error deleting image: $e');
    }
  }

  // ── Album Settings ────────────────────────────────────────────────────────

  Future<void> updateAlbumSettings(
    String albumId, {
    bool? shuffle,
    bool? dim,
    int? intervalSeconds,
    WallpaperTarget? target,
  }) async {
    final idx = _indexOf(albumId);
    if (idx < 0) return;
    _albums[idx] = _albums[idx].copyWith(
      shuffleEnabled: shuffle,
      dimEnabled: dim,
      intervalSeconds: intervalSeconds,
      target: target,
    );
    await _persistAlbums();
    if (_settings.activeAlbumId == albumId) {
      await _storage.syncActiveAlbumToNative(_albums[idx]);
      await _wallpaper.scheduleWork(
        intervalSeconds: _albums[idx].intervalSeconds,
        enabled: !_settings.automationPaused,
      );
    }
    notifyListeners();
  }

  // ── Activation ────────────────────────────────────────────────────────────

  Future<void> activateAlbum(String albumId) async {
    _albums = _albums.map((a) => a.copyWith(isActive: false)).toList();
    final idx = _indexOf(albumId);
    if (idx < 0) return;
    _albums[idx] = _albums[idx].copyWith(isActive: true);
    _settings = _settings.copyWith(activeAlbumId: albumId);
    await _persistAll();
    await _storage.syncActiveAlbumToNative(_albums[idx]);
    final album = _albums[idx];
    final path = album.nextImagePath();
    if (path != null) {
      await _wallpaper.setWallpaper(
        imagePath: path,
        target: album.target,
        dim: album.dimEnabled,
      );
    }
    await _wallpaper.scheduleWork(
      intervalSeconds: album.intervalSeconds,
      enabled: !_settings.automationPaused,
    );
    notifyListeners();
  }

  Future<void> deactivateAlbum() async {
    _albums = _albums.map((a) => a.copyWith(isActive: false)).toList();
    _settings = _settings.copyWith(clearActiveAlbum: true);
    await _wallpaper.cancelWork();
    await _storage.syncActiveAlbumToNative(null);
    await _persistAll();
    notifyListeners();
  }

  // ── Automation ────────────────────────────────────────────────────────────

  Future<void> setAutomationPaused(bool paused) async {
    _settings = _settings.copyWith(automationPaused: paused);
    await _storage.saveSettings(_settings);
    await _storage.saveAutomationPaused(paused);
    final album = activeAlbum;
    if (album != null) {
      if (paused) {
        await _wallpaper.cancelWork();
      } else {
        await _wallpaper.scheduleWork(
          intervalSeconds: album.intervalSeconds,
          enabled: true,
        );
      }
    }
    notifyListeners();
  }

  // ── Schedule Rules ────────────────────────────────────────────────────────

  Future<ScheduleRule> addScheduleRule({
    required String name,
    required String albumId,
    required int startHour,
    required int startMinute,
    required int endHour,
    required int endMinute,
    RepeatType repeat = RepeatType.daily,
  }) async {
    final album = _albums.firstWhere((a) => a.id == albumId);
    final rule = ScheduleRule(
      id: _uuid.v4(),
      name: name,
      albumId: albumId,
      albumName: album.name,
      startHour: startHour,
      startMinute: startMinute,
      endHour: endHour,
      endMinute: endMinute,
      repeat: repeat,
      coverImagePath:
          album.imagePaths.isNotEmpty ? album.imagePaths.first : null,
    );
    _rules.add(rule);
    // Sort by start time
    _rules.sort(
      (a, b) => (a.startHour * 60 + a.startMinute).compareTo(
        b.startHour * 60 + b.startMinute,
      ),
    );
    await _storage.saveScheduleRules(_rules);
    notifyListeners();
    return rule;
  }

  Future<void> toggleScheduleRule(String ruleId) async {
    final idx = _rules.indexWhere((r) => r.id == ruleId);
    if (idx < 0) return;
    _rules[idx] = _rules[idx].copyWith(enabled: !_rules[idx].enabled);
    await _storage.saveScheduleRules(_rules);
    notifyListeners();
  }

  Future<void> deleteScheduleRule(String ruleId) async {
    _rules.removeWhere((r) => r.id == ruleId);
    await _storage.saveScheduleRules(_rules);
    notifyListeners();
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  int _indexOf(String albumId) => _albums.indexWhere((a) => a.id == albumId);

  Future<void> _persistAlbums() async => _storage.saveAlbums(_albums);
  Future<void> _persistAll() async {
    await _storage.saveAlbums(_albums);
    await _storage.saveSettings(_settings);
  }
}
