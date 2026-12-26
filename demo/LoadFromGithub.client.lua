local LIBRARY_URL = "https://raw.githubusercontent.com/2k7kurai/zenith-ui/main/dist/ZenithUI.lua"

local ok, source = pcall(function()
	return game:HttpGet(LIBRARY_URL)
end)
if not ok then
	error("[ZenithUI] HttpGet failed: " .. tostring(source))
end

local chunk, compileError = loadstring(source)
if not chunk then
	error("[ZenithUI] loadstring failed: " .. tostring(compileError))
end

local ZenithUI = chunk()
local Assets = ZenithUI.Assets

local Win = ZenithUI:CreateWindow({
	Title = "ZENITH",
	Subtitle = "IMMORTAL",
	ConfigName = "demo",
})

local Combat = Win:CreateTab("Combat", Assets.IconCrosshair)
local Visuals = Win:CreateTab("Visuals", Assets.IconUser)
local Movement = Win:CreateTab("Movement", Assets.IconGear)
local Misc = Win:CreateTab("Misc", Assets.IconCube)
local World = Win:CreateTab("World", Assets.IconLayers)
local UITab = Win:CreateTab("UI", Assets.IconPalette)
local Settings = Win:CreateTab("Settings", Assets.IconSliders)

local combat = Combat:AddCard("Combat", Assets.IconSwords)
combat:AddToggle({ Name = "Aimbot", Flag = "combat_aimbot", Default = true })
combat:AddToggle({ Name = "Silent Aim", Flag = "combat_silent", Default = false })
combat:AddToggle({ Name = "Auto Shoot", Flag = "combat_autoshoot", Default = true })
combat:AddToggle({ Name = "Triggerbot", Flag = "combat_trigger", Default = false })
combat:AddSlider({ Name = "FOV", Flag = "combat_fov", Min = 0, Max = 180, Default = 110 })
combat:AddSlider({ Name = "Smoothness", Flag = "combat_smooth", Min = 0, Max = 100, Default = 25 })

local visuals = Combat:AddCard("Visuals", Assets.IconEye)
visuals:AddToggle({ Name = "ESP", Flag = "vis_esp", Default = true })
visuals:AddToggle({ Name = "Boxes", Flag = "vis_boxes", Default = true })
visuals:AddToggle({ Name = "Health Bars", Flag = "vis_health", Default = true })
visuals:AddToggle({ Name = "Names", Flag = "vis_names", Default = true })
visuals:AddToggle({ Name = "Tracers", Flag = "vis_tracers", Default = false })
visuals:AddSlider({ Name = "Render Distance", Flag = "vis_distance", Min = 0, Max = 1000, Default = 500 })

local movement = Combat:AddCard("Movement", Assets.IconRun)
movement:AddToggle({ Name = "Auto Sprint", Flag = "move_sprint", Default = true })
movement:AddToggle({ Name = "Bunny Hop", Flag = "move_bhop", Default = true })
movement:AddToggle({ Name = "Strafe Assist", Flag = "move_strafe", Default = false })
movement:AddToggle({ Name = "No Slow", Flag = "move_noslow", Default = true })

local misc = Combat:AddCard("Misc", Assets.IconCube)
misc:AddToggle({ Name = "Anti AFK", Flag = "misc_antiafk", Default = true })
misc:AddToggle({ Name = "Chat Bypass", Flag = "misc_chat", Default = false })
misc:AddToggle({ Name = "FPS Boost", Flag = "misc_fps", Default = true })
misc:AddToggle({ Name = "Better Tooltips", Flag = "misc_tips", Default = true })

do
	local card = Visuals:AddCard("Overlay", Assets.IconEye)
	card:AddToggle({ Name = "ESP", Flag = "vis_esp", Default = true })
	card:AddToggle({ Name = "Boxes", Flag = "vis_boxes", Default = true })
	card:AddSlider({ Name = "Render Distance", Flag = "vis_distance", Min = 0, Max = 1000, Default = 500 })
	card:AddColorPicker({ Name = "ESP Color", Flag = "vis_color", Default = Color3.fromRGB(138, 78, 232) })
	card:AddDropdown({
		Name = "Filters",
		Flag = "vis_filters",
		Multi = true,
		Options = { "Players", "NPCs", "Items" },
		Default = { "Players" },
	})
end

do
	local card = Movement:AddCard("Locomotion", Assets.IconRun)
	card:AddToggle({ Name = "Auto Sprint", Flag = "move_sprint", Default = true })
	card:AddSlider({ Name = "Walk speed", Flag = "move_speed", Min = 8, Max = 32, Default = 16 })
end

do
	local card = Misc:AddCard("Utilities", Assets.IconCube)
	card:AddButton({
		Name = "Show notice",
		Callback = function()
			ZenithUI:Notify({ Title = "Zenith", Text = "UI loaded from GitHub." })
		end,
	})
	card:AddInput({ Name = "Profile", Flag = "misc_profile", Placeholder = "Name", Default = "default" })
	card:AddKeybind({
		Name = "Panic",
		Flag = "misc_panic",
		Default = Enum.KeyCode.P,
		Pressed = function()
			Win:Toggle()
		end,
	})
end

do
	local card = World:AddCard("Environment", Assets.IconLayers)
	card:AddToggle({ Name = "Fullbright", Flag = "world_fullbright", Default = false })
	card:AddSlider({ Name = "Time of day", Flag = "world_time", Min = 0, Max = 24, Default = 14 })
end

do
	local card = UITab:AddCard("Appearance", Assets.IconPalette)
	card:AddSlider({
		Name = "Scale",
		Flag = "ui_scale",
		Min = 70,
		Max = 130,
		Default = 100,
		Callback = function(v)
			Win:SetScale(v / 100)
		end,
	})
end

do
	local card = Settings:AddCard("Config", Assets.IconFolder)
	local nameBox = card:AddInput({ Name = "Name", Flag = "config_name", Placeholder = "demo", Default = "demo" })
	local configDrop = card:AddDropdown({
		Name = "Saved",
		Flag = "config_pick",
		Options = Win:ListConfigs(),
		Default = "demo",
	})
	local function refreshConfigs()
		local names = Win:ListConfigs()
		if #names == 0 then
			names = { "demo" }
		end
		configDrop:SetOptions(names)
	end
	card:AddButton({
		Name = "Save config",
		Callback = function()
			local saved, err = Win:SaveConfig(nameBox:Get())
			refreshConfigs()
			ZenithUI:Notify({ Title = "Config", Text = saved and "Saved." or tostring(err) })
		end,
	})
	card:AddButton({
		Name = "Load config",
		Callback = function()
			local loaded, err = Win:LoadConfig(configDrop:Get())
			ZenithUI:Notify({ Title = "Config", Text = loaded and "Loaded." or tostring(err) })
		end,
	})
	card:AddButton({
		Name = "Delete config",
		Callback = function()
			local deleted, err = Win:DeleteConfig(configDrop:Get())
			refreshConfigs()
			ZenithUI:Notify({ Title = "Config", Text = deleted and "Deleted." or tostring(err) })
		end,
	})
end
