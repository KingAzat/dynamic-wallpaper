// models/album.dart
// Represents a wallpaper album containing a list of local image paths.

import 'dart:convert';

/// Defines which screen(s) to apply the wallpaper to.
enum WallpaperTarget {
  home,
  lock,
  both,
}

/// An album holds an ordered list of local image file paths and its settings.
class Album {
  final String id;
  String name;
  List<String> imagePaths; // absolute paths on device storage
  bool isActive; // whether this album drives the wallpaper changer
  bool shuffleEnabled;
  bool dimEnabled;
  int intervalSeconds; // change interval in seconds (30s – 86400s)
  WallpaperTarget target;
  int currentIndex; // tracks which image was last applied
  DateTime createdAt;
  DateTime updatedAt;

  Album({
    required this.id,
    required this.name,
    this.imagePaths = const [],
    this.isActive = false,
    this.shuffleEnabled = false,
    this.dimEnabled = false,
    this.intervalSeconds = 3600, // default: 1 hour
    this.target = WallpaperTarget.both,
    this.currentIndex = 0,
    DateTime? createdAt,
    DateTime? updatedAt,
  })  : createdAt = createdAt ?? DateTime.now(),
        updatedAt = updatedAt ?? DateTime.now();

  /// Returns the path of the next image to display.
  /// Handles shuffle and wraps around the list.
  String? nextImagePath() {
    if (imagePaths.isEmpty) return null;
    if (shuffleEnabled) {
      // Simple pseudo-random: use current time millis mod length
      final idx = DateTime.now().millisecondsSinceEpoch % imagePaths.length;
      return imagePaths[idx];
    }
    final path = imagePaths[currentIndex % imagePaths.length];
    return path;
  }

  /// Advances the index for sequential mode.
  void advance() {
    if (imagePaths.isEmpty) return;
    currentIndex = (currentIndex + 1) % imagePaths.length;
    updatedAt = DateTime.now();
  }

  // ── Serialization ────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'imagePaths': imagePaths,
        'isActive': isActive,
        'shuffleEnabled': shuffleEnabled,
        'dimEnabled': dimEnabled,
        'intervalSeconds': intervalSeconds,
        'target': target.name,
        'currentIndex': currentIndex,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
      };

  factory Album.fromJson(Map<String, dynamic> json) => Album(
        id: json['id'] as String,
        name: json['name'] as String,
        imagePaths: List<String>.from(json['imagePaths'] ?? []),
        isActive: json['isActive'] as bool? ?? false,
        shuffleEnabled: json['shuffleEnabled'] as bool? ?? false,
        dimEnabled: json['dimEnabled'] as bool? ?? false,
        intervalSeconds: json['intervalSeconds'] as int? ?? 3600,
        target: WallpaperTarget.values.firstWhere(
          (e) => e.name == json['target'],
          orElse: () => WallpaperTarget.both,
        ),
        currentIndex: json['currentIndex'] as int? ?? 0,
        createdAt: DateTime.tryParse(json['createdAt'] ?? '') ?? DateTime.now(),
        updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
      );

  /// Deep-copy helper used when updating state in Provider.
  Album copyWith({
    String? name,
    List<String>? imagePaths,
    bool? isActive,
    bool? shuffleEnabled,
    bool? dimEnabled,
    int? intervalSeconds,
    WallpaperTarget? target,
    int? currentIndex,
  }) =>
      Album(
        id: id,
        name: name ?? this.name,
        imagePaths: imagePaths ?? List.from(this.imagePaths),
        isActive: isActive ?? this.isActive,
        shuffleEnabled: shuffleEnabled ?? this.shuffleEnabled,
        dimEnabled: dimEnabled ?? this.dimEnabled,
        intervalSeconds: intervalSeconds ?? this.intervalSeconds,
        target: target ?? this.target,
        currentIndex: currentIndex ?? this.currentIndex,
        createdAt: createdAt,
        updatedAt: DateTime.now(),
      );
}

/// Encodes a list of albums to a JSON string for SharedPreferences.
String albumsToJson(List<Album> albums) =>
    jsonEncode(albums.map((a) => a.toJson()).toList());

/// Decodes a JSON string back to a list of albums.
List<Album> albumsFromJson(String source) {
  final list = jsonDecode(source) as List<dynamic>;
  return list.map((e) => Album.fromJson(e as Map<String, dynamic>)).toList();
}
