import 'package:flutter/material.dart';

/// OmniBot design tokens.
///
/// Every color is sampled from the approved O reference
/// (`docs/design/brand/omnibot-o-reference-cropped.png`) or derived from a
/// sampled value with the same hue family. See
/// `docs/redesign/03-design-system.md` for the sampling method and the
/// contrast measurements.
///
/// Sampled reference values:
/// - lavender light `#C3BCDE`, `#A69ECC`
/// - periwinkle `#8E85BB`, `#857BB5`
/// - violet `#695FA2`, deep violet `#483D82`, `#493A72`
/// - coral `#D75465`, deep coral `#C03951`, blush `#F29EA1`
/// - reference plate `#F7F5FA`
@immutable
class OmniThemePalette extends ThemeExtension<OmniThemePalette> {
  final Color pageBackground;
  final Color surfacePrimary;
  final Color surfaceSecondary;
  final Color surfaceElevated;
  final Color borderSubtle;
  final Color borderStrong;
  final Color textPrimary;
  final Color textSecondary;
  final Color textTertiary;
  final Color accentPrimary;

  /// Brand color used by logos and labels.
  final Color brandPrimary;

  /// Second brand hue (coral strand of the mark).
  final Color brandAccent;
  final Color brandSurface;
  final Color brandGradientStart;
  final Color brandGradientEnd;
  final Color segmentTrack;
  final Color segmentThumb;
  final Color overlayScrim;
  final Color previewFallback;
  final Color shadowColor;
  final Color glassFill;
  final Color glassBorder;
  final Color success;
  final Color warning;
  final Color info;
  final Color danger;

  const OmniThemePalette({
    required this.pageBackground,
    required this.surfacePrimary,
    required this.surfaceSecondary,
    required this.surfaceElevated,
    required this.borderSubtle,
    required this.borderStrong,
    required this.textPrimary,
    required this.textSecondary,
    required this.textTertiary,
    required this.accentPrimary,
    required this.brandPrimary,
    required this.brandAccent,
    required this.brandSurface,
    required this.brandGradientStart,
    required this.brandGradientEnd,
    required this.segmentTrack,
    required this.segmentThumb,
    required this.overlayScrim,
    required this.previewFallback,
    required this.shadowColor,
    required this.glassFill,
    required this.glassBorder,
    required this.success,
    required this.warning,
    required this.info,
    required this.danger,
  });

  static const OmniThemePalette light = OmniThemePalette(
    pageBackground: Color(0xFFF7F5FB),
    surfacePrimary: Color(0xFFFFFFFF),
    surfaceSecondary: Color(0xFFF1EDF8),
    surfaceElevated: Color(0xFFE8E2F4),
    borderSubtle: Color(0xFFE6DFF1),
    borderStrong: Color(0xFFCFC5E3),
    textPrimary: Color(0xFF171223),
    textSecondary: Color(0xFF5F5872),
    textTertiary: Color(0xFF6E6785),
    accentPrimary: Color(0xFF57479F),
    brandPrimary: Color(0xFF6C57C9),
    brandAccent: Color(0xFFB84055),
    brandSurface: Color(0xFFEDE7FB),
    brandGradientStart: Color(0xFF8C7AE0),
    brandGradientEnd: Color(0xFFD95F74),
    segmentTrack: Color(0xFFEFEAF8),
    segmentThumb: Color(0xFFFFFFFF),
    overlayScrim: Color(0x66000000),
    previewFallback: Color(0xFFF1EDF8),
    shadowColor: Color(0x14000000),
    glassFill: Color(0xB8FFFFFF),
    glassBorder: Color(0x66FFFFFF),
    success: Color(0xFF256B4D),
    warning: Color(0xFF8A5A00),
    info: Color(0xFF33599F),
    danger: Color(0xFFB02F44),
  );

  static const OmniThemePalette dark = OmniThemePalette(
    pageBackground: Color(0xFF141019),
    surfacePrimary: Color(0xFF1C1726),
    surfaceSecondary: Color(0xFF241E32),
    surfaceElevated: Color(0xFF2E2740),
    borderSubtle: Color(0xFF332B47),
    borderStrong: Color(0xFF4A4066),
    textPrimary: Color(0xFFF5F1FB),
    textSecondary: Color(0xFFC2B9D4),
    textTertiary: Color(0xFF9790AA),
    accentPrimary: Color(0xFFC9BDFB),
    brandPrimary: Color(0xFFB4A6F4),
    brandAccent: Color(0xFFF07C90),
    brandSurface: Color(0xFF2B2440),
    brandGradientStart: Color(0xFFA896F0),
    brandGradientEnd: Color(0xFFF07C90),
    segmentTrack: Color(0xFF241E32),
    segmentThumb: Color(0xFF3A3152),
    overlayScrim: Color(0xA6080510),
    previewFallback: Color(0xFF1C1726),
    shadowColor: Color(0x4D000000),
    glassFill: Color(0x33FFFFFF),
    glassBorder: Color(0x2EFFFFFF),
    success: Color(0xFF63D2A2),
    warning: Color(0xFFF0BE6A),
    info: Color(0xFF86A9F5),
    danger: Color(0xFFF2778B),
  );

  /// Two-stop brand gradient used for the logo halo, focus rings and the
  /// primary action of a screen. Never used as a page background.
  LinearGradient get brandGradient => LinearGradient(
    colors: [brandGradientStart, brandGradientEnd],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Very low contrast wash for hero surfaces and empty states.
  LinearGradient get brandWash => LinearGradient(
    colors: [brandSurface, surfacePrimary],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  @override
  OmniThemePalette copyWith({
    Color? pageBackground,
    Color? surfacePrimary,
    Color? surfaceSecondary,
    Color? surfaceElevated,
    Color? borderSubtle,
    Color? borderStrong,
    Color? textPrimary,
    Color? textSecondary,
    Color? textTertiary,
    Color? accentPrimary,
    Color? brandPrimary,
    Color? brandAccent,
    Color? brandSurface,
    Color? brandGradientStart,
    Color? brandGradientEnd,
    Color? segmentTrack,
    Color? segmentThumb,
    Color? overlayScrim,
    Color? previewFallback,
    Color? shadowColor,
    Color? glassFill,
    Color? glassBorder,
    Color? success,
    Color? warning,
    Color? info,
    Color? danger,
  }) {
    return OmniThemePalette(
      pageBackground: pageBackground ?? this.pageBackground,
      surfacePrimary: surfacePrimary ?? this.surfacePrimary,
      surfaceSecondary: surfaceSecondary ?? this.surfaceSecondary,
      surfaceElevated: surfaceElevated ?? this.surfaceElevated,
      borderSubtle: borderSubtle ?? this.borderSubtle,
      borderStrong: borderStrong ?? this.borderStrong,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textTertiary: textTertiary ?? this.textTertiary,
      accentPrimary: accentPrimary ?? this.accentPrimary,
      brandPrimary: brandPrimary ?? this.brandPrimary,
      brandAccent: brandAccent ?? this.brandAccent,
      brandSurface: brandSurface ?? this.brandSurface,
      brandGradientStart: brandGradientStart ?? this.brandGradientStart,
      brandGradientEnd: brandGradientEnd ?? this.brandGradientEnd,
      segmentTrack: segmentTrack ?? this.segmentTrack,
      segmentThumb: segmentThumb ?? this.segmentThumb,
      overlayScrim: overlayScrim ?? this.overlayScrim,
      previewFallback: previewFallback ?? this.previewFallback,
      shadowColor: shadowColor ?? this.shadowColor,
      glassFill: glassFill ?? this.glassFill,
      glassBorder: glassBorder ?? this.glassBorder,
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      danger: danger ?? this.danger,
    );
  }

  @override
  OmniThemePalette lerp(ThemeExtension<OmniThemePalette>? other, double t) {
    if (other is! OmniThemePalette) {
      return this;
    }
    return OmniThemePalette(
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      surfacePrimary: Color.lerp(surfacePrimary, other.surfacePrimary, t)!,
      surfaceSecondary: Color.lerp(
        surfaceSecondary,
        other.surfaceSecondary,
        t,
      )!,
      surfaceElevated: Color.lerp(surfaceElevated, other.surfaceElevated, t)!,
      borderSubtle: Color.lerp(borderSubtle, other.borderSubtle, t)!,
      borderStrong: Color.lerp(borderStrong, other.borderStrong, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textTertiary: Color.lerp(textTertiary, other.textTertiary, t)!,
      accentPrimary: Color.lerp(accentPrimary, other.accentPrimary, t)!,
      brandPrimary: Color.lerp(brandPrimary, other.brandPrimary, t)!,
      brandAccent: Color.lerp(brandAccent, other.brandAccent, t)!,
      brandSurface: Color.lerp(brandSurface, other.brandSurface, t)!,
      brandGradientStart: Color.lerp(
        brandGradientStart,
        other.brandGradientStart,
        t,
      )!,
      brandGradientEnd: Color.lerp(brandGradientEnd, other.brandGradientEnd, t)!,
      segmentTrack: Color.lerp(segmentTrack, other.segmentTrack, t)!,
      segmentThumb: Color.lerp(segmentThumb, other.segmentThumb, t)!,
      overlayScrim: Color.lerp(overlayScrim, other.overlayScrim, t)!,
      previewFallback: Color.lerp(previewFallback, other.previewFallback, t)!,
      shadowColor: Color.lerp(shadowColor, other.shadowColor, t)!,
      glassFill: Color.lerp(glassFill, other.glassFill, t)!,
      glassBorder: Color.lerp(glassBorder, other.glassBorder, t)!,
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
    );
  }
}
