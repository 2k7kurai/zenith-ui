from __future__ import annotations

import json
import math
import shutil
from pathlib import Path

from PIL import Image, ImageDraw, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[1]
PNG = ROOT / "assets" / "png"
STAGE = ROOT / "assets" / "_upload_stage"
MANIFEST = ROOT / "assets" / "manifest.json"

ACCENT = (138, 78, 232, 255)
ACCENT_DEEP = (92, 36, 196, 255)
ACCENT_SOFT = (176, 142, 242, 255)
ICON = (214, 204, 236, 255)
ICON_DIM = (168, 156, 204, 255)
WHITE = (255, 255, 255, 255)
KNOB = (236, 228, 255, 255)
TRACK_OFF = (28, 22, 48, 255)
TRACK_OFF_EDGE = (48, 38, 78, 255)

SS = 4  # supersample factor


def ensure_dirs() -> None:
    for folder in (
        PNG / "brand",
        PNG / "icons",
        PNG / "chrome",
        PNG / "controls",
        PNG / "decor",
        STAGE,
    ):
        folder.mkdir(parents=True, exist_ok=True)


def canvas(size: int, scale: int = SS) -> tuple[Image.Image, ImageDraw.ImageDraw, int]:
    px = size * scale
    img = Image.new("RGBA", (px, px), (0, 0, 0, 0))
    return img, ImageDraw.Draw(img), scale


def finish(img: Image.Image, size: int) -> Image.Image:
    return img.resize((size, size), Image.Resampling.LANCZOS)


def finish_wh(img: Image.Image, w: int, h: int) -> Image.Image:
    return img.resize((w, h), Image.Resampling.LANCZOS)


def save_asset(img: Image.Image, rel: str, purpose: str, entries: list[dict]) -> Path:
    path = PNG / rel
    path.parent.mkdir(parents=True, exist_ok=True)
    img.save(path, "PNG")
    stage_name = path.stem + ".png"
    shutil.copy2(path, STAGE / stage_name)
    entries.append(
        {
            "name": path.stem,
            "file": stage_name,
            "local_path": str(path.relative_to(ROOT)).replace("\\", "/"),
            "width": img.size[0],
            "height": img.size[1],
            "purpose": purpose,
        }
    )
    return path


def lerp(a: tuple[int, ...], b: tuple[int, ...], t: float) -> tuple[int, ...]:
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(len(a)))


def vertical_gradient(size: tuple[int, int], top: tuple[int, ...], bottom: tuple[int, ...]) -> Image.Image:
    w, h = size
    img = Image.new("RGBA", (w, h))
    px = img.load()
    for y in range(h):
        color = lerp(top, bottom, y / max(h - 1, 1))
        for x in range(w):
            px[x, y] = color
    return img


def apply_mask(fill: Image.Image, mask: Image.Image) -> Image.Image:
    out = Image.new("RGBA", fill.size, (0, 0, 0, 0))
    out.paste(fill, mask=mask)
    return out


def glow_copy(img: Image.Image, radius: int, color: tuple[int, int, int, int], strength: float = 1.0) -> Image.Image:
    alpha = img.split()[-1]
    glow = Image.new("RGBA", img.size, color)
    glow.putalpha(alpha.point(lambda a: int(min(255, a * strength))))
    return glow.filter(ImageFilter.GaussianBlur(radius))


def round_line(draw: ImageDraw.ImageDraw, pts, fill, width: int) -> None:
    draw.line(pts, fill=fill, width=width, joint="curve")
    r = width / 2
    for x, y in (pts[0], pts[-1]):
        draw.ellipse((x - r, y - r, x + r, y + r), fill=fill)


def circle(draw: ImageDraw.ImageDraw, cx, cy, r, outline=None, fill=None, width=1) -> None:
    box = (cx - r, cy - r, cx + r, cy + r)
    draw.ellipse(box, outline=outline, fill=fill, width=width)


def make_logo_mark() -> Image.Image:
    size = 256
    img, _draw, s = canvas(size)
    w = size * s
    mask = Image.new("L", (w, w), 0)
    md = ImageDraw.Draw(mask)

    def slab(points):
        md.polygon([(x * w, y * w) for x, y in points], fill=255)

    # Original italic Z: top bar, diagonal ribbon, bottom bar, plus a speed cut.
    slab([(0.20, 0.16), (0.84, 0.16), (0.74, 0.32), (0.12, 0.32)])
    slab([(0.62, 0.30), (0.78, 0.30), (0.40, 0.70), (0.24, 0.70)])
    slab([(0.18, 0.68), (0.80, 0.68), (0.90, 0.86), (0.28, 0.86)])
    # highlight facet on the top bar
    md.polygon(
        [(0.22 * w, 0.17 * w), (0.70 * w, 0.17 * w), (0.64 * w, 0.23 * w), (0.18 * w, 0.23 * w)],
        fill=180,
    )
    grad = vertical_gradient((w, w), (198, 132, 255, 255), (96, 38, 214, 255))
    mark = apply_mask(grad, mask)
    glow = glow_copy(mark, radius=max(8, 10 * s // 2), color=(156, 86, 255, 255), strength=0.7)
    out = Image.new("RGBA", (w, w), (0, 0, 0, 0))
    out = Image.alpha_composite(out, glow)
    out = Image.alpha_composite(out, mark)
    return finish(out, size)


def make_watermark() -> Image.Image:
    mark = make_logo_mark().resize((220, 220), Image.Resampling.LANCZOS)
    faded = Image.new("RGBA", mark.size, (0, 0, 0, 0))
    px = mark.load()
    out = faded.load()
    for y in range(mark.size[1]):
        for x in range(mark.size[0]):
            r, g, b, a = px[x, y]
            out[x, y] = (r, g, b, int(a * 0.22))
    canvas_img = Image.new("RGBA", (256, 256), (0, 0, 0, 0))
    canvas_img.paste(faded, (18, 18), faded)
    return canvas_img


def icon_crosshair() -> Image.Image:
    img, draw, s = canvas(128)
    c = 64 * s
    stroke = 7 * s
    circle(draw, c, c, 28 * s, outline=ICON, width=stroke)
    # ticks
    for dx, dy in ((0, -1), (0, 1), (-1, 0), (1, 0)):
        x1 = c + dx * 28 * s
        y1 = c + dy * 28 * s
        x2 = c + dx * 42 * s
        y2 = c + dy * 42 * s
        round_line(draw, [(x1, y1), (x2, y2)], ICON, stroke)
    circle(draw, c, c, 5 * s, fill=ICON)
    return finish(img, 128)


def icon_user() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    circle(draw, 64 * s, 44 * s, 16 * s, outline=ICON, width=stroke)
    # shoulders
    draw.arc((28 * s, 66 * s, 100 * s, 128 * s), start=200, end=340, fill=ICON, width=stroke)
    return finish(img, 128)


def icon_gear() -> Image.Image:
    img, draw, s = canvas(128)
    c = 64 * s
    teeth = 8
    outer = 38 * s
    inner = 27 * s
    hole = 11 * s
    pts = []
    for i in range(teeth):
        base = math.radians(-90 + i * (360 / teeth))
        step = math.radians(360 / teeth)
        for frac, radius in ((0.08, inner), (0.22, outer), (0.38, outer), (0.52, inner)):
            ang = base + step * frac
            pts.append((c + math.cos(ang) * radius, c + math.sin(ang) * radius))
    draw.line(pts + [pts[0]], fill=ICON, width=6 * s, joint="curve")
    circle(draw, c, c, hole, outline=ICON, width=6 * s)
    return finish(img, 128)


def icon_cube() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    top = [(64 * s, 22 * s), (104 * s, 44 * s), (64 * s, 66 * s), (24 * s, 44 * s)]
    left = [(24 * s, 44 * s), (64 * s, 66 * s), (64 * s, 108 * s), (24 * s, 86 * s)]
    right = [(104 * s, 44 * s), (64 * s, 66 * s), (64 * s, 108 * s), (104 * s, 86 * s)]
    for face in (top, left, right):
        draw.line(face + [face[0]], fill=ICON, width=stroke, joint="curve")
    return finish(img, 128)


def icon_layers() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    for i, y in enumerate((34, 58, 82)):
        shade = ICON if i == 0 else ICON_DIM
        diamond = [
            (64 * s, (y - 14) * s),
            (104 * s, y * s),
            (64 * s, (y + 14) * s),
            (24 * s, y * s),
        ]
        draw.line(diamond + [diamond[0]], fill=shade, width=stroke, joint="curve")
    return finish(img, 128)


def icon_palette() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    draw.ellipse((22 * s, 26 * s, 106 * s, 104 * s), outline=ICON, width=stroke)
    # thumb hole
    circle(draw, 46 * s, 78 * s, 9 * s, outline=ICON, width=stroke)
    for cx, cy in ((48, 46), (66, 40), (82, 50), (78, 68)):
        circle(draw, cx * s, cy * s, 4.5 * s, fill=ICON)
    return finish(img, 128)


def icon_sliders() -> Image.Image:
    img, draw, s = canvas(128)
    # three vertical faders
    bars = ((40, 38, 92), (64, 28, 92), (88, 50, 92))
    for x, top, bot in bars:
        round_line(draw, [(x * s, top * s), (x * s, bot * s)], ICON, 7 * s)
    knobs = ((40, 58), (64, 44), (88, 70))
    for x, y in knobs:
        draw.rounded_rectangle(
            ((x - 10) * s, (y - 6) * s, (x + 10) * s, (y + 6) * s),
            radius=4 * s,
            fill=ICON,
        )
    return finish(img, 128)


def icon_swords() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    # left blade
    round_line(draw, [(34 * s, 96 * s), (92 * s, 30 * s)], ICON, stroke)
    round_line(draw, [(28 * s, 86 * s), (44 * s, 102 * s)], ICON, stroke)
    # right blade
    round_line(draw, [(94 * s, 96 * s), (36 * s, 30 * s)], ICON, stroke)
    round_line(draw, [(100 * s, 86 * s), (84 * s, 102 * s)], ICON, stroke)
    # tips
    draw.polygon([(92 * s, 30 * s), (100 * s, 22 * s), (86 * s, 24 * s)], fill=ICON)
    draw.polygon([(36 * s, 30 * s), (28 * s, 22 * s), (42 * s, 24 * s)], fill=ICON)
    return finish(img, 128)


def icon_eye() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    draw.arc((18 * s, 36 * s, 110 * s, 92 * s), start=200, end=340, fill=ICON, width=stroke)
    draw.arc((18 * s, 36 * s, 110 * s, 92 * s), start=20, end=160, fill=ICON, width=stroke)
    circle(draw, 64 * s, 64 * s, 14 * s, outline=ICON, width=stroke)
    circle(draw, 64 * s, 64 * s, 5 * s, fill=ICON)
    return finish(img, 128)


def icon_run() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    circle(draw, 78 * s, 28 * s, 9 * s, outline=ICON, width=stroke)
    # torso / limbs as a running pose
    round_line(draw, [(74 * s, 40 * s), (60 * s, 68 * s)], ICON, stroke)
    round_line(draw, [(68 * s, 50 * s), (92 * s, 46 * s)], ICON, stroke)
    round_line(draw, [(68 * s, 50 * s), (46 * s, 62 * s)], ICON, stroke)
    round_line(draw, [(60 * s, 68 * s), (78 * s, 96 * s)], ICON, stroke)
    round_line(draw, [(60 * s, 68 * s), (40 * s, 92 * s)], ICON, stroke)
    return finish(img, 128)


def icon_minimize() -> Image.Image:
    img, draw, s = canvas(128)
    round_line(draw, [(34 * s, 64 * s), (94 * s, 64 * s)], ICON, 10 * s)
    return finish(img, 128)


def icon_close() -> Image.Image:
    img, draw, s = canvas(128)
    round_line(draw, [(38 * s, 38 * s), (90 * s, 90 * s)], ICON, 10 * s)
    round_line(draw, [(90 * s, 38 * s), (38 * s, 90 * s)], ICON, 10 * s)
    return finish(img, 128)


def icon_check() -> Image.Image:
    img, draw, s = canvas(128)
    round_line(draw, [(32 * s, 66 * s), (54 * s, 88 * s), (98 * s, 40 * s)], ICON, 10 * s)
    return finish(img, 128)


def icon_search() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 8 * s
    circle(draw, 56 * s, 56 * s, 24 * s, outline=ICON, width=stroke)
    round_line(draw, [(74 * s, 74 * s), (98 * s, 98 * s)], ICON, stroke)
    return finish(img, 128)


def icon_folder() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    draw.rounded_rectangle((22 * s, 42 * s, 106 * s, 100 * s), radius=8 * s, outline=ICON, width=stroke)
    draw.polygon(
        [(22 * s, 50 * s), (22 * s, 36 * s), (52 * s, 36 * s), (60 * s, 46 * s), (22 * s, 46 * s)],
        outline=ICON,
    )
    round_line(draw, [(22 * s, 50 * s), (60 * s, 50 * s)], ICON, stroke)
    return finish(img, 128)


def icon_bell() -> Image.Image:
    img, draw, s = canvas(128)
    stroke = 7 * s
    draw.arc((34 * s, 28 * s, 94 * s, 88 * s), start=200, end=340, fill=ICON, width=stroke)
    round_line(draw, [(36 * s, 62 * s), (36 * s, 82 * s), (92 * s, 82 * s), (92 * s, 62 * s)], ICON, stroke)
    circle(draw, 64 * s, 96 * s, 6 * s, fill=ICON)
    return finish(img, 128)


def make_toggle(on: bool) -> Image.Image:
    w, h = 88, 40
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    pad = 2 * SS
    box = (pad, pad, w * SS - pad, h * SS - pad)
    radius = (h * SS - pad * 2) // 2
    if on:
        track = Image.new("RGBA", img.size, (0, 0, 0, 0))
        td = ImageDraw.Draw(track)
        td.rounded_rectangle(box, radius=radius, fill=WHITE)
        grad = vertical_gradient(img.size, (168, 96, 255, 255), (104, 42, 214, 255))
        track = apply_mask(grad, track.split()[-1])
        glow = glow_copy(track, radius=10, color=(150, 80, 255, 220), strength=0.9)
        img = Image.alpha_composite(img, glow)
        img = Image.alpha_composite(img, track)
        knob_x = w * SS - pad - radius
    else:
        draw.rounded_rectangle(box, radius=radius, fill=TRACK_OFF, outline=TRACK_OFF_EDGE, width=SS)
        knob_x = pad + radius
    knob_r = radius - 4 * SS
    cy = h * SS // 2
    draw = ImageDraw.Draw(img)
    draw.ellipse((knob_x - knob_r, cy - knob_r, knob_x + knob_r, cy + knob_r), fill=KNOB)
    return finish_wh(img, w, h)


def make_toggle_knob() -> Image.Image:
    size = 64
    img, draw, s = canvas(size)
    c = 32 * s
    r = 22 * s
    draw.ellipse((c - r, c - r, c + r, c + r), fill=KNOB)
    return finish(img, size)


def make_slider_knob() -> Image.Image:
    size = 64
    img, draw, s = canvas(size)
    c = 32 * s
    r = 16 * s
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.ellipse((c - r - 6 * s, c - r - 6 * s, c + r + 6 * s, c + r + 6 * s), fill=(150, 90, 255, 160))
    glow = glow.filter(ImageFilter.GaussianBlur(6 * s))
    img = Image.alpha_composite(img, glow)
    draw = ImageDraw.Draw(img)
    draw.ellipse((c - r, c - r, c + r, c + r), fill=ACCENT)
    return finish(img, size)


def make_slider_track() -> Image.Image:
    w, h = 256, 16
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle((0, 4 * SS, w * SS, 12 * SS), radius=4 * SS, fill=(32, 26, 52, 255))
    return finish_wh(img, w, h)


def make_slider_fill() -> Image.Image:
    w, h = 256, 16
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    mask = Image.new("L", img.size, 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((0, 4 * SS, w * SS, 12 * SS), radius=4 * SS, fill=255)
    grad = Image.new("RGBA", img.size)
    px = grad.load()
    for x in range(img.size[0]):
        color = lerp((168, 96, 255, 255), (112, 48, 220, 255), x / max(img.size[0] - 1, 1))
        for y in range(img.size[1]):
            px[x, y] = color
    fill = apply_mask(grad, mask)
    return finish_wh(fill, w, h)


def make_value_pill() -> Image.Image:
    w, h = 72, 36
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle(
        (SS, SS, w * SS - SS, h * SS - SS),
        radius=8 * SS,
        fill=(16, 12, 28, 255),
        outline=(62, 48, 96, 255),
        width=SS,
    )
    return finish_wh(img, w, h)


def make_tab_active() -> Image.Image:
    w, h = 256, 72
    img = Image.new("RGBA", (w * SS, h * SS), (0, 0, 0, 0))
    mask = Image.new("L", img.size, 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle((2 * SS, 2 * SS, w * SS - 2 * SS, h * SS - 2 * SS), radius=12 * SS, fill=255)
    grad = Image.new("RGBA", img.size)
    px = grad.load()
    for y in range(img.size[1]):
        t = y / max(img.size[1] - 1, 1)
        color = lerp((126, 64, 220, 255), (78, 32, 168, 255), t)
        for x in range(img.size[0]):
            px[x, y] = color
    body = apply_mask(grad, mask)
    # right-edge highlight
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    od = ImageDraw.Draw(overlay)
    od.rounded_rectangle(
        (w * SS - 10 * SS, 8 * SS, w * SS - 4 * SS, h * SS - 8 * SS),
        radius=3 * SS,
        fill=(210, 180, 255, 90),
    )
    glow = glow_copy(body, radius=14, color=(140, 70, 255, 180), strength=0.7)
    out = Image.new("RGBA", img.size, (0, 0, 0, 0))
    out = Image.alpha_composite(out, glow)
    out = Image.alpha_composite(out, body)
    out = Image.alpha_composite(out, overlay)
    return finish_wh(out, w, h)


def make_close_chip() -> Image.Image:
    size = 64
    img, draw, s = canvas(size)
    draw.rounded_rectangle((8 * s, 8 * s, 56 * s, 56 * s), radius=10 * s, fill=(18, 12, 32, 255), outline=(70, 48, 110, 255), width=2 * s)
    return finish(img, size)


def make_window_glow() -> Image.Image:
    w, h = 1024, 640
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # outer glow ring
    glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    gd.rounded_rectangle((18, 18, w - 18, h - 18), radius=36, outline=(150, 80, 255, 255), width=10)
    glow = glow.filter(ImageFilter.GaussianBlur(16))
    border = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(border)
    bd.rounded_rectangle((28, 28, w - 28, h - 28), radius=28, outline=(168, 110, 255, 230), width=3)
    img = Image.alpha_composite(img, glow)
    img = Image.alpha_composite(img, border)
    return img


def make_backdrop() -> Image.Image:
    w, h = 1600, 900
    img = Image.new("RGBA", (w, h), (5, 3, 14, 255))
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    # atmospheric orbs
    blobs = [
        ((-80, -40, 520, 420), (70, 20, 140, 90)),
        ((1100, -80, 1700, 420), (90, 30, 170, 80)),
        ((200, 620, 900, 1040), (80, 24, 150, 70)),
        ((1180, 560, 1720, 980), (110, 40, 190, 85)),
    ]
    for box, color in blobs:
        draw.ellipse(box, fill=color)
    overlay = overlay.filter(ImageFilter.GaussianBlur(70))
    img = Image.alpha_composite(img, overlay)
    streaks = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    sd = ImageDraw.Draw(streaks)
    sd.polygon([(80, 0), (180, 0), (40, 220), (-40, 180)], fill=(140, 70, 255, 50))
    sd.polygon([(1480, 40), (1600, 0), (1600, 180), (1420, 220)], fill=(160, 80, 255, 55))
    sd.polygon([(0, 760), (160, 900), (0, 900)], fill=(130, 60, 240, 60))
    sd.polygon([(1600, 700), (1600, 900), (1420, 900)], fill=(150, 70, 255, 70))
    streaks = streaks.filter(ImageFilter.GaussianBlur(8))
    return Image.alpha_composite(img, streaks)


def make_corner(kind: str) -> Image.Image:
    size = 256
    img = Image.new("RGBA", (size * SS, size * SS), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    s = SS
    glow = Image.new("RGBA", img.size, (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)
    stroke = (186, 130, 255, 240)
    box = {
        "tl": (10 * s, 10 * s, 150 * s, 150 * s),
        "tr": (106 * s, 10 * s, 246 * s, 150 * s),
        "bl": (10 * s, 106 * s, 150 * s, 246 * s),
        "br": (106 * s, 106 * s, 246 * s, 246 * s),
    }[kind]
    start_end = {"tl": (180, 270), "tr": (270, 360), "bl": (90, 180), "br": (0, 90)}[kind]
    gd.arc(box, start=start_end[0], end=start_end[1], fill=(150, 80, 255, 220), width=14 * s)
    glow = glow.filter(ImageFilter.GaussianBlur(8 * s))
    draw.arc(box, start=start_end[0], end=start_end[1], fill=stroke, width=5 * s)
    if kind == "tl":
        draw.polygon([(0, 28 * s), (78 * s, 0), (118 * s, 0), (0, 78 * s)], fill=(150, 80, 255, 55))
    elif kind == "tr":
        draw.polygon([(150 * s, 0), (size * s, 0), (size * s, 70 * s), (186 * s, 36 * s)], fill=(150, 80, 255, 55))
        draw.line([(168 * s, 22 * s), (236 * s, 22 * s)], fill=(186, 130, 255, 160), width=3 * s)
    elif kind == "bl":
        draw.polygon([(0, 186 * s), (64 * s, 220 * s), (28 * s, size * s), (0, size * s)], fill=(150, 80, 255, 60))
    else:
        draw.polygon([(size * s, 168 * s), (size * s, size * s), (168 * s, size * s)], fill=(150, 80, 255, 70))
    out = Image.alpha_composite(glow, img)
    return finish(out, size)


def make_card_fill() -> Image.Image:
    w, h = 256, 256
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    draw.rounded_rectangle((4, 4, w - 4, h - 4), radius=18, fill=(10, 8, 20, 230), outline=(42, 32, 68, 255), width=2)
    return img


def make_header_sheen() -> Image.Image:
    w, h = 512, 96
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    overlay = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    draw.polygon([(300, 0), (512, 0), (512, 96), (360, 96)], fill=(90, 40, 170, 50))
    overlay = overlay.filter(ImageFilter.GaussianBlur(12))
    return Image.alpha_composite(img, overlay)


def try_font(size: int) -> ImageFont.ImageFont:
    candidates = [
        r"C:\Windows\Fonts\seguisb.ttf",
        r"C:\Windows\Fonts\segoeuib.ttf",
        r"C:\Windows\Fonts\arialbd.ttf",
        r"C:\Windows\Fonts\arial.ttf",
    ]
    for path in candidates:
        if Path(path).is_file():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


def make_wordmark() -> Image.Image:
    w, h = 512, 128
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    title = try_font(64)
    sub = try_font(22)
    draw.text((8, 8), "ZENITH", font=title, fill=(244, 240, 255, 255))
    # spaced immortal
    x = 10
    for ch in "IMMORTAL":
        draw.text((x, 82), ch, font=sub, fill=ACCENT)
        x += 28
    return img


def main() -> int:
    ensure_dirs()
    # wipe previous staged pngs only
    for old in STAGE.glob("*.png"):
        old.unlink()

    entries: list[dict] = []
    assets = [
        ("brand/logo_mark.png", make_logo_mark(), "Header Z mark"),
        ("brand/logo_watermark.png", make_watermark(), "Sidebar watermark"),
        ("brand/wordmark.png", make_wordmark(), "ZENITH IMMORTAL wordmark"),
        ("icons/icon_crosshair.png", icon_crosshair(), "Combat tab icon"),
        ("icons/icon_user.png", icon_user(), "Visuals tab icon"),
        ("icons/icon_gear.png", icon_gear(), "Movement tab icon"),
        ("icons/icon_cube.png", icon_cube(), "Misc tab/card icon"),
        ("icons/icon_layers.png", icon_layers(), "World tab icon"),
        ("icons/icon_palette.png", icon_palette(), "UI tab icon"),
        ("icons/icon_sliders.png", icon_sliders(), "Settings tab icon"),
        ("icons/icon_swords.png", icon_swords(), "Combat card icon"),
        ("icons/icon_eye.png", icon_eye(), "Visuals card icon"),
        ("icons/icon_run.png", icon_run(), "Movement card icon"),
        ("icons/icon_minimize.png", icon_minimize(), "Window minimize"),
        ("icons/icon_close.png", icon_close(), "Window close"),
        ("icons/icon_check.png", icon_check(), "Checkbox / confirm"),
        ("icons/icon_search.png", icon_search(), "Search field"),
        ("icons/icon_folder.png", icon_folder(), "Config / files"),
        ("icons/icon_bell.png", icon_bell(), "Notifications"),
        ("controls/toggle_on.png", make_toggle(True), "Toggle on"),
        ("controls/toggle_off.png", make_toggle(False), "Toggle off"),
        ("controls/toggle_knob.png", make_toggle_knob(), "Toggle knob"),
        ("controls/slider_knob.png", make_slider_knob(), "Slider knob"),
        ("controls/slider_track.png", make_slider_track(), "Slider track"),
        ("controls/slider_fill.png", make_slider_fill(), "Slider fill"),
        ("controls/value_pill.png", make_value_pill(), "Slider value box"),
        ("controls/tab_active.png", make_tab_active(), "Selected sidebar tab"),
        ("controls/close_chip.png", make_close_chip(), "Close button plate"),
        ("chrome/window_glow.png", make_window_glow(), "Window outer glow"),
        ("chrome/backdrop.png", make_backdrop(), "Atmospheric backdrop"),
        ("chrome/card_fill.png", make_card_fill(), "Card panel fill"),
        ("chrome/header_sheen.png", make_header_sheen(), "Header diagonal sheen"),
        ("decor/corner_tl.png", make_corner("tl"), "Top-left corner accent"),
        ("decor/corner_tr.png", make_corner("tr"), "Top-right corner accent"),
        ("decor/corner_bl.png", make_corner("bl"), "Bottom-left corner accent"),
        ("decor/corner_br.png", make_corner("br"), "Bottom-right corner accent"),
    ]
    for rel, img, purpose in assets:
        save_asset(img, rel, purpose, entries)

    MANIFEST.write_text(json.dumps({"assets": entries}, indent=2) + "\n", encoding="utf-8")
    print(f"Generated {len(entries)} assets -> {PNG}")
    print(f"Staged {len(list(STAGE.glob('*.png')))} PNGs -> {STAGE}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
