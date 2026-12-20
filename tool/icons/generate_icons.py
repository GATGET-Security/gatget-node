#!/usr/bin/env python3
"""Generates launcher icons from the GATGET Node mark (same geometry as
lib/ui/widgets/logo.dart). Requires Pillow. Run from the repo root:

    python3 tool/icons/generate_icons.py
"""
import json
import os

from PIL import Image, ImageDraw

BLUE_TOP = (0x2F, 0x8C, 0xFF)
BLUE_BOTTOM = (0x14, 0x53, 0xC8)
WHITE = (255, 255, 255, 255)
LINE = (255, 255, 255, 204)
GREEN = (0x3D, 0xD6, 0x68, 255)
SS = 4  # supersampling


def gradient(size):
    img = Image.new("RGBA", (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            t = (x + y) / (2 * (size - 1))
            px[x, y] = tuple(int(a + (b - a) * t) for a, b in zip(BLUE_TOP, BLUE_BOTTOM)) + (255,)
    return img


def mark(draw, size, scale=1.0, offset=0.0):
    """Three connected nodes; coordinates relative to a unit tile."""
    def p(x, y):
        return (offset + x * scale * size, offset + y * scale * size)

    top, left, right = p(0.5, 0.30), p(0.30, 0.66), p(0.70, 0.66)
    w = int(0.055 * scale * size)
    for a, b in ((top, left), (top, right), (left, right)):
        draw.line([a, b], fill=LINE, width=w)
    r = 0.105 * scale * size
    for c, col in ((top, WHITE), (left, WHITE), (right, GREEN)):
        draw.ellipse([c[0] - r, c[1] - r, c[0] + r, c[1] + r], fill=col)


def tile(size, rounded=True):
    big = size * SS
    base = gradient(big)
    if rounded:
        mask = Image.new("L", (big, big), 0)
        ImageDraw.Draw(mask).rounded_rectangle([0, 0, big - 1, big - 1], radius=int(big * 0.22), fill=255)
        out = Image.new("RGBA", (big, big), (0, 0, 0, 0))
        out.paste(base, (0, 0), mask)
        base = out
    mark(ImageDraw.Draw(base), big)
    return base.resize((size, size), Image.LANCZOS)


def adaptive_foreground(size):
    """108dp canvas, mark inside the 66dp safe zone."""
    big = size * SS
    img = Image.new("RGBA", (big, big), (0, 0, 0, 0))
    scale = 66 / 108
    mark(ImageDraw.Draw(img), big, scale=scale, offset=big * (1 - scale) / 2)
    return img.resize((size, size), Image.LANCZOS)


def adaptive_background(size):
    return gradient(size)


def main():
    res = "android/app/src/main/res"
    densities = {"mdpi": 1, "hdpi": 1.5, "xhdpi": 2, "xxhdpi": 3, "xxxhdpi": 4}
    for name, f in densities.items():
        d = f"{res}/mipmap-{name}"
        os.makedirs(d, exist_ok=True)
        tile(int(48 * f)).save(f"{d}/ic_launcher.png")
        adaptive_foreground(int(108 * f)).save(f"{d}/ic_launcher_foreground.png")
        adaptive_background(int(108 * f)).save(f"{d}/ic_launcher_background.png")
    os.makedirs(f"{res}/mipmap-anydpi-v26", exist_ok=True)
    with open(f"{res}/mipmap-anydpi-v26/ic_launcher.xml", "w") as fh:
        fh.write(
            '<?xml version="1.0" encoding="utf-8"?>\n'
            '<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
            '    <background android:drawable="@mipmap/ic_launcher_background" />\n'
            '    <foreground android:drawable="@mipmap/ic_launcher_foreground" />\n'
            '    <monochrome android:drawable="@mipmap/ic_launcher_foreground" />\n'
            "</adaptive-icon>\n"
        )

    # iOS: square, opaque (the system applies the mask).
    ios = "ios/Runner/Assets.xcassets/AppIcon.appiconset"
    if os.path.isdir(ios):
        contents = json.load(open(f"{ios}/Contents.json"))
        master = tile(1024, rounded=False).convert("RGB")
        for img in contents["images"]:
            fn = img.get("filename")
            if not fn:
                continue
            pts = float(img["size"].split("x")[0])
            scale = float(img["scale"].rstrip("x"))
            px = int(round(pts * scale))
            master.resize((px, px), Image.LANCZOS).save(f"{ios}/{fn}")
    tile(512).save("tool/icons/icon-512.png")


if __name__ == "__main__":
    main()
