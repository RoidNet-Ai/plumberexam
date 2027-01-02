#!/usr/bin/env python3
"""Build the store frames from the real captures.

Input:  store/captures/<lang>_<screen>.png  (drawn by test/store_shots_test.dart)
Output: store/screenshots/play/<lang>/<nn>_<screen>.png   1080x1920
        store/screenshots/apple/<lang>/<nn>_<screen>.png  1242x2208

A frame is a headline band, the app's own screen underneath, and nothing else:
no invented interface, no fake data, no claim the app does not make.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CAP = os.path.join(ROOT, 'store', 'captures')
OUT = os.path.join(ROOT, 'store', 'screenshots')

PAPER = (253, 245, 234)
INK = (35, 24, 15)
PRIMARY = (194, 65, 12)
ACCENT = (31, 107, 79)

FONT_EN = os.path.join(ROOT, 'assets', 'fonts', 'noto', 'NotoSans-Bold.ttf')
FONT_EN_R = os.path.join(ROOT, 'assets', 'fonts', 'noto', 'NotoSans-Regular.ttf')
FONT_AR = os.path.join(ROOT, 'assets', 'fonts', 'almarai', 'Almarai-ExtraBold.ttf')

SHOTS = [
    ('home', 'Every air fryer time in one place', 'كل أوقات القلاية في مكان واحد'),
    ('times', '60 foods: temperature, time, shake', '60 طعامًا: درجة ووقت وهل يحتاج رجًا'),
    ('recipe', 'Steps written for a one-layer basket', 'خطوات مكتوبة لسلة على طبقة واحدة'),
    ('cook', 'One step per screen, timer included', 'خطوة واحدة في كل شاشة ومعها مؤقت'),
    ('tools', 'Oven to air fryer in one tap', 'من الفرن إلى القلاية بلمسة'),
    ('guides', 'Why it came out soggy, answered', 'لماذا خرج طريًا؟ الجواب هنا'),
    ('recipes', '64 recipes in both languages', '64 وصفة بلغتين'),
    ('settings', 'Offline, no account, no sign-in', 'بلا إنترنت وبلا حساب'),
]


def wrap(draw, text, font, width):
    words = text.split()
    lines, line = [], ''
    for word in words:
        trial = (line + ' ' + word).strip()
        if draw.textlength(trial, font=font) <= width or not line:
            line = trial
        else:
            lines.append(line)
            line = word
    if line:
        lines.append(line)
    return lines


def frame(screen, headline, lang, size, out_path):
    width, height = size
    canvas = Image.new('RGB', size, PAPER)
    draw = ImageDraw.Draw(canvas)
    # A soft band at the top so the headline sits on its own field.
    for y in range(0, int(height * 0.30)):
        t = y / (height * 0.30)
        colour = tuple(int(PAPER[i] + (PRIMARY[i] - PAPER[i]) * (t * 0.16)) for i in range(3))
        draw.line([(0, y), (width, y)], fill=colour)

    head_size = int(width * 0.062)
    font = ImageFont.truetype(FONT_AR if lang == 'ar' else FONT_EN, head_size)
    margin = int(width * 0.07)
    lines = wrap(draw, headline, font, width - margin * 2)
    y = int(height * 0.055)
    for line in lines[:3]:
        w = draw.textlength(line, font=font)
        x = width - margin - w if lang == 'ar' else margin
        draw.text((x, y), line, font=font, fill=INK)
        y += int(head_size * 1.35)

    # The app's own screen, straight from the capture, scaled to the frame.
    shot_path = os.path.join(CAP, f'{lang}_{screen}.png')
    if not os.path.exists(shot_path):
        raise SystemExit(f'missing capture: {shot_path}')
    shot = Image.open(shot_path).convert('RGB')
    target_w = int(width * 0.82)
    target_h = int(shot.height * target_w / shot.width)
    max_h = height - y - int(height * 0.06)
    if target_h > max_h:
        target_h = max_h
        target_w = int(shot.width * target_h / shot.height)
    shot = shot.resize((target_w, target_h), Image.LANCZOS)
    sx = (width - target_w) // 2
    sy = y + int(height * 0.01)
    # A card behind the screen so it reads as one object on the page.
    radius = int(width * 0.045)
    card = Image.new('RGB', (target_w + 16, target_h + 16), ACCENT)
    mask = Image.new('L', card.size, 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, card.width - 1, card.height - 1], radius, fill=255)
    canvas.paste(card, (sx - 8, sy - 8), mask)
    shot_mask = Image.new('L', shot.size, 0)
    ImageDraw.Draw(shot_mask).rounded_rectangle(
        [0, 0, shot.width - 1, shot.height - 1], radius - 6, fill=255)
    canvas.paste(shot, (sx, sy), shot_mask)

    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    canvas.save(out_path, 'PNG', optimize=True)
    return out_path


def main():
    made = []
    for lang in ('en', 'ar'):
        for i, (screen, en, ar) in enumerate(SHOTS, start=1):
            headline = ar if lang == 'ar' else en
            made.append(frame(screen, headline, lang, (1080, 1920),
                              os.path.join(OUT, 'play', lang, f'{i:02d}_{screen}.png')))
            made.append(frame(screen, headline, lang, (1242, 2208),
                              os.path.join(OUT, 'apple', lang, f'{i:02d}_{screen}.png')))
    for path in made:
        print(os.path.relpath(path, ROOT))


if __name__ == '__main__':
    main()
