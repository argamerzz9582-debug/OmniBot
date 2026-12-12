import 'package:flutter/material.dart';
import 'package:ui/theme/omni_theme_palette.dart';

/// The approved OmniBot O mark.
///
/// The artwork is derived from the user-supplied reference (see
/// `docs/design/brand/` and `scripts/build-brand-assets.sh`). Proportions and
/// silhouette are preserved: the mark is only ever scaled uniformly, never
/// cropped, stretched or recolored.
class OmniBrandMark extends StatelessWidget {
  const OmniBrandMark({
    super.key,
    this.size = 40,
    this.glow = false,
    this.semanticLabel,
    this.quality = FilterQuality.medium,
  });

  /// Square edge length in logical pixels.
  final double size;

  /// Soft brand halo behind the mark. Used on dark hero surfaces only.
  final bool glow;

  /// When non-null the mark is exposed to accessibility services with this
  /// label. Decorative placements leave it null and are excluded.
  final String? semanticLabel;

  final FilterQuality quality;

  /// Full-resolution transparent artwork. Rendering decodes at the requested
  /// size through `cacheWidth` so a 1024px source never costs 4 MB of memory.
  static const String asset = 'assets/common/brand/omnibot_o.webp';

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<OmniThemePalette>() ??
        (Theme.of(context).brightness == Brightness.dark
            ? OmniThemePalette.dark
            : OmniThemePalette.light);
    final devicePixelRatio = MediaQuery.maybeDevicePixelRatioOf(context) ?? 1.0;
    final cacheWidth = (size * devicePixelRatio).round();
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: glow
            ? BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: palette.brandGradientStart.withValues(alpha: 0.22),
                    blurRadius: size * 0.5,
                    spreadRadius: size * 0.04,
                  ),
                ],
              )
            : const BoxDecoration(),
        child: Image.asset(
          asset,
          width: size,
          height: size,
          fit: BoxFit.contain,
          filterQuality: quality,
          cacheWidth: cacheWidth,
          gaplessPlayback: true,
          semanticLabel: semanticLabel,
          excludeFromSemantics: semanticLabel == null,
          errorBuilder: (context, error, stackTrace) => Icon(
            Icons.blur_circular,
            size: size * 0.9,
            color: palette.brandPrimary,
          ),
        ),
      ),
    );
  }
}

/// Mark plus product name, for headers, onboarding and empty states.
class OmniBrandWordmark extends StatelessWidget {
  const OmniBrandWordmark({
    super.key,
    this.markSize = 28,
    this.glow = false,
    this.showTagline = false,
    this.alignment = CrossAxisAlignment.center,
    this.compact = false,
  });

  final double markSize;
  final bool glow;
  final bool showTagline;
  final CrossAxisAlignment alignment;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette =
        Theme.of(context).extension<OmniThemePalette>() ??
        (Theme.of(context).brightness == Brightness.dark
            ? OmniThemePalette.dark
            : OmniThemePalette.light);
    final nameStyle = TextStyle(
      color: palette.textPrimary,
      fontSize: compact ? 16 : 20,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.2,
      height: 1.15,
    );
    return Semantics(
      label: showTagline ? 'OmniBot. Your agent workspace.' : 'OmniBot',
      container: true,
      child: ExcludeSemantics(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: alignment,
          children: [
            OmniBrandMark(size: markSize, glow: glow),
            const SizedBox(width: 10),
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: alignment,
              children: [
                Text('OmniBot', style: nameStyle),
                if (showTagline) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Your agent workspace',
                    style: TextStyle(
                      color: palette.textTertiary,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
