from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFilter

ROOT = Path(__file__).resolve().parents[1]
CURSOR_OUT = ROOT / "assets" / "png" / "controls" / "cursor.png"
GLOW_OUT = ROOT / "assets" / "png" / "controls" / "cursor_glow.png"

SIZE = 128
SS = 8
W = SIZE * SS

# Pointer in 128px space. The tip is the hotspot.
POLY = [
    (10.0, 8.0),
    (10.0, 90.0),
    (29.0, 71.5),
    (43.0, 112.0),
    (57.5, 105.5),
    (42.0, 66.5),
    (76.0, 66.5),
]


def scaled(points: list[tuple[float, float]]) -> list[tuple[float, float]]:
    return [(x * SS, y * SS) for x, y in points]


def mask_from(points: list[tuple[float, float]], inflate: float = 0) -> Image.Image:
    mask = Image.new("L", (W, W), 0)
    draw = ImageDraw.Draw(mask)
    pts = scaled(points)
    draw.polygon(pts, fill=255)
    if inflate:
        width = max(1, int(round(inflate * SS)))
        draw.line(pts + [pts[0]], fill=255, width=width, joint="curve")
        radius = width / 2
        for x, y in pts:
            draw.ellipse((x - radius, y - radius, x + radius, y + radius), fill=255)
    return mask


def gradient(top: tuple[int, ...], bottom: tuple[int, ...]) -> Image.Image:
    img = Image.new("RGBA", (W, W))
    px = img.load()
    for y in range(W):
        t = y / (W - 1)
        color = tuple(int(top[i] + (bottom[i] - top[i]) * t) for i in range(4))
        for x in range(W):
            px[x, y] = color
    return img


def colorize(mask: Image.Image, color: tuple[int, int, int, int]) -> Image.Image:
    img = Image.new("RGBA", (W, W), color)
    img.putalpha(mask.point(lambda a: int(a * color[3] / 255)))
    return img


def render_cursor() -> Image.Image:
    fill_mask = mask_from(POLY)
    outer_mask = mask_from(POLY, inflate=2.2)
    rim_mask = mask_from(POLY, inflate=0.9)

    dark = colorize(outer_mask, (8, 4, 20, 240))
    rim = colorize(rim_mask, (206, 154, 255, 255))

    grad = gradient((220, 176, 255, 255), (98, 40, 204, 255))
    fill = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    fill.paste(grad, mask=fill_mask)

    sheen = Image.new("L", (W, W), 0)
    sd = ImageDraw.Draw(sheen)
    sd.polygon(
        scaled(
            [
                (14.0, 14.0),
                (14.0, 34.0),
                (20.5, 34.0),
                (48.0, 16.5),
                (42.0, 13.0),
            ]
        ),
        fill=120,
    )
    sheen = sheen.filter(ImageFilter.GaussianBlur(radius=max(1, SS // 2)))
    sheen = ImageChops.multiply(sheen, fill_mask)
    highlight = colorize(sheen, (255, 250, 255, 255))

    edge = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    ed = ImageDraw.Draw(edge)
    pts = scaled(POLY)
    ed.line(
        pts + [pts[0]],
        fill=(255, 240, 255, 170),
        width=max(1, int(round(0.9 * SS))),
        joint="curve",
    )
    edge.putalpha(ImageChops.multiply(edge.split()[-1], fill_mask))

    canvas = Image.new("RGBA", (W, W), (0, 0, 0, 0))
    for layer in (dark, rim, fill, highlight, edge):
        canvas = Image.alpha_composite(canvas, layer)
    return canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def render_glow() -> Image.Image:
    size = 128
    img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    px = img.load()
    cx = cy = (size - 1) / 2
    radius = size * 0.48
    for y in range(size):
        for x in range(size):
            dist = math.hypot(x - cx, y - cy) / radius
            if dist >= 1:
                continue
            # Soft core that falls off quickly, then a wide faint halo.
            falloff = (1 - dist) ** 2.15
            halo = (1 - dist) ** 1.15
            alpha = int(min(255, 150 * falloff + 70 * halo * (1 - dist)))
            px[x, y] = (168, 96, 255, alpha)
    return img.filter(ImageFilter.GaussianBlur(radius=1.2))


def main() -> None:
    CURSOR_OUT.parent.mkdir(parents=True, exist_ok=True)
    cursor = render_cursor()
    glow = render_glow()
    cursor.save(CURSOR_OUT, "PNG")
    glow.save(GLOW_OUT, "PNG")
    print(f"saved {CURSOR_OUT} bbox {cursor.split()[-1].getbbox()}")
    print(f"saved {GLOW_OUT} bbox {glow.split()[-1].getbbox()}")


if __name__ == "__main__":
    main()
