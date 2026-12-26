from __future__ import annotations

import argparse
import gzip
import json
import os
import re
import sys
import time
from pathlib import Path
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
ENV_PATH = Path(__file__).resolve().parent / "decal_upload.env"
DELIVERY_URL = "https://apis.roblox.com/asset-delivery-api/v1/assetId/{assetId}"
ID_IN_URL = re.compile(
    r"(?:rbxassetid://|asset/?\?id=|/asset/\?id=)(\d+)",
    re.IGNORECASE,
)


def load_env(path: Path) -> dict[str, str]:
    values: dict[str, str] = {}
    if not path.is_file():
        return values
    for raw in path.read_text(encoding="utf-8").splitlines():
        line = raw.strip()
        if not line or line.startswith("#") or "=" not in line:
            continue
        key, value = line.split("=", 1)
        values[key.strip()] = value.strip().strip('"').strip("'")
    return values


def http_bytes(url: str, api_key: str | None = None, timeout: int = 60) -> tuple[bytes, str]:
    headers = {
        "Accept": "*/*",
        "User-Agent": "ZenithUI-TextureResolver/1.0",
    }
    if api_key:
        headers["x-api-key"] = api_key
    req = Request(url, headers=headers, method="GET")
    try:
        with urlopen(req, timeout=timeout) as resp:
            content_type = resp.headers.get("Content-Type", "")
            return resp.read(), content_type
    except HTTPError as err:
        detail = err.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"HTTP {err.code} {err.reason}: {detail}") from err
    except URLError as err:
        raise RuntimeError(f"Network error: {err.reason}") from err


def http_json(url: str, api_key: str) -> dict[str, Any]:
    body, _ctype = http_bytes(url, api_key)
    text = body.decode("utf-8", errors="replace")
    if not text:
        return {}
    data = json.loads(text)
    if not isinstance(data, dict):
        raise RuntimeError(f"Expected JSON object from {url}")
    return data


def load_json(path: Path) -> dict[str, Any]:
    if not path.is_file():
        return {"uploads": {}}
    try:
        data = json.loads(path.read_text(encoding="utf-8"))
    except json.JSONDecodeError:
        return {"uploads": {}}
    if not isinstance(data, dict):
        return {"uploads": {}}
    if not isinstance(data.get("uploads"), dict):
        data["uploads"] = {}
    return data


def save_json(path: Path, data: dict[str, Any]) -> None:
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def maybe_decompress(content: bytes) -> bytes:
    if content[:2] == b"\x1f\x8b":
        return gzip.decompress(content)
    return content


def extract_image_id(content: bytes, content_type: str) -> str | None:
    content = maybe_decompress(content)
    head = content[:16]
    if head.startswith(b"\x89PNG") or head.startswith(b"\xff\xd8\xff") or head.startswith(b"GIF"):
        return None
    text = content.decode("utf-8", errors="replace")
    if "<roblox" in text.lower() or "Texture" in text or "rbxassetid://" in text:
        for match in ID_IN_URL.finditer(text):
            found = match.group(1)
            if found and found != "0":
                return found
    ascii_blob = "".join(chr(b) if 32 <= b < 127 else " " for b in content)
    for match in ID_IN_URL.finditer(ascii_blob):
        found = match.group(1)
        if found and found != "0":
            return found
    return None


def resolve_image_id(api_key: str, decal_id: str) -> str:
    meta = http_json(DELIVERY_URL.format(assetId=decal_id), api_key)
    location = meta.get("location")
    if not isinstance(location, str) or not location:
        locations = meta.get("locations")
        if isinstance(locations, list) and locations:
            first = locations[0]
            if isinstance(first, dict):
                location = first.get("location")
    if not isinstance(location, str) or not location:
        raise RuntimeError(f"No content location for decal {decal_id}: {meta}")

    content, content_type = http_bytes(location)
    content = maybe_decompress(content)
    image_id = extract_image_id(content, content_type)
    if image_id:
        if image_id == str(decal_id):
            raise RuntimeError(f"Decal {decal_id} XML pointed at itself")
        return image_id

    if content[:8] == b"\x89PNG\r\n\x1a\n" or content[:3] == b"\xff\xd8\xff":
        return str(decal_id)
    raise RuntimeError(f"Could not find Texture id in decal {decal_id} ({content_type}, {len(content)} bytes)")


def main() -> int:
    parser = argparse.ArgumentParser(description="Resolve image/texture IDs from uploaded Zenith UI decals.")
    parser.add_argument("--folder", default=str(ROOT / "assets" / "_upload_stage"), help="Folder with upload_progress.json")
    parser.add_argument("--delay", type=float, default=0.4, help="Seconds between lookups")
    parser.add_argument("--force", action="store_true", help="Re-resolve files that already have an image id")
    args = parser.parse_args()

    env = load_env(ENV_PATH)
    api_key = os.environ.get("ROBLOX_API_KEY") or env.get("ROBLOX_API_KEY", "")
    if not api_key:
        print("Missing ROBLOX_API_KEY.")
        print(f"Put it in {ENV_PATH} (same file as the uploader).")
        print("Creator Dashboard → Credentials → add asset delivery Read if lookups fail.")
        return 1

    folder = Path(args.folder)
    progress_path = folder / "upload_progress.json"
    progress = load_json(progress_path)
    uploads: dict[str, Any] = progress["uploads"]
    if not uploads:
        print(f"No uploads in {progress_path}")
        return 1

    out_path = folder / "texture_ids.json"
    out = load_json(out_path)
    resolved: dict[str, Any] = out["uploads"]

    pending: list[tuple[str, dict[str, Any]]] = []
    for name, row in uploads.items():
        if not isinstance(row, dict):
            continue
        if not args.force and name in resolved and str(resolved[name].get("imageId") or ""):
            continue
        pending.append((name, row))

    print(f"Logged decals {len(uploads)}  ·  already resolved {len(uploads) - len(pending)}  ·  remaining {len(pending)}")
    failed = 0
    for index, (name, row) in enumerate(pending):
        decal_id = str(row.get("id") or "")
        print(f"[{index + 1}/{len(pending)}] {name}  decal {decal_id}")
        try:
            image_id = resolve_image_id(api_key, decal_id)
        except RuntimeError as err:
            print(f"  FAILED: {err}")
            failed += 1
            message = str(err)
            if "429" in message or "rate" in message.lower():
                print("  rate limited — waiting 20s")
                time.sleep(20)
            continue
        record = {
            "file": name,
            "stem": row.get("stem") or Path(name).stem,
            "decalId": decal_id,
            "imageId": image_id,
            "rbxassetid": f"rbxassetid://{image_id}",
        }
        resolved[name] = record
        row["imageId"] = image_id
        row["imageRbxassetid"] = f"rbxassetid://{image_id}"
        save_json(out_path, out)
        save_json(progress_path, progress)
        print(f"  texture {image_id}")
        if index + 1 < len(pending) and args.delay > 0:
            time.sleep(args.delay)

    print(f"Done. Texture IDs saved to {out_path}")
    if failed:
        print(f"{failed} failed — rerun to retry those.")
        return 1
    print("Wire image IDs from texture_ids.json into the UI library.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
