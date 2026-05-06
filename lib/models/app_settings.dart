// models/app_settings.dart
// Global application settings separate from album-specific settings.

import 'dart:convert';

class AppSettings {
  /// Whether the wallpaper automation is globally paused.
  bool automationPaused;

  /// ID of the currently active album (null = no active album).
  String? activeAlbumId;

  /// The timestamp of the last wallpaper change.
  DateTime? lastChangedAt;

  AppSettings({
    this.automationPaused = false,
    this.activeAlbumId,
    this.lastChangedAt,
  });

  Map<String, dynamic> toJson() => {
        'automationPaused': automationPaused,
        'activeAlbumId': activeAlbumId,
        'lastChangedAt': lastChangedAt?.toIso8601String(),
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) => AppSettings(
        automationPaused: json['automationPaused'] as bool? ?? false,
        activeAlbumId: json['activeAlbumId'] as String?,
        lastChangedAt: json['lastChangedAt'] != null
            ? DateTime.tryParse(json['lastChangedAt'] as String)
            : null,
      );

  AppSettings copyWith({
    bool? automationPaused,
    String? activeAlbumId,
    bool clearActiveAlbum = false,
    DateTime? lastChangedAt,
  }) =>
      AppSettings(
        automationPaused: automationPaused ?? this.automationPaused,
        activeAlbumId:
            clearActiveAlbum ? null : (activeAlbumId ?? this.activeAlbumId),
        lastChangedAt: lastChangedAt ?? this.lastChangedAt,
      );
}

String settingsToJson(AppSettings s) => jsonEncode(s.toJson());
AppSettings settingsFromJson(String source) =>
    AppSettings.fromJson(jsonDecode(source) as Map<String, dynamic>);
