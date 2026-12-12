#!/usr/bin/env bash
# Regenerates every OmniBot brand asset from the approved O reference.
#
# Source of truth: docs/design/brand/omnibot-o-reference-cropped.png
#   - The user supplied the reference screenshot (see ../design/brand/
#     omnibot-o-reference.jpg) and approved in-app distribution rights.
#   - The cropped file is the letterbox-trimmed artwork only.
#
# Requirements: ImageMagick 6 (`convert`, `identify`).
#
# Usage: scripts/build-brand-assets.sh
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BRAND="$ROOT/docs/design/brand"
SOURCE="$BRAND/omnibot-o-reference-cropped.png"

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# Sampled brand palette (see docs/redesign/03-design-system.md).
# The plate is the deep violet sampled from the mark's shadows; the light
# ribbons sit on it at 7.2:1 and read cleanly at 48dp.
PLATE_TOP="#241B3A"
PLATE_BOTTOM="#120E1D"
LAVENDER="#A79FD6"

echo "==> keying background out of the reference"
# The reference is a flat light plate; the artwork itself is not pure white at
# the edges, so a low fuzz flood fill keeps the soft 3D shading intact.
convert "$SOURCE" -alpha on \
  -fuzz 3% -fill none \
  -draw "matte 2,2 floodfill" \
  -draw "matte 500,430 floodfill" \
  -draw "matte 5,1050 floodfill" \
  -draw "matte 1075,1050 floodfill" \
  "$WORK/keyed.png"
# Drop the single-pixel white fringe left by JPEG ringing, then normalise size.
convert "$WORK/keyed.png" -channel A -morphology Erode Octagon:3 -blur 0x0.8 +channel \
  -resize 1024x1024 -background none -gravity center -extent 1024x1024 \
  -depth 8 "$WORK/mark.png"

echo "==> master artwork"
convert "$WORK/mark.png" -depth 8 -strip "$BRAND/omnibot-o-master.png"

make_plate() {
  # $1 output, $2 canvas size, $3 logo ratio (percent), $4 mask
  local out="$1" size="$2" ratio="$3" mask="$4"
  local logo blur offset
  logo=$(( size * ratio / 100 ))
  blur=$(( size / 40 ))
  offset=$(( size / 80 ))

  convert "$WORK/mark.png" -resize "${logo}x${logo}" "$WORK/logo.png"
  convert "$WORK/logo.png" \( +clone -alpha extract -blur "0x$blur" -fill '#000000' \
      -colorize 100% \) +swap -compose CopyOpacity -composite -background none \
    -shadow "38x${blur}+0+$offset" "$WORK/logo-shadow.png"

  convert -size "${size}x${size}" gradient:"$PLATE_TOP"-"$PLATE_BOTTOM" \
    \( -size "${size}x${size}" radial-gradient:none-"$LAVENDER" \
       -alpha set -channel A -evaluate multiply 0.20 +channel \) \
    -compose over -composite \
    "$WORK/logo-shadow.png" -gravity center -geometry "+0+$offset" -composite \
    "$WORK/logo.png" -gravity center -composite \
    "$WORK/plate.png"

  case "$mask" in
    squircle)
      convert -size "${size}x${size}" xc:none -fill white \
        -draw "roundrectangle 0,0,$((size-1)),$((size-1)),$((size*23/100)),$((size*23/100))" \
        "$WORK/mask.png"
      convert "$WORK/plate.png" "$WORK/mask.png" -alpha off -compose CopyOpacity -composite -colors 256 -depth 8 -strip "$out"
      ;;
    circle)
      convert -size "${size}x${size}" xc:none -fill white \
        -draw "circle $((size/2)),$((size/2)) $((size/2)),1" "$WORK/mask.png"
      convert "$WORK/plate.png" "$WORK/mask.png" -alpha off -compose CopyOpacity -composite -colors 256 -depth 8 -strip "$out"
      ;;
    *)
      convert "$WORK/plate.png" -colors 256 -depth 8 -strip "$out"
      ;;
  esac
}

echo "==> Android launcher icons"
for entry in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  density="${entry%%:*}"
  size="${entry##*:}"
  make_plate "$ROOT/app/src/main/res/mipmap-$density/ic_launcher.png" "$size" 76 squircle
  make_plate "$ROOT/app/src/main/res/mipmap-$density/ic_launcher_round.png" "$size" 76 circle
done

# Adaptive icon foreground: logo inside the 66dp safe zone of the 108dp canvas.
convert -size 432x432 xc:none \( "$WORK/mark.png" -resize 248x248 \) \
  -gravity center -composite -depth 8 -strip \
  "$ROOT/app/src/main/res/drawable-nodpi/launcher_logo.png"

# Splash artwork (default brand icon only; variant icons keep their own art).
for entry in mdpi:288 hdpi:432 xhdpi:576 xxhdpi:864 xxxhdpi:1152; do
  density="${entry%%:*}"
  size="${entry##*:}"
  convert "$WORK/mark.png" -resize "${size}x${size}" -depth 8 -strip \
    "$ROOT/app/src/main/res/drawable-$density/splash_logo_brand.png"
done

echo "==> Flutter assets"
mkdir -p "$ROOT/ui/assets/common/brand"
convert "$WORK/mark.png" -resize 512x512 -define webp:method=6 -quality 90 -strip \
  "$ROOT/ui/assets/common/brand/omnibot_o.webp"
convert "$WORK/mark.png" -resize 160x160 -define webp:method=6 -quality 90 -strip \
  "$ROOT/ui/assets/common/brand/omnibot_o_small.webp"
make_plate "$ROOT/ui/assets/common/app_icon_sparkle.png" 432 76 squircle
cp "$ROOT/ui/assets/common/app_icon_sparkle.png" "$ROOT/ui/assets/common/omnibot_launcher.png"

echo "==> WebChat assets"
convert "$WORK/mark.png" -resize 512x512 -depth 8 -strip "$ROOT/webchat/src/assets/omnibot-mark.png"
convert "$WORK/mark.png" -resize 128x128 -depth 8 -strip "$ROOT/webchat/src/assets/omnibot-mark-128.png"
make_plate "$ROOT/webchat/src/assets/omnibot-icon.png" 512 76 squircle
convert "$WORK/mark.png" -resize 64x64 -depth 8 -strip "$ROOT/webchat/public/favicon.png"

echo "==> done"
identify "$BRAND/omnibot-o-master.png" \
  "$ROOT/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png" \
  "$ROOT/ui/assets/common/brand/omnibot_o.webp" \
  "$ROOT/webchat/src/assets/omnibot-mark.png"
