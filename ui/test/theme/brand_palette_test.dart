import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ui/theme/app_theme.dart';
import 'package:ui/theme/omni_theme_palette.dart';

/// WCAG 2.1 contrast ratio between two opaque colours.
double contrast(Color a, Color b) {
  final luminanceA = a.computeLuminance();
  final luminanceB = b.computeLuminance();
  final lighter = math.max(luminanceA, luminanceB);
  final darker = math.min(luminanceA, luminanceB);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  for (final entry in <String, OmniThemePalette>{
    'light': OmniThemePalette.light,
    'dark': OmniThemePalette.dark,
  }.entries) {
    final name = entry.key;
    final palette = entry.value;

    test('$name palette keeps body text readable on page and surface', () {
      expect(contrast(palette.textPrimary, palette.pageBackground), greaterThan(7));
      expect(contrast(palette.textPrimary, palette.surfacePrimary), greaterThan(7));
      expect(contrast(palette.textSecondary, palette.pageBackground), greaterThan(4.5));
      expect(contrast(palette.textTertiary, palette.pageBackground), greaterThan(4.5));
    });

    test('$name palette keeps semantic accents readable', () {
      for (final accent in [
        palette.brandPrimary,
        palette.brandAccent,
        palette.success,
        palette.warning,
        palette.danger,
        palette.info,
      ]) {
        expect(
          contrast(accent, palette.pageBackground),
          greaterThan(4.5),
          reason: 'accent $accent on page background',
        );
      }
    });

    test('$name palette exposes the full brand surface set', () {
      expect(palette.brandGradientStart, isNot(palette.brandGradientEnd));
      expect(palette.brandGradient.colors, hasLength(2));
      expect(palette.glassFill.a, greaterThan(0));
      expect(palette.glassBorder.a, greaterThan(0));
    });
  }

  test('theme extension is wired into both ThemeData objects', () {
    expect(
      AppTheme.lightTheme.extension<OmniThemePalette>(),
      isNotNull,
    );
    expect(AppTheme.darkTheme.extension<OmniThemePalette>(), isNotNull);
    expect(AppTheme.lightTheme.colorScheme.error, OmniThemePalette.light.danger);
    expect(AppTheme.darkTheme.scaffoldBackgroundColor, OmniThemePalette.dark.pageBackground);
  });

  test('palette lerp interpolates the new brand fields', () {
    final middle = OmniThemePalette.light.lerp(OmniThemePalette.dark, 0.5);
    expect(middle.brandAccent, isNot(OmniThemePalette.light.brandAccent));
    expect(middle.brandGradientEnd, isNot(OmniThemePalette.light.brandGradientEnd));
    expect(middle.glassFill, isNot(OmniThemePalette.light.glassFill));
  });
}
