# Zenith UI

Roblox UI library.

## Files

- `dist/ZenithUI.lua` — library
- `dist/ZenithUI_Demo.lua` — demo
- `src/ZenithUI.lua` — source
- `src/Assets.lua` — image ids
- `assets/png/` — UI images

## Load

```lua
local ZenithUI = loadstring(game:HttpGet("https://raw.githubusercontent.com/USER/zenith-ui/main/dist/ZenithUI.lua"))()
local Win = ZenithUI:CreateWindow({ Title = "ZENITH", Subtitle = "IMMORTAL" })
```

Replace `USER` with the GitHub username after the repo is created.

## Upload

```bash
py tools/generate_assets.py
py tools/upload_decals.py --folder assets/_upload_stage --delay 12
py tools/resolve_texture_ids.py --folder assets/_upload_stage
py tools/wire_assets.py
py tools/bundle.py
```

Copy `tools/decal_upload.env.example` to `tools/decal_upload.env` and fill in the Open Cloud key. Do not commit that file.
