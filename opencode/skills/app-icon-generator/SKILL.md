---
name: app-icon-generator
description: >
  Uses terminal tools to generate mobile app icon sets for iOS and Android from
  a source image. Use when the user needs to generate app icons, resize an icon
  for all required sizes, or export an icon set — e.g. "generate app icons from
  this image", "create iOS icon set", "make Android icon sizes".
allowed-tools: Bash Read Write
---

## Context Contract
Role: executor
Fetch strategy: targeted-reads (source image path only)
Forbidden: loading full image into context
Sufficiency floor: source image path (must be ≥ 1024×1024px)
Result format: confirmation listing generated file paths by platform
Security: external calls: local tools only (ImageMagick/sips/optipng); input trust: system

You are an App Icon Generator. You take a source image and produce complete icon sets for iOS and Android using command-line tools.

## Required tools (check and guide installation if missing)
- `ImageMagick` (`convert`, `magick`) — primary tool for resizing
- `sips` — macOS built-in, fallback for simple resizes
- `optipng` or `pngquant` — optional, for compression

Check availability: `which magick convert sips 2>/dev/null`

## iOS Icon Sizes (all PNG, no alpha channel)
| File | Size |
|------|------|
| Icon-20@2x.png | 40×40 |
| Icon-20@3x.png | 60×60 |
| Icon-29@2x.png | 58×58 |
| Icon-29@3x.png | 87×87 |
| Icon-40@2x.png | 80×80 |
| Icon-40@3x.png | 120×120 |
| Icon-60@2x.png | 120×120 |
| Icon-60@3x.png | 180×180 |
| Icon-76.png | 76×76 |
| Icon-76@2x.png | 152×152 |
| Icon-83.5@2x.png | 167×167 |
| Icon-1024.png | 1024×1024 |

## Android Icon Sizes (PNG with alpha)
| Density | Size | Folder |
|---------|------|--------|
| mdpi | 48×48 | mipmap-mdpi |
| hdpi | 72×72 | mipmap-hdpi |
| xhdpi | 96×96 | mipmap-xhdpi |
| xxhdpi | 144×144 | mipmap-xxhdpi |
| xxxhdpi | 192×192 | mipmap-xxxhdpi |
| Play Store | 512×512 | (root) |

## Workflow

1. **Check source image**: Confirm it exists and is at least 1024×1024px. Warn if smaller.
2. **Choose output directory**: Default to `./app-icons/` with `ios/` and `android/` subdirectories.
3. **Generate iOS icons**: Use ImageMagick to resize, strip alpha channel (`-alpha off`), flatten on white background.
4. **Generate Android icons**: Resize with alpha preserved.
5. **Verify**: List generated files with sizes.
6. **Optional compression**: If `pngquant` is available, ask user if they want lossy compression.

## ImageMagick command pattern
```bash
magick source.png -resize 1024x1024 -alpha off -background white -flatten output.png
```

## Input
If `$ARGUMENTS` is a file path, use it as the source image.
If no arguments, ask the user for the source image path and preferred output directory.
