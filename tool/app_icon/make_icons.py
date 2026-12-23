#!/usr/bin/env python3
"""Draws the CruzaTema app icon and exports every size the stores need.

A 5x5 crossword on a light card, based on the user's model: CRUZA across
and TEMA down share their last letter, so they cross at the A in the
bottom-right of the word block. The other squares are decoration: light
and dark squares, theme icons and a star.

Run from the repository root (needs Pillow and the Flutter SDK fonts):
    python3 tool/app_icon/make_icons.py            # masters + every size
    python3 tool/app_icon/make_icons.py --preview OUT.png
"""

import argparse
import json
import os

from PIL import Image, ImageDraw, ImageFilter, ImageFont

FONTS = "/usr/local/bin/flutter/bin/cache/artifacts/material_fonts"
LETTER_FONT = f"{FONTS}/Roboto-Bold.ttf"
ICON_FONT = f"{FONTS}/MaterialIcons-Regular.otf"

BRAND = (0x1E, 0x6F, 0x5C)  # brandSeed in lib/app/app.dart
BACKGROUND = (0xE4, 0xF3, 0xED)
CARD = (0xFA, 0xFD, 0xFB)
LETTER_TILE = (0xEE, 0xF8, 0xF4)
LETTER_BORDER = (0x6F, 0xB3, 0x9F)
LETTER_INK = (0x17, 0x5A, 0x4A)
ACTIVE = (0xA0, 0xF0, 0xD6)  # highlight of the active square in the game
MINT = (0xC9, 0xEB, 0xDF)
TEAL = (0x3E, 0x9C, 0x84)
YELLOW = (0xF2, 0xB8, 0x45)
CORAL = (0xEE, 0x7E, 0x5E)
GOLD = (0xF8, 0xC9, 0x4A)
WHITE = (0xFF, 0xFF, 0xFF)

ICONS = {
    "search": 0xF013D,
    "book": 0xF8B4,
    "bulb": 0xF855,
    "chat": 0xF630,
    "stories": 0xF59C,
    "star": 0xF01D4,
}

# The grid, row by row. A letter is a word square; "*" marks the crossing.
# Other entries: "." light square, "#" dark square, or an icon square as
# (icon, tile color, icon color).
GRID = [
    [("search", TEAL, WHITE), ".", "#", ("book", YELLOW, WHITE), "T"],
    [".", "#", ".", ".", "E"],
    ["#", ".", ("star", TEAL, GOLD), "#", "M"],
    ["C", "R", "U", "Z", "A*"],
    [("bulb", YELLOW, WHITE), "#", ("chat", CORAL, WHITE), ".", ("stories", TEAL, WHITE)],
]

SIZE = 1024
PLAY = "docs/store/play-icon-512.png"
FEATURE = "docs/store/feature_graphic_1024x500.png"
PRODUCT = "docs/store/product-remove-ads-512.png"
MEGAPHONE = 0xF614  # Icons.campaign_rounded
APP = "apps/cruzatema"
BRANDING = f"{APP}/assets/branding"
RES = f"{APP}/android/app/src/main/res"
IOS = f"{APP}/ios/Runner/Assets.xcassets/AppIcon.appiconset"


def grid(image, span, card=True):
    """Draws the 5x5 grid centered on image, span pixels wide."""
    draw = ImageDraw.Draw(image)
    n = len(GRID)
    pad = span * 0.06 if card else 0
    gap = span * 0.018
    tile = (span - 2 * pad - (n - 1) * gap) / n
    left = (image.width - span) / 2
    top = (image.height - span) / 2
    if card:
        shadow = Image.new("RGBA", image.size, (0, 0, 0, 0))
        ImageDraw.Draw(shadow).rounded_rectangle(
            [left, top + span * 0.015, left + span, top + span * 1.015],
            span * 0.12, fill=(0x1E, 0x6F, 0x5C, 70))
        image.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(span * 0.02)))
        draw.rounded_rectangle([left, top, left + span, top + span], span * 0.12, fill=CARD)
    letters = ImageFont.truetype(LETTER_FONT, int(tile * 0.68))
    icons = ImageFont.truetype(ICON_FONT, int(tile * 0.62))
    radius = tile * 0.16
    for r, row in enumerate(GRID):
        for c, cell in enumerate(row):
            x = left + pad + c * (tile + gap)
            y = top + pad + r * (tile + gap)
            box = [x, y, x + tile, y + tile]
            center = (x + tile / 2, y + tile / 2)
            if isinstance(cell, tuple):
                icon, fill, ink = cell
                draw.rounded_rectangle(box, radius, fill=fill)
                draw.text(center, chr(ICONS[icon]), font=icons, fill=ink, anchor="mm")
            elif cell == ".":
                draw.rounded_rectangle(box, radius, fill=MINT)
            elif cell == "#":
                draw.rounded_rectangle(box, radius, fill=BRAND)
            else:
                crossing = cell.endswith("*")
                draw.rounded_rectangle(box, radius, fill=ACTIVE if crossing else LETTER_TILE,
                                       outline=BRAND if crossing else LETTER_BORDER,
                                       width=max(2, int(tile * (0.06 if crossing else 0.035))))
                draw.text((center[0], center[1] + tile * 0.02), cell[0], font=letters,
                          fill=LETTER_INK, anchor="mm")


def full_icon():
    """Square icon without transparency: iOS, legacy Android, Play Store."""
    image = Image.new("RGBA", (SIZE, SIZE), BACKGROUND + (255,))
    grid(image, span=SIZE * 0.84)
    return image.convert("RGB")


def foreground():
    """Adaptive icon front (108 dp): the grid fits inside the circle mask,
    no card (the background layer is the card color)."""
    image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    # Square inside the circle mask (72 dp / sqrt 2): no corner is cut.
    grid(image, span=SIZE * 0.47, card=False)
    return image


def monochrome():
    """Android 13+ themed icon (one color, chosen by the system): the word
    squares in white with the letters cut out, the other squares faint."""
    image = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    draw = ImageDraw.Draw(image)
    n = len(GRID)
    span = SIZE * 0.47
    gap = span * 0.018
    tile = (span - (n - 1) * gap) / n
    left = top = (SIZE - span) / 2
    letters = ImageFont.truetype(LETTER_FONT, int(tile * 0.68))
    for r, row in enumerate(GRID):
        for c, cell in enumerate(row):
            x = left + c * (tile + gap)
            y = top + r * (tile + gap)
            box = [x, y, x + tile, y + tile]
            if isinstance(cell, str) and cell not in (".", "#"):
                draw.rounded_rectangle(box, tile * 0.16, fill=(255, 255, 255, 255))
                draw.text((x + tile / 2, y + tile / 2 + tile * 0.02), cell[0],
                          font=letters, fill=(0, 0, 0, 0), anchor="mm")
            else:
                draw.rounded_rectangle(box, tile * 0.16, fill=(255, 255, 255, 70))
    return image


def save(image, path, px):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    image.resize((px, px), Image.LANCZOS).save(path, optimize=True)


def export():
    full, front, mono = full_icon(), foreground(), monochrome()
    save(full, f"{BRANDING}/app_icon_1024.png", SIZE)
    save(front, f"{BRANDING}/adaptive_foreground_1024.png", SIZE)
    save(mono, f"{BRANDING}/monochrome_1024.png", SIZE)
    save(full, PLAY, 512)
    feature_graphic().save(FEATURE, optimize=True)
    save(product_icon(), PRODUCT, 512)

    for density, scale in [("mdpi", 1), ("hdpi", 1.5), ("xhdpi", 2),
                           ("xxhdpi", 3), ("xxxhdpi", 4)]:
        folder = f"{RES}/mipmap-{density}"
        save(full, f"{folder}/ic_launcher.png", int(48 * scale))
        save(front, f"{folder}/ic_launcher_foreground.png", int(108 * scale))
        save(mono, f"{folder}/ic_launcher_monochrome.png", int(108 * scale))

    os.makedirs(f"{RES}/mipmap-anydpi-v26", exist_ok=True)
    with open(f"{RES}/mipmap-anydpi-v26/ic_launcher.xml", "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@color/ic_launcher_background" />\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
            '    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />\n'
            '</adaptive-icon>\n')
    os.makedirs(f"{RES}/values", exist_ok=True)
    with open(f"{RES}/values/ic_launcher_background.xml", "w") as f:
        f.write(
            '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n'
            '    <color name="ic_launcher_background">#%02X%02X%02X</color>\n'
            '</resources>\n' % CARD)

    with open(f"{IOS}/Contents.json") as f:
        images = json.load(f)["images"]
    for image in images:
        if "filename" not in image:
            continue
        points = float(image["size"].split("x")[0])
        scale = int(image["scale"].rstrip("x"))
        save(full, f"{IOS}/{image['filename']}", round(points * scale))
    print("icons exported")


def product_icon():
    """Icon of the remove_ads product (Play Console, 32-bit PNG, 1:1): a
    megaphone crossed out, centered so the hexagon mask of the purchase
    sheet does not cut it. No text, as the Play Console asks."""
    image = Image.new("RGBA", (SIZE, SIZE), BACKGROUND + (255,))
    draw = ImageDraw.Draw(image)
    icon = ImageFont.truetype(ICON_FONT, int(SIZE * 0.62))
    center = (SIZE / 2, SIZE / 2)
    draw.text(center, chr(MEGAPHONE), font=icon, fill=BRAND, anchor="mm")
    # The slash, with a gap in the background color so it reads over the
    # megaphone.
    a, b = SIZE * 0.24, SIZE * 0.76
    draw.line([(a, a), (b, b)], fill=BACKGROUND, width=int(SIZE * 0.09))
    draw.line([(a, a), (b, b)], fill=CORAL, width=int(SIZE * 0.05))
    r = SIZE * 0.025
    for x, y in ((a, a), (b, b)):
        draw.ellipse([x - r, y - r, x + r, y + r], fill=CORAL)
    return image


def feature_graphic():
    """Play Store feature graphic (1024x500): the icon card, the name and
    the tagline on the brand green."""
    image = Image.new("RGBA", (1024, 500), BRAND + (255,))
    icon = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    grid(icon, span=SIZE * 0.92)
    icon = icon.resize((400, 400), Image.LANCZOS)
    image.alpha_composite(icon, (50, 50))
    draw = ImageDraw.Draw(image)
    title = ImageFont.truetype(LETTER_FONT, 92)
    subtitle = ImageFont.truetype(f"{FONTS}/Roboto-Medium.ttf", 40)
    # No theme names: the image stays valid as themes are added.
    draw.text((490, 180), "CruzaTema", font=title, fill=WHITE)
    draw.text((494, 292), "Palavras cruzadas por tema", font=subtitle, fill=ACTIVE)
    return image.convert("RGB")


def masked(front, shape):
    """The adaptive icon as a launcher shows it: background + front,
    cropped to the 72 dp visible area and masked."""
    layer = Image.new("RGBA", (SIZE, SIZE), CARD + (255,))
    layer.alpha_composite(front)
    inset = SIZE * 18 // 108
    shown = layer.crop((inset, inset, SIZE - inset, SIZE - inset))
    mask = Image.new("L", shown.size, 0)
    if shape == "circle":
        ImageDraw.Draw(mask).ellipse([0, 0, *shown.size], fill=255)
    else:
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, *shown.size], shown.width * 0.22, fill=255)
    out = Image.new("RGBA", shown.size, (0, 0, 0, 0))
    out.paste(shown, (0, 0), mask)
    return out


def preview(path):
    """Store icon, adaptive icon in circle and squircle masks, and the
    launcher sizes on a home-screen-like background."""
    full = full_icon()
    front = foreground()
    sheet = Image.new("RGB", (1500, 520), (0x2B, 0x33, 0x30))
    sheet.paste(full.resize((420, 420), Image.LANCZOS), (40, 50))
    x = 500
    for shape in ("circle", "squircle"):
        icon = masked(front, shape).resize((300, 300), Image.LANCZOS)
        sheet.paste(icon, (x, 110), icon)
        x += 330
    y = 60
    for px in (192, 144, 96, 48):
        icon = masked(front, "circle").resize((px, px), Image.LANCZOS)
        sheet.paste(icon, (1200 + (192 - px) // 2, y), icon)
        y += px + 20
    sheet.save(path)
    print(f"preview: {path}")


if __name__ == "__main__":
    parser = argparse.ArgumentParser()
    parser.add_argument("--preview", metavar="OUT")
    args = parser.parse_args()
    if args.preview:
        preview(args.preview)
    else:
        export()
