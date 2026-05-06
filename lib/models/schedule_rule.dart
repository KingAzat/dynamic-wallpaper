// models/schedule_rule.dart
// Represents a single time-based rule in the wallpaper scheduler.
// Each rule maps a time window to an album, with a repeat pattern.

import 'dart:convert';

/// How often the rule repeats
enum RepeatType {
  daily,
  weekdays, // Mon–Fri
  weekends, // Sat–Sun
  custom, // specific days
}

class ScheduleRule {
  final String id;
  String name; // e.g. "Morning Routine"
  String albumId; // linked album
  String albumName; // denormalized for display
  int startHour; // 0–23
  int startMinute; // 0–59
  int endHour;
  int endMinute;
  RepeatType repeat;
  List<int> customDays; // 1=Mon…7=Sun (used when repeat=custom)
  bool enabled;
  String? coverImagePath; // first image of album for thumbnail

  ScheduleRule({
    required this.id,
    required this.name,
    required this.albumId,
    required this.albumName,
    required this.startHour,
    required this.startMinute,
    required this.endHour,
    required this.endMinute,
    this.repeat = RepeatType.daily,
    this.customDays = const [],
    this.enabled = true,
    this.coverImagePath,
  });

  // ── Helpers ───────────────────────────────────────────────────────────────

  String get startLabel {
    final m = startMinute.toString().padLeft(2, '0');
    final ampm = startHour < 12 ? 'AM' : 'PM';
    final hour =
        startHour == 0 ? 12 : (startHour > 12 ? startHour - 12 : startHour);
    return '${hour.toString().padLeft(2, '0')}:$m $ampm';
  }

  String get endLabel {
    final ampm = endHour < 12 ? 'AM' : 'PM';
    final hour = endHour == 0 ? 12 : (endHour > 12 ? endHour - 12 : endHour);
    return '${hour.toString().padLeft(2, '0')}:${endMinute.toString().padLeft(2, '0')} $ampm';
  }

  String get repeatLabel {
    switch (repeat) {
      case RepeatType.daily:
        return 'Daily';
      case RepeatType.weekdays:
        return 'Weekdays';
      case RepeatType.weekends:
        return 'Weekends';
      case RepeatType.custom:
        const names = ['Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa', 'Su'];
        return customDays.map((d) => names[d - 1]).join(', ');
    }
  }

  /// Returns true if this rule is currently active (now falls within its window)
  bool get isActiveNow {
    final now = DateTime.now();
    final currentMinutes = now.hour * 60 + now.minute;
    final startMinutes = startHour * 60 + startMinute;
    final endMinutes = endHour * 60 + endMinute;

    // Handle overnight rules (e.g. 22:00 → 08:00)
    if (endMinutes < startMinutes) {
      return currentMinutes >= startMinutes || currentMinutes < endMinutes;
    }
    return currentMinutes >= startMinutes && currentMinutes < endMinutes;
  }

  // ── Serialization ─────────────────────────────────────────────────────────

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'albumId': albumId,
        'albumName': albumName,
        'startHour': startHour,
        'startMinute': startMinute,
        'endHour': endHour,
        'endMinute': endMinute,
        'repeat': repeat.name,
        'customDays': customDays,
        'enabled': enabled,
        'coverImagePath': coverImagePath,
      };

  factory ScheduleRule.fromJson(Map<String, dynamic> json) => ScheduleRule(
        id: json['id'] as String,
        name: json['name'] as String,
        albumId: json['albumId'] as String,
        albumName: json['albumName'] as String? ?? '',
        startHour: json['startHour'] as int? ?? 8,
        startMinute: json['startMinute'] as int? ?? 0,
        endHour: json['endHour'] as int? ?? 18,
        endMinute: json['endMinute'] as int? ?? 0,
        repeat: RepeatType.values.firstWhere(
          (e) => e.name == json['repeat'],
          orElse: () => RepeatType.daily,
        ),
        customDays: List<int>.from(json['customDays'] ?? []),
        enabled: json['enabled'] as bool? ?? true,
        coverImagePath: json['coverImagePath'] as String?,
      );

  ScheduleRule copyWith({
    String? name,
    String? albumId,
    String? albumName,
    int? startHour,
    int? startMinute,
    int? endHour,
    int? endMinute,
    RepeatType? repeat,
    List<int>? customDays,
    bool? enabled,
    String? coverImagePath,
  }) =>
      ScheduleRule(
        id: id,
        name: name ?? this.name,
        albumId: albumId ?? this.albumId,
        albumName: albumName ?? this.albumName,
        startHour: startHour ?? this.startHour,
        startMinute: startMinute ?? this.startMinute,
        endHour: endHour ?? this.endHour,
        endMinute: endMinute ?? this.endMinute,
        repeat: repeat ?? this.repeat,
        customDays: customDays ?? List.from(this.customDays),
        enabled: enabled ?? this.enabled,
        coverImagePath: coverImagePath ?? this.coverImagePath,
      );
}

String scheduleRulesToJson(List<ScheduleRule> rules) =>
    jsonEncode(rules.map((r) => r.toJson()).toList());

List<ScheduleRule> scheduleRulesFromJson(String source) {
  final list = jsonDecode(source) as List<dynamic>;
  return list
      .map((e) => ScheduleRule.fromJson(e as Map<String, dynamic>))
      .toList();
}
