local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local TextChatService = game:GetService("TextChatService")

task.spawn(function()
task.wait(0.5)

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
local cam = workspace.CurrentCamera or workspace:WaitForChild("Camera", 10)

local Defaults = {
Lines = true, Names = false, Skeleton = true, Teams = false, Animated = false,
FPS = true, PlayerCounter = true, TracerThickness = 1.6, TracerTransparency = 0,
SkeletonThickness = 1.5, Smoothness = 24, Boxes = false, BoxThickness = 1.5,
HealthBar = false, HealthText = false, HealthBarWidth = 4,
Distance = false, DistanceUnit = "STUDS", DistanceTextSize = 11, MaxDistance = 0,
HideTeammates = false, EnemyTeamESP = false, Radar = false, RadarSize = 140, RadarRange = 150,
GUIScale = 1, Theme = "RED", Title = "H3AD SH0T",
Rainbow = false, RainbowSpeed = 1, CustomColor = "", Toasts = true,
Watermark = true, Crosshair = false,
CrosshairStyle = "CROSS", CrosshairColor = "ACCENT", CrosshairSize = 8,
CrosshairGap = 4, CrosshairThickness = 2, FOVEnabled = false, FOVValue = 90,
SpeedESP = false, HeadDots = false, HeadDotSize = 5,
CornerBoxes = false, CornerBoxLength = 14, AutoTargetNearest = false,
AutoTargetRange = 500, DistanceAlert = false, DistanceAlertRange = 30,
TargetHighlight = false, PingDisplay = false, ESPPreview = false,
Noclip = false, SpeedHack = false, SpeedValue = 50, ItemESP = false,
DirectionalArrows = false, AccountAgeESP = false, WeaponESP = false, TargetLaser = false,
NoFallDamage = false, PlayerChams = false, ShowToasts = true,
AutoHighlightNearest = false, AutoTracerNearest = false, BackpackESP = false,
NearestItemESP = false, NearestBackpackESP = false, NearestWeaponESP = false,
ChatSpy = true, FPSBooster = false, ButtonSize = 50,
SearchTargetName = "", TargetChams = false, TargetTracer = false, TargetBox = false,
TargetWeaponESP = false, TargetBackpackESP = false, TargetItemESP = false,
HitSound = false, AutoRespawn = false,
}
local Settings = {}
for k, v in pairs(Defaults) do Settings[k] = v end

local Themes = { RED = Color3.fromRGB(255, 35, 50), GREEN = Color3.fromRGB(65, 230, 125), BLUE = Color3.fromRGB(65, 145, 255), PURPLE = Color3.fromRGB(175, 90, 255), PINK = Color3.fromRGB(255, 80, 170), ORANGE = Color3.fromRGB(255, 145, 55), WHITE = Color3.fromRGB(245, 245, 245) }
local ThemeNames = { "RED", "GREEN", "BLUE", "PURPLE", "PINK", "ORANGE", "WHITE" }
local OptionLists = { CrosshairStyle = { "CROSS", "DOT", "CIRCLE" }, CrosshairColor = { "ACCENT", "WHITE", "GREEN", "RED", "CYAN" } }
local Accent = Themes.RED
local HighlightColor = Color3.fromRGB(255, 215, 0)
local ToggleOnColor = Color3.fromRGB(75, 230, 125)

local KeybindActions = { { id = "ToggleMenu", label = "TOGGLE MENU" }, { id = "Lines", label = "TRACERS" }, { id = "Names", label = "NAMES" }, { id = "Skeleton", label = "SKELETON" }, { id = "Boxes", label = "BOXES" }, { id = "Radar", label = "RADAR" }, { id = "ESPPreview", label = "ESP PREVIEW" } }
local DefaultKeybinds = { ToggleMenu = Enum.KeyCode.RightShift, Lines = Enum.KeyCode.F1, Names = Enum.KeyCode.F2, Skeleton = Enum.KeyCode.F3, Boxes = Enum.KeyCode.F4, Radar = Enum.KeyCode.F6, ESPPreview = Enum.KeyCode.F9 }
local Keybinds = {}
for action, key in pairs(DefaultKeybinds) do Keybinds[action] = key end

local ListeningFor = nil
local R15Bones = { {"Head","UpperTorso"},{"UpperTorso","LowerTorso"},{"UpperTorso","LeftUpperArm"},{"LeftUpperArm","LeftLowerArm"},{"LeftLowerArm","LeftHand"},{"UpperTorso","RightUpperArm"},{"RightUpperArm","RightLowerArm"},{"RightLowerArm","RightHand"},{"LowerTorso","LeftUpperLeg"},{"LeftUpperLeg","LeftLowerLeg"},{"LeftLowerLeg","LeftFoot"},{"LowerTorso","RightUpperLeg"},{"RightUpperLeg","RightLowerLeg"},{"RightLowerLeg","RightFoot"} }
local R6Bones = { {"Head","Torso"},{"Torso","Left Arm"},{"Torso","Right Arm"},{"Torso","Left Leg"},{"Torso","Right Leg"} }

local CurrentTarget = "ALL"
local SpectatingPlayer = nil
local SpectateYaw, SpectatePitch, SpectateDistance = 0, 0.3, 12
local Running, FPSValue, FrameCount, FPSTimer = true, 0, 0, 0
local Connections = {}
local DefaultWidth, DefaultHeight = 480, 360
local CurrentWidth, CurrentHeight = DefaultWidth, DefaultHeight
local FloatingButton, FloatingStroke, UpdateButtonSize = nil, nil, nil

local ClickSound = Instance.new("Sound"); ClickSound.SoundId = "rbxassetid://5938900983"; ClickSound.Volume = 0.3; ClickSound.Parent = SoundService
local HitSoundObj = Instance.new("Sound"); HitSoundObj.SoundId = "rbxassetid://5938900983"; HitSoundObj.Volume = 0.5; HitSoundObj.Parent = SoundService

local function PlayClick() pcall(function() SoundService:PlayLocalSound(ClickSound) end) end
local function PlayHitSound() if Settings.HitSound then pcall(function() SoundService:PlayLocalSound(HitSoundObj) end) end end

local TweenInfoFast = TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
local TweenInfoToggle = TweenInfo.new(0.25, Enum.EasingStyle.Quart, Enum.EasingDirection.Out)

local function ReadDecimal(value, fallback, minimum, maximum)
local number = tonumber(tostring(value or ""):gsub(",", "."):gsub("%s+", ""))
if number and number == number then return math.clamp(number, minimum, maximum) end
return fallback
end
local function SafeFind(t, v) for i, x in ipairs(t) do if x == v then return i end end return nil end
local function Connect(signal, callback) local ok, connection = pcall(function() return signal:Connect(callback) end); if ok and connection then table.insert(Connections, connection); return connection end; return nil end

for _, name in ipairs({ "H3AD_SH0T", "H3AD_SH0T_OVERLAY", "H3AD_SH0T_TOGGLE" }) do local old = PlayerGui:FindFirstChild(name); if old then pcall(function() old:Destroy() end) end end

local Overlay = Instance.new("ScreenGui"); Overlay.Name = "H3AD_SH0T_OVERLAY"; Overlay.ResetOnSpawn = false; Overlay.IgnoreGuiInset = true; Overlay.DisplayOrder = 99999; Overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; Overlay.Parent = PlayerGui
local Gui = Instance.new("ScreenGui"); Gui.Name = "H3AD_SH0T"; Gui.ResetOnSpawn = false; Gui.IgnoreGuiInset = true; Gui.DisplayOrder = 100000; Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; Gui.Parent = PlayerGui
local Scale = Instance.new("UIScale"); Scale.Scale = Settings.GUIScale; Scale.Parent = Gui

local AccentBound = {}
local function Bind(object, property) object[property] = Accent; table.insert(AccentBound, { Object = object, Property = property }); return object end

local function RecomputeAccent()
if Settings.CustomColor ~= "" then
local ok, col = pcall(function() return Color3.fromHex(Settings.CustomColor) end)
if ok and col then Accent = col end
elseif Themes[Settings.Theme] then
Accent = Themes[Settings.Theme]
end
for _, item in ipairs(AccentBound) do
if item.Object and item.Object.Parent then item.Object[item.Property] = Accent end
end
end

local function Corner(object, radius) local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, radius or 8); c.Parent = object; return c end
local function Stroke(object, color, thickness) local s = Instance.new("UIStroke"); s.Color = color or Accent; s.Thickness = thickness or 1; s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border; s.Parent = object; return s end
local function Label(parent, text, size, color, font) local l = Instance.new("TextLabel"); l.BackgroundTransparency = 1; l.Text = text; l.TextSize = size or 11; l.TextColor3 = color or Color3.new(1, 1, 1); l.Font = font or Enum.Font.GothamMedium; l.Parent = parent; return l end

UpdateButtonSize = function()
if not FloatingButton then return end
local s = math.clamp(Settings.ButtonSize or 50, 10, 100)
FloatingButton.Size = UDim2.fromOffset(s, s)
FloatingButton.TextSize = math.max(10, s * 0.35)
if FloatingStroke then FloatingStroke.Thickness = math.max(1, s * 0.05) end
end

local ToastFrame = Instance.new("Frame"); ToastFrame.Size = UDim2.fromOffset(240, 36); ToastFrame.Position = UDim2.new(0.5, 0, 0, 20); ToastFrame.AnchorPoint = Vector2.new(0.5, 0); ToastFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 25); ToastFrame.BackgroundTransparency = 1; ToastFrame.BorderSizePixel = 0; ToastFrame.Visible = false; ToastFrame.ZIndex = 100; ToastFrame.Parent = Overlay; Corner(ToastFrame, 10); Stroke(ToastFrame, Accent, 1)
local ToastLabel = Label(ToastFrame, "", 12, Color3.new(1,1,1), Enum.Font.GothamBold); ToastLabel.Size = UDim2.new(1, -20, 1, 0); ToastLabel.Position = UDim2.fromOffset(10, 0); ToastLabel.TextXAlignment = Enum.TextXAlignment.Center
local ToastEndTime = 0; local ToastAnimating = false
local function ShowToast(msg)
if not Settings.ShowToasts then return end; ToastLabel.Text = msg; ToastFrame.Visible = true; ToastEndTime = os.clock() + 1.5; ToastAnimating = false
TweenService:Create(ToastFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), { Position = UDim2.new(0.5, 0, 0, 60), BackgroundTransparency = 0.15 }):Play()
end

local function CreateToggle(parent, labelText, key)
local container = Instance.new("Frame"); container.Size = UDim2.new(1, 0, 0, 42); container.BackgroundColor3 = Color3.fromRGB(22, 22, 28); container.BorderSizePixel = 0; container.Parent = parent; Corner(container, 8); Stroke(container, Color3.fromRGB(35, 35, 45), 1)
local textLabel = Label(container, labelText, 12, Color3.fromRGB(220, 220, 230), Enum.Font.GothamMedium); textLabel.Size = UDim2.new(1, -60, 1, 0); textLabel.Position = UDim2.fromOffset(14, 0); textLabel.TextXAlignment = Enum.TextXAlignment.Left
local switchBg = Instance.new("Frame"); switchBg.Size = UDim2.fromOffset(46, 26); switchBg.Position = UDim2.new(1, -54, 0.5, -13); switchBg.BackgroundColor3 = Color3.fromRGB(45, 45, 55); switchBg.BorderSizePixel = 0; switchBg.Parent = container; Corner(switchBg, 13)
local switchKnob = Instance.new("Frame"); switchKnob.Size = UDim2.fromOffset(20, 20); switchKnob.Position = UDim2.fromOffset(3, 3); switchKnob.BackgroundColor3 = Color3.fromRGB(180, 180, 190); switchKnob.BorderSizePixel = 0; switchKnob.Parent = switchBg; Corner(switchKnob, 10)
local btn = Instance.new("TextButton"); btn.Size = UDim2.fromScale(1, 1); btn.BackgroundTransparency = 1; btn.Text = ""; btn.Parent = container
local function updateVisuals()
local isOn = Settings[key]
TweenService:Create(switchBg, TweenInfoToggle, {BackgroundColor3 = isOn and ToggleOnColor or Color3.fromRGB(45, 45, 55)}):Play()
TweenService:Create(switchKnob, TweenInfoToggle, {Position = isOn and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3), BackgroundColor3 = isOn and Color3.new(1, 1, 1) or Color3.fromRGB(120, 120, 130)}):Play()
end
btn.MouseButton1Click:Connect(function() Settings[key] = not Settings[key]; updateVisuals(); ShowToast(labelText .. ": " .. (Settings[key] and "ON" or "OFF")); PlayClick() end)
updateVisuals(); return container
end

local function CreateButton(parent, text)
local btn = Instance.new("TextButton"); btn.Size = UDim2.new(1, 0, 0, 38); btn.BackgroundColor3 = Color3.fromRGB(28, 28, 35); btn.Text = text; btn.TextColor3 = Color3.fromRGB(230, 230, 240); btn.Font = Enum.Font.GothamMedium; btn.TextSize = 12; btn.AutoButtonColor = false; btn.BorderSizePixel = 0; btn.Parent = parent; Corner(btn, 8); Stroke(btn, Color3.fromRGB(40, 40, 50), 1)
btn.MouseButton1Click:Connect(function() PlayClick() end); return btn
end

local function CreateNumberInput(parent, labelText, key, min, max, onChange)
local container = Instance.new("Frame"); container.Size = UDim2.new(1, 0, 0, 42); container.BackgroundColor3 = Color3.fromRGB(22, 22, 28); container.BorderSizePixel = 0; container.Parent = parent; Corner(container, 8); Stroke(container, Color3.fromRGB(35, 35, 45), 1)
local textLabel = Label(container, labelText, 12, Color3.fromRGB(220, 220, 230), Enum.Font.GothamMedium); textLabel.Size = UDim2.new(1, -100, 1, 0); textLabel.Position = UDim2.fromOffset(14, 0); textLabel.TextXAlignment = Enum.TextXAlignment.Left
local box = Instance.new("TextBox"); box.Size = UDim2.fromOffset(80, 28); box.Position = UDim2.new(1, -90, 0.5, -14); box.BackgroundColor3 = Color3.fromRGB(15, 15, 20); box.Text = tostring(Settings[key]); box.TextColor3 = Accent; box.Font = Enum.Font.GothamBold; box.TextSize = 12; box.BorderSizePixel = 0; box.Parent = container; Corner(box, 6); Bind(box, "TextColor3")

box.FocusLost:Connect(function(enterPressed)
if enterPressed or box.Text ~= tostring(Settings[key]) then
local val = ReadDecimal(box.Text, Settings[key], min, max)
Settings[key] = val
box.Text = tostring(val)
if onChange then onChange() end
PlayClick()
end
end)
return container
end

local function CreateCycleBtn(parent, label, key, options, onChange)
local container = Instance.new("Frame"); container.Size = UDim2.new(1, 0, 0, 42); container.BackgroundColor3 = Color3.fromRGB(22, 22, 28); container.BorderSizePixel = 0; container.Parent = parent; Corner(container, 8); Stroke(container, Color3.fromRGB(35, 35, 45), 1)
local textLabel = Label(container, label, 12, Color3.fromRGB(220, 220, 230), Enum.Font.GothamMedium); textLabel.Size = UDim2.new(1, -100, 1, 0); textLabel.Position = UDim2.fromOffset(14, 0); textLabel.TextXAlignment = Enum.TextXAlignment.Left
local valLabel = Label(container, tostring(Settings[key]), 12, Accent, Enum.Font.GothamBold); valLabel.Size = UDim2.new(0, 80, 1, 0); valLabel.Position = UDim2.new(1, -90, 0, 0); valLabel.TextXAlignment = Enum.TextXAlignment.Center; Bind(valLabel, "TextColor3")
local btn = Instance.new("TextButton"); btn.Size = UDim2.fromScale(1, 1); btn.BackgroundTransparency = 1; btn.Text = ""; btn.Parent = container
btn.MouseButton1Click:Connect(function() local index = SafeFind(options, Settings[key]) or 0; Settings[key] = options[index % #options + 1]; valLabel.Text = tostring(Settings[key]); if onChange then onChange() end; PlayClick() end); return container
end
local function CreateSection(parent, text) local header = Label(parent, text, 11, Accent, Enum.Font.GothamBold); header.Size = UDim2.new(1, 0, 0, 24); header.TextXAlignment = Enum.TextXAlignment.Left; Bind(header, "TextColor3"); return header end
local function AddListLayout(parent) local layout = Instance.new("UIListLayout"); layout.Padding = UDim.new(0, 8); layout.SortOrder = Enum.SortOrder.LayoutOrder; layout.Parent = parent; layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function() if parent:IsA("ScrollingFrame") then parent.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 20) end end); return layout end

local Window = Instance.new("Frame"); Window.Name = "MainWindow"; Window.Size = UDim2.fromOffset(CurrentWidth, CurrentHeight); Window.Position = UDim2.new(0.5, -CurrentWidth/2, 0.5, -CurrentHeight/2); Window.BackgroundColor3 = Color3.fromRGB(18, 18, 24); Window.BorderSizePixel = 0; Window.Active = true; Window.ClipsDescendants = true; Window.Parent = Gui; Corner(Window, 12); Stroke(Window, Accent, 1.5)
local Topbar = Instance.new("Frame"); Topbar.Size = UDim2.new(1, 0, 0, 45); Topbar.BackgroundColor3 = Color3.fromRGB(22, 22, 30); Topbar.BorderSizePixel = 0; Topbar.Active = true; Topbar.ZIndex = 2; Topbar.Parent = Window; Corner(Topbar, 12)
local TopbarCover = Instance.new("Frame"); TopbarCover.Size = UDim2.new(1, 0, 0, 12); TopbarCover.Position = UDim2.new(0, 0, 1, -12); TopbarCover.BackgroundColor3 = Topbar.BackgroundColor3; TopbarCover.BorderSizePixel = 0; TopbarCover.ZIndex = 2; TopbarCover.Parent = Topbar
local Logo = Label(Topbar, "H3", 20, Accent, Enum.Font.GothamBlack); Logo.Size = UDim2.fromOffset(40, 40); Logo.Position = UDim2.fromOffset(10, 2); Logo.ZIndex = 3; Bind(Logo, "TextColor3")
local TitleLabel = Label(Topbar, Settings.Title, 14, Color3.new(1,1,1), Enum.Font.GothamBold); TitleLabel.Position = UDim2.fromOffset(55, 5); TitleLabel.Size = UDim2.fromOffset(200, 20); TitleLabel.TextXAlignment = Enum.TextXAlignment.Left; TitleLabel.ZIndex = 3
local function CreateTopBtn(text, xPos) local b = Instance.new("TextButton"); b.Size = UDim2.fromOffset(32, 32); b.Position = UDim2.new(1, xPos, 0, 6); b.BackgroundColor3 = Color3.fromRGB(30, 30, 40); b.Text = text; b.TextColor3 = Color3.new(1,1,1); b.Font = Enum.Font.GothamBold; b.TextSize = 14; b.AutoButtonColor = false; b.BorderSizePixel = 0; b.ZIndex = 10; b.Parent = Topbar; Corner(b, 8); return b end
local MinimizeBtn = CreateTopBtn("-", -42); local CloseBtn = CreateTopBtn("X", -8); CloseBtn.TextColor3 = Color3.fromRGB(255, 80, 80)
do
local dragging, dragInput, dragStart, startPos = false, nil, nil, nil
Connect(Topbar.InputBegan, function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = true; dragInput = input; dragStart = input.Position; startPos = Window.Position end end)
Connect(Topbar.InputChanged, function(input) if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then dragInput = input end end)
Connect(UserInputService.InputChanged, function(input) if dragging and input == dragInput then local delta = input.Position - dragStart; local inv = Scale.Scale > 0 and (1 / Scale.Scale) or 1; Window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X * inv, startPos.Y.Scale, startPos.Y.Offset + delta.Y * inv) end end)
Connect(UserInputService.InputEnded, function(input) if input == dragInput then dragging = false; dragInput = nil end end)
end
local Sidebar = Instance.new("ScrollingFrame"); Sidebar.Position = UDim2.fromOffset(0, 45); Sidebar.Size = UDim2.new(0, 140, 1, -45); Sidebar.BackgroundColor3 = Color3.fromRGB(15, 15, 20); Sidebar.BorderSizePixel = 0; Sidebar.ScrollBarThickness = 0; Sidebar.CanvasSize = UDim2.new(0, 0, 0, 0); Sidebar.ZIndex = 2; Sidebar.Parent = Window; AddListLayout(Sidebar)
local PageArea = Instance.new("Frame"); PageArea.Position = UDim2.fromOffset(140, 45); PageArea.Size = UDim2.new(1, -140, 1, -45); PageArea.BackgroundTransparency = 1; PageArea.ClipsDescendants = true; PageArea.ZIndex = 2; PageArea.Parent = Window
local Pages, NavButtons, CurrentPage = {}, {}, "DASHBOARD"
local function CreatePage(name) local page = Instance.new("ScrollingFrame"); page.Name = name; page.Size = UDim2.new(1, -20, 1, -20); page.Position = UDim2.fromOffset(10, 10); page.BackgroundTransparency = 1; page.BorderSizePixel = 0; page.ScrollBarThickness = 4; page.CanvasSize = UDim2.new(0, 0, 0, 0); page.Visible = false; page.ZIndex = 2; page.Parent = PageArea; page.ScrollBarImageColor3 = Accent; AddListLayout(page); Pages[name] = page; return page end
local function CreateNav(name)
local btn = Instance.new("TextButton"); btn.Size = UDim2.new(1, -10, 0, 36); btn.BackgroundColor3 = Color3.fromRGB(20, 20, 28); btn.Text = " " .. name; btn.TextColor3 = Color3.fromRGB(160, 160, 175); btn.Font = Enum.Font.GothamMedium; btn.TextSize = 12; btn.TextXAlignment = Enum.TextXAlignment.Left; btn.AutoButtonColor = false; btn.BorderSizePixel = 0; btn.Parent = Sidebar; Corner(btn, 6)
local indicator = Instance.new("Frame"); indicator.Size = UDim2.fromOffset(3, 16); indicator.Position = UDim2.fromOffset(4, 10); indicator.BackgroundColor3 = Accent; indicator.BorderSizePixel = 0; indicator.Visible = false; indicator.Parent = btn; Corner(indicator, 2)
btn.MouseButton1Click:Connect(function() CurrentPage = name; for n, b in pairs(NavButtons) do local isCurrent = (n == name); b.Indicator.Visible = isCurrent; TweenService:Create(b.Button, TweenInfoFast, {BackgroundColor3 = isCurrent and Color3.fromRGB(30, 30, 40) or Color3.fromRGB(20, 20, 28), TextColor3 = isCurrent and Color3.new(1,1,1) or Color3.fromRGB(160, 160, 175)}):Play(); Pages[n].Visible = isCurrent end; PlayClick() end)
NavButtons[name] = { Button = btn, Indicator = indicator }; return btn
end

local DashboardPage = CreatePage("DASHBOARD"); local PlayersPage = CreatePage("PLAYERS"); local VisualsPage = CreatePage("VISUALS"); local BoxesPage = CreatePage("BOXES"); local HealthPage = CreatePage("HEALTH"); local DistancePage = CreatePage("DISTANCE"); local FiltersPage = CreatePage("FILTERS"); local RadarPage = CreatePage("RADAR"); local HudPage = CreatePage("HUD"); local MiscPage = CreatePage("MISC"); local KeybindsPage = CreatePage("KEYBINDS"); local ConfigPage = CreatePage("CONFIG"); local LogPage = CreatePage("LOG"); local SettingsPage = CreatePage("SETTINGS"); local DebugPage = CreatePage("DEBUG"); local IntelPage = CreatePage("INTEL"); local CombatPage = CreatePage("COMBAT")

for _, name in ipairs({ "DASHBOARD", "PLAYERS", "VISUALS", "BOXES", "HEALTH", "DISTANCE", "FILTERS", "RADAR", "HUD", "MISC", "COMBAT", "KEYBINDS", "CONFIG", "INTEL", "LOG", "SETTINGS", "DEBUG" }) do CreateNav(name) end
for n, b in pairs(NavButtons) do local isCurrent = (n == "DASHBOARD"); b.Indicator.Visible = isCurrent; b.Button.BackgroundColor3 = isCurrent and Color3.fromRGB(30, 30, 40) or Color3.fromRGB(20, 20, 28); b.Button.TextColor3 = isCurrent and Color3.new(1,1,1) or Color3.fromRGB(160, 160, 175); Pages[n].Visible = isCurrent end

-- ===== COMBAT TAB (Simplified - only working features) =====
CreateSection(CombatPage, "COMBAT FEATURES")
CreateToggle(CombatPage, "Hit Sound (On Damage)", "HitSound")
CreateToggle(CombatPage, "Auto Respawn", "AutoRespawn")

-- ===== DASHBOARD & INTEL =====
CreateSection(DashboardPage, "OVERVIEW"); Label(DashboardPage, "Welcome to H3AD SH0T", 18, Color3.new(1,1,1), Enum.Font.GothamBold).Size = UDim2.new(1, 0, 0, 30)
CreateSection(DashboardPage, "QUICK TOGGLES"); CreateToggle(DashboardPage, "Tracers", "Lines"); CreateToggle(DashboardPage, "Player Names", "Names"); CreateToggle(DashboardPage, "Skeleton", "Skeleton"); CreateToggle(DashboardPage, "Boxes", "Boxes"); CreateToggle(DashboardPage, "Radar", "Radar")

CreateSection(IntelPage, "CHAT INTERCEPTOR"); Label(IntelPage, "Reads chats even if the game hides the UI.", 10, Color3.fromRGB(145, 145, 155)).Size = UDim2.new(1, 0, 0, 30); CreateToggle(IntelPage, "Universal Chat Spy", "ChatSpy")
CreateSection(IntelPage, "CHAT HISTORY LOG")
local ChatLogScroll = Instance.new("ScrollingFrame"); ChatLogScroll.Size = UDim2.new(1, 0, 0, 250); ChatLogScroll.BackgroundColor3 = Color3.fromRGB(15, 15, 20); ChatLogScroll.BorderSizePixel = 0; ChatLogScroll.ScrollBarThickness = 4; ChatLogScroll.CanvasSize = UDim2.new(0, 0, 0, 0); ChatLogScroll.Parent = IntelPage; ChatLogScroll.ScrollBarImageColor3 = Accent; Corner(ChatLogScroll, 8); AddListLayout(ChatLogScroll)
local function AddChatMessage(name, msg)
if not Settings.ChatSpy then return end
local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 20); row.BackgroundTransparency = 1; row.Parent = ChatLogScroll
local nameLbl = Label(row, name .. ": ", 11, Accent, Enum.Font.GothamBold); nameLbl.Size = UDim2.new(0, 100, 1, 0); nameLbl.TextXAlignment = Enum.TextXAlignment.Left
local msgLbl = Label(row, msg, 11, Color3.new(1,1,1), Enum.Font.Gotham); msgLbl.Size = UDim2.new(1, -100, 1, 0); msgLbl.Position = UDim2.fromOffset(100, 0); msgLbl.TextXAlignment = Enum.TextXAlignment.Left; msgLbl.TextWrapped = true
task.spawn(function() ChatLogScroll.CanvasPosition = Vector2.new(0, math.huge) end)
end
local function HookPlayerChat(plr) plr.Chatted:Connect(function(msg) if Settings.ChatSpy then AddChatMessage(plr.Name, msg) end end) end
for _, plr in ipairs(Players:GetPlayers()) do if plr ~= LocalPlayer then HookPlayerChat(plr) end end
Players.PlayerAdded:Connect(HookPlayerChat)
if TextChatService then pcall(function() TextChatService.OnIncomingMessage = function(message) if Settings.ChatSpy then local sender = message.TextSource; if sender then AddChatMessage(sender.Name, message.Text) end end; return message end end) end

-- ===== PLAYERS PAGE =====
CreateSection(PlayersPage, "PLAYER LIST")
local PlayerListScroll = Instance.new("ScrollingFrame"); PlayerListScroll.Size = UDim2.new(1, 0, 0, 200); PlayerListScroll.BackgroundTransparency = 1; PlayerListScroll.BorderSizePixel = 0; PlayerListScroll.ScrollBarThickness = 4; PlayerListScroll.CanvasSize = UDim2.new(0, 0, 0, 0); PlayerListScroll.Parent = PlayersPage; PlayerListScroll.ScrollBarImageColor3 = Accent; AddListLayout(PlayerListScroll)
local PlayerSearch = Instance.new("TextBox"); PlayerSearch.Size = UDim2.new(1, 0, 0, 36); PlayerSearch.BackgroundColor3 = Color3.fromRGB(22, 22, 30); PlayerSearch.PlaceholderText = "Search players..."; PlayerSearch.PlaceholderColor3 = Color3.fromRGB(100, 100, 120); PlayerSearch.Text = ""; PlayerSearch.TextColor3 = Color3.new(1,1,1); PlayerSearch.Font = Enum.Font.GothamMedium; PlayerSearch.TextSize = 12; PlayerSearch.BorderSizePixel = 0; PlayerSearch.Parent = PlayersPage; Corner(PlayerSearch, 8)
local SpectateExitBtn = CreateButton(PlayersPage, "STOP SPECTATING"); SpectateExitBtn.Visible = false; SpectateExitBtn.BackgroundColor3 = Color3.fromRGB(200, 50, 50)
SpectateExitBtn.MouseButton1Click:Connect(function() SpectatingPlayer = nil; SpectateExitBtn.Visible = false; cam.CameraType = Enum.CameraType.Custom; PlayClick() end)

local ProfileView = Instance.new("Frame"); ProfileView.Size = UDim2.new(1, 0, 0, 250); ProfileView.BackgroundTransparency = 1; ProfileView.Visible = false; ProfileView.Parent = PlayersPage
CreateSection(ProfileView, "PLAYER PROFILE")
local ProfileCard = Instance.new("Frame"); ProfileCard.Size = UDim2.new(1, 0, 0, 200); ProfileCard.BackgroundColor3 = Color3.fromRGB(25, 25, 32); ProfileCard.BorderSizePixel = 0; ProfileCard.Parent = ProfileView; Corner(ProfileCard, 8); Stroke(ProfileCard, Color3.fromRGB(40, 40, 50), 1)
local ProfileBackBtn = CreateButton(ProfileCard, "← Back to List"); ProfileBackBtn.Size = UDim2.new(1, -20, 0, 30); ProfileBackBtn.Position = UDim2.fromOffset(10, 10); ProfileBackBtn.BackgroundColor3 = Color3.fromRGB(60, 60, 70)
ProfileBackBtn.MouseButton1Click:Connect(function() ProfileView.Visible = false; PlayerListScroll.Visible = true; PlayerSearch.Visible = true; SpectateExitBtn.Visible = true; PlayClick() end)
local ProfileNameLabel = Label(ProfileCard, "Name: --", 14, Color3.new(1,1,1), Enum.Font.GothamBold); ProfileNameLabel.Size = UDim2.new(1, -20, 0, 25); ProfileNameLabel.Position = UDim2.fromOffset(10, 50); ProfileNameLabel.TextXAlignment = Enum.TextXAlignment.Left
local ProfileUserLabel = Label(ProfileCard, "Username: --", 12, Color3.fromRGB(200, 200, 200), Enum.Font.Gotham); ProfileUserLabel.Size = UDim2.new(1, -20, 0, 20); ProfileUserLabel.Position = UDim2.fromOffset(10, 80); ProfileUserLabel.TextXAlignment = Enum.TextXAlignment.Left
local ProfileIDLabel = Label(ProfileCard, "ID: --", 12, Color3.fromRGB(200, 200, 200), Enum.Font.Gotham); ProfileIDLabel.Size = UDim2.new(1, -20, 0, 20); ProfileIDLabel.Position = UDim2.fromOffset(10, 105); ProfileIDLabel.TextXAlignment = Enum.TextXAlignment.Left
local ProfileAgeLabel = Label(ProfileCard, "Age: --", 12, Color3.fromRGB(200, 200, 200), Enum.Font.Gotham); ProfileAgeLabel.Size = UDim2.new(1, -20, 0, 20); ProfileAgeLabel.Position = UDim2.fromOffset(10, 130); ProfileAgeLabel.TextXAlignment = Enum.TextXAlignment.Left
local ProfileTeamLabel = Label(ProfileCard, "Team: --", 12, Color3.fromRGB(200, 200, 200), Enum.Font.Gotham); ProfileTeamLabel.Size = UDim2.new(1, -20, 0, 20); ProfileTeamLabel.Position = UDim2.fromOffset(10, 155); ProfileTeamLabel.TextXAlignment = Enum.TextXAlignment.Left

local refreshDebounce = false
local function SafeRefresh() if refreshDebounce then return end; refreshDebounce = true; task.delay(0.5, function() refreshDebounce = false end); RefreshPlayers() end

function RefreshPlayers()
for _, child in ipairs(PlayerListScroll:GetChildren()) do if child:IsA("Frame") then child:Destroy() end end
local search = string.lower(PlayerSearch.Text)
for _, player in ipairs(Players:GetPlayers()) do
if player ~= LocalPlayer and (search == "" or string.find(string.lower(player.DisplayName), search, 1, true) or string.find(string.lower(player.Name), search, 1, true)) then
local row = Instance.new("Frame"); row.Size = UDim2.new(1, 0, 0, 70); row.BackgroundColor3 = Color3.fromRGB(25, 25, 32); row.BorderSizePixel = 0; row.Parent = PlayerListScroll; Corner(row, 6)
local nameBtn = Instance.new("TextButton"); nameBtn.Size = UDim2.new(1, 0, 0, 25); nameBtn.BackgroundColor3 = Color3.fromRGB(0,0,0,0); nameBtn.Text = " " .. player.DisplayName; nameBtn.TextColor3 = Color3.new(1,1,1); nameBtn.Font = Enum.Font.GothamMedium; nameBtn.TextSize = 12; nameBtn.TextXAlignment = Enum.TextXAlignment.Left; nameBtn.Parent = row
nameBtn.MouseButton1Click:Connect(function() Settings.SearchTargetName = player.DisplayName; PlayClick() end)
local btnRow = Instance.new("Frame"); btnRow.Size = UDim2.new(1, 0, 0, 30); btnRow.Position = UDim2.new(0, 0, 1, -30); btnRow.BackgroundTransparency = 1; btnRow.Parent = row
local btnLayout = Instance.new("UIListLayout"); btnLayout.FillDirection = Enum.FillDirection.Horizontal; btnLayout.Padding = UDim.new(0, 4); btnLayout.Parent = btnRow
local function MiniBtn(text, color, func) local b = Instance.new("TextButton"); b.Size = UDim2.fromOffset(56, 25); b.BackgroundColor3 = color; b.Text = text; b.TextColor3 = Color3.new(1,1,1); b.Font = Enum.Font.GothamBold; b.TextSize = 9; b.AutoButtonColor = false; b.Parent = btnRow; Corner(b, 4); b.MouseButton1Click:Connect(func) end

MiniBtn("Teleport", Accent, function() if player.Character and player.Character:FindFirstChild("HumanoidRootPart") and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then LocalPlayer.Character.HumanoidRootPart.CFrame = player.Character.HumanoidRootPart.CFrame + Vector3.new(0, 5, 0) end; PlayClick() end)
MiniBtn("Spectate", Color3.fromRGB(65, 145, 255), function() SpectatingPlayer = player; SpectateExitBtn.Visible = true; cam.CameraType = Enum.CameraType.Scriptable; SpectateYaw = 0; SpectatePitch = 0.3; SpectateDistance = 12; PlayClick() end)
MiniBtn("Copy ID", Color3.fromRGB(100, 100, 110), function() pcall(setclipboard, tostring(player.UserId)); PlayClick() end)
MiniBtn("Profile", Color3.fromRGB(100, 100, 110), function()
PlayerListScroll.Visible = false; PlayerSearch.Visible = false; SpectateExitBtn.Visible = false; ProfileView.Visible = true
ProfileNameLabel.Text = "Name: " .. player.DisplayName; ProfileUserLabel.Text = "Username: " .. player.Name; ProfileIDLabel.Text = "ID: " .. tostring(player.UserId)
local ageYears = math.floor(player.AccountAge / 365); local ageDays = player.AccountAge % 365
ProfileAgeLabel.Text = "Age: " .. ageYears .. "y " .. ageDays .. "d (" .. player.AccountAge .. " days)"; ProfileTeamLabel.Text = "Team: " .. (player.Team and player.Team.Name or "No Team")
PlayClick()
end)
end
end
end
PlayerSearch:GetPropertyChangedSignal("Text"):Connect(RefreshPlayers)
Players.PlayerAdded:Connect(SafeRefresh); Players.PlayerRemoving:Connect(SafeRefresh)

CreateSection(PlayersPage, "SINGLE PLAYER TRACKER"); Label(PlayersPage, "Type a name to apply ESP only to them.", 10, Color3.fromRGB(145, 145, 155)).Size = UDim2.new(1, 0, 0, 20)
local TargetSearchBox = Instance.new("TextBox"); TargetSearchBox.Size = UDim2.new(1, 0, 0, 36); TargetSearchBox.BackgroundColor3 = Color3.fromRGB(22, 22, 30); TargetSearchBox.PlaceholderText = "Type player name..."; TargetSearchBox.PlaceholderColor3 = Color3.fromRGB(100, 100, 120); TargetSearchBox.Text = Settings.SearchTargetName; TargetSearchBox.TextColor3 = Accent; TargetSearchBox.Font = Enum.Font.GothamBold; TargetSearchBox.TextSize = 12; TargetSearchBox.BorderSizePixel = 0; TargetSearchBox.Parent = PlayersPage; Corner(TargetSearchBox, 8)
TargetSearchBox:GetPropertyChangedSignal("Text"):Connect(function() Settings.SearchTargetName = TargetSearchBox.Text end)
CreateToggle(PlayersPage, "Chams for Target", "TargetChams"); CreateToggle(PlayersPage, "Tracer for Target", "TargetTracer"); CreateToggle(PlayersPage, "Box for Target", "TargetBox")
CreateToggle(PlayersPage, "Weapon Held (Target)", "TargetWeaponESP"); CreateToggle(PlayersPage, "Backpack (Target)", "TargetBackpackESP"); CreateToggle(PlayersPage, "Dropped Items (Target)", "TargetItemESP")

CreateSection(VisualsPage, "VISUALS"); CreateToggle(VisualsPage, "Tracers", "Lines"); CreateToggle(VisualsPage, "Player Names", "Names"); CreateToggle(VisualsPage, "Skeleton ESP", "Skeleton"); CreateToggle(VisualsPage, "Team Info", "Teams"); CreateToggle(VisualsPage, "Player Chams (Wallhack)", "PlayerChams")
CreateSection(VisualsPage, "PLAYER INFO"); CreateToggle(VisualsPage, "Directional Arrows (Nearest)", "DirectionalArrows"); CreateToggle(VisualsPage, "Account Age Tag", "AccountAgeESP"); CreateToggle(VisualsPage, "Target Laser", "TargetLaser")
CreateSection(VisualsPage, "GLOBAL ESP (All Players)"); CreateToggle(VisualsPage, "Weapon Held (All)", "WeaponESP"); CreateToggle(VisualsPage, "Backpack (All)", "BackpackESP"); CreateToggle(VisualsPage, "Dropped Items (All)", "ItemESP")
CreateSection(VisualsPage, "AUTO TARGET & NEAREST ESP"); CreateToggle(VisualsPage, "Auto Highlight Nearest", "AutoHighlightNearest"); CreateToggle(VisualsPage, "Auto Tracer Nearest", "AutoTracerNearest"); CreateToggle(VisualsPage, "Weapon Held (Nearest Only)", "NearestWeaponESP"); CreateToggle(VisualsPage, "Backpack (Nearest Only)", "NearestBackpackESP"); CreateToggle(VisualsPage, "Dropped Items (Nearest Only)", "NearestItemESP")
CreateNumberInput(VisualsPage, "Auto-Target Range", "AutoTargetRange", 20, 2000)
CreateSection(VisualsPage, "CONFIGURATION"); CreateNumberInput(VisualsPage, "Tracer Thickness", "TracerThickness", 0.1, 8); CreateNumberInput(VisualsPage, "Skeleton Thickness", "SkeletonThickness", 0.1, 8); CreateNumberInput(VisualsPage, "Smoothness", "Smoothness", 1, 60)

CreateSection(BoxesPage, "BOX ESP"); CreateToggle(BoxesPage, "Enable Boxes", "Boxes"); CreateToggle(BoxesPage, "Corner Boxes", "CornerBoxes"); CreateNumberInput(BoxesPage, "Box Thickness", "BoxThickness", 0.5, 6); CreateNumberInput(BoxesPage, "Corner Length", "CornerBoxLength", 6, 40)
CreateSection(HealthPage, "HEALTH"); CreateToggle(HealthPage, "Health Bar", "HealthBar"); CreateToggle(HealthPage, "Health Text", "HealthText"); CreateNumberInput(HealthPage, "Bar Width", "HealthBarWidth", 2, 10)
CreateSection(DistancePage, "DISTANCE"); CreateToggle(DistancePage, "Show Distance", "Distance"); CreateToggle(DistancePage, "Speed ESP", "SpeedESP"); CreateNumberInput(DistancePage, "Text Size", "DistanceTextSize", 8, 18)
CreateSection(FiltersPage, "FILTERS"); CreateToggle(FiltersPage, "Hide Teammates", "HideTeammates"); CreateToggle(FiltersPage, "ESP Enemy Team Only", "EnemyTeamESP"); CreateToggle(FiltersPage, "Distance Alert", "DistanceAlert"); CreateNumberInput(FiltersPage, "Max Distance", "MaxDistance", 0, 10000); CreateNumberInput(FiltersPage, "Alert Range", "DistanceAlertRange", 5, 200)
CreateSection(RadarPage, "RADAR SETTINGS"); CreateToggle(RadarPage, "Enable Radar", "Radar"); CreateNumberInput(RadarPage, "Radar Size", "RadarSize", 80, 300); CreateNumberInput(RadarPage, "Radar Range", "RadarRange", 30, 1000)
CreateSection(HudPage, "HUD ELEMENTS"); CreateToggle(HudPage, "Watermark", "Watermark"); CreateToggle(HudPage, "FPS Counter", "FPS"); CreateToggle(HudPage, "Player Counter", "PlayerCounter"); CreateToggle(HudPage, "Ping Display", "PingDisplay"); CreateToggle(HudPage, "Crosshair", "Crosshair"); CreateToggle(HudPage, "Show Notifications", "ShowToasts")

CreateSection(MiscPage, "SESSION & MOVEMENT")
CreateToggle(MiscPage, "Change Camera FOV", "FOVEnabled"); CreateNumberInput(MiscPage, "FOV Value (Zoom)", "FOVValue", 40, 120)
CreateToggle(MiscPage, "Noclip (Walk through walls)", "Noclip"); CreateToggle(MiscPage, "Speed Hack", "SpeedHack"); CreateNumberInput(MiscPage, "Speed Value", "SpeedValue", 16, 200)
CreateToggle(MiscPage, "No Fall Damage", "NoFallDamage")
CreateToggle(MiscPage, "FPS Booster (Max Performance)", "FPSBooster")
CreateSection(MiscPage, "OPENER BUTTON"); CreateNumberInput(MiscPage, "Button Size (10-100)", "ButtonSize", 10, 100, UpdateButtonSize)

CreateSection(KeybindsPage, "HOTKEYS")
local KeybindButtons = {}
for _, action in ipairs(KeybindActions) do local b = CreateButton(KeybindsPage, " " .. action.label .. ": " .. (Keybinds[action.id] and Keybinds[action.id].Name or "NONE")); b.TextXAlignment = Enum.TextXAlignment.Left; b.MouseButton1Click:Connect(function() ListeningFor = action.id; PlayClick() end); KeybindButtons[action.id] = b end

CreateSection(ConfigPage, "CONFIGURATION")
local ConfigBox = Instance.new("TextBox"); ConfigBox.Size = UDim2.new(1, 0, 0, 100); ConfigBox.BackgroundColor3 = Color3.fromRGB(15, 15, 20); ConfigBox.Text = ""; ConfigBox.TextColor3 = Color3.new(1,1,1); ConfigBox.Font = Enum.Font.Code; ConfigBox.TextSize = 10; ConfigBox.TextWrapped = true; ConfigBox.TextXAlignment = Enum.TextXAlignment.Left; ConfigBox.TextYAlignment = Enum.TextYAlignment.Top; ConfigBox.BorderSizePixel = 0; ConfigBox.Parent = ConfigPage; Corner(ConfigBox, 8)
local ExportBtn = CreateButton(ConfigPage, "Export Settings"); local ImportBtn = CreateButton(ConfigPage, "Import Settings")
ExportBtn.MouseButton1Click:Connect(function() local ok, encoded = pcall(function() return HttpService:JSONEncode(Settings) end); if ok then ConfigBox.Text = encoded; PlayClick() end end)
ImportBtn.MouseButton1Click:Connect(function() local ok, decoded = pcall(function() return HttpService:JSONDecode(ConfigBox.Text) end); if ok and type(decoded) == "table" then for k, v in pairs(decoded) do if Settings[k] ~= nil then Settings[k] = v end end; RecomputeAccent(); UpdateButtonSize(); PlayClick() end end)

CreateSection(LogPage, "ACTIVITY LOG"); local LogLabel = Label(LogPage, "No logs yet.", 10, Color3.fromRGB(150, 150, 160), Enum.Font.Code); LogLabel.Size = UDim2.new(1, 0, 0, 200); LogLabel.TextWrapped = true; LogLabel.TextXAlignment = Enum.TextXAlignment.Left; LogLabel.TextYAlignment = Enum.TextYAlignment.Top; LogLabel.Parent = LogPage
local ClearLogBtn = CreateButton(LogPage, "Clear Log"); ClearLogBtn.MouseButton1Click:Connect(function() LogLabel.Text = "No logs yet."; PlayClick() end)

CreateSection(SettingsPage, "APPEARANCE"); CreateCycleBtn(SettingsPage, "Theme Color", "Theme", ThemeNames, RecomputeAccent); CreateNumberInput(SettingsPage, "GUI Scale", "GUIScale", 0.5, 1.5); CreateToggle(SettingsPage, "Rainbow Accent", "Rainbow"); CreateNumberInput(SettingsPage, "Rainbow Speed", "RainbowSpeed", 0.2, 5)
CreateSection(DebugPage, "SYSTEM"); local ResetBtn = CreateButton(DebugPage, "Reset All Settings"); ResetBtn.MouseButton1Click:Connect(function() for k, v in pairs(Defaults) do Settings[k] = v end; RecomputeAccent(); UpdateButtonSize(); PlayClick() end)

-- ===== OVERLAY & ESP SETUP =====
local WatermarkBg = Instance.new("Frame"); WatermarkBg.BackgroundColor3 = Color3.fromRGB(12, 12, 16); WatermarkBg.BackgroundTransparency = 0.2; WatermarkBg.BorderSizePixel = 0; WatermarkBg.AnchorPoint = Vector2.new(1, 0); WatermarkBg.Position = UDim2.new(1, -16, 0, 16); WatermarkBg.Size = UDim2.fromOffset(240, 26); WatermarkBg.Visible = Settings.Watermark; WatermarkBg.Parent = Overlay; Corner(WatermarkBg, 6); Bind(Stroke(WatermarkBg, Accent, 1), "Color")
local WatermarkLabel = Label(WatermarkBg, "Made by @H3AD-SH0T", 11, Color3.fromRGB(240, 240, 245), Enum.Font.GothamBold); WatermarkLabel.Size = UDim2.new(1, -12, 1, 0); WatermarkLabel.Position = UDim2.fromOffset(6, 0); WatermarkLabel.TextXAlignment = Enum.TextXAlignment.Left; Bind(WatermarkLabel, "TextColor3")
local HudStatsBg = Instance.new("Frame"); HudStatsBg.BackgroundColor3 = Color3.fromRGB(12, 12, 16); HudStatsBg.BackgroundTransparency = 0.2; HudStatsBg.BorderSizePixel = 0; HudStatsBg.AnchorPoint = Vector2.new(1, 0); HudStatsBg.Position = UDim2.new(1, -16, 0, 46); HudStatsBg.Size = UDim2.fromOffset(240, 26); HudStatsBg.Visible = Settings.FPS or Settings.PlayerCounter or Settings.PingDisplay; HudStatsBg.Parent = Overlay; Corner(HudStatsBg, 6); Bind(Stroke(HudStats
