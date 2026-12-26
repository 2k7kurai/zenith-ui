from __future__ import annotations

import argparse
import json
import mimetypes
import os
import sys
import time
import uuid
from pathlib import Path
from typing import Any
from urllib.error import HTTPError, URLError
from urllib.request import Request, urlopen

ROOT = Path(__file__).resolve().parents[1]
ENV_PATH = Path(__file__).resolve().parent / "decal_upload.env"
CREATE_URL = "https://apis.roblox.com/assets/v1/assets"
OPERATION_URL = "https://apis.roblox.com/assets/v1/operations/{op}"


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


def pretty_name(stem: str) -> str:
    words = stem.replace("-", " ").replace("_", " ").split()
    return "ZenithUI " + " ".join(word.capitalize() for word in words)


def encode_multipart(fields: dict[str, str], filename: str, file_bytes: bytes, content_type: str) -> tuple[bytes, str]:
    boundary = f"----ZenithUIDecal{uuid.uuid4().hex}"
    chunks: list[bytes] = []
    for key, value in fields.items():
        chunks.append(f"--{boundary}\r\n".encode())
        chunks.append(f'Content-Disposition: form-data; name="{key}"\r\n\r\n'.encode())
        chunks.append(value.encode("utf-8"))
        chunks.append(b"\r\n")
    chunks.append(f"--{boundary}\r\n".encode())
    chunks.append(
        f'Content-Disposition: form-data; name="fileContent"; filename="{filename}"\r\n'.encode()
    )
    chunks.append(f"Content-Type: {content_type}\r\n\r\n".encode())
    chunks.append(file_bytes)
    chunks.append(b"\r\n")
    chunks.append(f"--{boundary}--\r\n".encode())
    return b"".join(chunks), f"multipart/form-data; boundary={boundary}"


def http_json(url: str, api_key: str, data: bytes | None = None, content_type: str | None = None) -> dict[str, Any]:
    headers = {"x-api-key": api_key, "Accept": "application/json"}
    if content_type:
        headers["Content-Type"] = content_type
    req = Request(url, data=data, headers=headers, method="POST" if data is not None else "GET")
    try:
        with urlopen(req, timeout=60) as resp:
            body = resp.read().decode("utf-8")
            return json.loads(body) if body else {}
    except HTTPError as err:
        detail = err.read().decode("utf-8", errors="replace")
        raise RuntimeError(f"HTTP {err.code} {err.reason}: {detail}") from err
    except URLError as err:
        raise RuntimeError(f"Network error: {err.reason}") from err


def creator_payload(user_id: str, group_id: str) -> dict[str, str]:
    if group_id:
        return {"groupId": group_id}
    return {"userId": user_id}


def start_upload(api_key: str, user_id: str, group_id: str, path: Path) -> str:
    meta = {
        "assetType": "Decal",
        "displayName": pretty_name(path.stem)[:50],
        "description": "Zenith Immortal UI. Auto-uploaded.",
        "creationContext": {"creator": creator_payload(user_id, group_id)},
    }
    file_bytes = path.read_bytes()
    content_type = mimetypes.guess_type(path.name)[0] or "image/png"
    body, header = encode_multipart({"request": json.dumps(meta)}, path.name, file_bytes, content_type)
    result = http_json(CREATE_URL, api_key, body, header)
    op_path = result.get("path")
    if isinstance(op_path, str) and op_path.startswith("operations/"):
        return op_path.split("/", 1)[1]
    op_id = result.get("operationId") or result.get("id")
    if not op_id:
        raise RuntimeError(f"No operation id in response: {result}")
    return str(op_id)


def poll_operation(api_key: str, op_id: str) -> dict[str, Any]:
    url = OPERATION_URL.format(op=op_id)
    deadline = time.time() + 90
    while time.time() < deadline:
        result = http_json(url, api_key)
        if result.get("done") is True:
            return result
        time.sleep(2)
    raise RuntimeError(f"Timed out waiting for operation {op_id}")


def asset_id_from_operation(result: dict[str, Any]) -> str:
    response = result.get("response")
    if not isinstance(response, dict):
        error = result.get("error") or result.get("status")
        raise RuntimeError(f"Upload failed: {error or result}")
    asset_id = response.get("assetId")
    if not asset_id:
        path = response.get("path")
        if isinstance(path, str) and path.startswith("assets/"):
            asset_id = path.split("/", 1)[1]
    if not asset_id:
        raise RuntimeError(f"No assetId in operation: {result}")
    return str(asset_id)


def load_progress(path: Path) -> dict[str, Any]:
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


def save_progress(path: Path, data: dict[str, Any]) -> None:
    path.write_text(json.dumps(data, indent=2) + "\n", encoding="utf-8")


def wait_delay(seconds: float, remaining: int) -> None:
    if seconds <= 0 or remaining <= 0:
        return
    mins = remaining * seconds / 60
    print(f"  waiting {int(seconds)}s  ·  ~{mins:.0f} min left", flush=True)
    time.sleep(seconds)


def main() -> int:
    parser = argparse.ArgumentParser(description="Upload Zenith UI PNGs as Roblox decals.")
    parser.add_argument("--folder", default=str(ROOT / "assets" / "_upload_stage"), help="Folder of PNG files")
    parser.add_argument("--delay", type=float, default=None, help="Seconds between uploads")
    parser.add_argument("--dry-run", action="store_true", help="List files without uploading")
    args = parser.parse_args()

    env = load_env(ENV_PATH)
    api_key = os.environ.get("ROBLOX_API_KEY") or env.get("ROBLOX_API_KEY", "")
    user_id = os.environ.get("ROBLOX_USER_ID") or env.get("ROBLOX_USER_ID", "")
    group_id = os.environ.get("ROBLOX_GROUP_ID") or env.get("ROBLOX_GROUP_ID", "")
    delay = args.delay if args.delay is not None else float(env.get("DELAY_SECONDS") or 30)

    folder = Path(args.folder)
    files = sorted(folder.glob("*.png"))
    if not files:
        print(f"No PNG files in {folder}")
        return 1

    progress_path = folder / "upload_progress.json"
    progress = load_progress(progress_path)
    uploads: dict[str, Any] = progress["uploads"]

    pending = [path for path in files if path.name not in uploads]
    print(f"Found {len(files)} PNGs  ·  {len(uploads)} already uploaded  ·  {len(pending)} remaining", flush=True)
    if args.dry_run:
        for path in pending:
            print(f"  {path.name} -> {pretty_name(path.stem)}")
        return 0

    if not api_key or (not user_id and not group_id):
        print("Missing credentials.")
        print(f"Copy {ENV_PATH.name}.example to {ENV_PATH.name} and fill ROBLOX_API_KEY / ROBLOX_USER_ID")
        return 1

    for index, path in enumerate(pending):
        print(f"[{index + 1}/{len(pending)}] {path.name}", flush=True)
        try:
            op_id = start_upload(api_key, user_id, group_id, path)
            result = poll_operation(api_key, op_id)
            asset_id = asset_id_from_operation(result)
        except RuntimeError as err:
            message = str(err)
            print(f"  FAILED: {message}", flush=True)
            if "429" in message or "rate" in message.lower():
                print("  rate limited — waiting 90s then stop (rerun to continue)", flush=True)
                time.sleep(90)
            return 1
        uploads[path.name] = {
            "id": asset_id,
            "rbxassetid": f"rbxassetid://{asset_id}",
            "name": pretty_name(path.stem),
            "stem": path.stem,
        }
        save_progress(progress_path, progress)
        print(f"  decal {asset_id}", flush=True)
        wait_delay(delay, len(pending) - index - 1)

    ids_path = folder / "uploaded_ids.json"
    save_progress(ids_path, {"uploads": uploads})
    print(f"Done. IDs saved to {ids_path}", flush=True)
    return 0


if __name__ == "__main__":
    sys.exit(main())
