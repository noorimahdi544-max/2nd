local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local Stats = game:GetService("Stats")

-- SAFE INITIALIZATION: Wait for LocalPlayer and Camera to prevent startup crashes
local LocalPlayer = Players.LocalPlayer or Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
local cam = workspace.CurrentCamera or workspace:WaitForChild("Camera", 10)

local Defaults = {
	Lines = true, Names = false, Skeleton = true, Teams = false, Animated = false,
	FPS = true, PlayerCounter = true, TracerThickness = 1.6, TracerTransparency = 0,
	SkeletonThickness = 1.5, Smoothness = 24, Boxes = false, BoxThickness = 1.5,
	BoxColorMode = "ACCENT", HealthBar = false, HealthText = false, HealthBarWidth = 4,
	Distance = false, DistanceUnit = "STUDS", DistanceTextSize = 11, MaxDistance = 0,
	HideTeammates = false, Radar = false, RadarSize = 140, RadarRange = 150,
	GUIScale = 1, PanelTransparency = 0, Theme = "RED", Title = "H3AD SH0T",
	Rainbow = false, RainbowSpeed = 1, CustomColor = "", AutoSave = true, Toasts = true,
	Watermark = true, QuickBar = false, LayoutMode = "AUTO", Crosshair = false,
	CrosshairStyle = "CROSS", CrosshairColor = "ACCENT", CrosshairSize = 8,
	CrosshairGap = 4, CrosshairThickness = 2, FOVEnabled = false, FOVValue = 90,
	AntiAFK = false, SpeedESP = false, HeadDots = false, HeadDotSize = 5,
	CornerBoxes = false, CornerBoxLength = 14, AutoTargetNearest = false,
	AutoTargetRange = 500, DistanceAlert = false, DistanceAlertRange = 30,
	TargetHighlight = false, AutoRefreshList = false, PingDisplay = false, ESPPreview = false,
	-- BACKGROUND SETTINGS
	BgType = "SOLID",
	BgAssetId = "",
	BgTransparency = 0,
}

local Settings = {}
for key, value in pairs(Defaults) do Settings[key] = value end

local PlayerTags = {}
local Limits = {}
local Hooks = { Recolor = {} }
local Persist = { Dirty = false, Last = 0, Loading = false }

local OptionLists = {
	CrosshairStyle = { "CROSS", "DOT", "CIRCLE" },
	CrosshairColor = { "ACCENT", "WHITE", "GREEN", "RED", "CYAN" },
	LayoutMode = { "AUTO", "PC", "MOBILE" },
}

function Persist.Mark()
	if not Persist.Loading then Persist.Dirty = true; Persist.Last = os.clock() end
end

local function ParseHex(text)
	text = string.gsub(tostring(text or ""), "[#%s]", "")
	if #text == 3 then text = string.gsub(text, "(%x)", "%1%1") end
	if #text ~= 6 or string.find(text, "%X") then return nil end
	local r, g, b = tonumber(string.sub(text, 1, 2), 16), tonumber(string.sub(text, 3, 4), 16), tonumber(string.sub(text, 5, 6), 16)
	if not r or not g or not b then return nil end
	return Color3.fromRGB(r, g, b)
end

local Themes = {
	RED = Color3.fromRGB(255, 35, 50), GREEN = Color3.fromRGB(65, 230, 125), BLUE = Color3.fromRGB(65, 145, 255),
	PURPLE = Color3.fromRGB(175, 90, 255), PINK = Color3.fromRGB(255, 80, 170), ORANGE = Color3.fromRGB(255, 145, 55), WHITE = Color3.fromRGB(245, 245, 245),
}
local ThemeNames = { "RED", "GREEN", "BLUE", "PURPLE", "PINK", "ORANGE", "WHITE" }
local BoxColorModes = { "ACCENT", "TEAM", "WHITE" }
local DistanceUnits = { "STUDS", "METERS" }
local Accent = Themes.RED

local KeybindActions = {
	{ id = "ToggleMenu", label = "TOGGLE MENU" }, { id = "Lines", label = "TRACERS" },
	{ id = "Names", label = "NAMES" }, { id = "Skeleton", label = "SKELETON" },
	{ id = "Boxes", label = "BOXES" }, { id = "Radar", label = "RADAR" }, { id = "ESPPreview", label = "ESP PREVIEW" },
}
local DefaultKeybinds = { ToggleMenu = Enum.KeyCode.RightShift, Lines = Enum.KeyCode.F1, Names = Enum.KeyCode.F2, Skeleton = Enum.KeyCode.F3, Boxes = Enum.KeyCode.F4, Radar = Enum.KeyCode.F6, ESPPreview = Enum.KeyCode.F9 }
local Keybinds = {}
for action, key in pairs(DefaultKeybinds) do Keybinds[action] = key end

local ListeningFor = nil
local R15Bones = { {"Head", "UpperTorso"}, {"UpperTorso", "LowerTorso"}, {"UpperTorso", "LeftUpperArm"}, {"LeftUpperArm", "LeftLowerArm"}, {"LeftLowerArm", "LeftHand"}, {"UpperTorso", "RightUpperArm"}, {"RightUpperArm", "RightLowerArm"}, {"RightLowerArm", "RightHand"}, {"LowerTorso", "LeftUpperLeg"}, {"LeftUpperLeg", "LeftLowerLeg"}, {"LeftLowerLeg", "LeftFoot"}, {"LowerTorso", "RightUpperLeg"}, {"RightUpperLeg", "RightLowerLeg"}, {"RightLowerLeg", "RightFoot"} }
local R6Bones = { {"Head", "Torso"}, {"Torso", "Left Arm"}, {"Torso", "Right Arm"}, {"Torso", "Left Leg"}, {"Torso", "Right Leg"} }

local function ReadDecimal(value, fallback, minimum, maximum)
	local number = tonumber(tostring(value or ""):gsub(",", "."):gsub("%s+", ""))
	return (number and number == number) and math.clamp(number, minimum, maximum) or fallback
end

local function SafeFind(t, v)
	for i, x in ipairs(t) do if x == v then return i end end
	return nil
end

local function ResolveBgAsset(id)
	if not id or id == "" then return "" end
	id = tostring(id)
	if string.sub(id, 1, 4) == "http" or string.sub(id, 1, 4) == "rbxa" then return id end
	return "rbxassetid://" .. id
end

local RecentlySelected = {}
local CurrentTarget = "ALL"
local CurrentStatus = "SYSTEM READY"
local LastError, LastErrorTime = "NONE", 0
local Running, FPSValue, FrameCount, FPSTimer, PingValue = true, 0, 0, 0, 0
local LogLines, Connections = {}, {}

local DefaultWidth, DefaultHeight = 460, 340
local CurrentWidth, CurrentHeight = DefaultWidth, DefaultHeight
local PanelPosition = UDim2.new(0.5, -230, 0.5, -170)

local function Connect(signal, callback)
	local ok, connection = pcall(function() return signal:Connect(callback) end)
	if ok and connection then table.insert(Connections, connection); return connection end
	return nil
end

local LogLabel
local function RefreshLogView()
	if LogLabel and LogLabel.Parent then
		LogLabel.Text = (#LogLines > 0) and table.concat(LogLines, "\n") or "No log entries yet."
	end
end

local function Log(message)
	table.insert(LogLines, os.date("%H:%M:%S") .. "  " .. tostring(message))
	if #LogLines > 80 then table.remove(LogLines, 1) end
	RefreshLogView()
end

local function SetStatus(message)
	CurrentStatus = tostring(message)
	Log(message)
	if Hooks.Toast and Settings.Toasts then pcall(Hooks.Toast, message) end
end

local function SetError(message)
	message = tostring(message)
	CurrentStatus = "ERROR: " .. message
	if message ~= LastError or os.clock() - LastErrorTime > 5 then
		Log("ERROR: " .. message)
		warn("[H3AD SH0T] " .. message)
		LastErrorTime = os.clock()
	end
	LastError = message
end

for _, name in ipairs({ "H3AD_SH0T", "H3AD_SH0T_OVERLAY", "H3AD_SH0T_TOGGLE" }) do
	local old = PlayerGui:FindFirstChild(name)
	if old then pcall(function() old:Destroy() end) end
end

local Overlay = Instance.new("ScreenGui")
Overlay.Name, Overlay.ResetOnSpawn, Overlay.IgnoreGuiInset, Overlay.DisplayOrder = "H3AD_SH0T_OVERLAY", false, true, 99
Overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Overlay.Parent = PlayerGui

local Gui = Instance.new("ScreenGui")
Gui.Name, Gui.ResetOnSpawn, Gui.IgnoreGuiInset, Gui.DisplayOrder = "H3AD_SH0T", false, true, 100
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Scale = Instance.new("UIScale")
Scale.Scale = Settings.GUIScale
Scale.Parent = Gui

local function ApplyMobileScale()
	local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
	local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	local autoScale = 1
	if Settings.LayoutMode == "MOBILE" or (Settings.LayoutMode == "AUTO" and (isTouch or vp.X < 650)) then
		autoScale = math.clamp(math.min(vp.X / 540, vp.Y / 420), 0.65, 1)
	end
	Scale.Scale = Settings.GUIScale * autoScale
end
ApplyMobileScale()
Connect(cam:GetPropertyChangedSignal("ViewportSize"), ApplyMobileScale)

local AccentBound = {}
local function Bind(object, property)
	object[property] = Accent
	table.insert(AccentBound, { Object = object, Property = property })
	return object
end

local Refreshers = {}
local function AddRefresher(callback) table.insert(Refreshers, callback) end

-- ==========================================
-- IMPROVED BACKGROUND SYSTEM
-- ==========================================
local BgImage, BgVideo
local function UpdateBackground()
	local asset = ResolveBgAsset(Settings.BgAssetId)
	
	if not BgImage or not BgVideo then return end

	BgImage.Visible = (Settings.BgType == "IMAGE" or Settings.BgType == "SOLID")
	BgVideo.Visible = (Settings.BgType == "VIDEO")

	if Settings.BgType == "IMAGE" then
		BgImage.Image = asset
		BgImage.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
		BgImage.BackgroundTransparency = Settings.BgTransparency
	elseif Settings.BgType == "VIDEO" then
		BgVideo.Video = asset
		BgVideo.BackgroundTransparency = Settings.BgTransparency
		pcall(function() 
			BgVideo.Playing = (asset ~= "") 
			BgVideo.Looped = true
		end)
	else
		BgImage.Image = ""
		BgImage.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
		BgImage.BackgroundTransparency = Settings.PanelTransparency
	end
end

local function RefreshAll()
	ApplyMobileScale()
	if Settings.CustomColor ~= "" then
		local parsed = ParseHex(Settings.CustomColor)
		if parsed then Accent = parsed end
	elseif Themes[Settings.Theme] then
		Accent = Themes[Settings.Theme]
	end

	for _, item in ipairs(AccentBound) do
		if item.Object and item.Object.Parent then item.Object[item.Property] = Accent end
	end
	for _, cb in ipairs(Hooks.Recolor) do pcall(cb, Accent) end
	for _, callback in ipairs(Refreshers) do
		local ok, err = pcall(callback)
		if not ok then SetError("Refresh error: " .. tostring(err)) end
	end
	UpdateBackground()
	Persist.Mark()
end

local function OnOff(value) return value and "ON" or "OFF" end
local function SelectedColor() return Accent:Lerp(Color3.fromRGB(15, 15, 20), 0.72) end

local function Corner(object, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius or 7)
	c.Parent = object
	return c
end

local function Stroke(object, color, thickness)
	local s = Instance.new("UIStroke")
	s.Color, s.Thickness, s.Parent = color or Accent, thickness or 1, object
	return s
end

local function Label(parent, text, size, color, font)
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency, l.Text, l.TextSize, l.TextColor3, l.Font, l.Parent = 1, text, size or 11, color or Color3.new(1, 1, 1), font or Enum.Font.Gotham, parent
	return l
end

local function Button(parent, text, height)
	local b = Instance.new("TextButton")
	b.Size, b.BackgroundColor3, b.Text, b.TextColor3, b.TextSize, b.Font, b.AutoButtonColor, b.Parent = UDim2.new(1, 0, 0, height or 32), Color3.fromRGB(34, 34, 43), text, Color3.fromRGB(235, 235, 240), 10, Enum.Font.GothamSemibold, true, parent
	Corner(b, 6)
	return b
end

local function Input(parent, placeholder, defaultValue)
	local box = Instance.new("TextBox")
	box.Size, box.BackgroundColor3, box.PlaceholderText, box.PlaceholderColor3, box.Text, box.TextColor3, box.TextSize, box.Font, box.ClearTextOnFocus, box.Parent = UDim2.new(1, 0, 0, 32), Color3.fromRGB(29, 29, 37), placeholder, Color3.fromRGB(135, 135, 145), tostring(defaultValue or ""), Color3.new(1, 1, 1), 10, Enum.Font.Gotham, false, parent
	Corner(box, 6)
	return box
end

local function Section(parent, text)
	local l = Label(parent, text, 10, Accent, Enum.Font.GothamBold)
	l.Size, l.TextXAlignment = UDim2.new(1, 0, 0, 23), Enum.TextXAlignment.Left
	Bind(l, "TextColor3")
	return l
end

local function Note(parent, text, height)
	local l = Label(parent, text, 9, Color3.fromRGB(145, 145, 155))
	l.Size, l.TextWrapped, l.TextXAlignment, l.TextYAlignment = UDim2.new(1, 0, 0, height or 30), true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
	return l
end

local function AddListLayout(parent, padding)
	local layout = Instance.new("UIListLayout")
	layout.Padding, layout.SortOrder, layout.Parent = UDim.new(0, padding or 6), Enum.SortOrder.LayoutOrder, parent
	layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		if parent:IsA("ScrollingFrame") then parent.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 14) end
	end)
	return layout
end

local function ClearButtons(parent)
	for _, child in ipairs(parent:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
end

local function Toggle(parent, label, key, onChange)
	local b = Button(parent, "")
	local function refresh() b.Text = label .. ": " .. OnOff(Settings[key]) end
	refresh()
	AddRefresher(refresh)
	b.Activated:Connect(function()
		Settings[key] = not Settings[key]
		RefreshAll()
		if onChange then onChange(Settings[key]) end
	end)
	return b
end

local function NumberInput(parent, placeholder, key, minimum, maximum, onChange)
	Limits[key] = { minimum, maximum }
	local box = Input(parent, placeholder, Settings[key])
	AddRefresher(function() box.Text = tostring(Settings[key]) end)
	box.FocusLost:Connect(function()
		Settings[key] = ReadDecimal(box.Text, Defaults[key], minimum, maximum)
		box.Text = tostring(Settings[key])
		RefreshAll()
		if onChange then onChange(Settings[key]) end
	end)
	return box
end

local function CycleButton(parent, label, key, options)
	local b = Button(parent, "")
	AddRefresher(function() b.Text = label .. ": " .. tostring(Settings[key]) end)
	b.Activated:Connect(function()
		local index = SafeFind(options, Settings[key]) or 0
		Settings[key] = options[index % #options + 1]
		RefreshAll()
	end)
	return b
end

-- HUD Elements
local WatermarkBg = Instance.new("Frame")
WatermarkBg.BackgroundColor3, WatermarkBg.BackgroundTransparency, WatermarkBg.BorderSizePixel, WatermarkBg.AnchorPoint, WatermarkBg.Position, WatermarkBg.Size, WatermarkBg.Visible, WatermarkBg.Parent = Color3.fromRGB(12, 12, 16), 0.2, 0, Vector2.new(1, 0), UDim2.new(1, -16, 0, 16), UDim2.fromOffset(240, 26), Settings.Watermark, Overlay
Corner(WatermarkBg, 6)
Bind(Stroke(WatermarkBg, Accent, 1), "Color")

local WatermarkLabel = Label(WatermarkBg, Settings.Title, 11, Color3.fromRGB(240, 240, 245), Enum.Font.GothamBold)
WatermarkLabel.Size, WatermarkLabel.Position, WatermarkLabel.TextXAlignment, WatermarkLabel.TextYAlignment = UDim2.new(1, -12, 1, 0), UDim2.fromOffset(6, 0), Enum.TextXAlignment.Left, Enum.TextYAlignment.Center
Bind(WatermarkLabel, "TextColor3")

local HudStatsBg = Instance.new("Frame")
HudStatsBg.BackgroundColor3, HudStatsBg.BackgroundTransparency, HudStatsBg.BorderSizePixel, HudStatsBg.AnchorPoint, HudStatsBg.Position, HudStatsBg.Size, HudStatsBg.Visible, HudStatsBg.Parent = Color3.fromRGB(12, 12, 16), 0.2, 0, Vector2.new(1, 0), UDim2.new(1, -16, 0, 46), UDim2.fromOffset(240, 26), Settings.FPS or Settings.PlayerCounter or Settings.PingDisplay, Overlay
Corner(HudStatsBg, 6)
Bind(Stroke(HudStatsBg, Accent, 1), "Color")

local HudStatsLabel = Label(HudStatsBg, "", 11, Color3.fromRGB(235, 235, 240), Enum.Font.GothamBold)
HudStatsLabel.Size, HudStatsLabel.Position, HudStatsLabel.TextXAlignment, HudStatsLabel.TextYAlignment = UDim2.new(1, -12, 1, 0), UDim2.fromOffset(6, 0), Enum.TextXAlignment.Left, Enum.TextYAlignment.Center

local ToastLabel = Label(Overlay, "", 10, Color3.new(1, 1, 1), Enum.Font.GothamBold)
ToastLabel.AnchorPoint, ToastLabel.Position, ToastLabel.Size, ToastLabel.BackgroundColor3, ToastLabel.BackgroundTransparency, ToastLabel.Visible, ToastLabel.ZIndex = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 18), UDim2.fromOffset(260, 26), Color3.fromRGB(22, 22, 29), 0.2, false, 120
Corner(ToastLabel, 6)

local ToastToken = 0
Hooks.Toast = function(msg)
	if not Settings.Toasts then return end
	ToastToken = ToastToken + 1
	local current = ToastToken
	ToastLabel.Text, ToastLabel.Visible = "  " .. tostring(msg) .. "  ", true
	task.delay(2.5, function() if ToastToken == current and ToastLabel.Parent then ToastLabel.Visible = false end end)
end

local DistanceAlertLabel = Label(Overlay, "", 11, Color3.fromRGB(255, 80, 80), Enum.Font.GothamBold)
DistanceAlertLabel.AnchorPoint, DistanceAlertLabel.Position, DistanceAlertLabel.Size, DistanceAlertLabel.BackgroundColor3, DistanceAlertLabel.BackgroundTransparency, DistanceAlertLabel.Visible, DistanceAlertLabel.TextStrokeTransparency = Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 50), UDim2.fromOffset(200, 24), Color3.fromRGB(25, 10, 10), 0.2, false, 0.4
Corner(DistanceAlertLabel, 6)
Stroke(DistanceAlertLabel, Color3.fromRGB(255, 65, 80), 1)

local CrosshairFrame = Instance.new("Frame")
CrosshairFrame.Name, CrosshairFrame.AnchorPoint, CrosshairFrame.Position, CrosshairFrame.Size, CrosshairFrame.BackgroundTransparency, CrosshairFrame.Visible, CrosshairFrame.Parent = "CenterCrosshair", Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.fromOffset(120, 120), 1, Settings.Crosshair, Overlay

local ChDot = Instance.new("Frame")
ChDot.AnchorPoint, ChDot.Position, ChDot.BorderSizePixel, ChDot.Parent = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 0, CrosshairFrame
Corner(ChDot, 99)

local ChTop, ChBottom, ChLeft, ChRight = Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame"), Instance.new("Frame")
for _, arm in ipairs({ ChTop, ChBottom, ChLeft, ChRight }) do arm.BorderSizePixel, arm.Parent = 0, CrosshairFrame end

local ChRing = Instance.new("Frame")
ChRing.AnchorPoint, ChRing.Position, ChRing.BackgroundTransparency, ChRing.Parent = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), 1, CrosshairFrame
Corner(ChRing, 99)
local ChRingStroke = Stroke(ChRing, Color3.new(1, 1, 1), 2)

local function ResolveCrosshairColor()
	local m = Settings.CrosshairColor
	if m == "WHITE" then return Color3.new(1, 1, 1) end
	if m == "GREEN" then return Color3.fromRGB(75, 230, 125) end
	if m == "RED" then return Color3.fromRGB(255, 65, 80) end
	if m == "CYAN" then return Color3.fromRGB(70, 220, 255) end
	return Accent
end

local function UpdateCrosshair()
	CrosshairFrame.Visible = Settings.Crosshair
	local col, style, size, gap, thick = ResolveCrosshairColor(), Settings.CrosshairStyle, Settings.CrosshairSize, Settings.CrosshairGap, Settings.CrosshairThickness
	ChDot.Visible, ChDot.BackgroundColor3, ChDot.Size = (style == "DOT" or style == "CROSS"), col, UDim2.fromOffset(math.max(2, thick), math.max(2, thick))
	local isCross = (style == "CROSS")
	ChTop.Visible, ChBottom.Visible, ChLeft.Visible, ChRight.Visible = isCross, isCross, isCross, isCross
	if isCross then
		ChTop.BackgroundColor3, ChBottom.BackgroundColor3, ChLeft.BackgroundColor3, ChRight.BackgroundColor3 = col, col, col, col
		ChTop.Size, ChTop.Position = UDim2.fromOffset(thick, size), UDim2.new(0.5, -thick / 2, 0.5, -(gap + size))
		ChBottom.Size, ChBottom.Position = UDim2.fromOffset(thick, size), UDim2.new(0.5, -thick / 2, 0.5, gap)
		ChLeft.Size, ChLeft.Position = UDim2.fromOffset(size, thick), UDim2.new(0.5, -(gap + size), 0.5, -thick / 2)
		ChRight.Size, ChRight.Position = UDim2.fromOffset(size, thick), UDim2.new(0.5, gap, 0.5, -thick / 2)
	end
	ChRing.Visible, ChRingStroke.Color, ChRingStroke.Thickness = (style == "CIRCLE"), col, thick
	ChRing.Size = UDim2.fromOffset((gap + size) * 2, (gap + size) * 2)
end

AddRefresher(function()
	WatermarkBg.Visible, WatermarkLabel.Text = Settings.Watermark, tostring(Settings.Title)
	HudStatsBg.Visible = Settings.FPS or Settings.PlayerCounter or Settings.PingDisplay
	UpdateCrosshair()
end)

-- Radar
local Radar = Instance.new("Frame")
Radar.Name, Radar.AnchorPoint, Radar.Position, Radar.Size, Radar.BackgroundColor3, Radar.BackgroundTransparency, Radar.BorderSizePixel, Radar.Visible, Radar.Parent = "Radar", Vector2.new(1, 0), UDim2.new(1, -16, 0, 80), UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize), Color3.fromRGB(10, 10, 14), 0.1, 0, Settings.Radar, Overlay

local RadarSweep = Instance.new("Frame")
RadarSweep.Size, RadarSweep.Position, RadarSweep.BackgroundColor3, RadarSweep.BackgroundTransparency, RadarSweep.BorderSizePixel, RadarSweep.ZIndex, RadarSweep.Parent = UDim2.new(0.5, 0, 0, 1), UDim2.new(0.5, 0, 0.5, 0), Accent, 0.6, 0, 2, Radar

do
	local rc = Instance.new("UICorner"); rc.CornerRadius, rc.Parent = UDim.new(0.5, 0), Radar
	Bind(Stroke(Radar, Accent, 1.4), "Color")
	local horizontal = Instance.new("Frame"); horizontal.Size, horizontal.Position, horizontal.BackgroundColor3, horizontal.BackgroundTransparency, horizontal.BorderSizePixel, horizontal.Parent = UDim2.new(1, 0, 0, 1), UDim2.new(0, 0, 0.5, 0), Color3.new(1, 1, 1), 0.85, 0, Radar
	local vertical = Instance.new("Frame"); vertical.Size, vertical.Position, vertical.BackgroundColor3, vertical.BackgroundTransparency, vertical.BorderSizePixel, vertical.Parent = UDim2.new(0, 1, 1, 0), UDim2.new(0.5, 0, 0, 0), Color3.new(1, 1, 1), 0.85, 0, Radar
	local me = Instance.new("Frame"); me.AnchorPoint, me.Size, me.Position, me.BackgroundColor3, me.BorderSizePixel, me.ZIndex, me.Parent = Vector2.new(0.5, 0.5), UDim2.fromOffset(6, 6), UDim2.new(0.5, 0, 0.5, 0), Color3.new(1, 1, 1), 0, 3, Radar
	local mc = Instance.new("UICorner"); mc.CornerRadius, mc.Parent = UDim.new(1, 0), me
end

local RadarBlips = {}
local function GetRadarBlip(userId)
	if RadarBlips[userId] then return RadarBlips[userId] end
	local dot = Instance.new("Frame")
	dot.AnchorPoint, dot.Size, dot.BorderSizePixel, dot.ZIndex, dot.Visible, dot.Parent = Vector2.new(0.5, 0.5), UDim2.fromOffset(5, 5), 0, 4, false, Radar
	Corner(dot, 99)
	RadarBlips[userId] = dot
	return dot
end

-- ESP Container
local EspContainer = Instance.new("Frame")
EspContainer.Name, EspContainer.Size, EspContainer.BackgroundTransparency, EspContainer.Parent = "EspContainer", UDim2.fromScale(1, 1), 1, Overlay

local PlayerEsp = {}
local function CreateEspObjects(userId)
	local holder = Instance.new("Frame")
	holder.Name, holder.BackgroundTransparency, holder.Size, holder.Visible, holder.Parent = "ESP_" .. tostring(userId), 1, UDim2.fromScale(1, 1), false, EspContainer

	local box = Instance.new("Frame"); box.BackgroundTransparency, box.Parent = 1, holder
	local boxStroke = Stroke(box, Accent, Settings.BoxThickness)

	local corners = {}
	for _, pos in ipairs({"TL", "TR", "BL", "BR"}) do
		corners[pos.."_v"] = Instance.new("Frame"); corners[pos.."_v"].BorderSizePixel, corners[pos.."_v"].Visible, corners[pos.."_v"].Parent = 0, false, holder
		corners[pos.."_h"] = Instance.new("Frame"); corners[pos.."_h"].BorderSizePixel, corners[pos.."_h"].Visible, corners[pos.."_h"].Parent = 0, false, holder
	end

	local hpBack = Instance.new("Frame"); hpBack.BackgroundColor3, hpBack.BorderSizePixel, hpBack.Parent = Color3.fromRGB(20, 20, 25), 0, holder
	local hpFill = Instance.new("Frame"); hpFill.BackgroundColor3, hpFill.BorderSizePixel, hpFill.Parent = Color3.fromRGB(75, 230, 125), 0, hpBack

	local infoLabel = Label(holder, "", 11, Color3.new(1, 1, 1), Enum.Font.GothamBold)
	infoLabel.TextStrokeTransparency, infoLabel.TextStrokeColor3 = 0.5, Color3.new(0, 0, 0)

	local tagLabel = Label(holder, "", 9, Color3.fromRGB(255, 220, 80), Enum.Font.GothamBold)
	tagLabel.TextStrokeTransparency, tagLabel.TextStrokeColor3 = 0.5, Color3.new(0, 0, 0)

	local tracer = Instance.new("Frame"); tracer.AnchorPoint, tracer.BorderSizePixel, tracer.Parent = Vector2.new(0.5, 0.5), 0, holder
	local headDot = Instance.new("Frame"); headDot.AnchorPoint, headDot.BorderSizePixel, headDot.Visible, headDot.Parent = Vector2.new(0.5, 0.5), 0, false, holder; Corner(headDot, 99)

	local boneLines = {}
	for i = 1, 16 do
		local bLine = Instance.new("Frame"); bLine.AnchorPoint, bLine.BorderSizePixel, bLine.Parent = Vector2.new(0.5, 0.5), 0, holder
		boneLines[i] = bLine
	end

	local entry = { holder = holder, box = box, boxStroke = boxStroke, corners = corners, hpBack = hpBack, hpFill = hpFill, infoLabel = infoLabel, tagLabel = tagLabel, tracer = tracer, headDot = headDot, boneLines = boneLines, smoothPos = nil }
	PlayerEsp[userId] = entry
	return entry
end

local function RemoveEspObjects(userId)
	local entry = PlayerEsp[userId]
	if entry then pcall(function() entry.holder:Destroy() end); PlayerEsp[userId] = nil end
	local blip = RadarBlips[userId]
	if blip then pcall(function() blip:Destroy() end); RadarBlips[userId] = nil end
end

local function DrawLineFrame(frame, p1, p2, thickness, color, transparency)
	local delta = p2 - p1
	local len = delta.Magnitude
	if len < 1 then frame.Visible = false; return end
	frame.Visible, frame.Size, frame.Position = true, UDim2.fromOffset(len, math.max(1, thickness)), UDim2.fromOffset((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5)
	frame.Rotation, frame.BackgroundColor3, frame.BackgroundTransparency = math.deg(math.atan2(delta.Y, delta.X)), color, math.clamp(transparency or 0, 0, 0.98)
end

local function DrawCorner(vFrame, hFrame, x, y, w, h, cornerLen, thickness, color, isBottom, isRight)
	local t, cl = math.max(1, thickness), math.min(cornerLen, w * 0.4, h * 0.4)
	vFrame.Size, vFrame.BackgroundColor3, vFrame.BackgroundTransparency = UDim2.fromOffset(t, cl), color, 0
	hFrame.Size, hFrame.BackgroundColor3, hFrame.BackgroundTransparency = UDim2.fromOffset(cl, t), color, 0
	vFrame.Position = isBottom and UDim2.fromOffset(x - t/2, y + h - cl) or UDim2.fromOffset(x - t/2, y)
	hFrame.Position = isRight and UDim2.fromOffset(x + w - cl, y - t/2 + (isBottom and h or 0)) or UDim2.fromOffset(x, y - t/2 + (isBottom and h or 0))
	vFrame.Visible, hFrame.Visible = true, true
end

-- ==========================================
-- MAIN WINDOW WITH BACKGROUND SUPPORT
-- ==========================================
local Window = Instance.new("Frame")
Window.Name, Window.Size, Window.Position, Window.BackgroundColor3, Window.BackgroundTransparency, Window.BorderSizePixel, Window.Active, Window.ClipsDescendants, Window.Parent = "MainWindow", UDim2.fromOffset(CurrentWidth, CurrentHeight), PanelPosition, Color3.fromRGB(15, 15, 20), Settings.PanelTransparency, 0, true, true, Gui
Corner(Window, 12)
local WindowStroke = Bind(Stroke(Window, Accent, 1.2), "Color")

-- Background Instances (ZIndex 0 to stay behind everything)
BgImage = Instance.new("ImageLabel")
BgImage.Size, BgImage.BackgroundTransparency, BgImage.ZIndex, BgImage.ScaleType, BgImage.Parent = UDim2.new(1, 0, 1, 0), 1, 0, Enum.ScaleType.Crop, Window

BgVideo = Instance.new("VideoFrame")
BgVideo.Size, BVideo.BackgroundTransparency, BgVideo.ZIndex, BgVideo.Parent = UDim2.new(1, 0, 1, 0), 1, 0, Window

local Topbar = Instance.new("Frame")
Topbar.Name, Topbar.Size, Topbar.BackgroundColor3, Topbar.BorderSizePixel, Topbar.Active, Topbar.ZIndex, Topbar.Parent = "DragBar", UDim2.new(1, 0, 0, 48), Color3.fromRGB(22, 22, 29), 0, true, 2, Window
Corner(Topbar, 12)

local TopbarCover = Instance.new("Frame")
TopbarCover.Size, TopbarCover.Position, TopbarCover.BackgroundColor3, TopbarCover.BorderSizePixel, TopbarCover.ZIndex, TopbarCover.Parent = UDim2.new(1, 0, 0, 12), UDim2.new(0, 0, 1, -12), Topbar.BackgroundColor3, 0, 2, Topbar

local Logo = Label(Topbar, "H3", 19, Accent, Enum.Font.GothamBlack)
Logo.Size, Logo.Position, Logo.ZIndex = UDim2.fromOffset(35, 35), UDim2.fromOffset(12, 6), 3
Bind(Logo, "TextColor3")

local WindowTitle = Label(Topbar, Settings.Title, 13, Color3.fromRGB(245, 245, 250), Enum.Font.GothamBold)
WindowTitle.Position, WindowTitle.Size, WindowTitle.TextXAlignment, WindowTitle.ZIndex = UDim2.fromOffset(53, 5), UDim2.fromOffset(190, 19), Enum.TextXAlignment.Left, 3

local Subtitle = Label(Topbar, "PLAYER TRACKING CONTROL CENTER", 8, Color3.fromRGB(135, 135, 145))
Subtitle.Position, Subtitle.Size, Subtitle.TextXAlignment, Subtitle.ZIndex = UDim2.fromOffset(53, 25), UDim2.fromOffset(190, 14), Enum.TextXAlignment.Left, 3

local MinimizeButton = Button(Topbar, "-", 30)
MinimizeButton.Size, MinimizeButton.Position, MinimizeButton.TextSize, MinimizeButton.ZIndex = UDim2.fromOffset(30, 30), UDim2.new(1, -70, 0, 9), 16, 15
Bind(MinimizeButton, "TextColor3")

local CloseButton = Button(Topbar, "X", 30)
CloseButton.Size, CloseButton.Position, CloseButton.TextColor3, CloseButton.TextSize, CloseButton.ZIndex = UDim2.fromOffset(30, 30), UDim2.new(1, -36, 0, 9), Color3.fromRGB(255, 100, 110), 19, 15

-- Dragging Logic
do
	local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
	Connect(Topbar.InputBegan, function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			dragging, dragInput, dragStart, startPos = true, input, input.Position, Window.Position
		end
	end)
	Connect(Topbar.InputChanged, function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end
	end)
	Connect(UserInputService.InputChanged, function(input)
		if dragging and input == dragInput then
			local delta = input.Position - dragStart
			local inv = Scale.Scale > 0 and (1 / Scale.Scale) or 1
			Window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X * inv, startPos.Y.Scale, startPos.Y.Offset + delta.Y * inv)
		end
	end)
	Connect(UserInputService.InputEnded, function(input)
		if input == dragInput then dragging, dragInput = false, nil end
	end)
end

local Sidebar = Instance.new("ScrollingFrame")
Sidebar.Position, Sidebar.Size, Sidebar.BackgroundColor3, Sidebar.BorderSizePixel, Sidebar.ScrollBarThickness, Sidebar.CanvasSize, Sidebar.ZIndex, Sidebar.Parent = UDim2.fromOffset(0, 48), UDim2.new(0, 150, 1, -48), Color3.fromRGB(19, 19, 25), 0, 2, UDim2.new(0, 0, 0, 0), 2, Window
Bind(Sidebar, "ScrollBarImageColor3")

local SidebarPadding = Instance.new("UIPadding")
SidebarPadding.PaddingTop, SidebarPadding.PaddingLeft, SidebarPadding.PaddingRight, SidebarPadding.Parent = UDim.new(0, 10), UDim.new(0, 10), UDim.new(0, 10), Sidebar
AddListLayout(Sidebar, 6)

local PageArea = Instance.new("Frame")
PageArea.Position, PageArea.Size, PageArea.BackgroundTransparency, PageArea.ClipsDescendants, PageArea.ZIndex, PageArea.Parent = UDim2.fromOffset(150, 48), UDim2.new(1, -150, 1, -48), 1, true, 2, Window

local Pages, NavigationButtons, CurrentPage = {}, {}, "DASHBOARD"

local function CreatePage(name)
	local page = Instance.new("ScrollingFrame")
	page.Name, page.Size, page.Position, page.BackgroundTransparency, page.BorderSizePixel, page.ScrollBarThickness, page.CanvasSize, page.Visible, page.ZIndex, page.Parent = name, UDim2.new(1, -22, 1, -22), UDim2.fromOffset(11, 11), 1, 0, 3, UDim2.new(0, 0, 0, 0), false, 2, PageArea
	Bind(page, "ScrollBarImageColor3")
	AddListLayout(page, 7)
	Pages[name] = page
	return page
end

local function CreateNavigation(name, symbol)
	local b = Button(Sidebar, symbol .. " " .. name, 34)
	b.BackgroundColor3, b.TextXAlignment = Color3.fromRGB(27, 27, 35), Enum.TextXAlignment.Left
	local p = Instance.new("UIPadding"); p.PaddingLeft, p.Parent = UDim.new(0, 10), b
	NavigationButtons[name] = b
	return b
end

local function UpdateNavigationColors()
	for pageName, b in pairs(NavigationButtons) do
		b.BackgroundColor3 = (pageName == CurrentPage) and SelectedColor() or Color3.fromRGB(27, 27, 35)
	end
end

local function SwitchPage(name)
	CurrentPage = name
	for pageName, page in pairs(Pages) do page.Visible = (pageName == name) end
	UpdateNavigationColors()
end

local DashboardPage = CreatePage("DASHBOARD")
local PlayersPage = CreatePage("PLAYERS")
local VisualsPage = CreatePage("VISUALS")
local BoxesPage = CreatePage("BOXES")
local HealthPage = CreatePage("HEALTH")
local DistancePage = CreatePage("DISTANCE")
local FiltersPage = CreatePage("FILTERS")
local RadarPage = CreatePage("RADAR")
local HudPage = CreatePage("HUD")
local MiscPage = CreatePage("MISC")
local AdvancedPage = CreatePage("ADVANCED")
local KeybindsPage = CreatePage("KEYBINDS")
local ConfigPage = CreatePage("CONFIG")
local LogPage = CreatePage("LOG")
local SettingsPage = CreatePage("SETTINGS")
local DebugPage = CreatePage("DEBUG")

for _, item in ipairs({ {"DASHBOARD", "+"}, {"PLAYERS", "#"}, {"VISUALS", "*"}, {"BOXES", "[]"}, {"HEALTH", "HP"}, {"DISTANCE", "D"}, {"FILTERS", "F"}, {"RADAR", "R"}, {"HUD", "H"}, {"MISC", "M"}, {"ADVANCED", "A"}, {"KEYBINDS", "K"}, {"CONFIG", "C"}, {"LOG", "L"}, {"SETTINGS", "S"}, {"DEBUG", "D"} }) do
	local b = CreateNavigation(item[1], item[2])
	b.Activated:Connect(function() SwitchPage(item[1]) end)
end

local PlayerStat, FPSStat, TargetStat, StatusText, StatusDescription
do
	Section(DashboardPage, "OVERVIEW")
	local Welcome = Label(DashboardPage, "Welcome to H3AD SH0T", 18, Color3.fromRGB(245, 245, 250), Enum.Font.GothamBold)
	Welcome.Size, Welcome.TextXAlignment = UDim2.new(1, 0, 0, 30), Enum.TextXAlignment.Left
	local WelcomeSubtitle = Label(DashboardPage, "Visual debugging and player information", 10, Color3.fromRGB(145, 145, 155))
	WelcomeSubtitle.Size, WelcomeSubtitle.TextXAlignment = UDim2.new(1, 0, 0, 20), Enum.TextXAlignment.Left

	local StatsContainer = Instance.new("Frame"); StatsContainer.Size, StatsContainer.BackgroundTransparency, StatsContainer.Parent = UDim2.new(1, 0, 0, 85), 1, DashboardPage
	local StatsLayout = Instance.new("UIGridLayout"); StatsLayout.CellSize, StatsLayout.CellPadding, StatsLayout.SortOrder, StatsLayout.Parent = UDim2.new(0.32, -5, 1, 0), UDim2.fromOffset(7, 0), Enum.SortOrder.LayoutOrder, StatsContainer

	local function CreateStat(title, initial, order)
		local card = Instance.new("Frame"); card.BackgroundColor3, card.LayoutOrder, card.Parent = Color3.fromRGB(27, 27, 35), order, StatsContainer
		Corner(card, 8); Stroke(card, Color3.fromRGB(55, 55, 65), 0.8)
		local heading = Label(card, title, 9, Color3.fromRGB(145, 145, 155), Enum.Font.GothamBold)
		heading.Position, heading.Size, heading.TextXAlignment = UDim2.fromOffset(9, 10), UDim2.new(1, -18, 0, 18), Enum.TextXAlignment.Left
		local value = Label(card, initial, 21, Accent, Enum.Font.GothamBlack)
		value.Position, value.Size, value.TextXAlignment, value.TextTruncate = UDim2.fromOffset(9, 31), UDim2.new(1, -18, 0, 30), Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
		Bind(value, "TextColor3")
		return value
	end
	PlayerStat, FPSStat, TargetStat = CreateStat("PLAYERS", "0", 1), CreateStat("FPS", "--", 2), CreateStat("TARGET", "ALL", 3)

	Section(DashboardPage, "SYSTEM STATUS")
	local StatusCard = Instance.new("Frame"); StatusCard.Size, StatusCard.BackgroundColor3, StatusCard.Parent = UDim2.new(1, 0, 0, 65), Color3.fromRGB(27, 27, 35), DashboardPage
	Corner(StatusCard, 8)
	local StatusDot = Instance.new("Frame"); StatusDot.Size, StatusDot.Position, StatusDot.BackgroundColor3, StatusDot.Parent = UDim2.fromOffset(8, 8), UDim2.fromOffset(12, 16), Color3.fromRGB(75, 230, 125), StatusCard
	Corner(StatusDot, 10)
	StatusText = Label(StatusCard, "SYSTEM READY", 11, Color3.fromRGB(230, 230, 235), Enum.Font.GothamBold)
	StatusText.Position, StatusText.Size, StatusText.TextXAlignment, StatusText.TextTruncate = UDim2.fromOffset(28, 9), UDim2.new(1, -38, 0, 20), Enum.TextXAlignment.Left, Enum.TextTruncate.AtEnd
	StatusDescription = Label(StatusCard, "Waiting for tracking updates", 9, Color3.fromRGB(140, 140, 150))
	StatusDescription.Position, StatusDescription.Size, StatusDescription.TextXAlignment = UDim2.fromOffset(28, 31), UDim2.new(1, -38, 0, 18), Enum.TextXAlignment.Left
end

Section(DashboardPage, "QUICK ACTIONS")
Toggle(DashboardPage, "TRACERS", "Lines"); Toggle(DashboardPage, "NAMES", "Names"); Toggle(DashboardPage, "SKELETON", "Skeleton")
Toggle(DashboardPage, "BOXES", "Boxes"); Toggle(DashboardPage, "RADAR", "Radar"); Toggle(DashboardPage, "ESP PREVIEW MODE", "ESPPreview")

Section(PlayersPage, "PLAYER MANAGEMENT")
local PlayerSearch = Input(PlayersPage, "Search players by username...", "")
local TargetAllButton = Button(PlayersPage, "SELECT ALL PLAYERS")
local PlayerList = Instance.new("Frame"); PlayerList.Size, PlayerList.BackgroundColor3, PlayerList.Parent = UDim2.new(1, 0, 0, 180), Color3.fromRGB(24, 24, 31), PlayersPage
Corner(PlayerList, 8)
local PlayerListScroll = Instance.new("ScrollingFrame")
PlayerListScroll.Size, PlayerListScroll.Position, PlayerListScroll.BackgroundTransparency, PlayerListScroll.BorderSizePixel, PlayerListScroll.ScrollBarThickness, PlayerListScroll.CanvasSize, PlayerListScroll.Parent = UDim2.new(1, -8, 1, -8), UDim2.fromOffset(4, 4), 1, 0, 3, UDim2.new(0, 0, 0, 0), PlayerList
AddListLayout(PlayerListScroll, 4)

Section(PlayersPage, "RECENTLY SELECTED")
local RecentPlayersLabel = Label(PlayersPage, "No recently selected players", 10, Color3.fromRGB(155, 155, 165))
RecentPlayersLabel.Size, RecentPlayersLabel.TextWrapped, RecentPlayersLabel.TextXAlignment = UDim2.new(1, 0, 0, 45), true, Enum.TextXAlignment.Left

Section(PlayersPage, "PLAYER INFORMATION")
local PlayerInfoLabel = Label(PlayersPage, "Select a player to view their information.", 10, Color3.fromRGB(160, 160, 170))
PlayerInfoLabel.Size, PlayerInfoLabel.TextWrapped, PlayerInfoLabel.TextXAlignment = UDim2.new(1, 0, 0, 65), true, Enum.TextXAlignment.Left

Section(PlayersPage, "PLAYER TAGS")
Note(PlayersPage, "Add a custom label to the currently selected player.", 42)
local TagInput = Input(PlayersPage, "Enter tag text...", "")
local SetTagButton = Button(PlayersPage, "SET TAG FOR SELECTED")
local ClearTagButton = Button(PlayersPage, "CLEAR TAG FOR SELECTED")

SetTagButton.Activated:Connect(function()
	if CurrentTarget == "ALL" then SetStatus("SELECT A PLAYER FIRST"); return end
	local tag = string.sub(TagInput.Text, 1, 20)
	PlayerTags[CurrentTarget] = (tag == "") and nil or tag
	SetStatus("TAG UPDATED")
end)

ClearTagButton.Activated:Connect(function()
	if CurrentTarget == "ALL" then SetStatus("SELECT A PLAYER FIRST"); return end
	PlayerTags[CurrentTarget], TagInput.Text = nil, ""
	SetStatus("TAG CLEARED")
end)

local function AddRecentlySelected(player)
	for i = #RecentlySelected, 1, -1 do if RecentlySelected[i] == player.UserId then table.remove(RecentlySelected, i) end end
	table.insert(RecentlySelected, 1, player.UserId)
	while #RecentlySelected > 6 do table.remove(RecentlySelected) end
	local names = {}
	for _, uid in ipairs(RecentlySelected) do
		local p = Players:GetPlayerByUserId(uid)
		if p then table.insert(names, p.Name) end
	end
	RecentPlayersLabel.Text = (#names > 0) and table.concat(names, ", ") or "No recently selected players"
end

local function SelectPlayer(player)
	CurrentTarget = player.UserId
	AddRecentlySelected(player)
	TargetStat.Text = player.Name
	local teamName = player.Team and player.Team.Name or "No Team"
	PlayerInfoLabel.Text = player.Name .. " (" .. player.DisplayName .. ")\nTeam: " .. teamName .. " | ID: " .. tostring(player.UserId)
	TagInput.Text = PlayerTags[player.UserId] or ""
	SetStatus("SELECTED " .. player.Name)
end

local function RefreshPlayers()
	ClearButtons(PlayerListScroll)
	local search = string.lower(PlayerSearch.Text)
	local count = 0
	for _, child in ipairs(PlayerListScroll:GetChildren()) do if child:IsA("TextLabel") then child:Destroy() end end

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local matches = (search == "") or string.find(string.lower(player.Name), search, 1, true) or string.find(string.lower(player.DisplayName), search, 1, true)
			if matches then
				count = count + 1
				local teamName = player.Team and player.Team.Name or "No Team"
				local tag = PlayerTags[player.UserId]
				local displayName = player.Name .. " - " .. teamName .. (tag and " [" .. tag .. "]" or "")
				local b = Button(PlayerListScroll, displayName, 30)
				b.TextXAlignment = Enum.TextXAlignment.Left
				local padding = Instance.new("UIPadding"); padding.PaddingLeft, padding.Parent = UDim.new(0, 9), b
				b.BackgroundColor3 = (CurrentTarget == player.UserId) and SelectedColor() or Color3.fromRGB(36, 36, 44)
				b.Activated:Connect(function() SelectPlayer(player); RefreshPlayers() end)
			end
		end
	end
	if count == 0 then
		local empty = Label(PlayerListScroll, "NO PLAYERS FOUND", 10, Color3.fromRGB(140, 140, 150))
		empty.Size = UDim2.new(1, 0, 0, 30)
	end
end

PlayerSearch:GetPropertyChangedSignal("Text"):Connect(RefreshPlayers)
TargetAllButton.Activated:Connect(function()
	CurrentTarget, TargetStat.Text, PlayerInfoLabel.Text, TagInput.Text = "ALL", "ALL", "Tracking all players in session.", ""
	SetStatus("ALL PLAYERS SELECTED"); RefreshPlayers()
end)

Section(PlayersPage, "AUTO REFRESH"); Toggle(PlayersPage, "AUTO-REFRESH LIST", "AutoRefreshList")
Section(VisualsPage, "VISUAL CONTROLS"); Toggle(VisualsPage, "TRACERS", "Lines"); Toggle(VisualsPage, "PLAYER NAMES", "Names"); Toggle(VisualsPage, "SKELETON", "Skeleton"); Toggle(VisualsPage, "TEAM INFORMATION", "Teams"); Toggle(VisualsPage, "ANIMATED TRACERS", "Animated")
Section(VisualsPage, "HEAD DOTS"); Note(VisualsPage, "Draws a colored dot on each player head.", 38); Toggle(VisualsPage, "HEAD DOTS", "HeadDots"); NumberInput(VisualsPage, "Head dot size (2 - 20)", "HeadDotSize", 2, 20)
Section(VisualsPage, "TARGET HIGHLIGHT"); Note(VisualsPage, "Selected target gets a special yellow color.", 38); Toggle(VisualsPage, "TARGET HIGHLIGHT", "TargetHighlight")
Section(VisualsPage, "TRACER CONFIGURATION"); NumberInput(VisualsPage, "Tracer thickness (0.1 - 8)", "TracerThickness", 0.1, 8); NumberInput(VisualsPage, "Tracer transparency (0 - 0.95)", "TracerTransparency", 0, 0.95)
Section(VisualsPage, "SKELETON CONFIGURATION"); NumberInput(VisualsPage, "Skeleton thickness (0.1 - 8)", "SkeletonThickness", 0.1, 8); NumberInput(VisualsPage, "Tracking smoothness (1 - 60)", "Smoothness", 1, 60)
Section(BoxesPage, "BOX ESP"); Note(BoxesPage, "Draws a 2D box around each tracked player.", 38); Toggle(BoxesPage, "BOXES", "Boxes"); NumberInput(BoxesPage, "Box thickness (0.5 - 6)", "BoxThickness", 0.5, 6); CycleButton(BoxesPage, "BOX COLOR", "BoxColorMode", BoxColorModes)
Section(BoxesPage, "CORNER BOXES"); Note(BoxesPage, "L-shaped corner style boxes.", 42); Toggle(BoxesPage, "CORNER BOXES", "CornerBoxes"); NumberInput(BoxesPage, "Corner length (6 - 40)", "CornerBoxLength", 6, 40)
Section(HealthPage, "HEALTH DISPLAY"); Note(HealthPage, "Shows a health bar beside each player.", 38); Toggle(HealthPage, "HEALTH BAR", "HealthBar"); Toggle(HealthPage, "HEALTH NUMBER", "HealthText"); NumberInput(HealthPage, "Bar width (2 - 10)", "HealthBarWidth", 2, 10)
Section(DistancePage, "DISTANCE DISPLAY"); Note(DistancePage, "Shows how far each player is from you.", 38); Toggle(DistancePage, "DISTANCE LABEL", "Distance"); CycleButton(DistancePage, "UNITS", "DistanceUnit", DistanceUnits); NumberInput(DistancePage, "Label text size (8 - 18)", "DistanceTextSize", 8, 18)
Section(DistancePage, "SPEED ESP"); Note(DistancePage, "Shows each player movement speed.", 38); Toggle(DistancePage, "SPEED ESP", "SpeedESP")
Section(FiltersPage, "FILTERS"); Note(FiltersPage, "Limit who is drawn.", 38); NumberInput(FiltersPage, "Max distance in studs (0 = unlimited)", "MaxDistance", 0, 10000); Toggle(FiltersPage, "HIDE TEAMMATES", "HideTeammates")
Section(FiltersPage, "DISTANCE ALERT"); Note(FiltersPage, "Shows a warning when a player gets close.", 42); Toggle(FiltersPage, "DISTANCE ALERT", "DistanceAlert"); NumberInput(FiltersPage, "Alert range in studs (5 - 200)", "DistanceAlertRange", 5, 200)
Section(RadarPage, "RADAR"); Note(RadarPage, "A circular minimap in the top-right corner.", 50); Toggle(RadarPage, "RADAR", "Radar"); NumberInput(RadarPage, "Radar size in pixels (80 - 300)", "RadarSize", 80, 300); NumberInput(RadarPage, "Radar range in studs (30 - 1000)", "RadarRange", 30, 1000)
Section(HudPage, "HUD OVERLAY"); Toggle(HudPage, "WATERMARK", "Watermark"); Toggle(HudPage, "FPS COUNTER", "FPS"); Toggle(HudPage, "PLAYER COUNTER", "PlayerCounter"); Toggle(HudPage, "TOAST LOGGING", "Toasts")
Section(HudPage, "PING DISPLAY"); Note(HudPage, "Shows your network ping in the top-right HUD.", 38); Toggle(HudPage, "PING DISPLAY", "PingDisplay")
Section(HudPage, "CROSSHAIR"); Toggle(HudPage, "CROSSHAIR", "Crosshair"); CycleButton(HudPage, "STYLE", "CrosshairStyle", OptionLists.CrosshairStyle); CycleButton(HudPage, "COLOR", "CrosshairColor", OptionLists.CrosshairColor); NumberInput(HudPage, "Crosshair size (2 - 30)", "CrosshairSize", 2, 30); NumberInput(HudPage, "Crosshair gap (0 - 20)", "CrosshairGap", 0, 20); NumberInput(HudPage, "Crosshair thickness (1 - 6)", "CrosshairThickness", 1, 6)
Section(MiscPage, "CAMERA & SESSION"); Toggle(MiscPage, "CUSTOM FOV", "FOVEnabled", function(enabled) if cam then cam.FieldOfView = enabled and Settings.FOVValue or 70 end end); NumberInput(MiscPage, "FOV value (40 - 120)", "FOVValue", 40, 120, function(val) if cam and Settings.FOVEnabled then cam.FieldOfView = val end end); Toggle(MiscPage, "ANTI-AFK KEEPALIVE", "AntiAFK")

Connect(LocalPlayer.Idled, function()
	if Settings.AntiAFK then
		pcall(function() game:GetService("VirtualUser"):CaptureController(); game:GetService("VirtualUser"):ClickButton2(Vector2.new()) end)
		Log("Anti-AFK input sent")
	end
end)

Section(AdvancedPage, "AUTO-TARGET"); Note(AdvancedPage, "Automatically locks onto the nearest player.", 48); Toggle(AdvancedPage, "AUTO-TARGET NEAREST", "AutoTargetNearest"); NumberInput(AdvancedPage, "Auto-target range (20 - 2000)", "AutoTargetRange", 20, 2000)
Section(KeybindsPage, "HOTKEYS"); Note(KeybindsPage, "Click a button, then press a key. ESC clears the binding.", 38)
for _, action in ipairs(KeybindActions) do
	local b = Button(KeybindsPage, "")
	AddRefresher(function() b.Text = (ListeningFor == action.id) and (action.label .. ": PRESS A KEY... (ESC = CLEAR)") or (action.label .. ": " .. (Keybinds[action.id] and Keybinds[action.id].Name or "NONE")) end)
	b.Activated:Connect(function() ListeningFor = action.id; RefreshAll() end)
end
local ResetKeybindsButton = Button(KeybindsPage, "RESET HOTKEYS")
ResetKeybindsButton.Activated:Connect(function()
	ListeningFor = nil
	for _, action in ipairs(KeybindActions) do Keybinds[action.id] = DefaultKeybinds[action.id] or false end
	RefreshAll(); SetStatus("HOTKEYS RESET")
end)

local function Snapshot()
	local copy = {}
	for key, value in pairs(Settings) do copy[key] = value end
	return copy
end

local function ApplySettingsTable(data)
	if type(data) ~= "table" then return 0 end
	local applied = 0
	for key, default in pairs(Defaults) do
		local value = data[key]
		if value ~= nil and type(value) == type(default) then
			if type(value) == "number" then
				if value ~= value then value = nil elseif Limits[key] then value = math.clamp(value, Limits[key][1], Limits[key][2]) end
			elseif key == "Theme" and not Themes[value] then value = nil
			elseif key == "BoxColorMode" and not SafeFind(BoxColorModes, value) then value = nil
			elseif key == "DistanceUnit" and not SafeFind(DistanceUnits, value) then value = nil
			elseif OptionLists[key] and not SafeFind(OptionLists[key], value) then value = nil
			elseif key == "CustomColor" and value ~= "" and not ParseHex(value) then value = nil
			elseif key == "Title" then value = string.sub(value, 1, 25) end
			if value ~= nil then Settings[key] = value; applied = applied + 1 end
		end
	end
	RefreshAll()
	return applied
end

Section(ConfigPage, "JSON EXPORT / IMPORT")
local ConfigJsonBox = Input(ConfigPage, "JSON config string...", "")
local ExportBtn = Button(ConfigPage, "EXPORT JSON")
local ImportBtn = Button(ConfigPage, "IMPORT JSON")
ExportBtn.Activated:Connect(function()
	local ok, encoded = pcall(function() return HttpService:JSONEncode(Snapshot()) end)
	if ok and encoded then ConfigJsonBox.Text = encoded; SetStatus("EXPORTED CONFIG JSON") else SetError("FAILED TO EXPORT JSON") end
end)
ImportBtn.Activated:Connect(function()
	local ok, decoded = pcall(function() return HttpService:JSONDecode(ConfigJsonBox.Text) end)
	if ok and type(decoded) == "table" then local count = ApplySettingsTable(decoded); SetStatus("IMPORTED " .. tostring(count) .. " SETTINGS") else SetError("INVALID JSON STRING") end
end)

Section(LogPage, "ACTIVITY LOG")
local ClearLogBtn = Button(LogPage, "CLEAR LOG")
ClearLogBtn.Activated:Connect(function() for i = #LogLines, 1, -1 do table.remove(LogLines, i) end; RefreshLogView(); SetStatus("LOG CLEARED") end)
LogLabel = Label(LogPage, "No log entries yet.", 9, Color3.fromRGB(180, 180, 190), Enum.Font.Code)
LogLabel.Size, LogLabel.TextWrapped, LogLabel.TextXAlignment, LogLabel.TextYAlignment = UDim2.new(1, 0, 0, 240), true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top

Section(SettingsPage, "APPEARANCE & LAYOUT")
CycleButton(SettingsPage, "THEME", "Theme", ThemeNames)
CycleButton(SettingsPage, "LAYOUT MODE", "LayoutMode", OptionLists.LayoutMode)
NumberInput(SettingsPage, "GUI Scale (0.5 - 1.5)", "GUIScale", 0.5, 1.5, ApplyMobileScale)
NumberInput(SettingsPage, "Panel Transparency (0 - 0.8)", "PanelTransparency", 0, 0.8, function(val) Window.BackgroundTransparency = val end)

-- ==========================================
-- UPGRADED BACKGROUND CUSTOMIZATION UI
-- ==========================================
Section(SettingsPage, "BACKGROUND CUSTOMIZATION")
Note(SettingsPage, "Set a custom image or video. Use Roblox Asset IDs or direct URLs.", 40)
CycleButton(SettingsPage, "BACKGROUND TYPE", "BgType", { "SOLID", "IMAGE", "VIDEO" })

local BgAssetBox = Input(SettingsPage, "Asset ID or Image/Video URL", Settings.BgAssetId)
BgAssetBox.FocusLost:Connect(function()
	Settings.BgAssetId = BgAssetBox.Text
	RefreshAll()
	SetStatus("BACKGROUND ASSET UPDATED")
end)
AddRefresher(function() BgAssetBox.Text = tostring(Settings.BgAssetId) end)

NumberInput(SettingsPage, "Background Transparency (0 - 0.9)", "BgTransparency", 0, 0.9, function() RefreshAll() end)

-- ONE-CLICK TEST BUTTONS FOR INSTANT VERIFICATION
local TestRow = Instance.new("Frame")
TestRow.Size, TestRow.BackgroundTransparency, TestRow.Parent = UDim2.new(1, 0, 0, 36), 1, SettingsPage
local TestLayout = Instance.new("UIListLayout")
TestLayout.FillDirection, TestLayout.Padding, TestLayout.SortOrder, TestLayout.Parent = Enum.FillDirection.Horizontal, UDim.new(0, 8), Enum.SortOrder.LayoutOrder, TestRow

local TestImgBtn = Button(TestRow, "Test Image", 32)
TestImgBtn.Activated:Connect(function()
	Settings.BgType = "IMAGE"
	Settings.BgAssetId = "14299050467" -- Known working abstract dark background
	BgAssetBox.Text = Settings.BgAssetId
	RefreshAll()
	SetStatus("Test Image Applied")
end)

local TestVidBtn = Button(TestRow, "Test Video", 32)
TestVidBtn.Activated:Connect(function()
	Settings.BgType = "VIDEO"
	Settings.BgAssetId = "5608327482" -- Known working Roblox video asset
	BgAssetBox.Text = Settings.BgAssetId
	RefreshAll()
	SetStatus("Test Video Applied")
end)
-- ==========================================

local HexBox = Input(SettingsPage, "Custom hex color (e.g. #FF2332)", Settings.CustomColor)
HexBox.FocusLost:Connect(function()
	local parsed = ParseHex(HexBox.Text)
	if parsed then Settings.CustomColor = HexBox.Text; Accent = parsed; RefreshAll(); SetStatus("CUSTOM COLOR APPLIED")
	elseif HexBox.Text == "" then Settings.CustomColor = ""; RefreshAll()
	else SetError("INVALID HEX COLOR") end
end)

Toggle(SettingsPage, "RAINBOW ACCENT", "Rainbow")
NumberInput(SettingsPage, "Rainbow speed (0.2 - 5)", "RainbowSpeed", 0.2, 5)
Toggle(SettingsPage, "AUTO SAVE", "AutoSave")

Section(DebugPage, "DIAGNOSTICS")
local DebugLabel = Label(DebugPage, "", 9, Color3.fromRGB(170, 170, 185), Enum.Font.Code)
DebugLabel.Size, DebugLabel.TextWrapped, DebugLabel.TextXAlignment, DebugLabel.TextYAlignment = UDim2.new(1, 0, 0, 110), true, Enum.TextXAlignment.Left, Enum.TextYAlignment.Top
local ResetAllBtn = Button(DebugPage, "RESET ALL SETTINGS")
ResetAllBtn.Activated:Connect(function() for k, v in pairs(Defaults) do Settings[k] = v end; RefreshAll(); SetStatus("ALL SETTINGS RESET") end)

local ToggleGui = Instance.new("ScreenGui")
ToggleGui.Name, ToggleGui.ResetOnSpawn, ToggleGui.IgnoreGuiInset, ToggleGui.DisplayOrder, ToggleGui.ZIndexBehavior, ToggleGui.Parent = "H3AD_SH0T_TOGGLE", false, true, 999, Enum.ZIndexBehavior.Sibling, PlayerGui

local FloatingButton = Instance.new("TextButton")
FloatingButton.Name, FloatingButton.Size, FloatingButton.Position, FloatingButton.BackgroundColor3, FloatingButton.Text, FloatingButton.TextColor3, FloatingButton.TextSize, FloatingButton.Font, FloatingButton.AutoButtonColor, FloatingButton.Active, FloatingButton.Parent = "ToggleButton", UDim2.fromOffset(52, 52), UDim2.new(0, 20, 0.5, -26), Color3.fromRGB(22, 22, 29), "H3", Color3.fromRGB(255, 35, 50), 18, Enum.Font.GothamBlack, false, true, ToggleGui
local FloatingCorner = Instance.new("UICorner"); FloatingCorner.CornerRadius, FloatingCorner.Parent = UDim.new(1, 0), FloatingButton
local FloatingStroke = Instance.new("UIStroke"); FloatingStroke.Color, FloatingStroke.Thickness, FloatingStroke.Parent = Color3.fromRGB(255, 35, 50), 2, FloatingButton

local fbDragging, fbDragInput, fbDragStart, fbStartPos = false, nil, nil, nil
FloatingButton.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
		fbDragging, fbDragInput, fbDragStart, fbStartPos = true, input, input.Position, FloatingButton.Position
	end
end)
FloatingButton.InputChanged:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then fbDragInput = input end
end)
UserInputService.InputChanged:Connect(function(input)
	if fbDragging and input == fbDragInput then
		local delta = input.Position - fbDragStart
		FloatingButton.Position = UDim2.new(fbStartPos.X.Scale, fbStartPos.X.Offset + delta.X, fbStartPos.Y.Scale, fbStartPos.Y.Offset + delta.Y)
	end
end)
UserInputService.InputEnded:Connect(function(input) if input == fbDragInput then fbDragging, fbDragInput = false, nil end end)

local fbClickStart = nil
FloatingButton.MouseButton1Down:Connect(function() fbClickStart = os.clock() end)
FloatingButton.MouseButton1Click:Connect(function()
	if fbClickStart and (os.clock() - fbClickStart) < 0.3 then
		Window.Visible = not Window.Visible
		if Window.Visible then Window.Size = minimized and UDim2.fromOffset(CurrentWidth, 48) or UDim2.fromOffset(CurrentWidth, CurrentHeight) end
		FloatingStroke.Color = Window.Visible and Accent or Color3.fromRGB(80, 80, 90)
		FloatingButton.BackgroundColor3 = Window.Visible and Color3.fromRGB(22, 22, 29) or Color3.fromRGB(40, 40, 50)
	end
	fbClickStart = nil
end)

table.insert(Hooks.Recolor, function(accent)
	if FloatingButton and FloatingButton.Parent then
		FloatingButton.TextColor3 = accent
		FloatingStroke.Color = Window.Visible and accent or Color3.fromRGB(80, 80, 90)
	end
end)

local minimized = false
MinimizeButton.Activated:Connect(function()
	minimized = not minimized
	Sidebar.Visible, PageArea.Visible = not minimized, not minimized
	Window.Size = minimized and UDim2.fromOffset(CurrentWidth, 48) or UDim2.fromOffset(CurrentWidth, CurrentHeight)
end)

CloseButton.Activated:Connect(function()
	Running = false
	for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
	for uid in pairs(PlayerEsp) do RemoveEspObjects(uid) end
	pcall(function() Gui:Destroy(); Overlay:Destroy(); ToggleGui:Destroy() end)
end)

SwitchPage("DASHBOARD")
RefreshPlayers()
RefreshAll()
Log("H3AD SH0T loaded successfully with robust error handling")

task.spawn(function()
	while Running do
		task.wait(3)
		if Settings.AutoRefreshList and Running then pcall(RefreshPlayers) end
	end
end)

Connect(Players.PlayerAdded, function(plr) RefreshPlayers(); Log("Player joined: " .. plr.Name) end)
Connect(Players.PlayerRemoving, function(plr) RemoveEspObjects(plr.UserId); PlayerTags[plr.UserId] = nil; RefreshPlayers(); Log("Player left: " .. plr.Name) end)

Connect(UserInputService.InputBegan, function(input, gameProcessed)
	if gameProcessed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
	if ListeningFor then
		Keybinds[ListeningFor] = (input.KeyCode == Enum.KeyCode.Escape) and false or input.KeyCode
		ListeningFor = nil
		RefreshAll()
		return
	end
	for actionId, boundKey in pairs(Keybinds) do
		if boundKey and input.KeyCode == boundKey then
			if actionId == "ToggleMenu" then Window.Visible = not Window.Visible
			elseif Settings[actionId] ~= nil then Settings[actionId] = not Settings[actionId]; RefreshAll() end
		end
	end
end)

local function GetEspColor(player, isSelected)
	if Settings.TargetHighlight and isSelected then return Color3.fromRGB(255, 220, 80) end
	if Settings.BoxColorMode == "TEAM" and player.Team then return player.Team.TeamColor.Color end
	if Settings.BoxColorMode == "WHITE" then return Color3.new(1, 1, 1) end
	return Accent
end

local function ShouldTrack(player)
	if player == LocalPlayer then return false end
	if CurrentTarget ~= "ALL" and player.UserId ~= CurrentTarget then return false end
	if Settings.HideTeammates and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team then return false end
	return true
end

local function GetPing()
	local ok, ping = pcall(function()
		local stats = Stats.Network.ServerStatsItem["Data Ping"]
		if stats then
			local val = stats:GetValue()
			return type(val) == "string" and (tonumber(val:match("%d+")) or 0) or (tonumber(val) or 0)
		end
		return 0
	end)
	return ok and ping or 0
end

-- ==========================================
-- ROBUST RENDER LOOP
-- ==========================================
Connect(RunService.RenderStepped, function(dt)
	if not Running then return end

	FrameCount = FrameCount + 1
	FPSTimer = FPSTimer + dt
	if FPSTimer >= 0.5 then
		FPSValue = math.floor(FrameCount / FPSTimer + 0.5)
		FrameCount, FPSTimer, PingValue = 0, 0, GetPing()
	end

	if Settings.Rainbow then
		Accent = Color3.fromHSV((os.clock() * Settings.RainbowSpeed * 0.25) % 1, 0.8, 1)
		for _, item in ipairs(AccentBound) do
			if item.Object and item.Object.Parent then item.Object[item.Property] = Accent end
		end
		UpdateCrosshair()
	end

	if cam and Settings.FOVEnabled and cam.FieldOfView ~= Settings.FOVValue then cam.FieldOfView = Settings.FOVValue end

	Radar.Visible, Radar.Size = Settings.Radar, UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize)
	if Settings.Radar then RadarSweep.Rotation = (os.clock() * 60) % 360 end

	local myChar = LocalPlayer.Character
	local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
	local radarRadius = Settings.RadarSize * 0.5 - 8

	if Settings.AutoTargetNearest and myRoot then
		local closestPlayer, closestDist = nil, Settings.AutoTargetRange
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local char, hum, root = player.Character, player.Character and player.Character:FindFirstChildOfClass("Humanoid"), player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if char and hum and hum.Health > 0 and root then
					if not (Settings.HideTeammates and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team) then
						local dist = (root.Position - myRoot.Position).Magnitude
						if dist < closestDist then closestDist = dist; closestPlayer = player end
					end
				end
			end
		end
		if closestPlayer and CurrentTarget ~= closestPlayer.UserId then CurrentTarget = closestPlayer.UserId; TargetStat.Text = closestPlayer.Name end
	end

	local closestAlertPlayer, closestAlertDist = nil, math.huge
	if Settings.DistanceAlert and myRoot then
		for _, player in ipairs(Players:GetPlayers()) do
			if player ~= LocalPlayer then
				local char, hum, root = player.Character, player.Character and player.Character:FindFirstChildOfClass("Humanoid"), player.Character and player.Character:FindFirstChild("HumanoidRootPart")
				if char and hum and hum.Health > 0 and root then
					if not (Settings.HideTeammates and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team) then
						local dist = (root.Position - myRoot.Position).Magnitude
						if dist < Settings.DistanceAlertRange and dist < closestAlertDist then closestAlertDist = dist; closestAlertPlayer = player end
					end
				end
			end
		end
	end

	if closestAlertPlayer then
		DistanceAlertLabel.Visible = true
		local dVal = (Settings.DistanceUnit == "METERS") and (closestAlertDist * 0.28) or closestAlertDist
		DistanceAlertLabel.Text = "⚠ " .. closestAlertPlayer.Name .. " • " .. string.format("%.0f", dVal) .. ((Settings.DistanceUnit == "METERS") and "m" or "st")
	else
		DistanceAlertLabel.Visible = false
	end

	local previewMode = Settings.ESPPreview
	local originalTarget = CurrentTarget

	-- WRAPPED IN PCALL TO PREVENT ONE BAD PLAYER FROM BREAKING THE ENTIRE ESP
	pcall(function()
		for _, player in ipairs(Players:GetPlayers()) do
			if player == LocalPlayer then continue end
			if previewMode then CurrentTarget = "ALL" end

			local entry = PlayerEsp[player.UserId] or CreateEspObjects(player.UserId)
			local blip = GetRadarBlip(player.UserId)
			local char, hum, root, head = player.Character, player.Character and player.Character:FindFirstChildOfClass("Humanoid"), player.Character and player.Character:FindFirstChild("HumanoidRootPart"), player.Character and player.Character:FindFirstChild("Head")

			local tracked = ShouldTrack(player) and char and hum and hum.Health > 0 and root and cam
			if not tracked then entry.holder.Visible = false; blip.Visible = false; continue end

			local distStuds = myRoot and (root.Position - myRoot.Position).Magnitude or (cam.CFrame.Position - root.Position).Magnitude
			if Settings.MaxDistance > 0 and distStuds > Settings.MaxDistance then entry.holder.Visible = false; blip.Visible = false; continue end

			if Settings.Radar and myRoot then
				local rel = root.Position - myRoot.Position
				local look = cam.CFrame.LookVector
				local yaw = math.atan2(-look.X, -look.Z)
				local cosY, sinY = math.cos(-yaw), math.sin(-yaw)
				local rx = (rel.X * cosY - rel.Z * sinY) / math.max(1, Settings.RadarRange) * radarRadius
				local rz = (rel.X * sinY + rel.Z * cosY) / math.max(1, Settings.RadarRange) * radarRadius
				local mag = math.sqrt(rx * rx + rz * rz)
				if mag > radarRadius then rx = rx / mag * radarRadius; rz = rz / mag * radarRadius end
				blip.Visible = true
				blip.Position = UDim2.new(0.5, rx, 0.5, rz)
				blip.BackgroundColor3 = GetEspColor(player, CurrentTarget == player.UserId)
				blip.Size = (CurrentTarget == player.UserId) and UDim2.fromOffset(8, 8) or UDim2.fromOffset(5, 5)
			else
				blip.Visible = false
			end

			local alpha = 1 - math.exp(-math.clamp(Settings.Smoothness, 1, 60) * dt)
			entry.smoothPos = entry.smoothPos and entry.smoothPos:Lerp(root.Position, alpha) or root.Position

			local topWorld = (head and head.Position or (entry.smoothPos + Vector3.new(0, 2.5, 0))) + Vector3.new(0, 0.6, 0)
			local botWorld = entry.smoothPos - Vector3.new(0, 3, 0)

			local rootScreen, rootOnScreen = cam:WorldToViewportPoint(entry.smoothPos)
			local topScreen = cam:WorldToViewportPoint(topWorld)
			local botScreen = cam:WorldToViewportPoint(botWorld)

			if not rootOnScreen or rootScreen.Z <= 0 then entry.holder.Visible = false; continue end

			entry.holder.Visible = true
			local isSelected = (CurrentTarget == player.UserId)
			local color = GetEspColor(player, isSelected)
			local boxHeight = math.clamp(math.abs(botScreen.Y - topScreen.Y), 14, 500)
			local boxWidth = math.clamp(boxHeight * 0.58, 10, 350)
			local centerX, centerY = rootScreen.X, (topScreen.Y + botScreen.Y) * 0.5

			local useCorners = Settings.CornerBoxes and not Settings.Boxes
			entry.box.Visible = Settings.Boxes and not useCorners
			if Settings.Boxes and not useCorners then
				entry.box.Size, entry.box.Position = UDim2.fromOffset(boxWidth, boxHeight), UDim2.fromOffset(centerX - boxWidth * 0.5, centerY - boxHeight * 0.5)
				entry.boxStroke.Color, entry.boxStroke.Thickness = color, Settings.BoxThickness
			end

			if useCorners then
				local cl, t, x, y = Settings.CornerBoxLength, Settings.BoxThickness, centerX - boxWidth * 0.5, centerY - boxHeight * 0.5
				DrawCorner(entry.corners.TL_v, entry.corners.TL_h, x, y, boxWidth, boxHeight, cl, t, color, false, false)
				DrawCorner(entry.corners.TR_v, entry.corners.TR_h, x + boxWidth, y, boxWidth, boxHeight, cl, t, color, false, true)
				DrawCorner(entry.corners.BL_v, entry.corners.BL_h, x, y + boxHeight, boxWidth, boxHeight, cl, t, color, true, false)
				DrawCorner(entry.corners.BR_v, entry.corners.BR_h, x + boxWidth, y + boxHeight, boxWidth, boxHeight, cl, t, color, true, true)
			else
				for i = 1, 4 do entry.corners["TL_v" .. (i==1 and "" or (i==2 and "R" or (i==3 and "B" or "BR"))) .. (i<=2 and "_v" or "_h")].Visible = false end
				-- Simplified corner hiding
				for _, v in pairs(entry.corners) do if typeof(v) == "Instance" then v.Visible = false end end
			end

			entry.hpBack.Visible = Settings.HealthBar
			if Settings.HealthBar then
				local ratio = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
				local barW = Settings.HealthBarWidth
				entry.hpBack.Size, entry.hpBack.Position = UDim2.fromOffset(barW, boxHeight), UDim2.fromOffset(centerX - boxWidth * 0.5 - barW - 4, centerY - boxHeight * 0.5)
				entry.hpFill.Size, entry.hpFill.Position = UDim2.new(1, 0, ratio, 0), UDim2.new(0, 0, 1 - ratio, 0)
				entry.hpFill.BackgroundColor3 = Color3.fromRGB(255, 65, 80):Lerp(Color3.fromRGB(75, 230, 125), ratio)
			end

			local lines = {}
			if Settings.Names then table.insert(lines, player.DisplayName) end
			if Settings.Teams then table.insert(lines, "[" .. (player.Team and player.Team.Name or "NO TEAM") .. "]") end
			if Settings.HealthText then table.insert(lines, "HP: " .. math.floor(hum.Health)) end
			if Settings.Distance then
				local dVal = (Settings.DistanceUnit == "METERS") and (distStuds * 0.28) or distStuds
				local distText = dVal >= 1000 and string.format("%dk", math.floor(dVal / 1000)) or (dVal >= 100 and string.format("%d", math.floor(dVal)) or string.format("%.1f", dVal))
				table.insert(lines, distText .. " " .. ((Settings.DistanceUnit == "METERS") and "m" or "st"))
			end
			if Settings.SpeedESP then
				local vel = root.Velocity
				table.insert(lines, string.format("%.0f st/s", math.sqrt(vel.X * vel.X + vel.Z * vel.Z)))
			end

			entry.infoLabel.Visible = (#lines > 0)
			if #lines > 0 then
				entry.infoLabel.Text = table.concat(lines, " | ")
				entry.infoLabel.TextSize, entry.infoLabel.TextColor3, entry.infoLabel.TextStrokeTransparency, entry.infoLabel.TextStrokeColor3 = Settings.DistanceTextSize, color, 0.5, Color3.new(0, 0, 0)
				entry.infoLabel.Size, entry.infoLabel.Position = UDim2.fromOffset(math.max(boxWidth + 40, 120), 22), UDim2.fromOffset(centerX - entry.infoLabel.Size.X.Offset * 0.5, centerY + boxHeight * 0.5 + 3)
			end

			local tag = PlayerTags[player.UserId]
			if tag then
				entry.tagLabel.Visible, entry.tagLabel.Text, entry.tagLabel.TextColor3 = true, "[" .. tag .. "]", Color3.fromRGB(255, 220, 80)
				entry.tagLabel.Size, entry.tagLabel.Position = UDim2.fromOffset(math.max(boxWidth, 80), 16), UDim2.fromOffset(centerX - entry.tagLabel.Size.X.Offset * 0.5, topScreen.Y - 18)
			else
				entry.tagLabel.Visible = false
			end

			if Settings.HeadDots and head then
				local headScreen, headOnScreen = cam:WorldToViewportPoint(head.Position)
				if headOnScreen and headScreen.Z > 0 then
					entry.headDot.Visible, entry.headDot.Size, entry.headDot.Position, entry.headDot.BackgroundColor3 = true, UDim2.fromOffset(Settings.HeadDotSize, Settings.HeadDotSize), UDim2.fromOffset(headScreen.X, headScreen.Y), color
				else
					entry.headDot.Visible = false
				end
			else
				entry.headDot.Visible = false
			end

			if Settings.Lines then
				local vpSize = cam.ViewportSize
				local startPt = Settings.Animated and Vector2.new(vpSize.X * 0.5 + math.sin(os.clock() * 4) * 80, vpSize.Y) or Vector2.new(vpSize.X * 0.5, vpSize.Y)
				DrawLineFrame(entry.tracer, startPt, Vector2.new(centerX, centerY + boxHeight * 0.5), Settings.TracerThickness, color, Settings.TracerTransparency)
			else
				entry.tracer.Visible = false
			end

			for _, bLine in ipairs(entry.boneLines) do bLine.Visible = false end
			if Settings.Skeleton then
				local bones = char:FindFirstChild("UpperTorso") and R15Bones or R6Bones
				local lineIdx = 0
				for _, pair in ipairs(bones) do
					if lineIdx >= #entry.boneLines then break end
					local pA, pB = char:FindFirstChild(pair[1]), char:FindFirstChild(pair[2])
					if pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then
						local sA, visA = cam:WorldToViewportPoint(pA.Position)
						local sB, visB = cam:WorldToViewportPoint(pB.Position)
						if visA and visB and sA.Z > 0 and sB.Z > 0 then
							lineIdx = lineIdx + 1
							DrawLineFrame(entry.boneLines[lineIdx], Vector2.new(sA.X, sA.Y), Vector2.new(sB.X, sB.Y), Settings.SkeletonThickness, color, 0.1)
						end
					end
				end
			end
		end
	end)

	if previewMode then CurrentTarget = originalTarget end

	PlayerStat.Text, FPSStat.Text, StatusText.Text = tostring(#Players:GetPlayers()), tostring(FPSValue), CurrentStatus

	local hudParts = {}
	if Settings.FPS then table.insert(hudParts, "FPS: " .. tostring(FPSValue)) end
	if Settings.PlayerCounter then table.insert(hudParts, "PLAYERS: " .. tostring(#Players:GetPlayers())) end
	if Settings.PingDisplay then table.insert(hudParts, "PING: " .. tostring(math.floor(PingValue)) .. "ms") end
	HudStatsLabel.Text = table.concat(hudParts, "  |  ")

	if DebugLabel and DebugLabel.Parent and DebugLabel.Visible then
		local vpD = cam and cam.ViewportSize or Vector2.zero
		DebugLabel.Text = string.format("Scale: %.2f | Layout: %s | Viewport: %dx%d\nPage: %s | LastError: %s", Scale.Scale, tostring(Settings.LayoutMode), math.floor(vpD.X), math.floor(vpD.Y), tostring(CurrentPage), tostring(LastError))
	end
end)
