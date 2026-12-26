from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
SRC = ROOT / "src"
DEMO = ROOT / "demo" / "Demo.lua"
DIST = ROOT / "dist"


def wrap_assets(src: str) -> str:
    body = src.replace("return {", "local Assets = {", 1)
    if body.rstrip().endswith("}"):
        body = body.rstrip()
    return body + "\n"


def main() -> int:
    DIST.mkdir(parents=True, exist_ok=True)
    assets = (SRC / "Assets.lua").read_text(encoding="utf-8")
    lib = (SRC / "ZenithUI.lua").read_text(encoding="utf-8")
    # Replace the require-based asset load with the bundled table.
    lib = lib.replace(
        """local Assets = {}
do
	local ok, loaded = pcall(function()
		local host = script
		if host and host.Parent and host.Parent:FindFirstChild("Assets") then
			return require(host.Parent.Assets)
		end
		return nil
	end)
	if ok and type(loaded) == "table" then
		Assets = loaded
	end
end
ZenithUI.Assets = Assets
""",
        "ZenithUI.Assets = Assets\n",
    )
    if "local Assets = {}" in lib:
        raise SystemExit("Failed to strip module asset loader from library bundle")
    bundled_lib = wrap_assets(assets) + "\n" + lib.replace("return ZenithUI\n", "return ZenithUI\n")
    # Ensure Assets local exists before library uses it.
    if "local Assets = {" not in bundled_lib:
        raise SystemExit("Asset bundle failed")
    (DIST / "ZenithUI.lua").write_text(bundled_lib, encoding="utf-8")

    demo = DEMO.read_text(encoding="utf-8")
    demo = demo.replace(
        """local function loadLibrary()
	if script and script.Parent and script.Parent.Parent and script.Parent.Parent:FindFirstChild("src") then
		return require(script.Parent.Parent.src.ZenithUI)
	end
	return ZenithUI or error("ZenithUI missing")
end

local ZenithUI = loadLibrary()
""",
        "local ZenithUI = (function()\n" + bundled_lib.replace("return ZenithUI\n", "return ZenithUI\nend)()\n"),
    )
    (DIST / "ZenithUI_Demo.lua").write_text(demo, encoding="utf-8")
    print(f"Wrote {DIST / 'ZenithUI.lua'}")
    print(f"Wrote {DIST / 'ZenithUI_Demo.lua'}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
