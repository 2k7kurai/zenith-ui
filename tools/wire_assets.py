from __future__ import annotations

import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
TEXTURES = ROOT / "assets" / "_upload_stage" / "texture_ids.json"
PROGRESS = ROOT / "assets" / "_upload_stage" / "upload_progress.json"
OUT = ROOT / "src" / "Assets.lua"

STEM_TO_KEY = {
    "logo_mark": "LogoMark",
    "mini_logo": "MiniLogo",
    "logo_watermark": "LogoWatermark",
    "wordmark": "Wordmark",
    "icon_crosshair": "IconCrosshair",
    "icon_user": "IconUser",
    "icon_gear": "IconGear",
    "icon_cube": "IconCube",
    "icon_layers": "IconLayers",
    "icon_palette": "IconPalette",
    "icon_sliders": "IconSliders",
    "icon_swords": "IconSwords",
    "icon_eye": "IconEye",
    "icon_run": "IconRun",
    "icon_minimize": "IconMinimize",
    "icon_close": "IconClose",
    "icon_check": "IconCheck",
    "icon_search": "IconSearch",
    "icon_folder": "IconFolder",
    "icon_bell": "IconBell",
    "toggle_on": "ToggleOn",
    "toggle_off": "ToggleOff",
    "toggle_knob": "ToggleKnob",
    "slider_knob": "SliderKnob",
    "slider_track": "SliderTrack",
    "slider_fill": "SliderFill",
    "value_pill": "ValuePill",
    "tab_active": "TabActive",
    "close_chip": "CloseChip",
    "window_glow": "WindowGlow",
    "backdrop": "Backdrop",
    "card_fill": "CardFill",
    "header_sheen": "HeaderSheen",
    "corner_tl": "CornerTL",
    "corner_tr": "CornerTR",
    "corner_bl": "CornerBL",
    "corner_br": "CornerBR",
    "cursor": "Cursor",
    "ui_glow": "UiGlow",
}


def load_ids() -> dict[str, str]:
    ids: dict[str, str] = {}
    source = TEXTURES if TEXTURES.is_file() else PROGRESS
    if not source.is_file():
        raise SystemExit(f"Missing {TEXTURES} and {PROGRESS}")
    data = json.loads(source.read_text(encoding="utf-8"))
    uploads = data.get("uploads") or {}
    for filename, row in uploads.items():
        if not isinstance(row, dict):
            continue
        stem = row.get("stem") or Path(filename).stem
        image_id = row.get("imageId") or row.get("id")
        if stem in STEM_TO_KEY and image_id:
            ids[STEM_TO_KEY[stem]] = str(image_id)
    return ids


def main() -> int:
    ids = load_ids()
    missing = [key for key in STEM_TO_KEY.values() if key not in ids]
    lines = [
        "return {",
    ]
    for key in STEM_TO_KEY.values():
        image_id = ids.get(key, "")
        value = f"rbxassetid://{image_id}" if image_id else ""
        lines.append(f'\t{key} = "{value}",')
    lines.append("}")
    lines.append("")
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_text("\n".join(lines), encoding="utf-8")
    print(f"Wrote {OUT} ({len(ids)} ids)")
    if missing:
        print("Missing:", ", ".join(missing))
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
