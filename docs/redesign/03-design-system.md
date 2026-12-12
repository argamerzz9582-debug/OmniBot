# Design system

## 1. Source of truth

The logo is the user-selected soft-3D interlocking O. The artwork was supplied
as a screenshot; the letterbox was trimmed to
`docs/design/brand/omnibot-o-reference-cropped.png` (1080 × 1059) and the
background was keyed out with a low-fuzz flood fill so the soft gradients stay
intact. The transparent master is `docs/design/brand/omnibot-o-master.png`
(1024 × 1024). `scripts/build-brand-assets.sh` regenerates every derivative, so
the pipeline is reproducible and reviewable.

The silhouette, interlocking order, proportions and gradient character are
preserved. The mark is never recoloured, cropped within its bounds, or replaced
by a generic robot face; only uniform scaling and a placement on a brand plate
are used.

### Usage rights

The user confirmed ownership/usage rights for this artwork and approved
shipping it in the app and WebChat (answer: "Yes, I have rights"). The source
screenshot is kept in-repo purely as design provenance. No third-party asset is
bundled.

## 2. Colour — sampled, then derived

Quantised histogram of the reference (12 colours) produced these anchors:

| Sampled value | Where it appears | Token |
| --- | --- | --- |
| `#F7F5FA` | reference plate | `--page` / light page background |
| `#C3BCDE`, `#A69ECC` | lit lavender ribbon | `brandSurface`, gradient start family |
| `#8E85BB`, `#857BB5` | mid periwinkle | `brandPrimary` (light) |
| `#695FA2`, `#483D82` | deep violet shadow | `accentPrimary` (light), dark plate |
| `#D75465`, `#C03951` | coral strand | `brandAccent`, `danger` family |
| `#F29EA1` | coral highlight | dark `brandAccent` |
| `#171223` | derived ink | light `textPrimary` |
| `#141019` | derived aubergine ink | dark `pageBackground` |

Tokens are defined once in Flutter (`ui/lib/theme/omni_theme_palette.dart`) and
mirrored in CSS custom properties (`webchat/styles.css`). Names match across
platforms.

### Semantic roles

| Role | Light | Dark |
| --- | --- | --- |
| page | `#F7F5FB` | `#141019` |
| surface | `#FFFFFF` | `#1C1726` |
| surface secondary | `#F1EDF8` | `#241E32` |
| border subtle / strong | `#E6DFF1` / `#CFC5E3` | `#332B47` / `#4A4066` |
| text primary | `#171223` | `#F5F1FB` |
| text secondary | `#5F5872` | `#C2B9D4` |
| text tertiary | `#6E6785` | `#9790AA` |
| accent (action) | `#5B4BA8` | `#C9BDFB` |
| brand primary | `#6C57C9` | `#B4A6F4` |
| brand accent | `#B84055` | `#F07C90` |
| success | `#256B4D` | `#63D2A2` |
| warning | `#8A5A00` | `#F0BE6A` |
| info | `#33599F` | `#86A9F5` |
| danger | `#B02F44` | `#F2778B` |

### Measured contrast (WCAG 2.1, computed)

| Pair | Ratio |
| --- | --- |
| dark text primary / page | 16.87 |
| dark text secondary / page | 10.00 |
| dark text tertiary / page | 6.16 |
| dark accent / page | 10.87 |
| dark coral accent / page | 7.15 |
| dark danger / page | 6.97 |
| light text primary / page | 16.92 |
| light text secondary / page | 6.21 |
| light text tertiary / page | 4.92 |
| light accent / white | 6.96 |
| light coral accent / white | 5.38 |
| white on light accent | 6.96 |
| dark ink on dark accent | 10.87 |

All normal-text pairs meet or exceed 4.5:1. The light tertiary token was
darkened from `#7C7590` (4.04:1) to `#6E6785` after the first measurement.

## 3. Typography

Existing scale is retained so text layout does not shift; only colour and
weight resolution changed. WebChat uses a system sans stack (Inter first) and
the serif accent only for the rotating greeting keyword. Flutter keeps the
platform default family with the existing explicit serif fallbacks for the same
keyword so the two surfaces read as one product.

Scale in use: 24/21 title, 17 screen title, 15–16 body large, 14 body,
13 controls, 12 caption, 11 micro-label. Line height 1.3 for headlines, 1.45–1.62
for message bodies.

## 4. Spacing, radius, elevation

- Spacing steps: 2, 4, 6, 8, 10, 12, 14, 16, 18, 24, 28, 32.
- Radii: 10 inputs/secondary, 12 chips, 14 buttons, 16–18 bubbles/cards,
  20–24 sheets, 28 bottom sheets, 999 pills.
- Elevation is expressed as soft shadows using `shadowColor` at 8–32% alpha,
  never as Material tinted surfaces (`surfaceTint` is transparent everywhere).
- Glass surfaces use the existing `LiquidGlass` engine; no second glass
  framework was introduced.

## 5. Component themes

`AppTheme` now defines: app bar, drawer, divider, input (12 px radius, brand
focus border 1.4 px, 3 px gap), chip (brand tint when selected), slider,
switch, list tile, filled/elevated/outlined buttons (14 px radius, 44 px
minimum height), bottom sheet (28 px radius, drag handle, floating), dialog,
popup menu, snack bar (floating, bordered), progress indicator, icon theme,
tooltip and divider.

Colour scheme roles now carry brand meaning: `primary` is the accent,
`primaryFixed` is the brand wash, `error` maps to the sampled coral danger.

## 6. Iconography

`lucide_icons_flutter` (Flutter) and `lucide-react` (WebChat) remain the single
icon families; no mixed icon sets. Default icon size stays 22–24 px with a
44 px minimum touch target.

## 7. Motion

`ui/lib/widgets/omni_motion.dart` defines the shared vocabulary:

| Token | Value |
| --- | --- |
| fast | 120 ms |
| standard | 200 ms |
| emphasised | 320 ms |
| entrance | 360 ms |
| enter / move curves | `easeOutCubic` / `easeInOutCubic` |

Rules enforced by the implementation:

- `OmniFadeSlideIn` skips its animation entirely when
  `MediaQuery.disableAnimations` is true.
- `OmniPressable` only scales while pressed and only when motion is allowed.
- `OmniStatusOrb` animates **only** for states the runtime actually reports
  (`working`, `waitingForUser`, `awaitingApproval`). Terminal states are static
  tinted rings. There is no "reasoning" or percentage state because ACP does not
  expose one.
- WebChat adds a hard `prefers-reduced-motion` guarantee that collapses all
  animations and smooth scrolling.
- No new animation framework was added; route transitions remain owned by
  `OmniPageRoute`/GoRouter.

## 8. Logo placement

| Surface | Asset | Notes |
| --- | --- | --- |
| Android legacy launcher (mdpi–xxxhdpi) | generated `ic_launcher.png`, `ic_launcher_round.png` | 76% mark on aubergine gradient plate |
| Adaptive icon (default variant) | `drawable-nodpi/launcher_logo.png` + `launcher_icon_background_brand` | mark inside the 66/108 dp safe zone |
| Splash (default theme) | `drawable-*/splash_logo_brand.png` | replaces the old mascot splash for the default theme only |
| In-app | `ui/assets/common/brand/omnibot_o.webp` via `OmniBrandMark` | decoded with `cacheWidth`, decorative by default |
| Chat empty state | `OmniBrandMark(size: 42, glow: true)` | semantic label handled by the surrounding greeting |
| In-app icon picker (default variant) | `ui/assets/common/app_icon_sparkle.png` | matches the launcher |
| WebChat | `src/assets/omnibot-mark.png` (512), `-128.png`, `public/favicon.png` | login header and empty state |

Variant splash animations and the five non-default icon variants keep their
original art; their brand tint now follows the new `omni_brand_primary_*`
colours.

## 9. Small-size legibility

The mark's thinnest ribbon is ~7% of its width. At 16 px (favicon) it still
reads as a knot because the plate contrast is high; the app never renders the
mark below 24 px except as the favicon. No text is baked into the mark.
