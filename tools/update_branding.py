"""Regenerate release icons from the approved branding asset (requires Pillow)."""
from pathlib import Path
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
source = Image.open(ROOT / 'assets/branding/refiner-icon.png').convert('RGBA')


def png(path, size):
    source.resize((size, size), Image.Resampling.LANCZOS).save(ROOT / path)


for density, size in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96), ('xxhdpi', 144), ('xxxhdpi', 192)]:
    png(f'android/app/src/main/res/mipmap-{density}/ic_launcher.png', size)
for size in [16, 32, 64, 128, 256, 512, 1024]:
    png(f'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{size}.png', size)
source.save(ROOT / 'windows/runner/resources/app_icon.ico', format='ICO',
            sizes=[(s, s) for s in [16, 24, 32, 48, 64, 128, 256]])
for size in [192, 512]:
    png(f'web/icons/refiner-{size}.png', size)
    png(f'web/icons/Icon-{size}.png', size)
    png(f'web/icons/albion-refiner-{size}.png', size)
    # Keep artwork inside the central safe zone for installable web icons.
    maskable = Image.new('RGBA', (size, size), source.getpixel((0, 0)))
    inset = round(size * 0.7)
    maskable.alpha_composite(source.resize((inset, inset), Image.Resampling.LANCZOS),
                             ((size - inset) // 2, (size - inset) // 2))
    maskable.save(ROOT / f'web/icons/Icon-maskable-{size}.png')
png('web/refiner-favicon.png', 32)
png('web/favicon.png', 32)
png('web/albion-refiner-favicon.png', 32)
png('web/icons/refiner-apple-touch.png', 180)
