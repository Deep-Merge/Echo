"""Draws Echo's app icon: a melody line and its echo on a dark tile.

    python tools/app_icon.py            # writes the Windows icon and a 1024 px PNG
    python tools/app_icon.py --android  # writes the Android launcher icons

Large sizes show the original line (violet), its echo (peach, faint) and
the end dot; small sizes keep only a heavier violet line and the dot, so
they stay crisp in the taskbar.
"""

from __future__ import annotations

import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
ICO = ROOT / "apps/echo/windows/runner/resources/app_icon.ico"

VIOLET_LIGHT = (205, 196, 255)
VIOLET = (169, 155, 255)  # palette.reference
VIOLET_DEEP = (124, 106, 240)
PEACH = (255, 173, 135)  # palette.learner
BG_TOP = (36, 32, 62)
BG_BOTTOM = (11, 12, 18)


def _bezier(p0, p1, p2, p3, n=80):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 3 * p0 + 3 * (1 - t) ** 2 * t * p1 + 3 * (1 - t) * t**2 * p2 + t**3 * p3


def melody() -> np.ndarray:
    """A sentence's tune in unit coordinates: level, a rise to the stressed
    word, a fall, and a small lift at the end."""
    p = np.array
    segs = [
        (p([0.20, 0.60]), p([0.27, 0.60]), p([0.31, 0.60]), p([0.37, 0.52])),
        (p([0.37, 0.52]), p([0.42, 0.44]), p([0.44, 0.32]), p([0.51, 0.32])),
        (p([0.51, 0.32]), p([0.58, 0.32]), p([0.59, 0.64]), p([0.66, 0.64])),
        (p([0.66, 0.64]), p([0.71, 0.64]), p([0.72, 0.56]), p([0.76, 0.53])),
    ]
    return np.concatenate([_bezier(*s)[:-1] for s in segs] + [segs[-1][3][None]])


def squircle_mask(size: int, n: float = 5.0, inset: float = 0.04) -> Image.Image:
    c = (np.arange(size) + 0.5) / size * 2 - 1
    x, y = np.meshgrid(c, c)
    r = 1 - inset
    inside = (np.abs(x / r) ** n + np.abs(y / r) ** n) <= 1
    return Image.fromarray((inside * 255).astype(np.uint8), "L")


def vertical_gradient(size: int, top, bottom) -> Image.Image:
    t = np.linspace(0, 1, size)[:, None, None]
    rows = (1 - t) * np.array(top) + t * np.array(bottom)
    return Image.fromarray(np.broadcast_to(rows, (size, size, 3)).astype(np.uint8), "RGB")


def stroke(size: int, pts: np.ndarray, width: float) -> Image.Image:
    """A round-capped stroke along `pts`, stamped as overlapping discs:
    smooth everywhere (PIL's own wide lines fray at the joins)."""
    m = Image.new("L", (size, size), 0)
    d = ImageDraw.Draw(m)
    xy = pts * size
    r = width * size / 2
    seg = np.diff(xy, axis=0)
    for (x0, y0), (dx, dy) in zip(xy[:-1], seg):
        n = max(1, int(np.hypot(dx, dy) / (r * 0.15)))
        for k in range(n):
            x, y = x0 + dx * k / n, y0 + dy * k / n
            d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    x, y = xy[-1]
    d.ellipse((x - r, y - r, x + r, y + r), fill=255)
    return m


def dot(size: int, at, radius: float) -> Image.Image:
    m = Image.new("L", (size, size), 0)
    x, y, r = at[0] * size, at[1] * size, radius * size
    ImageDraw.Draw(m).ellipse((x - r, y - r, x + r, y + r), fill=255)
    return m


def paint(base: Image.Image, mask: Image.Image, color, alpha: float = 1.0) -> Image.Image:
    layer = Image.new("RGBA", base.size, color + (0,))
    layer.putalpha(mask.point(lambda v: round(v * alpha)))
    return Image.alpha_composite(base, layer)


def background(s: int) -> Image.Image:
    """The dark tile's fill, edge to edge: a gradient with a soft violet
    light behind the line, upper middle."""
    bg = vertical_gradient(s, BG_TOP, BG_BOTTOM).convert("RGBA")
    c = (np.arange(s) + 0.5) / s
    x, y = np.meshgrid(c, c)
    light = np.clip(1 - np.hypot((x - 0.5) / 0.55, (y - 0.38) / 0.45), 0, 1) ** 2
    return paint(bg, Image.fromarray((light * 255).astype(np.uint8), "L"), VIOLET_DEEP, 0.28)


def motif(img: Image.Image, detailed: bool, tile: Image.Image, scale: float = 1.0, mono: bool = False) -> Image.Image:
    """The melody line, its echo and the end dot on [img], within [tile];
    [scale] shrinks it about the centre. [mono]: white line and dot only."""
    s = img.size[0]
    # Small icons: the motif larger and heavier, without the echo line.
    zoom = (1.0 if detailed else 1.22) * scale
    pts = (melody() - 0.5) * zoom + 0.5 + np.array([0.0, 0.02]) * scale
    width = (0.040 if detailed else 0.085) * scale
    end = pts[-1]
    d = dot(s, end + np.array([0.06, -0.025]) * zoom, (0.034 if detailed else 0.068) * scale)
    if mono:
        return paint(paint(img, stroke(s, pts, width), (255, 255, 255)), d, (255, 255, 255))

    if detailed:
        echo = pts + np.array([0.03, 0.07]) * scale
        img = paint(img, ImageChops.multiply(stroke(s, echo, 0.020 * scale), tile), PEACH, 0.62)

    line = stroke(s, pts, width)
    glow = line.filter(ImageFilter.GaussianBlur(s * 0.03 * scale))
    img = paint(img, ImageChops.multiply(glow, tile), VIOLET, 0.55)
    # The line itself, lighter at the peak than at the ends.
    grad = vertical_gradient(s, VIOLET_LIGHT, VIOLET_DEEP).convert("RGBA")
    grad.putalpha(line)
    img = Image.alpha_composite(img, grad)

    img = paint(img, d.filter(ImageFilter.GaussianBlur(s * 0.02 * scale)), PEACH, 0.5)
    return paint(img, d, PEACH)


def draw(size: int, detailed: bool) -> Image.Image:
    s = size * 4  # supersample, then scale down
    tile = squircle_mask(s)
    img = Image.new("RGBA", (s, s), (0, 0, 0, 0))
    img.paste(background(s), (0, 0), tile)
    y = np.meshgrid((np.arange(s) + 0.5) / s, (np.arange(s) + 0.5) / s)[1]

    # A hairline of light along the top edge, for depth.
    rim = ImageChops.subtract(tile, squircle_mask(s, inset=0.04 + 3 / 1024 * (4 if detailed else 6)))
    fade = Image.fromarray((np.clip(1.2 - y * 2.2, 0, 1) * 255).astype(np.uint8), "L")
    img = paint(img, ImageChops.multiply(rim, fade), (255, 255, 255), 0.14)
    img = motif(img, detailed, tile)
    return img.resize((size, size), Image.LANCZOS)


ANDROID_RES = ROOT / "apps/echo/android/app/src/main/res"
# Launcher icon sizes in px per density: the legacy square icon is 48 dp,
# an adaptive icon's layers 108 dp.
DENSITIES = {"mdpi": 1.0, "hdpi": 1.5, "xhdpi": 2.0, "xxhdpi": 3.0, "xxxhdpi": 4.0}
# The adaptive icon shows the middle 72 of its 108 dp, masked to the
# launcher's shape: the tile's motif scaled to sit in that window.
ADAPTIVE_SCALE = 0.70

ADAPTIVE_XML = """<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@mipmap/ic_launcher_background" />
    <foreground android:drawable="@mipmap/ic_launcher_foreground" />
    <monochrome android:drawable="@mipmap/ic_launcher_monochrome" />
</adaptive-icon>
"""


def android() -> None:
    """Legacy icons for old Android; background, foreground and monochrome
    layers for the adaptive icon (Android 8+; monochrome for themed icons)."""
    for name, k in DENSITIES.items():
        folder = ANDROID_RES / f"mipmap-{name}"
        folder.mkdir(parents=True, exist_ok=True)
        n = round(48 * k)
        draw(n, detailed=n >= 96).save(folder / "ic_launcher.png")
        a = round(108 * k)
        s = a * 4
        full = Image.new("L", (s, s), 255)
        background(s).resize((a, a), Image.LANCZOS).save(folder / "ic_launcher_background.png")
        clear = Image.new("RGBA", (s, s), (0, 0, 0, 0))
        motif(clear, True, full, ADAPTIVE_SCALE).resize((a, a), Image.LANCZOS).save(folder / "ic_launcher_foreground.png")
        motif(clear, True, full, ADAPTIVE_SCALE, mono=True).resize((a, a), Image.LANCZOS).save(folder / "ic_launcher_monochrome.png")
    anydpi = ANDROID_RES / "mipmap-anydpi-v26"
    anydpi.mkdir(parents=True, exist_ok=True)
    (anydpi / "ic_launcher.xml").write_text(ADAPTIVE_XML, encoding="utf-8")
    print(f"wrote {ANDROID_RES.relative_to(ROOT)}/mipmap-*")


def main(out_png: Path | None = None) -> None:
    sizes = [16, 20, 24, 32, 40, 48, 64, 96, 128, 256]
    images = [draw(n, detailed=n >= 48) for n in sizes]
    images[-1].save(ICO, sizes=[(n, n) for n in sizes], append_images=images[:-1])
    big = draw(1024, detailed=True)
    if out_png:
        big.save(out_png)
        strip = Image.new("RGBA", (sum(sizes) + 10 * len(sizes), 256), (40, 40, 44, 255))
        x = 0
        for im in images:
            strip.alpha_composite(im, (x, 256 - im.height))
            x += im.width + 10
        strip.save(out_png.with_name(out_png.stem + "_sizes.png"))
    print(f"wrote {ICO.relative_to(ROOT)}")


if __name__ == "__main__":
    if sys.argv[1:] == ["--android"]:
        android()
    else:
        main(Path(sys.argv[1]) if len(sys.argv) > 1 else None)
