#!/usr/bin/env python3
"""Derive every launcher icon from one 1024 px render.

The mark is drawn once, by the image model, into store/icon-1024.png. Nothing
else draws it: a launcher icon and a store icon that come from two renderers
drift apart, and the phone then shows something the store does not.

  python3 tools/make_icons.py            write every icon from store/icon-1024.png
  python3 tools/make_icons.py --check    fail when a file does not match it
"""
import json
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SOURCE = os.path.join(ROOT, 'store', 'icon-1024.png')

ANDROID = {
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
}
# An adaptive icon needs a 108 dp foreground; the mark sits inside the safe
# 66 dp circle, so the render is scaled to 72 percent of the canvas.
ADAPTIVE = 432
ADAPTIVE_INSET = 0.72


def _resize(image, size, flatten=True):
    out = image.resize((size, size), Image.LANCZOS)
    if flatten and out.mode != 'RGB':
        out = out.convert('RGB')
    return out


def targets():
    out = {'assets/icon/icon.png': 1024}
    for folder, size in ANDROID.items():
        out[f'android/app/src/main/res/{folder}/ic_launcher.png'] = size
    contents = os.path.join(ROOT, 'ios', 'Runner', 'Assets.xcassets',
                            'AppIcon.appiconset', 'Contents.json')
    with open(contents) as fh:
        manifest = json.load(fh)
    for entry in manifest['images']:
        if 'filename' not in entry:
            continue
        scale = int(entry['scale'].rstrip('x'))
        points = float(entry['size'].split('x')[0])
        out[f'ios/Runner/Assets.xcassets/AppIcon.appiconset/{entry["filename"]}'] = int(points * scale)
    for lang in ('en-US', 'ar'):
        out[f'fastlane/metadata/android/{lang}/images/icon.png'] = 512
    return out


def adaptive_foreground(source):
    canvas = Image.new('RGBA', (ADAPTIVE, ADAPTIVE), (0, 0, 0, 0))
    inner = int(ADAPTIVE * ADAPTIVE_INSET)
    mark = _resize(source, inner, flatten=False).convert('RGBA')
    offset = (ADAPTIVE - inner) // 2
    canvas.paste(mark, (offset, offset), mark)
    return canvas


def main():
    check = '--check' in sys.argv
    if not os.path.exists(SOURCE):
        raise SystemExit(f'missing {SOURCE}: the mark is made once, by the image model')
    source = Image.open(SOURCE).convert('RGB')
    if source.size != (1024, 1024):
        raise SystemExit(f'{SOURCE} is {source.size}, not 1024x1024')
    problems = []
    for path, size in targets().items():
        full = os.path.join(ROOT, path)
        wanted = _resize(source, size)
        if check:
            if not os.path.exists(full):
                problems.append(f'missing {path}')
                continue
            have = Image.open(full).convert('RGB')
            if have.size != wanted.size or list(have.getdata()) != list(wanted.getdata()):
                problems.append(f'{path} does not match the mark')
            continue
        os.makedirs(os.path.dirname(full), exist_ok=True)
        wanted.save(full, 'PNG', optimize=True)

    adaptive_path = 'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher_foreground.png'
    full = os.path.join(ROOT, adaptive_path)
    if check:
        if not os.path.exists(full):
            problems.append(f'missing {adaptive_path}')
    else:
        adaptive_foreground(source).save(full, 'PNG', optimize=True)

    xml = os.path.join(ROOT, 'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml')
    if not check:
        os.makedirs(os.path.dirname(xml), exist_ok=True)
        with open(xml, 'w') as fh:
            fh.write('<?xml version="1.0" encoding="utf-8"?>\n'
                     '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
                     '    <background android:drawable="@color/ic_launcher_background"/>\n'
                     '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n'
                     '</adaptive-icon>\n')
        colors = os.path.join(ROOT, 'android/app/src/main/res/values/colors.xml')
        if not os.path.exists(colors):
            with open(colors, 'w') as fh:
                fh.write('<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
                         '    <color name="ic_launcher_background">#C2410C</color>\n'
                         '</resources>\n')

    if check and problems:
        print('\n'.join(problems))
        raise SystemExit(1)
    print('ok' if check else f'wrote {len(targets()) + 1} icon files from {os.path.relpath(SOURCE, ROOT)}')


if __name__ == '__main__':
    main()
