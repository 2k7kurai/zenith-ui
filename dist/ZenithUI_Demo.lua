local ZenithUI = (function()
local Assets = {
	LogoMark = "rbxassetid://117360968100013",
	MiniLogo = "rbxassetid://120477644005694",
	LogoWatermark = "rbxassetid://102113056133261",
	Wordmark = "rbxassetid://133608124914874",
	IconCrosshair = "rbxassetid://126485104221740",
	IconUser = "rbxassetid://78074527051910",
	IconGear = "rbxassetid://101255666421347",
	IconCube = "rbxassetid://75314487247901",
	IconLayers = "rbxassetid://111059336647695",
	IconPalette = "rbxassetid://134873477538971",
	IconSliders = "rbxassetid://73994367635974",
	IconSwords = "rbxassetid://90664492910850",
	IconEye = "rbxassetid://81472392591089",
	IconRun = "rbxassetid://84194692042551",
	IconMinimize = "rbxassetid://89487370705405",
	IconClose = "rbxassetid://86181014666158",
	IconCheck = "rbxassetid://71144199485516",
	IconSearch = "rbxassetid://71923197569075",
	IconFolder = "rbxassetid://120494392966217",
	IconBell = "rbxassetid://73503503801940",
	ToggleOn = "rbxassetid://130312556653318",
	ToggleOff = "rbxassetid://112578778054263",
	ToggleKnob = "rbxassetid://112309511236913",
	SliderKnob = "rbxassetid://116558938342326",
	SliderTrack = "rbxassetid://127800852549010",
	SliderFill = "rbxassetid://102390827546897",
	ValuePill = "rbxassetid://87095318790173",
	TabActive = "rbxassetid://111151748199295",
	CloseChip = "rbxassetid://71474479321532",
	WindowGlow = "rbxassetid://108215486299258",
	Backdrop = "rbxassetid://75058779766226",
	CardFill = "rbxassetid://106172722769822",
	HeaderSheen = "rbxassetid://78101584736138",
	CornerTL = "rbxassetid://101483300477710",
	CornerTR = "rbxassetid://132357056512046",
	CornerBL = "rbxassetid://128860888751103",
	CornerBR = "rbxassetid://123900312616464",
	Cursor = "rbxassetid://103179730395141",
	UiGlow = "rbxassetid://88971582916270",
}

local ZenithUI = {}
ZenithUI.Version = "1.0.0"
ZenithUI.Flags = {}
ZenithUI.Windows = {}

ZenithUI.Assets = Assets

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local Theme = {
	Background = Color3.fromRGB(7, 5, 16),
	Sidebar = Color3.fromRGB(6, 4, 14),
	Card = Color3.fromRGB(10, 8, 20),
	Header = Color3.fromRGB(5, 3, 12),
	Stroke = Color3.fromRGB(48, 36, 78),
	Accent = Color3.fromRGB(138, 78, 232),
	AccentDeep = Color3.fromRGB(92, 36, 196),
	Text = Color3.fromRGB(236, 232, 248),
	Muted = Color3.fromRGB(168, 160, 196),
	ToggleOff = Color3.fromRGB(28, 22, 48),
	Danger = Color3.fromRGB(214, 92, 128),
}

local FONT = Enum.Font.GothamMedium
local FONT_BOLD = Enum.Font.GothamBold

local function copyTheme()
	local out = {}
	for key, value in pairs(Theme) do
		out[key] = value
	end
	return out
end

local function asset(name)
	local value = Assets[name]
	if type(value) == "string" then
		return value
	end
	return ""
end

local function guiParent()
	if typeof(gethui) == "function" then
		local ok, hidden = pcall(gethui)
		if ok and hidden then
			return hidden
		end
	end
	local okCore, core = pcall(function()
		return game:GetService("CoreGui")
	end)
	if okCore and core then
		local probe = Instance.new("Folder")
		local inserted = pcall(function()
			probe.Parent = core
		end)
		probe:Destroy()
		if inserted then
			return core
		end
	end
	if LocalPlayer then
		return LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui")
	end
	return game:GetService("StarterGui")
end

local Maid = {}
Maid.__index = Maid

function Maid.new()
	return setmetatable({ _tasks = {} }, Maid)
end

function Maid:Give(task)
	table.insert(self._tasks, task)
	return task
end

function Maid:Clean()
	for i = #self._tasks, 1, -1 do
		local taskItem = self._tasks[i]
		self._tasks[i] = nil
		local kind = typeof(taskItem)
		if kind == "RBXScriptConnection" then
			taskItem:Disconnect()
		elseif kind == "Instance" then
			taskItem:Destroy()
		elseif kind == "function" then
			pcall(taskItem)
		elseif type(taskItem) == "table" and taskItem.Destroy then
			pcall(function()
				taskItem:Destroy()
			end)
		elseif type(taskItem) == "table" and taskItem.Clean then
			pcall(function()
				taskItem:Clean()
			end)
		end
	end
end

local function create(className, props, children)
	local inst = Instance.new(className)
	if props then
		for key, value in pairs(props) do
			if key ~= "Parent" then
				inst[key] = value
			end
		end
		if props.Parent then
			inst.Parent = props.Parent
		end
	end
	if children then
		for _, child in ipairs(children) do
			child.Parent = inst
		end
	end
	return inst
end

local function tween(inst, info, props)
	local tw = TweenService:Create(inst, info, props)
	tw:Play()
	return tw
end

local function corner(parent, radius)
	return create("UICorner", { CornerRadius = UDim.new(0, radius or 10), Parent = parent })
end

local function stroke(parent, color, thickness, transparency)
	return create("UIStroke", {
		Color = color or Theme.Stroke,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
		Parent = parent,
	})
end

local function pad(parent, l, t, r, b)
	return create("UIPadding", {
		PaddingLeft = UDim.new(0, l or 0),
		PaddingTop = UDim.new(0, t or 0),
		PaddingRight = UDim.new(0, r or 0),
		PaddingBottom = UDim.new(0, b or 0),
		Parent = parent,
	})
end

local DISCORD_INVITE = "https://discord.com/invite/7k2"

local function globalFn(name)
	local ok, value = pcall(function()
		if getgenv then
			local env = getgenv()
			if env and env[name] ~= nil then
				return env[name]
			end
		end
		return _G[name]
	end)
	if ok then
		return value
	end
	return nil
end

local function copyText(text)
	for _, name in ipairs({ "setclipboard", "toclipboard" }) do
		local fn = globalFn(name)
		if type(fn) == "function" and pcall(fn, text) then
			return true
		end
	end
	local synLib = globalFn("syn")
	if type(synLib) == "table" and type(synLib.write_clipboard) == "function" and pcall(synLib.write_clipboard, text) then
		return true
	end
	return false
end

local function image(parent, imageId, props)
	props = props or {}
	props.BackgroundTransparency = props.BackgroundTransparency or 1
	props.Image = imageId or ""
	props.ScaleType = props.ScaleType or Enum.ScaleType.Fit
	props.Parent = parent
	return create("ImageLabel", props)
end

local function fileApi()
	return {
		write = typeof(writefile) == "function" and writefile or nil,
		read = typeof(readfile) == "function" and readfile or nil,
		exists = typeof(isfile) == "function" and isfile or nil,
		makefolder = typeof(makefolder) == "function" and makefolder or nil,
		isfolder = typeof(isfolder) == "function" and isfolder or nil,
		list = typeof(listfiles) == "function" and listfiles or nil,
		delete = typeof(delfile) == "function" and delfile or nil,
	}
end

local function cleanConfigName(name)
	local cleaned = tostring(name or ""):gsub("[^%w_%-]", "")
	if cleaned == "" then
		return nil
	end
	return cleaned
end

local function packValue(value)
	local kind = typeof(value)
	if kind == "Color3" then
		return {
			__t = "Color3",
			r = math.floor(value.R * 255 + 0.5),
			g = math.floor(value.G * 255 + 0.5),
			b = math.floor(value.B * 255 + 0.5),
		}
	end
	if kind == "EnumItem" then
		return value.Name
	end
	if kind == "table" then
		local out = {}
		for key, item in pairs(value) do
			out[key] = packValue(item)
		end
		return out
	end
	return value
end

local function unpackValue(value)
	if type(value) == "table" and value.__t == "Color3" then
		return Color3.fromRGB(tonumber(value.r) or 255, tonumber(value.g) or 255, tonumber(value.b) or 255)
	end
	if type(value) == "table" then
		local out = {}
		for key, item in pairs(value) do
			out[key] = unpackValue(item)
		end
		return out
	end
	return value
end

local function toColor(value, fallback)
	if typeof(value) == "Color3" then
		return value
	end
	if type(value) == "table" then
		if value.__t == "Color3" or value.r ~= nil then
			return Color3.fromRGB(tonumber(value.r) or 255, tonumber(value.g) or 255, tonumber(value.b) or 255)
		end
	end
	return fallback
end

local function toKeyCode(value, fallback)
	if typeof(value) == "EnumItem" then
		return value
	end
	if type(value) == "string" then
		local ok, key = pcall(function()
			return Enum.KeyCode[value]
		end)
		if ok and key then
			return key
		end
	end
	return fallback
end

function ZenithUI:GetTheme()
	return copyTheme()
end

function ZenithUI:Notify(opts)
	opts = opts or {}
	local host = self._notifyHost
	if not host then
		return
	end
	local card = create("Frame", {
		BackgroundColor3 = Theme.Card,
		Size = UDim2.new(1, 0, 0, 54),
		Parent = host,
	})
	corner(card, 10)
	stroke(card, Theme.Accent, 1, 0.45)
	create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 8),
		Size = UDim2.new(1, -24, 0, 18),
		Font = FONT_BOLD,
		TextSize = 13,
		TextColor3 = Theme.Text,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = tostring(opts.Title or "Notice"),
		Parent = card,
	})
	create("TextLabel", {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(12, 28),
		Size = UDim2.new(1, -24, 0, 16),
		Font = FONT,
		TextSize = 12,
		TextColor3 = Theme.Muted,
		TextXAlignment = Enum.TextXAlignment.Left,
		Text = tostring(opts.Text or ""),
		Parent = card,
	})
	card.BackgroundTransparency = 1
	tween(card, TweenInfo.new(0.18), { BackgroundTransparency = 0 })
	task.delay(tonumber(opts.Duration) or 2.6, function()
		if card.Parent then
			tween(card, TweenInfo.new(0.18), { BackgroundTransparency = 1 })
			task.wait(0.2)
			if card.Parent then
				card:Destroy()
			end
		end
	end)
end

function ZenithUI:CreateWindow(opts)
	opts = opts or {}
	local maid = Maid.new()
	local window = {
		Tabs = {},
		Flags = ZenithUI.Flags,
		ConfigName = tostring(opts.ConfigName or "zenith_ui"),
		Maid = maid,
		Theme = copyTheme(),
		_themeTargets = {},
		_controls = {},
		Visible = true,
	}

	local titleText = tostring(opts.Title or "ZENITH")
	local subtitleText = tostring(opts.Subtitle or "IMMORTAL")
	local size = opts.Size or UDim2.fromOffset(780, 468)
	local headerHeight = 56

	local screen = create("ScreenGui", {
		Name = "ZenithImmortalUI",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		DisplayOrder = 120,
		Parent = guiParent(),
	})
	maid:Give(screen)
	window.Gui = screen

	local notifyHost = create("Frame", {
		Name = "Toasts",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -18, 1, -18),
		Size = UDim2.fromOffset(260, 220),
		Parent = screen,
	})
	create("UIListLayout", {
		FillDirection = Enum.FillDirection.Vertical,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		Padding = UDim.new(0, 8),
		Parent = notifyHost,
	})
	ZenithUI._notifyHost = notifyHost

	local overlay = create("Frame", {
		Name = "Overlay",
		BackgroundTransparency = 1,
		Size = UDim2.fromScale(1, 1),
		ZIndex = 80,
		Parent = screen,
	})

	local root = create("CanvasGroup", {
		Name = "Window",
		BackgroundColor3 = Theme.Background,
		BackgroundTransparency = 0.18,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = size,
		ZIndex = 2,
		Parent = screen,
	})
	corner(root, 22)
	local rootStroke = stroke(root, Theme.Accent, 1.1, 0.42)
	window.Root = root

	local uiGlow = nil
	if asset("UiGlow") ~= "" then
		uiGlow = image(root, asset("UiGlow"), {
			Name = "MouseLight",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(340, 340),
			ImageTransparency = 0.12,
			ZIndex = 22,
			Active = false,
		})
	end

	local scale = create("UIScale", { Scale = tonumber(opts.Scale) or 1, Parent = root })
	window.Scale = scale

	local header = create("Frame", {
		Name = "Header",
		BackgroundColor3 = Theme.Header,
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, headerHeight),
		ZIndex = 3,
		Parent = root,
	})
	if asset("HeaderSheen") ~= "" then
		image(header, asset("HeaderSheen"), {
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Stretch,
			ImageTransparency = 0.35,
			ZIndex = 3,
		})
	end
	create("Frame", {
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Position = UDim2.new(0, 0, 1, -1),
		Size = UDim2.new(1, 0, 0, 1),
		ZIndex = 4,
		Parent = header,
	})

	if asset("LogoMark") ~= "" then
		image(header, asset("LogoMark"), {
			Position = UDim2.fromOffset(14, 9),
			Size = UDim2.fromOffset(38, 38),
			ZIndex = 5,
		})
	end
	if asset("Wordmark") ~= "" then
		image(header, asset("Wordmark"), {
			Position = UDim2.fromOffset(54, 6),
			Size = UDim2.fromOffset(188, 44),
			ScaleType = Enum.ScaleType.Fit,
			ZIndex = 5,
		})
	else
		create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(58, 8),
			Size = UDim2.fromOffset(200, 22),
			Font = FONT_BOLD,
			TextSize = 18,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = titleText,
			ZIndex = 5,
			Parent = header,
		})
		create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(58, 30),
			Size = UDim2.fromOffset(220, 16),
			Font = FONT,
			TextSize = 12,
			TextColor3 = Theme.Accent,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = subtitleText,
			ZIndex = 5,
			Parent = header,
		})
	end

	local minBtn = create("TextButton", {
		Name = "Minimize",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -58, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		Text = "",
		ZIndex = 6,
		Parent = header,
	})
	image(minBtn, asset("IconMinimize"), { Size = UDim2.fromScale(1, 1), ZIndex = 6 })

	local closePlate = create("ImageButton", {
		Name = "Close",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		Image = asset("CloseChip"),
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -18, 0.5, 0),
		Size = UDim2.fromOffset(28, 28),
		ZIndex = 6,
		Parent = header,
	})
	image(closePlate, asset("IconClose"), {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(14, 14),
		ZIndex = 7,
	})

	local body = create("Frame", {
		Name = "Body",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(0, headerHeight),
		Size = UDim2.new(1, 0, 1, -headerHeight),
		ZIndex = 3,
		Parent = root,
	})

	local sidebar = create("Frame", {
		Name = "Sidebar",
		BackgroundColor3 = Theme.Sidebar,
		BackgroundTransparency = 0.2,
		Size = UDim2.new(0, 176, 1, 0),
		ZIndex = 3,
		Parent = body,
	})
	create("Frame", {
		BackgroundColor3 = Theme.Stroke,
		BorderSizePixel = 0,
		Position = UDim2.new(1, -1, 0, 0),
		Size = UDim2.new(0, 1, 1, 0),
		BackgroundTransparency = 0.35,
		Parent = sidebar,
	})
	if asset("LogoWatermark") ~= "" then
		image(sidebar, asset("LogoWatermark"), {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(0.5, 0, 1, -52),
			Size = UDim2.fromOffset(64, 64),
			ImageTransparency = 0.18,
			ZIndex = 3,
		})
	end

	local purchase = create("TextButton", {
		Name = "PurchaseInDiscord",
		AutoButtonColor = false,
		BackgroundColor3 = Theme.AccentDeep,
		BackgroundTransparency = 0.12,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -12),
		Size = UDim2.new(1, -20, 0, 32),
		Font = FONT,
		TextSize = 12,
		TextColor3 = Theme.Text,
		Text = "Purchase in Discord",
		ZIndex = 5,
		Parent = sidebar,
	})
	corner(purchase, 10)
	local purchaseStroke = stroke(purchase, Theme.Accent, 1, 0.35)
	window.PurchaseButton = purchase

	local tabList = create("ScrollingFrame", {
		Name = "Tabs",
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Position = UDim2.fromOffset(10, 12),
		Size = UDim2.new(1, -20, 1, -128),
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ZIndex = 4,
		Parent = sidebar,
	})
	create("UIListLayout", {
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder,
		Parent = tabList,
	})

	local content = create("Frame", {
		Name = "Content",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(176, 0),
		Size = UDim2.new(1, -176, 1, 0),
		ZIndex = 3,
		Parent = body,
	})
	window.Content = content

	local minimized = false
	local fullSize = size
	local resizing = false

	do
		local dragging = false
		local dragStart, startPos
		maid:Give(header.InputBegan:Connect(function(input)
			if resizing then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = true
				dragStart = input.Position
				startPos = root.Position
			end
		end))
		maid:Give(UserInputService.InputChanged:Connect(function(input)
			if not dragging then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Position - dragStart
				root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
			end
		end))
		maid:Give(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				dragging = false
			end
		end))
	end

	local grip = create("TextButton", {
		Name = "Resize",
		BackgroundTransparency = 1,
		AutoButtonColor = false,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -4, 1, -4),
		Size = UDim2.fromOffset(18, 18),
		Text = "",
		ZIndex = 30,
		Parent = root,
	})
	create("Frame", {
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -3, 1, -3),
		Size = UDim2.fromOffset(10, 2),
		ZIndex = 31,
		Parent = grip,
	})
	create("Frame", {
		BackgroundColor3 = Theme.Accent,
		BackgroundTransparency = 0.25,
		BorderSizePixel = 0,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -3, 1, -3),
		Size = UDim2.fromOffset(2, 10),
		ZIndex = 31,
		Parent = grip,
	})

	do
		local resizeStart, startSize, startPos
		maid:Give(grip.InputBegan:Connect(function(input)
			if minimized then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				resizing = true
				resizeStart = input.Position
				startSize = root.Size
				startPos = root.Position
			end
		end))
		maid:Give(UserInputService.InputChanged:Connect(function(input)
			if not resizing then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local s = math.max(scale.Scale, 0.01)
				local delta = input.Position - resizeStart
				local width = math.clamp(startSize.X.Offset + delta.X / s, 680, 1280)
				local height = math.clamp(startSize.Y.Offset + delta.Y / s, 400, 860)
				local dw = (width - startSize.X.Offset) * s
				local dh = (height - startSize.Y.Offset) * s
				root.Size = UDim2.fromOffset(width, height)
				root.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + dw * 0.5, startPos.Y.Scale, startPos.Y.Offset + dh * 0.5)
				fullSize = root.Size
			end
		end))
		maid:Give(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				resizing = false
			end
		end))
	end

	maid:Give(minBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		body.Visible = not minimized
		grip.Visible = not minimized
		if minimized then
			tween(root, TweenInfo.new(0.18), { Size = UDim2.fromOffset(fullSize.X.Offset, headerHeight) })
		else
			tween(root, TweenInfo.new(0.18), { Size = fullSize })
		end
	end))

	local confirm
	local function hideConfirm()
		if confirm then
			confirm:Destroy()
			confirm = nil
		end
	end
	function window:RequestUnload()
		if confirm then
			return
		end
		confirm = create("Frame", {
			Name = "UnloadConfirm",
			BackgroundColor3 = Theme.Background,
			BackgroundTransparency = 0.08,
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(280, 132),
			ZIndex = 95,
			Parent = overlay,
		})
		corner(confirm, 14)
		stroke(confirm, Theme.Accent, 1.1, 0.35)
		create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(16, 14),
			Size = UDim2.new(1, -32, 0, 24),
			Font = FONT_BOLD,
			TextSize = 16,
			TextColor3 = Theme.Text,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = "Unload UI?",
			ZIndex = 96,
			Parent = confirm,
		})
		create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(16, 40),
			Size = UDim2.new(1, -32, 0, 32),
			Font = FONT,
			TextSize = 13,
			TextColor3 = Theme.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextWrapped = true,
			Text = "This closes the menu and turns its features off.",
			ZIndex = 96,
			Parent = confirm,
		})
		local cancel = create("TextButton", {
			BackgroundColor3 = Theme.ToggleOff,
			AutoButtonColor = false,
			Position = UDim2.fromOffset(16, 86),
			Size = UDim2.fromOffset(116, 30),
			Font = FONT,
			TextSize = 13,
			TextColor3 = Theme.Text,
			Text = "Cancel",
			ZIndex = 96,
			Parent = confirm,
		})
		corner(cancel, 8)
		local accept = create("TextButton", {
			BackgroundColor3 = Theme.AccentDeep,
			AutoButtonColor = false,
			AnchorPoint = Vector2.new(1, 0),
			Position = UDim2.new(1, -16, 0, 86),
			Size = UDim2.fromOffset(116, 30),
			Font = FONT,
			TextSize = 13,
			TextColor3 = Theme.Text,
			Text = "Unload",
			ZIndex = 96,
			Parent = confirm,
		})
		corner(accept, 8)
		cancel.MouseButton1Click:Connect(hideConfirm)
		accept.MouseButton1Click:Connect(function()
			hideConfirm()
			window:Unload()
		end)
	end

	maid:Give(closePlate.MouseButton1Click:Connect(function()
		window:RequestUnload()
	end))

	maid:Give(purchase.MouseEnter:Connect(function()
		tween(purchase, TweenInfo.new(0.12), { BackgroundTransparency = 0 })
	end))
	maid:Give(purchase.MouseLeave:Connect(function()
		tween(purchase, TweenInfo.new(0.12), { BackgroundTransparency = 0.12 })
	end))
	maid:Give(purchase.MouseButton1Click:Connect(function()
		local copied = copyText(DISCORD_INVITE)
		purchase.Text = copied and "Copied" or "Copy failed"
		ZenithUI:Notify({
			Title = "Discord",
			Text = copied and "Invite copied." or "Clipboard unavailable.",
		})
		task.delay(1.2, function()
			if purchase.Parent then
				purchase.Text = "Purchase in Discord"
			end
		end)
	end))

	local miniEnabled = opts.MiniLogo ~= false
	if ZenithUI.Flags.ui_mini_logo ~= nil then
		miniEnabled = ZenithUI.Flags.ui_mini_logo == true
	end
	ZenithUI.Flags.ui_mini_logo = miniEnabled
	window.Visible = true
	window.MiniLogo = miniEnabled

	local mini = create("ImageButton", {
		Name = "MiniLogo",
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Image = asset("MiniLogo"),
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0, 0),
		Position = UDim2.fromOffset(16, 56),
		Size = UDim2.fromOffset(52, 52),
		Visible = false,
		ZIndex = 40,
		Parent = screen,
	})
	if asset("MiniLogo") == "" then
		mini.BackgroundTransparency = 0.12
		mini.BackgroundColor3 = Theme.Background
		corner(mini, 14)
		stroke(mini, Theme.Accent, 1.1, 0.3)
		create("TextLabel", {
			BackgroundTransparency = 1,
			Size = UDim2.fromScale(1, 1),
			Font = FONT_BOLD,
			Text = "Z",
			TextSize = 26,
			TextColor3 = Theme.Accent,
			ZIndex = 41,
			Parent = mini,
		})
	end
	window.MiniLogoButton = mini

	local cursorGui = create("ScreenGui", {
		Name = "ZenithCursor",
		ResetOnSpawn = false,
		IgnoreGuiInset = true,
		DisplayOrder = 200,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		Enabled = false,
		Parent = guiParent(),
	})
	maid:Give(cursorGui)
	local cursor
	if asset("Cursor") ~= "" then
		cursor = image(cursorGui, asset("Cursor"), {
			Name = "Cursor",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(42, 42),
			AnchorPoint = Vector2.new(10 / 128, 8 / 128),
			ZIndex = 100,
		})
	else
		cursor = create("Frame", {
			Name = "Cursor",
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(28, 28),
			AnchorPoint = Vector2.new(0.12, 0.08),
			ZIndex = 100,
			Parent = cursorGui,
		})
		local cursorRing = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.42, 0.42),
			Size = UDim2.fromOffset(12, 12),
			BackgroundTransparency = 1,
			ZIndex = 101,
			Parent = cursor,
		})
		corner(cursorRing, 20)
		stroke(cursorRing, Theme.Accent, 1.6, 0.05)
		local cursorBead = create("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.42, 0.42),
			Size = UDim2.fromOffset(3, 3),
			BackgroundColor3 = Theme.Text,
			BorderSizePixel = 0,
			ZIndex = 102,
			Parent = cursor,
		})
		corner(cursorBead, 4)
		local cursorTip = create("Frame", {
			Size = UDim2.fromOffset(9, 9),
			Position = UDim2.fromOffset(1, 1),
			Rotation = 45,
			BackgroundColor3 = Theme.Accent,
			BorderSizePixel = 0,
			ZIndex = 103,
			Parent = cursor,
		})
		stroke(cursorTip, Theme.Text, 1, 0.25)
	end

	local cursorActive = false
	local savedMouseBehavior
	local savedMouseIcon
	local savedCameraMode
	local function restoreCursor()
		cursorActive = false
		cursorGui.Enabled = false
		if savedMouseBehavior ~= nil then
			pcall(function()
				UserInputService.MouseBehavior = savedMouseBehavior
			end)
			savedMouseBehavior = nil
		end
		if savedMouseIcon ~= nil then
			pcall(function()
				UserInputService.MouseIconEnabled = savedMouseIcon
			end)
			savedMouseIcon = nil
		else
			pcall(function()
				UserInputService.MouseIconEnabled = true
			end)
		end
		if savedCameraMode ~= nil and LocalPlayer then
			pcall(function()
				LocalPlayer.CameraMode = savedCameraMode
			end)
			savedCameraMode = nil
		end
	end
	local function setCursorActive(active)
		if active then
			if not cursorActive then
				savedMouseBehavior = UserInputService.MouseBehavior
				savedMouseIcon = UserInputService.MouseIconEnabled
				if LocalPlayer then
					savedCameraMode = LocalPlayer.CameraMode
				end
				cursorActive = true
				cursorGui.Enabled = true
			end
			pcall(function()
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				UserInputService.MouseIconEnabled = false
				if LocalPlayer and LocalPlayer.CameraMode ~= Enum.CameraMode.Classic then
					LocalPlayer.CameraMode = Enum.CameraMode.Classic
				end
			end)
		elseif cursorActive then
			restoreCursor()
		end
	end
	maid:Give(function()
		restoreCursor()
	end)
	maid:Give(RunService.RenderStepped:Connect(function()
		local open = window.Visible or mini.Visible
		if open ~= cursorActive then
			setCursorActive(open)
		end
		if not cursorActive then
			return
		end
		if UserInputService.MouseBehavior ~= Enum.MouseBehavior.Default or UserInputService.MouseIconEnabled then
			pcall(function()
				UserInputService.MouseBehavior = Enum.MouseBehavior.Default
				UserInputService.MouseIconEnabled = false
			end)
		end
		if LocalPlayer and LocalPlayer.CameraMode ~= Enum.CameraMode.Classic then
			pcall(function()
				LocalPlayer.CameraMode = Enum.CameraMode.Classic
			end)
		end
		local mouse = UserInputService:GetMouseLocation()
		cursor.Position = UDim2.fromOffset(mouse.X, mouse.Y)
		if uiGlow and root.Visible then
			local origin = root.AbsolutePosition
			local uiScale = math.max(scale.Scale, 0.01)
			uiGlow.Position = UDim2.fromOffset((mouse.X - origin.X) / uiScale, (mouse.Y - origin.Y) / uiScale)
		end
	end))

	local function refreshChrome()
		root.Visible = window.Visible
		notifyHost.Visible = window.Visible
		mini.Visible = (not window.Visible) and window.MiniLogo
		grip.Visible = window.Visible and not minimized
		setCursorActive(window.Visible or mini.Visible)
	end

	function window:SetVisible(on)
		window.Visible = on and true or false
		refreshChrome()
	end

	function window:Toggle()
		window:SetVisible(not window.Visible)
	end

	function window:SetMiniLogo(on)
		window.MiniLogo = on and true or false
		ZenithUI.Flags.ui_mini_logo = window.MiniLogo
		refreshChrome()
	end

	do
		local miniDragging = false
		local miniMoved = false
		local miniStart, miniPos
		maid:Give(mini.InputBegan:Connect(function(input)
			if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
				miniDragging = true
				miniMoved = false
				miniStart = input.Position
				miniPos = mini.Position
			end
		end))
		maid:Give(UserInputService.InputChanged:Connect(function(input)
			if not miniDragging then
				return
			end
			if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
				local delta = input.Position - miniStart
				if delta.Magnitude > 4 then
					miniMoved = true
				end
				mini.Position = UDim2.new(miniPos.X.Scale, miniPos.X.Offset + delta.X, miniPos.Y.Scale, miniPos.Y.Offset + delta.Y)
			end
		end))
		maid:Give(UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then
				return
			end
			if miniDragging and not miniMoved then
				window:SetVisible(true)
			end
			miniDragging = false
		end))
	end
	maid:Give(UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode ~= Enum.KeyCode.RightShift then
			return
		end
		if UserInputService:GetFocusedTextBox() then
			return
		end
		window:Toggle()
	end))

	function window:ApplyTheme(partial)
		if type(partial) == "table" then
			for key, value in pairs(partial) do
				if Theme[key] ~= nil and typeof(value) == "Color3" then
					Theme[key] = value
					window.Theme[key] = value
				end
			end
		end
		root.BackgroundColor3 = Theme.Background
		header.BackgroundColor3 = Theme.Header
		sidebar.BackgroundColor3 = Theme.Sidebar
		rootStroke.Color = Theme.Accent
		purchase.BackgroundColor3 = Theme.AccentDeep
		purchaseStroke.Color = Theme.Accent
		for _, target in ipairs(window._themeTargets) do
			if target.inst and target.inst.Parent then
				if target.prop == "BackgroundColor3" or target.prop == "TextColor3" or target.prop == "ImageColor3" or target.prop == "Color" then
					target.inst[target.prop] = Theme[target.token]
				end
			end
		end
		for _, tab in ipairs(window.Tabs) do
			tab:_refresh()
		end
	end

	function window:_bindTheme(inst, prop, token)
		table.insert(window._themeTargets, { inst = inst, prop = prop, token = token })
	end

	function window:SetScale(value)
		local n = tonumber(value) or 1
		scale.Scale = math.clamp(n, 0.6, 1.6)
	end

	function window:SelectTab(name)
		for _, tab in ipairs(window.Tabs) do
			local on = tab.Name == name
			tab.Page.Visible = on
			tab.Active = on
			tab:_refresh()
		end
	end

	function window:CreateTab(name, iconId)
		local tab = {
			Name = tostring(name or "Tab"),
			Active = false,
			Controls = {},
		}
		local order = #window.Tabs + 1
		local button = create("TextButton", {
			Name = tab.Name,
			BackgroundTransparency = 1,
			AutoButtonColor = false,
			Size = UDim2.new(1, 0, 0, 42),
			Text = "",
			LayoutOrder = order,
			ZIndex = 5,
			Parent = tabList,
		})
		local bg = image(button, asset("TabActive"), {
			Size = UDim2.fromScale(1, 1),
			ScaleType = Enum.ScaleType.Stretch,
			ImageTransparency = 1,
			ZIndex = 5,
		})
		local icon = image(button, iconId or "", {
			Position = UDim2.fromOffset(12, 9),
			Size = UDim2.fromOffset(24, 24),
			ImageColor3 = Theme.Muted,
			ZIndex = 6,
		})
		local label = create("TextLabel", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(44, 0),
			Size = UDim2.new(1, -52, 1, 0),
			Font = FONT,
			TextSize = 14,
			TextColor3 = Theme.Muted,
			TextXAlignment = Enum.TextXAlignment.Left,
			Text = tab.Name,
			ZIndex = 6,
			Parent = button,
		})
		local page = create("ScrollingFrame", {
			Name = tab.Name .. "Page",
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Size = UDim2.fromScale(1, 1),
			Visible = false,
			ScrollBarThickness = 3,
			ScrollBarImageColor3 = Theme.Accent,
			ScrollBarImageTransparency = 0.35,
			CanvasSize = UDim2.new(),
			AutomaticCanvasSize = Enum.AutomaticSize.Y,
			ZIndex = 4,
			Parent = content,
		})
		local grid = create("Frame", {
			BackgroundTransparency = 1,
			Position = UDim2.fromOffset(14, 14),
			Size = UDim2.new(1, -34, 0, 0),
			AutomaticSize = Enum.AutomaticSize.Y,
			Parent = page,
		})
		create("UIGridLayout", {
			CellPadding = UDim2.fromOffset(12, 12),
			CellSize = UDim2.new(0.5, -6, 0, 252),
			SortOrder = Enum.SortOrder.LayoutOrder,
			Parent = grid,
		})
		tab.Button = button
		tab.Page = page
		tab.Grid = grid
		tab.Icon = icon
		tab.Label = label
		tab.Bg = bg

		function tab:_refresh()
			if tab.Active then
				bg.ImageTransparency = asset("TabActive") ~= "" and 0 or 1
				button.BackgroundColor3 = Theme.AccentDeep
				button.BackgroundTransparency = asset("TabActive") ~= "" and 1 or 0
				icon.ImageColor3 = Theme.Text
				label.TextColor3 = Theme.Text
			else
				bg.ImageTransparency = 1
				button.BackgroundTransparency = 1
				icon.ImageColor3 = Theme.Muted
				label.TextColor3 = Theme.Muted
			end
		end

		function tab:AddCard(cardName, cardIcon)
			local card = {
				Name = tostring(cardName or "Card"),
				Rows = {},
			}
			local frame = create("Frame", {
				BackgroundColor3 = Theme.Card,
				BackgroundTransparency = 0.22,
				Size = UDim2.fromScale(1, 1),
				ClipsDescendants = true,
				LayoutOrder = #tab.Controls + 1,
				ZIndex = 5,
				Parent = grid,
			})
			corner(frame, 16)
			stroke(frame, Theme.Stroke, 1, 0.45)
			if asset("CardFill") ~= "" then
				local fill = image(frame, asset("CardFill"), {
					Size = UDim2.fromScale(1, 1),
					ScaleType = Enum.ScaleType.Stretch,
					ImageTransparency = 0.35,
					ZIndex = 5,
				})
				corner(fill, 16)
			end
			window:_bindTheme(frame, "BackgroundColor3", "Card")
			local head = create("Frame", {
				BackgroundTransparency = 1,
				Size = UDim2.new(1, 0, 0, 36),
				ZIndex = 6,
				Parent = frame,
			})
			image(head, cardIcon or "", {
				Position = UDim2.fromOffset(12, 8),
				Size = UDim2.fromOffset(20, 20),
				ImageColor3 = Theme.Accent,
				ZIndex = 6,
			})
			create("TextLabel", {
				BackgroundTransparency = 1,
				Position = UDim2.fromOffset(38, 0),
				Size = UDim2.new(1, -50, 1, 0),
				Font = FONT_BOLD,
				TextSize = 14,
				TextColor3 = Theme.Text,
				TextXAlignment = Enum.TextXAlignment.Left,
				Text = card.Name,
				ZIndex = 6,
				Parent = head,
			})
			create("Frame", {
				BackgroundColor3 = Theme.Stroke,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(12, 35),
				Size = UDim2.new(1, -24, 0, 1),
				ZIndex = 6,
				Parent = frame,
			})
			local list = create("ScrollingFrame", {
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Position = UDim2.fromOffset(0, 40),
				Size = UDim2.new(1, 0, 1, -46),
				ScrollBarThickness = 3,
				ScrollBarImageColor3 = Theme.Accent,
				ScrollBarImageTransparency = 0.35,
				CanvasSize = UDim2.new(),
				AutomaticCanvasSize = Enum.AutomaticSize.Y,
				ScrollingDirection = Enum.ScrollingDirection.Y,
				ZIndex = 6,
				Parent = frame,
			})
			create("UIListLayout", {
				Padding = UDim.new(0, 4),
				SortOrder = Enum.SortOrder.LayoutOrder,
				Parent = list,
			})
			pad(list, 12, 4, 14, 6)
			card.Frame = frame
			card.List = list

			local function nextOrder()
				return #card.Rows + 1
			end

			function card:AddToggle(toggleOpts)
				toggleOpts = toggleOpts or {}
				local flag = tostring(toggleOpts.Flag or toggleOpts.Name or ("Toggle" .. nextOrder()))
				local state = toggleOpts.Default == true
				if ZenithUI.Flags[flag] ~= nil then
					state = ZenithUI.Flags[flag] == true
				end
				ZenithUI.Flags[flag] = state
				local row = create("TextButton", {
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Size = UDim2.new(1, 0, 0, 24),
					Text = "",
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -56, 1, 0),
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Text = tostring(toggleOpts.Name or flag),
					ZIndex = 7,
					Parent = row,
				})
				local switch = image(row, state and asset("ToggleOn") or asset("ToggleOff"), {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -2, 0.5, 0),
					Size = UDim2.fromOffset(42, 20),
					ScaleType = Enum.ScaleType.Fit,
					ZIndex = 7,
				})
				local control = { Type = "Toggle", Flag = flag, Value = state }
				function control:Set(value, silent)
					state = value and true or false
					control.Value = state
					ZenithUI.Flags[flag] = state
					switch.Image = state and asset("ToggleOn") or asset("ToggleOff")
					if not silent and type(toggleOpts.Callback) == "function" then
						toggleOpts.Callback(state)
					end
				end
				function control:Get()
					return state
				end
				maid:Give(row.MouseButton1Click:Connect(function()
					control:Set(not state)
				end))
				table.insert(card.Rows, control)
				window._controls[flag] = control
				if type(toggleOpts.Callback) == "function" then
					toggleOpts.Callback(state)
				end
				return control
			end

			function card:AddSlider(sliderOpts)
				sliderOpts = sliderOpts or {}
				local flag = tostring(sliderOpts.Flag or sliderOpts.Name or ("Slider" .. nextOrder()))
				local minV = tonumber(sliderOpts.Min) or 0
				local maxV = tonumber(sliderOpts.Max) or 100
				local step = tonumber(sliderOpts.Step) or 1
				local value = tonumber(sliderOpts.Default) or minV
				if ZenithUI.Flags[flag] ~= nil then
					value = tonumber(ZenithUI.Flags[flag]) or value
				end
				value = math.clamp(value, minV, maxV)
				ZenithUI.Flags[flag] = value

				local row = create("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 28),
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				local sliderLabel = create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(0, 0, 1, 0),
					AutomaticSize = Enum.AutomaticSize.X,
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Text,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = tostring(sliderOpts.Name or flag),
					ZIndex = 7,
					Parent = row,
				})
				local track = image(row, asset("SliderTrack"), {
					AnchorPoint = Vector2.new(0, 0.5),
					Position = UDim2.new(0, 96, 0.5, 0),
					Size = UDim2.new(1, -156, 0, 10),
					ScaleType = Enum.ScaleType.Stretch,
					ZIndex = 7,
				})
				local function placeSlider()
					local s = math.max(scale.Scale, 0.01)
					local labelW = math.max(64, math.ceil(sliderLabel.AbsoluteSize.X / s) + 10)
					track.Position = UDim2.new(0, labelW, 0.5, 0)
					track.Size = UDim2.new(1, -(labelW + 58), 0, 10)
				end
				maid:Give(sliderLabel:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSlider))
				maid:Give(row:GetPropertyChangedSignal("AbsoluteSize"):Connect(placeSlider))
				task.defer(placeSlider)
				if asset("SliderTrack") == "" then
					track.BackgroundTransparency = 0
					track.BackgroundColor3 = Theme.ToggleOff
					corner(track, 4)
				end
				local fill = image(track, asset("SliderFill"), {
					Size = UDim2.fromScale(0, 1),
					ScaleType = Enum.ScaleType.Stretch,
					ZIndex = 8,
				})
				local knob = image(track, asset("SliderKnob"), {
					AnchorPoint = Vector2.new(0.5, 0.5),
					Position = UDim2.fromScale(0, 0.5),
					Size = UDim2.fromOffset(16, 16),
					ZIndex = 9,
				})
				local pill = image(row, asset("ValuePill"), {
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -2, 0.5, 0),
					Size = UDim2.fromOffset(48, 22),
					ScaleType = Enum.ScaleType.Stretch,
					ZIndex = 7,
				})
				local valueLabel = create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.fromScale(1, 1),
					Font = FONT,
					TextSize = 12,
					TextColor3 = Theme.Text,
					Text = tostring(value),
					ZIndex = 8,
					Parent = pill,
				})

				local function snap(n)
					n = math.clamp(n, minV, maxV)
					if step > 0 then
						n = math.floor((n - minV) / step + 0.5) * step + minV
					end
					return math.clamp(n, minV, maxV)
				end

				local control = { Type = "Slider", Flag = flag, Value = value }
				function control:Set(n, silent)
					value = snap(tonumber(n) or minV)
					control.Value = value
					ZenithUI.Flags[flag] = value
					local alpha = (maxV == minV) and 0 or ((value - minV) / (maxV - minV))
					fill.Size = UDim2.fromScale(alpha, 1)
					knob.Position = UDim2.fromScale(alpha, 0.5)
					valueLabel.Text = tostring(value)
					if not silent and type(sliderOpts.Callback) == "function" then
						sliderOpts.Callback(value)
					end
				end

				function control:Get()
					return value
				end

				local sliding = false
				local function fromX(x)
					local rel = (x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1)
					control:Set(minV + math.clamp(rel, 0, 1) * (maxV - minV))
				end
				maid:Give(track.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						sliding = true
						fromX(input.Position.X)
					end
				end))
				maid:Give(UserInputService.InputChanged:Connect(function(input)
					if sliding and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
						fromX(input.Position.X)
					end
				end))
				maid:Give(UserInputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
						sliding = false
					end
				end))

				control:Set(value, true)
				if type(sliderOpts.Callback) == "function" then
					sliderOpts.Callback(value)
				end
				table.insert(card.Rows, control)
				window._controls[flag] = control
				return control
			end

			function card:AddButton(buttonOpts)
				buttonOpts = buttonOpts or {}
				local btn = create("TextButton", {
					BackgroundColor3 = Theme.AccentDeep,
					AutoButtonColor = false,
					Size = UDim2.new(1, 0, 0, 28),
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Text,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Text = tostring(buttonOpts.Name or "Button"),
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				corner(btn, 8)
				maid:Give(btn.MouseButton1Click:Connect(function()
					if type(buttonOpts.Callback) == "function" then
						buttonOpts.Callback()
					end
				end))
				table.insert(card.Rows, { Type = "Button" })
				return btn
			end

			function card:AddDropdown(dropOpts)
				dropOpts = dropOpts or {}
				local flag = tostring(dropOpts.Flag or dropOpts.Name or ("Dropdown" .. nextOrder()))
				local multi = dropOpts.Multi == true
				local options = dropOpts.Options or {}
				local current = dropOpts.Default or (multi and {} or options[1])
				if ZenithUI.Flags[flag] ~= nil then
					current = ZenithUI.Flags[flag]
				end
				if multi and type(current) ~= "table" then
					current = current ~= nil and { current } or {}
				end
				ZenithUI.Flags[flag] = current
				local row = create("TextButton", {
					BackgroundColor3 = Theme.ToggleOff,
					AutoButtonColor = false,
					Size = UDim2.new(1, 0, 0, 28),
					Text = "",
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				corner(row, 8)
				local labelDrop = create("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(8, 0),
					Size = UDim2.new(1, -16, 1, 0),
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Text = "",
					ZIndex = 8,
					Parent = row,
				})
				local open = false
				local menu
				local control = { Type = "Dropdown", Flag = flag, Value = current, Multi = multi }
				local function selectedText()
					if not multi then
						return tostring(current or "")
					end
					if type(current) ~= "table" or #current == 0 then
						return "None"
					end
					return table.concat(current, ", ")
				end
				local function refreshLabel()
					labelDrop.Text = tostring(dropOpts.Name or flag) .. ": " .. selectedText()
				end
				local function isSelected(option)
					if not multi then
						return current == option
					end
					for _, item in ipairs(current) do
						if item == option then
							return true
						end
					end
					return false
				end
				function control:Get()
					return current
				end
				function control:Set(value, silent)
					if multi then
						if type(value) == "table" then
							current = value
						elseif value ~= nil then
							current = { value }
						else
							current = {}
						end
					else
						current = value
					end
					control.Value = current
					ZenithUI.Flags[flag] = current
					refreshLabel()
					if not silent and type(dropOpts.Callback) == "function" then
						dropOpts.Callback(current)
					end
				end
				function control:SetOptions(nextOptions)
					options = nextOptions or {}
					if menu then
						menu:Destroy()
						menu = nil
						open = false
					end
				end
				refreshLabel()
				maid:Give(page:GetPropertyChangedSignal("CanvasPosition"):Connect(function()
					if menu then
						menu:Destroy()
						menu = nil
						open = false
					end
				end))
				maid:Give(row.MouseButton1Click:Connect(function()
					open = not open
					if menu then
						menu:Destroy()
						menu = nil
					end
					if not open then
						return
					end
					menu = create("Frame", {
						BackgroundColor3 = Theme.Card,
						BackgroundTransparency = 0.02,
						Size = UDim2.fromOffset(row.AbsoluteSize.X, math.max(#options, 1) * 24),
						Position = UDim2.fromOffset(row.AbsolutePosition.X, row.AbsolutePosition.Y + row.AbsoluteSize.Y + 4),
						ZIndex = 90,
						Parent = overlay,
					})
					corner(menu, 8)
					stroke(menu, Theme.Stroke, 1, 0.2)
					create("UIListLayout", { Parent = menu })
					for _, option in ipairs(options) do
						local item = create("TextButton", {
							BackgroundTransparency = 1,
							Size = UDim2.new(1, 0, 0, 24),
							Font = FONT,
							TextSize = 12,
							TextColor3 = isSelected(option) and Theme.Accent or Theme.Text,
							Text = (multi and isSelected(option) and "✓  " or "") .. tostring(option),
							ZIndex = 91,
							Parent = menu,
						})
						item.MouseButton1Click:Connect(function()
							if multi then
								local nextSelected = {}
								local removed = false
								for _, picked in ipairs(current) do
									if picked == option then
										removed = true
									else
										table.insert(nextSelected, picked)
									end
								end
								if not removed then
									table.insert(nextSelected, option)
								end
								control:Set(nextSelected)
								item.Text = (isSelected(option) and "✓  " or "") .. tostring(option)
								item.TextColor3 = isSelected(option) and Theme.Accent or Theme.Text
							else
								control:Set(option)
								open = false
								if menu then
									menu:Destroy()
									menu = nil
								end
							end
						end)
					end
				end))
				if type(dropOpts.Callback) == "function" then
					dropOpts.Callback(current)
				end
				table.insert(card.Rows, control)
				window._controls[flag] = control
				return control
			end

			function card:AddInput(inputOpts)
				inputOpts = inputOpts or {}
				local flag = tostring(inputOpts.Flag or inputOpts.Name or ("Input" .. nextOrder()))
				local value = tostring(inputOpts.Default or "")
				if ZenithUI.Flags[flag] ~= nil then
					value = tostring(ZenithUI.Flags[flag])
				end
				ZenithUI.Flags[flag] = value
				local row = create("Frame", {
					BackgroundColor3 = Theme.ToggleOff,
					Size = UDim2.new(1, 0, 0, 28),
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				corner(row, 8)
				create("TextLabel", {
					BackgroundTransparency = 1,
					Position = UDim2.fromOffset(8, 0),
					Size = UDim2.new(0.42, 0, 1, 0),
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Text,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextTruncate = Enum.TextTruncate.AtEnd,
					Text = tostring(inputOpts.Name or flag),
					ZIndex = 8,
					Parent = row,
				})
				local box = create("TextBox", {
					BackgroundTransparency = 1,
					Position = UDim2.new(0.42, 0, 0, 0),
					Size = UDim2.new(0.58, -8, 1, 0),
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Accent,
					PlaceholderColor3 = Theme.Muted,
					PlaceholderText = tostring(inputOpts.Placeholder or ""),
					Text = value,
					ClearTextOnFocus = false,
					TextXAlignment = Enum.TextXAlignment.Right,
					ZIndex = 8,
					Parent = row,
				})
				local control = { Type = "Input", Flag = flag, Value = value }
				function control:Get()
					return value
				end
				function control:Set(nextValue, silent)
					value = tostring(nextValue or "")
					control.Value = value
					ZenithUI.Flags[flag] = value
					box.Text = value
					if not silent and type(inputOpts.Callback) == "function" then
						inputOpts.Callback(value)
					end
				end
				maid:Give(box.FocusLost:Connect(function()
					control:Set(box.Text)
				end))
				table.insert(card.Rows, control)
				window._controls[flag] = control
				return control
			end

			function card:AddKeybind(bindOpts)
				bindOpts = bindOpts or {}
				local flag = tostring(bindOpts.Flag or bindOpts.Name or ("Keybind" .. nextOrder()))
				local bind = toKeyCode(bindOpts.Default, Enum.KeyCode.F)
				if ZenithUI.Flags[flag] ~= nil then
					bind = toKeyCode(ZenithUI.Flags[flag], bind)
				end
				ZenithUI.Flags[flag] = bind.Name
				local row = create("Frame", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 26),
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -72, 1, 0),
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Text,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = tostring(bindOpts.Name or flag),
					ZIndex = 8,
					Parent = row,
				})
				local chip = create("TextButton", {
					BackgroundColor3 = Theme.ToggleOff,
					AutoButtonColor = false,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -2, 0.5, 0),
					Size = UDim2.fromOffset(64, 22),
					Font = FONT,
					TextSize = 12,
					TextColor3 = Theme.Accent,
					Text = bind.Name,
					ZIndex = 8,
					Parent = row,
				})
				corner(chip, 7)
				local listening = false
				local control = { Type = "Keybind", Flag = flag, Value = bind.Name }
				function control:Get()
					return bind
				end
				function control:Set(nextKey, silent)
					bind = toKeyCode(nextKey, bind)
					control.Value = bind.Name
					ZenithUI.Flags[flag] = bind.Name
					chip.Text = bind.Name
					chip.TextColor3 = Theme.Accent
					listening = false
					if not silent and type(bindOpts.Callback) == "function" then
						bindOpts.Callback(bind)
					end
				end
				maid:Give(chip.MouseButton1Click:Connect(function()
					listening = true
					chip.Text = "..."
					chip.TextColor3 = Theme.Text
				end))
				maid:Give(UserInputService.InputBegan:Connect(function(input, processed)
					if listening then
						if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode ~= Enum.KeyCode.Unknown then
							control:Set(input.KeyCode)
						end
						return
					end
					if processed or UserInputService:GetFocusedTextBox() then
						return
					end
					if input.KeyCode == bind and type(bindOpts.Pressed) == "function" then
						bindOpts.Pressed()
					end
				end))
				table.insert(card.Rows, control)
				window._controls[flag] = control
				return control
			end

			function card:AddColorPicker(colorOpts)
				colorOpts = colorOpts or {}
				local flag = tostring(colorOpts.Flag or colorOpts.Name or ("Color" .. nextOrder()))
				local color = toColor(colorOpts.Default, Color3.fromRGB(138, 78, 232))
				if ZenithUI.Flags[flag] ~= nil then
					color = toColor(ZenithUI.Flags[flag], color)
				end
				ZenithUI.Flags[flag] = color
				local row = create("TextButton", {
					BackgroundTransparency = 1,
					AutoButtonColor = false,
					Size = UDim2.new(1, 0, 0, 26),
					Text = "",
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, -40, 1, 0),
					Font = FONT,
					TextSize = 13,
					TextColor3 = Theme.Text,
					TextXAlignment = Enum.TextXAlignment.Left,
					Text = tostring(colorOpts.Name or flag),
					ZIndex = 8,
					Parent = row,
				})
				local swatch = create("Frame", {
					BackgroundColor3 = color,
					AnchorPoint = Vector2.new(1, 0.5),
					Position = UDim2.new(1, -2, 0.5, 0),
					Size = UDim2.fromOffset(28, 16),
					ZIndex = 8,
					Parent = row,
				})
				corner(swatch, 6)
				stroke(swatch, Theme.Stroke, 1, 0.2)
				local panel
				local control = { Type = "ColorPicker", Flag = flag, Value = color }
				local function closePanel()
					if panel then
						panel:Destroy()
						panel = nil
					end
				end
				function control:Get()
					return color
				end
				function control:Set(nextColor, silent)
					color = toColor(nextColor, color)
					control.Value = color
					ZenithUI.Flags[flag] = color
					swatch.BackgroundColor3 = color
					if not silent and type(colorOpts.Callback) == "function" then
						colorOpts.Callback(color)
					end
				end
				maid:Give(row.MouseButton1Click:Connect(function()
					if panel then
						closePanel()
						return
					end
					panel = create("Frame", {
						BackgroundColor3 = Theme.Card,
						BackgroundTransparency = 0.04,
						AnchorPoint = Vector2.new(1, 0),
						Position = UDim2.fromOffset(row.AbsolutePosition.X + row.AbsoluteSize.X, row.AbsolutePosition.Y + row.AbsoluteSize.Y + 4),
						Size = UDim2.fromOffset(168, 92),
						ZIndex = 90,
						Parent = overlay,
					})
					corner(panel, 10)
					stroke(panel, Theme.Accent, 1, 0.4)
					local channels = { "R", "G", "B" }
					for index, channel in ipairs(channels) do
						local y = 8 + (index - 1) * 26
						create("TextLabel", {
							BackgroundTransparency = 1,
							Position = UDim2.fromOffset(8, y),
							Size = UDim2.fromOffset(14, 20),
							Font = FONT,
							TextSize = 12,
							TextColor3 = Theme.Muted,
							Text = channel,
							ZIndex = 31,
							Parent = panel,
						})
						local track = create("TextButton", {
							BackgroundColor3 = Theme.ToggleOff,
							AutoButtonColor = false,
							Position = UDim2.fromOffset(26, y + 7),
							Size = UDim2.new(1, -58, 0, 6),
							Text = "",
							ZIndex = 31,
							Parent = panel,
						})
						corner(track, 3)
						local fill = create("Frame", {
							BackgroundColor3 = Theme.Accent,
							Size = UDim2.fromScale(0, 1),
							ZIndex = 32,
							Parent = track,
						})
						corner(fill, 3)
						local valueLabel = create("TextLabel", {
							BackgroundTransparency = 1,
							AnchorPoint = Vector2.new(1, 0),
							Position = UDim2.new(1, -6, 0, y),
							Size = UDim2.fromOffset(24, 20),
							Font = FONT,
							TextSize = 11,
							TextColor3 = Theme.Text,
							Text = "0",
							ZIndex = 31,
							Parent = panel,
						})
						local function channelValue()
							if channel == "R" then
								return math.floor(color.R * 255 + 0.5)
							elseif channel == "G" then
								return math.floor(color.G * 255 + 0.5)
							end
							return math.floor(color.B * 255 + 0.5)
						end
						local function paint()
							local n = channelValue()
							fill.Size = UDim2.fromScale(n / 255, 1)
							valueLabel.Text = tostring(n)
						end
						local function setFromX(x)
							local alpha = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
							local n = math.floor(alpha * 255 + 0.5)
							local r = math.floor(color.R * 255 + 0.5)
							local g = math.floor(color.G * 255 + 0.5)
							local b = math.floor(color.B * 255 + 0.5)
							if channel == "R" then
								r = n
							elseif channel == "G" then
								g = n
							else
								b = n
							end
							control:Set(Color3.fromRGB(r, g, b))
							paint()
						end
						paint()
						local sliding = false
						track.InputBegan:Connect(function(input)
							if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
								sliding = true
								setFromX(input.Position.X)
							end
						end)
						maid:Give(UserInputService.InputChanged:Connect(function(input)
							if sliding and panel and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
								setFromX(input.Position.X)
							end
						end))
						maid:Give(UserInputService.InputEnded:Connect(function(input)
							if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
								sliding = false
							end
						end))
					end
				end))
				table.insert(card.Rows, control)
				window._controls[flag] = control
				if type(colorOpts.Callback) == "function" then
					colorOpts.Callback(color)
				end
				return control
			end

			function card:AddLabel(text)
				local label = create("TextLabel", {
					BackgroundTransparency = 1,
					Size = UDim2.new(1, 0, 0, 18),
					AutomaticSize = Enum.AutomaticSize.Y,
					Font = FONT,
					TextSize = 12,
					TextColor3 = Theme.Muted,
					TextXAlignment = Enum.TextXAlignment.Left,
					TextWrapped = true,
					Text = tostring(text or ""),
					LayoutOrder = nextOrder(),
					ZIndex = 7,
					Parent = list,
				})
				local handle = { Type = "Label" }
				function handle:Set(value)
					label.Text = tostring(value or "")
				end
				function handle:Get()
					return label.Text
				end
				return handle
			end

			table.insert(tab.Controls, card)
			return card
		end

		maid:Give(button.MouseButton1Click:Connect(function()
			window:SelectTab(tab.Name)
		end))

		table.insert(window.Tabs, tab)
		if #window.Tabs == 1 then
			window:SelectTab(tab.Name)
		else
			tab:_refresh()
		end
		if string.lower(tab.Name) == "ui" then
			local uiCard = tab:AddCard("Window", asset("IconSliders"))
			uiCard:AddToggle({
				Name = "Mini Logo",
				Flag = "ui_mini_logo",
				Default = true,
				Callback = function(on)
					window:SetMiniLogo(on)
				end,
			})
		end
		return tab
	end

	function window:SaveConfig(name)
		local api = fileApi()
		if not api.write then
			return false, "writefile unavailable"
		end
		local configName = cleanConfigName(name or window.ConfigName)
		if not configName then
			return false, "invalid name"
		end
		if api.makefolder and api.isfolder and not api.isfolder("ZenithUI") then
			pcall(api.makefolder, "ZenithUI")
		end
		local packed = packValue(ZenithUI.Flags)
		local okEncode, payload = pcall(function()
			return HttpService:JSONEncode(packed)
		end)
		if not okEncode then
			return false, "encode failed"
		end
		local path = "ZenithUI/" .. configName .. ".json"
		local ok, err = pcall(api.write, path, payload)
		return ok, err
	end

	function window:LoadConfig(name)
		local api = fileApi()
		if not api.read or not api.exists then
			return false, "readfile unavailable"
		end
		local configName = cleanConfigName(name or window.ConfigName)
		if not configName then
			return false, "invalid name"
		end
		local path = "ZenithUI/" .. configName .. ".json"
		if not api.exists(path) then
			return false, "missing"
		end
		local ok, decoded = pcall(function()
			return HttpService:JSONDecode(api.read(path))
		end)
		if not ok or type(decoded) ~= "table" then
			return false, "invalid"
		end
		for flag, value in pairs(decoded) do
			value = unpackValue(value)
			local control = window._controls[flag]
			if control and control.Set then
				control:Set(value, true)
			else
				ZenithUI.Flags[flag] = value
			end
		end
		return true
	end

	function window:ListConfigs()
		local api = fileApi()
		local names = {}
		if not api.list then
			return names
		end
		local ok, files = pcall(api.list, "ZenithUI")
		if not ok or type(files) ~= "table" then
			return names
		end
		for _, path in ipairs(files) do
			local fileName = tostring(path):match("([^/\\]+)$") or ""
			local configName = fileName:match("^(.*)%.json$")
			if configName and configName ~= "" then
				table.insert(names, configName)
			end
		end
		table.sort(names)
		return names
	end

	function window:DeleteConfig(name)
		local api = fileApi()
		if not api.delete or not api.exists then
			return false, "delfile unavailable"
		end
		local configName = cleanConfigName(name or window.ConfigName)
		if not configName then
			return false, "invalid name"
		end
		local path = "ZenithUI/" .. configName .. ".json"
		if not api.exists(path) then
			return false, "missing"
		end
		local ok, err = pcall(api.delete, path)
		return ok, err
	end

	function window:Unload()
		if window._closed then
			return
		end
		window._closed = true
		hideConfirm()
		if type(opts.OnUnload) == "function" then
			pcall(opts.OnUnload)
		end
		maid:Clean()
		for i, existing in ipairs(ZenithUI.Windows) do
			if existing == window then
				table.remove(ZenithUI.Windows, i)
				break
			end
		end
		if ZenithUI._notifyHost == notifyHost then
			ZenithUI._notifyHost = nil
		end
	end

	local function fitScale()
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local vp = cam.ViewportSize
		local sx = vp.X / 1280
		local sy = vp.Y / 720
		window:SetScale(math.clamp(math.min(sx, sy) * 0.9, 0.68, 0.92))
	end
	fitScale()
	if workspace.CurrentCamera then
		maid:Give(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale))
	end

	setCursorActive(true)
	table.insert(ZenithUI.Windows, window)
	return window
end

function ZenithUI:Unload()
	for i = #self.Windows, 1, -1 do
		self.Windows[i]:Unload()
	end
end

return ZenithUI
end)()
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

local function fillCombat(tab)
	local combat = tab:AddCard("Combat", Assets.IconSwords)
	combat:AddToggle({ Name = "Aimbot", Flag = "combat_aimbot", Default = true })
	combat:AddToggle({ Name = "Silent Aim", Flag = "combat_silent", Default = false })
	combat:AddToggle({ Name = "Auto Shoot", Flag = "combat_autoshoot", Default = true })
	combat:AddToggle({ Name = "Triggerbot", Flag = "combat_trigger", Default = false })
	combat:AddSlider({ Name = "FOV", Flag = "combat_fov", Min = 0, Max = 180, Default = 110 })
	combat:AddSlider({ Name = "Smoothness", Flag = "combat_smooth", Min = 0, Max = 100, Default = 25 })

	local visuals = tab:AddCard("Visuals", Assets.IconEye)
	visuals:AddToggle({ Name = "ESP", Flag = "vis_esp", Default = true })
	visuals:AddToggle({ Name = "Boxes", Flag = "vis_boxes", Default = true })
	visuals:AddToggle({ Name = "Health Bars", Flag = "vis_health", Default = true })
	visuals:AddToggle({ Name = "Names", Flag = "vis_names", Default = true })
	visuals:AddToggle({ Name = "Tracers", Flag = "vis_tracers", Default = false })
	visuals:AddSlider({ Name = "Render Distance", Flag = "vis_distance", Min = 0, Max = 1000, Default = 500 })

	local movement = tab:AddCard("Movement", Assets.IconRun)
	movement:AddToggle({ Name = "Auto Sprint", Flag = "move_sprint", Default = true })
	movement:AddToggle({ Name = "Bunny Hop", Flag = "move_bhop", Default = true })
	movement:AddToggle({ Name = "Strafe Assist", Flag = "move_strafe", Default = false })
	movement:AddToggle({ Name = "No Slow", Flag = "move_noslow", Default = true })

	local misc = tab:AddCard("Misc", Assets.IconCube)
	misc:AddToggle({ Name = "Anti AFK", Flag = "misc_antiafk", Default = true })
	misc:AddToggle({ Name = "Chat Bypass", Flag = "misc_chat", Default = false })
	misc:AddToggle({ Name = "FPS Boost", Flag = "misc_fps", Default = true })
	misc:AddToggle({ Name = "Better Tooltips", Flag = "misc_tips", Default = true })
end

fillCombat(Combat)

do
	local card = Visuals:AddCard("Overlay", Assets.IconEye)
	card:AddToggle({ Name = "ESP", Flag = "vis_esp", Default = true })
	card:AddToggle({ Name = "Boxes", Flag = "vis_boxes", Default = true })
	card:AddSlider({ Name = "Render Distance", Flag = "vis_distance", Min = 0, Max = 1000, Default = 500 })
	card:AddDropdown({ Name = "Box style", Flag = "vis_boxstyle", Options = { "Full", "Corner", "Outline" }, Default = "Corner" })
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
	card:AddDropdown({ Name = "Mode", Flag = "move_mode", Options = { "Default", "Hold", "Toggle" }, Default = "Default" })
end

do
	local card = Misc:AddCard("Utilities", Assets.IconCube)
	card:AddToggle({ Name = "Anti AFK", Flag = "misc_antiafk", Default = true })
	card:AddToggle({ Name = "Better Tooltips", Flag = "misc_tips", Default = true })
	card:AddButton({
		Name = "Show notice",
		Callback = function()
			ZenithUI:Notify({ Title = "Zenith", Text = "Notification stack is working." })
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
	card:AddDropdown({ Name = "Sky", Flag = "world_sky", Options = { "Default", "Night", "Dusk" }, Default = "Default" })
end

do
	local card = UITab:AddCard("Appearance", Assets.IconPalette)
	card:AddSlider({ Name = "Scale", Flag = "ui_scale", Min = 70, Max = 130, Default = 100, Callback = function(v)
		Win:SetScale(v / 100)
	end })
	card:AddDropdown({
		Name = "Accent",
		Flag = "ui_accent",
		Options = { "Violet", "Indigo", "Magenta" },
		Default = "Violet",
		Callback = function(value)
			if value == "Indigo" then
				Win:ApplyTheme({ Accent = Color3.fromRGB(99, 102, 241) })
			elseif value == "Magenta" then
				Win:ApplyTheme({ Accent = Color3.fromRGB(192, 80, 220) })
			else
				Win:ApplyTheme({ Accent = Color3.fromRGB(138, 78, 232) })
			end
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
			local ok, err = Win:SaveConfig(nameBox:Get())
			refreshConfigs()
			ZenithUI:Notify({ Title = "Config", Text = ok and "Saved." or tostring(err) })
		end,
	})
	card:AddButton({
		Name = "Load config",
		Callback = function()
			local ok, err = Win:LoadConfig(configDrop:Get())
			ZenithUI:Notify({ Title = "Config", Text = ok and "Loaded." or tostring(err) })
		end,
	})
	card:AddButton({
		Name = "Delete config",
		Callback = function()
			local ok, err = Win:DeleteConfig(configDrop:Get())
			refreshConfigs()
			ZenithUI:Notify({ Title = "Config", Text = ok and "Deleted." or tostring(err) })
		end,
	})
end

Win:LoadConfig()
return Win
