import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dynamic_wallpaper/ui/theme/app_theme.dart';

void main() {
  test('AppTheme defines core colors correctly', () {
    expect(AppTheme.primary, isA<Color>());
    expect(AppTheme.secondary, isA<Color>());
    expect(AppTheme.accent, isA<Color>());
    expect(AppTheme.background, isA<Color>());
    expect(AppTheme.surface, isA<Color>());
  });

  test('AppTheme.dark produces a valid dark theme', () {
    final theme = AppTheme.dark;
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, AppTheme.primary);
    expect(theme.scaffoldBackgroundColor, AppTheme.background);
  });

  test('glassDecoration returns a valid BoxDecoration', () {
    final decoration = AppTheme.glassDecoration();
    expect(decoration.borderRadius, isA<BorderRadius>());
    expect(decoration.border, isA<Border>());
    expect(decoration.color, isNotNull);
  });

  test('Gradients are defined', () {
    expect(AppTheme.primaryGradient, isA<LinearGradient>());
    expect(AppTheme.surfaceGradient, isA<LinearGradient>());
  });
}
