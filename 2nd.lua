local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local SoundService = game:GetService("SoundService")
local HttpService = game:GetService("HttpService")
local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local TextChatService = game:GetService("TextChatService")
local TeleportService = game:GetService("TeleportService")

task.spawn(function()
    task.wait(0.5)
    
    local LocalPlayer = Players.LocalPlayer
    local PlayerGui = LocalPlayer:WaitForChild("PlayerGui", 10)
    local cam = workspace.CurrentCamera or workspace:WaitForChild("Camera", 10)

    local Defaults = {
        Lines = true, Names = false, Skeleton = true, Teams = false, Animated = false,
        FPS = true, PlayerCounter = true, TracerThickness = 1.6, TracerTransparency = 0,
        SkeletonThickness = 1.5, Smoothness = 24, Boxes = false, BoxThickness = 1.5,
        BoxColorMode = "ACCENT", HealthBar = false, HealthText = false, HealthBarWidth = 4,
        Distance = false, DistanceUnit = "STUDS", DistanceTextSize = 11, MaxDistance = 0,
        HideTeammates = false, EnemyTeamESP = false, Radar = false, RadarSize = 140, RadarRange = 150,
        GUIScale = 1, Theme = "RED", Title = "H3AD SH0T",
        Rainbow = false, RainbowSpeed = 1, CustomColor = "", Toasts = true,
        Watermark = true, LayoutMode = "AUTO", Crosshair = false,
        CrosshairStyle = "CROSS", CrosshairColor = "ACCENT", CrosshairSize = 8,
        CrosshairGap = 4, CrosshairThickness = 2, FOVEnabled = false, FOVValue = 90,
        AntiAFK = false, SpeedESP = false, HeadDots = false, HeadDotSize = 5,
        CornerBoxes = false, CornerBoxLength = 14, AutoTargetNearest = false,
        AutoTargetRange = 500, DistanceAlert = false, DistanceAlertRange = 30,
        TargetHighlight = false, AutoRefreshList = false, PingDisplay = false, ESPPreview = false,
        Noclip = false, SpeedHack = false, SpeedValue = 50, ItemESP = false,
        DirectionalArrows = false, AccountAgeESP = false, WeaponESP = false, TargetLaser = false,
        NoFallDamage = false, PlayerChams = false, ShowToasts = true,
        AutoHighlightNearest = false, AutoTracerNearest = false, BackpackESP = false,
        NearestItemESP = false, NearestBackpackESP = false, NearestWeaponESP = false,
        ChatSpy = true, FPSBooster = false, ButtonSize = 50,
        SearchTargetName = "", TargetChams = false, TargetTracer = false, TargetBox = false,
        TargetWeaponESP = false, TargetBackpackESP = false, TargetItemESP = false,
        -- NEW FEATURES
        HitSound = false, AutoRespawn = false, AutoRejoin = false,
        SuperJump = false, BunnyHop = false, LowGravity = false, WalkOnWater = false,
        XRay = false, RemoveParticles = false, NoFog = false,
        Spinbot = false, Headless = false, Invisible = false, GiantMode = false, TinyMode = false,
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
        local btn = Instance.new("TextButton"); btn.Size = UDim2.new(1, -10, 0, 36); btn.BackgroundColor3 = Color3.fromRGB(20, 20, 28); btn.Text = "  " .. name; btn.TextColor3 = Color3.fromRGB(160, 160, 175); btn.Font = Enum.Font.GothamMedium; btn.TextSize = 12; btn.TextXAlignment = Enum.TextXAlignment.Left; btn.AutoButtonColor = false; btn.BorderSizePixel = 0; btn.Parent = Sidebar; Corner(btn, 6)
        local indicator = Instance.new("Frame"); indicator.Size = UDim2.fromOffset(3, 16); indicator.Position = UDim2.fromOffset(4, 10); indicator.BackgroundColor3 = Accent; indicator.BorderSizePixel = 0; indicator.Visible = false; indicator.Parent = btn; Corner(indicator, 2)
        btn.MouseButton1Click:Connect(function() CurrentPage = name; for n, b in pairs(NavButtons) do local isCurrent = (n == name); b.Indicator.Visible = isCurrent; TweenService:Create(b.Button, TweenInfoFast, {BackgroundColor3 = isCurrent and Color3.fromRGB(30, 30, 40) or Color3.fromRGB(20, 20, 28), TextColor3 = isCurrent and Color3.new(1,1,1) or Color3.fromRGB(160, 160, 175)}):Play(); Pages[n].Visible = isCurrent end; PlayClick() end)
        NavButtons[name] = { Button = btn, Indicator = indicator }; return btn
    end
    
    local DashboardPage = CreatePage("DASHBOARD"); local PlayersPage = CreatePage("PLAYERS"); local VisualsPage = CreatePage("VISUALS"); local BoxesPage = CreatePage("BOXES"); local HealthPage = CreatePage("HEALTH"); local DistancePage = CreatePage("DISTANCE"); local FiltersPage = CreatePage("FILTERS"); local RadarPage = CreatePage("RADAR"); local HudPage = CreatePage("HUD"); local MiscPage = CreatePage("MISC"); local KeybindsPage = CreatePage("KEYBINDS"); local ConfigPage = CreatePage("CONFIG"); local LogPage = CreatePage("LOG"); local SettingsPage = CreatePage("SETTINGS"); local DebugPage = CreatePage("DEBUG"); local IntelPage = CreatePage("INTEL")
    -- NEW TABS
    local CombatPage = CreatePage("COMBAT"); local MovementPage = CreatePage("MOVEMENT"); local WorldPage = CreatePage("WORLD"); local FunPage = CreatePage("FUN")
    
    for _, name in ipairs({ "DASHBOARD", "PLAYERS", "VISUALS", "BOXES", "HEALTH", "DISTANCE", "FILTERS", "RADAR", "HUD", "MISC", "COMBAT", "MOVEMENT", "WORLD", "FUN", "KEYBINDS", "CONFIG", "INTEL", "LOG", "SETTINGS", "DEBUG" }) do CreateNav(name) end
    for n, b in pairs(NavButtons) do local isCurrent = (n == "DASHBOARD"); b.Indicator.Visible = isCurrent; b.Button.BackgroundColor3 = isCurrent and Color3.fromRGB(30, 30, 40) or Color3.fromRGB(20, 20, 28); b.Button.TextColor3 = isCurrent and Color3.new(1,1,1) or Color3.fromRGB(160, 160, 175); Pages[n].Visible = isCurrent end

    -- ===== DASHBOARD =====
    CreateSection(DashboardPage, "OVERVIEW"); Label(DashboardPage, "Welcome to H3AD SH0T", 18, Color3.new(1,1,1), Enum.Font.GothamBold).Size = UDim2.new(1, 0, 0, 30)
    CreateSection(DashboardPage, "QUICK TOGGLES"); CreateToggle(DashboardPage, "Tracers", "Lines"); CreateToggle(DashboardPage, "Player Names", "Names"); CreateToggle(DashboardPage, "Skeleton", "Skeleton"); CreateToggle(DashboardPage, "Boxes", "Boxes"); CreateToggle(DashboardPage, "Radar", "Radar")

    -- ===== COMBAT TAB =====
    CreateSection(CombatPage, "COMBAT FEATURES")
    CreateToggle(CombatPage, "Hit Sound (On Damage)", "HitSound")
    CreateToggle(CombatPage, "Auto Respawn", "AutoRespawn")
    CreateToggle(CombatPage, "Auto Rejoin (On Kick)", "AutoRejoin")

    -- ===== MOVEMENT TAB =====
    CreateSection(MovementPage, "MOVEMENT FEATURES")
    CreateToggle(MovementPage, "Super Jump", "SuperJump")
    CreateToggle(MovementPage, "Bunny Hop", "BunnyHop")
    CreateToggle(MovementPage, "Low Gravity", "LowGravity")
    CreateToggle(MovementPage, "Walk on Water", "WalkOnWater")

    -- ===== WORLD TAB =====
    CreateSection(WorldPage, "WORLD FEATURES")
    CreateToggle(WorldPage, "X-Ray Vision (Map)", "XRay")
    CreateToggle(WorldPage, "Remove Particles", "RemoveParticles")
    CreateToggle(WorldPage, "No Fog (Infinite View)", "NoFog")

    -- ===== FUN TAB =====
    CreateSection(FunPage, "FUN & TROLLING")
    CreateToggle(FunPage, "Spinbot", "Spinbot")
    CreateToggle(FunPage, "Headless", "Headless")
    CreateToggle(FunPage, "Invisible", "Invisible")
    CreateToggle(FunPage, "Giant Mode", "GiantMode")
    CreateToggle(FunPage, "Tiny Mode", "TinyMode")

    -- ===== INTEL PAGE =====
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
                local nameBtn = Instance.new("TextButton"); nameBtn.Size = UDim2.new(1, 0, 0, 25); nameBtn.BackgroundColor3 = Color3.fromRGB(0,0,0,0); nameBtn.Text = "  " .. player.DisplayName; nameBtn.TextColor3 = Color3.new(1,1,1); nameBtn.Font = Enum.Font.GothamMedium; nameBtn.TextSize = 12; nameBtn.TextXAlignment = Enum.TextXAlignment.Left; nameBtn.Parent = row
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
    CreateToggle(MiscPage, "No Fall Damage", "NoFallDamage"); CreateToggle(MiscPage, "Anti-AFK", "AntiAFK")
    CreateToggle(MiscPage, "FPS Booster (Max Performance)", "FPSBooster")
    CreateSection(MiscPage, "OPENER BUTTON"); CreateNumberInput(MiscPage, "Button Size (10-100)", "ButtonSize", 10, 100, UpdateButtonSize)

    CreateSection(KeybindsPage, "HOTKEYS")
    local KeybindButtons = {}
    for _, action in ipairs(KeybindActions) do local b = CreateButton(KeybindsPage, "  " .. action.label .. ": " .. (Keybinds[action.id] and Keybinds[action.id].Name or "NONE")); b.TextXAlignment = Enum.TextXAlignment.Left; b.MouseButton1Click:Connect(function() ListeningFor = action.id; PlayClick() end); KeybindButtons[action.id] = b end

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
    local WatermarkLabel = Label(WatermarkBg, "Made by @itsrealsomthing", 11, Color3.fromRGB(240, 240, 245), Enum.Font.GothamBold); WatermarkLabel.Size = UDim2.new(1, -12, 1, 0); WatermarkLabel.Position = UDim2.fromOffset(6, 0); WatermarkLabel.TextXAlignment = Enum.TextXAlignment.Left; Bind(WatermarkLabel, "TextColor3")
    local HudStatsBg = Instance.new("Frame"); HudStatsBg.BackgroundColor3 = Color3.fromRGB(12, 12, 16); HudStatsBg.BackgroundTransparency = 0.2; HudStatsBg.BorderSizePixel = 0; HudStatsBg.AnchorPoint = Vector2.new(1, 0); HudStatsBg.Position = UDim2.new(1, -16, 0, 46); HudStatsBg.Size = UDim2.fromOffset(240, 26); HudStatsBg.Visible = Settings.FPS or Settings.PlayerCounter or Settings.PingDisplay; HudStatsBg.Parent = Overlay; Corner(HudStatsBg, 6); Bind(Stroke(HudStatsBg, Accent, 1), "Color")
    local HudStatsLabel = Label(HudStatsBg, "", 11, Color3.fromRGB(235, 235, 240), Enum.Font.GothamBold); HudStatsLabel.Size = UDim2.new(1, -12, 1, 0); HudStatsLabel.Position = UDim2.fromOffset(6, 0); HudStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
    local CrosshairFrame = Instance.new("Frame"); CrosshairFrame.AnchorPoint = Vector2.new(0.5, 0.5); CrosshairFrame.Position = UDim2.fromScale(0.5, 0.5); CrosshairFrame.Size = UDim2.fromOffset(120, 120); CrosshairFrame.BackgroundTransparency = 1; CrosshairFrame.Visible = Settings.Crosshair; CrosshairFrame.Parent = Overlay
    local ChTop = Instance.new("Frame"); ChTop.BorderSizePixel = 0; ChTop.Parent = CrosshairFrame
    local ChBottom = Instance.new("Frame"); ChBottom.BorderSizePixel = 0; ChBottom.Parent = CrosshairFrame
    local ChLeft = Instance.new("Frame"); ChLeft.BorderSizePixel = 0; ChLeft.Parent = CrosshairFrame
    local ChRight = Instance.new("Frame"); ChRight.BorderSizePixel = 0; ChRight.Parent = CrosshairFrame
    local DistanceAlertLabel = Label(Overlay, "", 11, Color3.fromRGB(255, 80, 80), Enum.Font.GothamBold); DistanceAlertLabel.AnchorPoint = Vector2.new(0.5, 0); DistanceAlertLabel.Position = UDim2.new(0.5, 0, 0, 50); DistanceAlertLabel.Size = UDim2.fromOffset(200, 24); DistanceAlertLabel.BackgroundColor3 = Color3.fromRGB(25, 10, 10); DistanceAlertLabel.BackgroundTransparency = 0.2; DistanceAlertLabel.Visible = false; Corner(DistanceAlertLabel, 6); Stroke(DistanceAlertLabel, Color3.fromRGB(255, 65, 80), 1)
    local RadarFrame = Instance.new("Frame"); RadarFrame.AnchorPoint = Vector2.new(1, 0); RadarFrame.Position = UDim2.new(1, -16, 0, 80); RadarFrame.Size = UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize); RadarFrame.BackgroundColor3 = Color3.fromRGB(10, 10, 15); RadarFrame.BackgroundTransparency = 0.2; RadarFrame.BorderSizePixel = 0; RadarFrame.Visible = Settings.Radar; RadarFrame.Parent = Overlay; Corner(RadarFrame, 99); Stroke(RadarFrame, Accent, 2); RadarFrame.ClipsDescendants = true
    for i = 1, 3 do local ring = Instance.new("Frame"); ring.Size = UDim2.fromScale(i/3, i/3); ring.Position = UDim2.fromScale(0.5 - i/6, 0.5 - i/6); ring.BackgroundTransparency = 1; ring.BorderSizePixel = 0; ring.Parent = RadarFrame; Stroke(ring, Color3.fromRGB(255,255,255), 0.5).Transparency = 0.8 end
    local hLine = Instance.new("Frame"); hLine.Size = UDim2.new(1, 0, 0, 1); hLine.Position = UDim2.new(0, 0, 0.5, 0); hLine.BackgroundColor3 = Color3.new(1,1,1); hLine.BackgroundTransparency = 0.7; hLine.BorderSizePixel = 0; hLine.Parent = RadarFrame
    local vLine = Instance.new("Frame"); vLine.Size = UDim2.new(0, 1, 1, 0); vLine.Position = UDim2.new(0.5, 0, 0, 0); vLine.BackgroundColor3 = Color3.new(1,1,1); vLine.BackgroundTransparency = 0.7; vLine.BorderSizePixel = 0; vLine.Parent = RadarFrame
    local meDot = Instance.new("Frame"); meDot.AnchorPoint = Vector2.new(0.5, 0.5); meDot.Size = UDim2.fromOffset(8, 8); meDot.Position = UDim2.new(0.5, 0, 0.5, 0); meDot.BackgroundColor3 = Color3.new(1,1,1); meDot.BorderSizePixel = 0; meDot.ZIndex = 3; meDot.Parent = RadarFrame; Corner(meDot, 99); Stroke(meDot, Accent, 1)
    local RadarBlips = {}
    local function GetRadarBlip(userId) if RadarBlips[userId] then return RadarBlips[userId] end; local dot = Instance.new("Frame"); dot.AnchorPoint = Vector2.new(0.5, 0.5); dot.Size = UDim2.fromOffset(6, 6); dot.BorderSizePixel = 0; dot.ZIndex = 4; dot.Visible = false; dot.Parent = RadarFrame; Corner(dot, 99); local glow = Instance.new("UIStroke"); glow.Color = Accent; glow.Thickness = 2; glow.Transparency = 0.5; glow.Parent = dot; RadarBlips[userId] = dot; return dot end

    local ArrowContainer = Instance.new("Frame"); ArrowContainer.Size = UDim2.fromScale(1, 1); ArrowContainer.BackgroundTransparency = 1; ArrowContainer.Parent = Overlay
    local TargetArrow = Instance.new("Frame"); TargetArrow.BackgroundTransparency = 1; TargetArrow.Size = UDim2.fromOffset(40, 40); TargetArrow.AnchorPoint = Vector2.new(0.5, 0.5); TargetArrow.Visible = false; TargetArrow.Parent = ArrowContainer
    local taBody = Instance.new("Frame"); taBody.Size = UDim2.fromOffset(20, 6); taBody.Position = UDim2.new(0, 0, 0.5, -3); taBody.BackgroundColor3 = Accent; taBody.BorderSizePixel = 0; taBody.Parent = TargetArrow; Corner(taBody, 3)
    local taHead = Instance.new("Frame"); taHead.Size = UDim2.fromOffset(10, 10); taHead.Position = UDim2.new(0, 18, 0.5, -5); taHead.Rotation = 45; taHead.BackgroundColor3 = Accent; taHead.BorderSizePixel = 0; taHead.Parent = TargetArrow; Corner(taHead, 2)
    local currentArrowRot = 0

    local ItemHighlights = {}
    local function IsWeaponOrTool(obj) return obj:IsA("Tool") end
    local function AddItemHighlight(obj) if not ItemHighlights[obj] then local h = Instance.new("Highlight"); h.FillColor = Accent; h.OutlineColor = Color3.new(1,1,1); h.FillTransparency = 0.4; h.OutlineTransparency = 0; h.Parent = obj; ItemHighlights[obj] = h end end
    local function RemoveItemHighlight(obj) if ItemHighlights[obj] then pcall(function() ItemHighlights[obj]:Destroy() end); ItemHighlights[obj] = nil end end
    workspace.DescendantAdded:Connect(function(obj) if (Settings.ItemESP or Settings.NearestItemESP or Settings.TargetItemESP) and IsWeaponOrTool(obj) then AddItemHighlight(obj) end end)
    workspace.DescendantRemoving:Connect(function(obj) RemoveItemHighlight(obj) end)

    local TargetLaserLine = Instance.new("Frame"); TargetLaserLine.AnchorPoint = Vector2.new(0.5, 0.5); TargetLaserLine.BorderSizePixel = 0; TargetLaserLine.BackgroundColor3 = Accent; TargetLaserLine.BackgroundTransparency = 0.3; TargetLaserLine.ZIndex = 5; TargetLaserLine.Parent = Overlay; Stroke(TargetLaserLine, Accent, 1)

    local function DrawLineFrame(frame, p1, p2, thickness, color, transparency) local delta = p2 - p1; local len = delta.Magnitude; if len < 1 then frame.Visible = false; return end; frame.Visible = true; frame.Size = UDim2.fromOffset(len, math.max(1, thickness)); frame.Position = UDim2.fromOffset((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5); frame.Rotation = math.deg(math.atan2(delta.Y, delta.X)); frame.BackgroundColor3 = color; frame.BackgroundTransparency = math.clamp(transparency or 0, 0, 0.98) end
    local function DrawCorner(vFrame, hFrame, x, y, w, h, cornerLen, thickness, color, isBottom, isRight) local t = math.max(1, thickness); local cl = math.min(cornerLen, w * 0.4, h * 0.4); vFrame.Size = UDim2.fromOffset(t, cl); vFrame.BackgroundColor3 = color; vFrame.BackgroundTransparency = 0; hFrame.Size = UDim2.fromOffset(cl, t); hFrame.BackgroundColor3 = color; hFrame.BackgroundTransparency = 0; vFrame.Position = isBottom and UDim2.fromOffset(x - t/2, y + h - cl) or UDim2.fromOffset(x - t/2, y); hFrame.Position = isRight and UDim2.fromOffset(x + w - cl, y - t/2 + (isBottom and h or 0)) or UDim2.fromOffset(x, y - t/2 + (isBottom and h or 0)); vFrame.Visible = true; hFrame.Visible = true end

    local EspContainer = Instance.new("Frame"); EspContainer.Size = UDim2.fromScale(1, 1); EspContainer.BackgroundTransparency = 1; EspContainer.Parent = Overlay
    local PlayerEsp = {}
    local function CreateEspObjects(userId)
        local holder = Instance.new("Frame"); holder.BackgroundTransparency = 1; holder.Size = UDim2.fromScale(1, 1); holder.Visible = false; holder.Parent = EspContainer
        local box = Instance.new("Frame"); box.BackgroundTransparency = 1; box.Parent = holder; local boxStroke = Stroke(box, Accent, Settings.BoxThickness)
        local corners = {}; for _, pos in ipairs({"TL","TR","BL","BR"}) do corners[pos.."_v"] = Instance.new("Frame"); corners[pos.."_v"].BorderSizePixel = 0; corners[pos.."_v"].Visible = false; corners[pos.."_v"].Parent = holder; corners[pos.."_h"] = Instance.new("Frame"); corners[pos.."_h"].BorderSizePixel = 0; corners[pos.."_h"].Visible = false; corners[pos.."_h"].Parent = holder end
        local hpBack = Instance.new("Frame"); hpBack.BackgroundColor3 = Color3.fromRGB(20,20,25); hpBack.BorderSizePixel = 0; hpBack.Parent = holder
        local hpFill = Instance.new("Frame"); hpFill.BackgroundColor3 = Color3.fromRGB(75,230,125); hpFill.BorderSizePixel = 0; hpFill.Parent = hpBack
        local infoLabel = Label(holder, "", 11, Color3.new(1,1,1), Enum.Font.GothamBold); infoLabel.TextStrokeTransparency = 0.5; infoLabel.TextStrokeColor3 = Color3.new(0,0,0)
        local ageLabel = Label(holder, "", 9, Color3.fromRGB(200,200,210), Enum.Font.GothamBold); ageLabel.TextStrokeTransparency = 0.8; ageLabel.TextStrokeColor3 = Color3.new(0,0,0)
        local tracer = Instance.new("Frame"); tracer.AnchorPoint = Vector2.new(0.5,0.5); tracer.BorderSizePixel = 0; tracer.Parent = holder
        local headDot = Instance.new("Frame"); headDot.AnchorPoint = Vector2.new(0.5,0.5); headDot.BorderSizePixel = 0; headDot.Visible = false; headDot.Parent = holder; Corner(headDot, 99)
        local boneLines = {}; for i = 1, 16 do local bLine = Instance.new("Frame"); bLine.AnchorPoint = Vector2.new(0.5,0.5); bLine.BorderSizePixel = 0; bLine.Parent = holder; boneLines[i] = bLine end
        local entry = { holder = holder, box = box, boxStroke = boxStroke, corners = corners, hpBack = hpBack, hpFill = hpFill, infoLabel = infoLabel, ageLabel = ageLabel, tracer = tracer, headDot = headDot, boneLines = boneLines, smoothPos = nil, weaponName = nil, weaponTime = 0, backpackNames = nil }; PlayerEsp[userId] = entry; return entry
    end

    -- ===== FLOATING OPEN BUTTON =====
    local ToggleGui = Instance.new("ScreenGui"); ToggleGui.Name = "H3AD_SH0T_TOGGLE"; ToggleGui.ResetOnSpawn = false; ToggleGui.IgnoreGuiInset = true; ToggleGui.DisplayOrder = 100001; ToggleGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling; ToggleGui.Parent = PlayerGui
    FloatingButton = Instance.new("TextButton"); FloatingButton.AnchorPoint = Vector2.new(0, 0.5); FloatingButton.Position = UDim2.new(0, 20, 0.5, 0); FloatingButton.BackgroundColor3 = Color3.fromRGB(20, 20, 28); FloatingButton.Text = "H3"; FloatingButton.TextColor3 = Accent; FloatingButton.Font = Enum.Font.GothamBlack; FloatingButton.AutoButtonColor = false; FloatingButton.Active = true; FloatingButton.Parent = ToggleGui; Corner(FloatingButton, 99); FloatingStroke = Stroke(FloatingButton, Accent, 2)
    UpdateButtonSize()
    do
        local fbDragging, fbDragInput, fbDragStart, fbStartPos = false, nil, nil, nil
        FloatingButton.InputBegan:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then fbDragging = true; fbDragInput = input; fbDragStart = input.Position; fbStartPos = FloatingButton.Position end end)
        Connect(UserInputService.InputChanged, function(input) if fbDragging and input == fbDragInput then local d = input.Position - fbDragStart; FloatingButton.Position = UDim2.new(fbStartPos.X.Scale, fbStartPos.X.Offset + d.X, fbStartPos.Y.Scale, fbStartPos.Y.Offset + d.Y) end end)
        Connect(UserInputService.InputEnded, function(input) if input == fbDragInput then fbDragging = false; fbDragInput = nil end end)
    end
    local fbClickStart = nil
    FloatingButton.MouseButton1Down:Connect(function() fbClickStart = os.clock() end)
    FloatingButton.MouseButton1Click:Connect(function() if fbClickStart and (os.clock() - fbClickStart) < 0.3 then Window.Visible = not Window.Visible; PlayClick() end; fbClickStart = nil end)

    local minimized = false
    MinimizeBtn.MouseButton1Click:Connect(function() minimized = not minimized; Sidebar.Visible = not minimized; PageArea.Visible = not minimized; Window.Size = minimized and UDim2.fromOffset(CurrentWidth, 45) or UDim2.fromOffset(CurrentWidth, CurrentHeight); PlayClick() end)
    CloseBtn.MouseButton1Click:Connect(function() Running = false; for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end; pcall(function() Gui:Destroy(); Overlay:Destroy(); ToggleGui:Destroy() end); PlayClick() end)

    local function SetupNoFall(hum) if hum then hum.StateChanged:Connect(function(_, new) if Settings.NoFallDamage and new == Enum.HumanoidStateType.Landed then hum:ChangeState(Enum.HumanoidStateType.Running) end end) end end
    LocalPlayer.CharacterAdded:Connect(function(char) SetupNoFall(char:WaitForChild("Humanoid", 5)) end)
    if LocalPlayer.Character then SetupNoFall(LocalPlayer.Character:FindFirstChildOfClass("Humanoid")) end

    Players.PlayerRemoving:Connect(function(player)
        local uid = player.UserId; local entry = PlayerEsp[uid]
        if entry then if entry.holder and entry.holder.Parent then entry.holder:Destroy() end; PlayerEsp[uid] = nil end
        local blip = RadarBlips[uid]; if blip and blip.Parent then blip:Destroy() end; RadarBlips[uid] = nil
        if CurrentTarget == uid then CurrentTarget = "ALL" end
        if SpectatingPlayer == player then SpectatingPlayer = nil; cam.CameraType = Enum.CameraType.Custom end
    end)

    local savedLightingProps = {}
    local function ApplyFPSBoost(enable)
        if enable then
            savedLightingProps.GlobalShadows = Lighting.GlobalShadows; savedLightingProps.Technology = Lighting.Technology
            Lighting.GlobalShadows = false; Lighting.Technology = Enum.Technology.Compatibility
            for _, v in ipairs(Lighting:GetDescendants()) do if v:IsA("Atmosphere") or v:IsA("BlurEffect") or v:IsA("BloomEffect") or v:IsA("ColorCorrectionEffect") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") then if savedLightingProps[v] == nil then savedLightingProps[v] = v.Enabled end; v.Enabled = false end end
        else
            if savedLightingProps.GlobalShadows ~= nil then Lighting.GlobalShadows = savedLightingProps.GlobalShadows end
            if savedLightingProps.Technology ~= nil then Lighting.Technology = savedLightingProps.Technology end
            for obj, state in pairs(savedLightingProps) do if typeof(obj) == "Instance" and obj.Parent then obj.Enabled = state end end
            savedLightingProps = {}
        end
    end

    -- ===== NEW FEATURE LOGIC =====
    local function ApplyMovementFeatures()
        local myChar = LocalPlayer.Character
        if not myChar then return end
        local hum = myChar:FindFirstChildOfClass("Humanoid")
        local root = myChar:FindFirstChild("HumanoidRootPart")
        if not hum or not root then return end

        -- Low Gravity
        if Settings.LowGravity then
            workspace.Gravity = 50
        else
            workspace.Gravity = 196.2
        end

        -- Walk on Water
        if Settings.WalkOnWater then
            for _, part in pairs(workspace:GetDescendants()) do
                if part:IsA("BasePart") and part.Material == Enum.Material.Water then
                    part.CanCollide = true
                end
            end
        end
    end

    local function ApplyFunFeatures()
        local myChar = LocalPlayer.Character
        if not myChar then return end
        
        -- Headless
        local head = myChar:FindFirstChild("Head")
        if head then
            head.Transparency = Settings.Headless and 1 or 0
            local face = head:FindFirstChild("face")
            if face then face.Transparency = Settings.Headless and 1 or 0 end
        end

        -- Invisible
        for _, part in pairs(myChar:GetDescendants()) do
            if part:IsA("BasePart") or part:IsA("MeshPart") then
                part.Transparency = Settings.Invisible and 1 or 0
            end
        end

        -- Giant / Tiny
        local hum = myChar:FindFirstChildOfClass("Humanoid")
        if hum then
            if Settings.GiantMode then
                hum.HeadScale = 2; hum.BodyDepthScale = 2; hum.BodyHeightScale = 2; hum.BodyWidthScale = 2
            elseif Settings.TinyMode then
                hum.HeadScale = 0.5; hum.BodyDepthScale = 0.5; hum.BodyHeightScale = 0.5; hum.BodyWidthScale = 0.5
            else
                hum.HeadScale = 1; hum.BodyDepthScale = 1; hum.BodyHeightScale = 1; hum.BodyWidthScale = 1
            end
        end
    end

    local function ApplyWorldFeatures()
        -- No Fog
        if Settings.NoFog then
            Lighting.FogEnd = 100000
            Lighting.FogStart = 0
        else
            Lighting.FogEnd = 1000 -- Default varies, but this is safe
        end

        -- Remove Particles
        if Settings.RemoveParticles then
            for _, v in ipairs(workspace:GetDescendants()) do
                if v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail") then
                    v.Enabled = false
                end
            end
        else
            for _, v in ipairs(workspace:GetDescendants()) do
                if v:IsA("ParticleEmitter") or v:IsA("Beam") or v:IsA("Trail") then
                    v.Enabled = true
                end
            end
        end
    end

    -- Auto Respawn & Rejoin Hooks
    LocalPlayer.CharacterAdded:Connect(function(char)
        local hum = char:WaitForChild("Humanoid")
        hum.Died:Connect(function()
            if Settings.AutoRespawn then
                task.wait(1)
                LocalPlayer:LoadCharacter()
            end
        end)
    end)

    -- ===== RENDER LOOP =====
    local lastFPS, lastPlayerCount = 0, 0; local lastFOV = nil; local itemCheckTimer = 0
    Connect(RunService.RenderStepped, function(dt)
        if not Running then return end
        if Settings.Rainbow then Accent = Color3.fromHSV((os.clock() * Settings.RainbowSpeed * 0.25) % 1, 0.8, 1); RecomputeAccent() end
        FrameCount = FrameCount + 1; FPSTimer = FPSTimer + dt; if FPSTimer >= 1 then FPSValue = FrameCount; FrameCount = 0; FPSTimer = 0 end
        
        local wantFOV = Settings.FOVEnabled and Settings.FOVValue or 70; if wantFOV ~= lastFOV then cam.FieldOfView = wantFOV; lastFOV = wantFOV end
        if ToastFrame.Visible and os.clock() > ToastEndTime and not ToastAnimating then ToastAnimating = true; TweenService:Create(ToastFrame, TweenInfo.new(0.3, Enum.EasingStyle.Quint, Enum.EasingDirection.In), { Position = UDim2.new(0.5, 0, 0, 20), BackgroundTransparency = 1 }):Play(); task.delay(0.3, function() ToastFrame.Visible = false; ToastAnimating = false end) end

        -- Run new features
        ApplyMovementFeatures()
        ApplyFunFeatures()
        ApplyWorldFeatures()

        -- Spinbot
        if Settings.Spinbot and LocalPlayer.Character and LocalPlayer.Character:FindFirstChild("HumanoidRootPart") then
            LocalPlayer.Character.HumanoidRootPart.CFrame = LocalPlayer.Character.HumanoidRootPart.CFrame * CFrame.Angles(0, math.rad(20), 0)
        end

        -- Super Jump
        if Settings.SuperJump and LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
            LocalPlayer.Character:FindFirstChildOfClass("Humanoid").JumpPower = 150
        else
            if LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid") then
                LocalPlayer.Character:FindFirstChildOfClass("Humanoid").JumpPower = 50
            end
        end

        CrosshairFrame.Visible = Settings.Crosshair
        local col = Settings.CrosshairColor == "ACCENT" and Accent or (Settings.CrosshairColor == "WHITE" and Color3.new(1,1,1) or (Settings.CrosshairColor == "GREEN" and Color3.fromRGB(75,230,125) or (Settings.CrosshairColor == "RED" and Color3.fromRGB(255,65,80) or Color3.fromRGB(70,220,255))))
        local isCross = (Settings.CrosshairStyle == "CROSS"); ChTop.Visible = isCross; ChBottom.Visible = isCross; ChLeft.Visible = isCross; ChRight.Visible = isCross
        if isCross then
            local size, gap, thick = Settings.CrosshairSize, Settings.CrosshairGap, Settings.CrosshairThickness
            ChTop.BackgroundColor3 = col; ChBottom.BackgroundColor3 = col; ChLeft.BackgroundColor3 = col; ChRight.BackgroundColor3 = col
            ChTop.Size = UDim2.fromOffset(thick, size); ChTop.Position = UDim2.new(0.5, -thick/2, 0.5, -(gap+size)); ChBottom.Size = UDim2.fromOffset(thick, size); ChBottom.Position = UDim2.new(0.5, -thick/2, 0.5, gap)
            ChLeft.Size = UDim2.fromOffset(size, thick); ChLeft.Position = UDim2.new(0.5, -(gap+size), 0.5, -thick/2); ChRight.Size = UDim2.fromOffset(size, thick); ChRight.Position = UDim2.new(0.5, gap, 0.5, -thick/2)
        end

        WatermarkBg.Visible = Settings.Watermark; HudStatsBg.Visible = Settings.FPS or Settings.PlayerCounter or Settings.PingDisplay
        if FPSValue ~= lastFPS or #Players:GetPlayers() ~= lastPlayerCount then local hudParts = {}; if Settings.FPS then table.insert(hudParts, "FPS: " .. tostring(FPSValue)) end; if Settings.PlayerCounter then table.insert(hudParts, "PLAYERS: " .. tostring(#Players:GetPlayers())) end; if Settings.PingDisplay then table.insert(hudParts, "PING: 0ms") end; HudStatsLabel.Text = table.concat(hudParts, "  |  "); lastFPS = FPSValue; lastPlayerCount = #Players:GetPlayers() end
        RadarFrame.Visible = Settings.Radar; RadarFrame.Size = UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize)

        local myChar = LocalPlayer.Character; local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart"); local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
        if myRoot and myHum then if Settings.Noclip then for _, part in pairs(myChar:GetDescendants()) do if part:IsA("BasePart") then part.CanCollide = false end end end; myHum.WalkSpeed = Settings.SpeedHack and Settings.SpeedValue or 16 end

        if Settings.AutoTargetNearest and myRoot then local closestDist, closestPlayer = Settings.AutoTargetRange, nil; for _, player in ipairs(Players:GetPlayers()) do if player ~= LocalPlayer then local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart"); if root then local dist = (root.Position - myRoot.Position).Magnitude; if dist < closestDist then closestDist = dist; closestPlayer = player end end end end; if closestPlayer then CurrentTarget = closestPlayer.UserId end end

        if SpectatingPlayer then local targetChar = SpectatingPlayer.Character; local targetRoot = targetChar and targetChar:FindFirstChild("HumanoidRootPart"); if targetRoot then local targetPos = targetRoot.Position; local offset = Vector3.new(math.cos(SpectatePitch) * math.sin(SpectateYaw) * SpectateDistance, math.sin(SpectatePitch) * SpectateDistance + 2, math.cos(SpectatePitch) * math.cos(SpectateYaw) * SpectateDistance); cam.CFrame = CFrame.new(targetPos + offset, targetPos + Vector3.new(0, 2, 0)) end else if cam.CameraType ~= Enum.CameraType.Custom then cam.CameraType = Enum.CameraType.Custom end end

        local closestAlertPlayer, closestAlertDist = nil, math.huge
        if Settings.DistanceAlert and myRoot then for _, player in ipairs(Players:GetPlayers()) do if player ~= LocalPlayer then local char = player.Character; local hum = char and char:FindFirstChildOfClass("Humanoid"); local root = char and char:FindFirstChild("HumanoidRootPart"); if char and hum and hum.Health > 0 and root and not (Settings.HideTeammates and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team) then local dist = (root.Position - myRoot.Position).Magnitude; if dist < Settings.DistanceAlertRange and dist < closestAlertDist then closestAlertDist = dist; closestAlertPlayer = player end end end end end
        if closestAlertPlayer then DistanceAlertLabel.Visible = true; local dVal = (Settings.DistanceUnit == "METERS") and (closestAlertDist * 0.28) or closestAlertDist; DistanceAlertLabel.Text = "⚠ " .. closestAlertPlayer.Name .. " • " .. string.format("%.0f", dVal) .. ((Settings.DistanceUnit == "METERS") and "m" or "st") else DistanceAlertLabel.Visible = false end

        TargetLaserLine.Visible = false; local targetPlayerObj = nil
        if Settings.TargetLaser and CurrentTarget ~= "ALL" then targetPlayerObj = Players:GetPlayerByUserId(CurrentTarget) end
        if targetPlayerObj and targetPlayerObj.Character and targetPlayerObj.Character:FindFirstChild("HumanoidRootPart") and myRoot then local myScreenPos = cam:WorldToViewportPoint(myRoot.Position); local targetScreenPos = cam:WorldToViewportPoint(targetPlayerObj.Character.HumanoidRootPart.Position); if myScreenPos.Z > 0 and targetScreenPos.Z > 0 then TargetLaserLine.Visible = true; DrawLineFrame(TargetLaserLine, Vector2.new(myScreenPos.X, myScreenPos.Y), Vector2.new(targetScreenPos.X, targetScreenPos.Y), 3, Accent, 0.4) end end

        local vpSize = cam.ViewportSize; local camPos = cam.CFrame.Position; local camFwd = cam.CFrame.LookVector; local camRight = cam.CFrame.RightVector
        local nearestPlayer, nearestDist = nil, math.huge
        if Settings.AutoHighlightNearest or Settings.AutoTracerNearest or Settings.DirectionalArrows or Settings.NearestItemESP or Settings.NearestBackpackESP or Settings.NearestWeaponESP then for _, p in ipairs(Players:GetPlayers()) do if p ~= LocalPlayer then local r = p.Character and p.Character:FindFirstChild("HumanoidRootPart"); if r and myRoot then local d = (r.Position - myRoot.Position).Magnitude; if d < nearestDist then nearestDist = d; nearestPlayer = p end end end end end

        local searchedTargetPlayer = nil
        if (Settings.TargetChams or Settings.TargetTracer or Settings.TargetBox or Settings.TargetWeaponESP or Settings.TargetBackpackESP or Settings.TargetItemESP) and Settings.SearchTargetName ~= "" then
            local targetName = string.lower(Settings.SearchTargetName)
            for _, p in ipairs(Players:GetPlayers()) do if string.lower(p.DisplayName) == targetName or string.lower(p.Name) == targetName then searchedTargetPlayer = p; break end end
        end

        TargetArrow.Visible = false
        if Settings.DirectionalArrows and nearestPlayer then local tRoot = nearestPlayer.Character and nearestPlayer.Character:FindFirstChild("HumanoidRootPart"); if tRoot then local _, onScreen = cam:WorldToViewportPoint(tRoot.Position); if not onScreen then local toTarget = tRoot.Position - camPos; local dotF = toTarget:Dot(camFwd); local dotR = toTarget:Dot(camRight); local targetRot = math.deg(math.atan2(dotR, dotF)) - 90; local diff = targetRot - currentArrowRot; while diff > 180 do diff = diff - 360 end; while diff < -180 do diff = diff + 360 end; currentArrowRot = currentArrowRot + diff * math.clamp(dt * 12, 0, 1); TargetArrow.Visible = true; TargetArrow.Position = UDim2.fromOffset(vpSize.X / 2, vpSize.Y - 60); TargetArrow.Rotation = currentArrowRot; taBody.BackgroundColor3 = Accent; taHead.BackgroundColor3 = Accent else currentArrowRot = 0 end end end

        itemCheckTimer = itemCheckTimer + dt; local showGlobalItems = Settings.ItemESP; local showNearestItems = Settings.NearestItemESP and nearestPlayer and nearestPlayer.Character and nearestPlayer.Character:FindFirstChild("HumanoidRootPart"); local showTargetItems = Settings.TargetItemESP and searchedTargetPlayer and searchedTargetPlayer.Character and searchedTargetPlayer.Character:FindFirstChild("HumanoidRootPart")
        if itemCheckTimer >= 0.5 then
            itemCheckTimer = 0
            for obj, highlight in pairs(ItemHighlights) do
                if not obj:IsDescendantOf(workspace) then ItemHighlights[obj] = nil; continue end
                if showGlobalItems then highlight.FillTransparency = 0.4; highlight.OutlineTransparency = 0
                elseif showNearestItems then local pos = nil; if obj:IsA("BasePart") then pos = obj.Position elseif obj:FindFirstChild("Handle") and obj.Handle:IsA("BasePart") then pos = obj.Handle.Position elseif obj:IsA("Model") and obj.PrimaryPart then pos = obj.PrimaryPart.Position end; if pos then local dist = (pos - nearestPlayer.Character.HumanoidRootPart.Position).Magnitude; if dist < 60 then highlight.FillTransparency = 0.4; highlight.OutlineTransparency = 0 else highlight.FillTransparency = 1; highlight.OutlineTransparency = 1 end else highlight.FillTransparency = 1; highlight.OutlineTransparency = 1 end
                elseif showTargetItems then local pos = nil; if obj:IsA("BasePart") then pos = obj.Position elseif obj:FindFirstChild("Handle") and obj.Handle:IsA("BasePart") then pos = obj.Handle.Position elseif obj:IsA("Model") and obj.PrimaryPart then pos = obj.PrimaryPart.Position end; if pos then local dist = (pos - searchedTargetPlayer.Character.HumanoidRootPart.Position).Magnitude; if dist < 60 then highlight.FillTransparency = 0.4; highlight.OutlineTransparency = 0 else highlight.FillTransparency = 1; highlight.OutlineTransparency = 1 end else highlight.FillTransparency = 1; highlight.OutlineTransparency = 1 end
                else highlight.FillTransparency = 1; highlight.OutlineTransparency = 1 end
            end
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local entry = PlayerEsp[player.UserId] or CreateEspObjects(player.UserId); local blip = GetRadarBlip(player.UserId); local char = player.Character; local hum = char and char:FindFirstChildOfClass("Humanoid"); local root = char and char:FindFirstChild("HumanoidRootPart"); local head = char and char:FindFirstChild("Head")
                local tracked = char and hum and hum.Health > 0 and root and cam
                if not tracked then entry.holder.Visible = false; blip.Visible = false; continue end
                local distStuds = myRoot and (root.Position - myRoot.Position).Magnitude or 0
                if not Settings.ESPPreview then if Settings.HideTeammates and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team then entry.holder.Visible = false; blip.Visible = false; continue end; if Settings.EnemyTeamESP and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team then entry.holder.Visible = false; blip.Visible = false; continue end; if Settings.MaxDistance > 0 and distStuds > Settings.MaxDistance then entry.holder.Visible = false; blip.Visible = false; continue end end
                
                local targetName = string.lower(Settings.SearchTargetName)
                local isSearchedTarget = (targetName ~= "" and (string.lower(player.DisplayName) == targetName or string.lower(player.Name) == targetName))
                local isTarget = (Settings.TargetHighlight and player.UserId == CurrentTarget); local isNearest = (player == nearestPlayer); local color = isTarget and HighlightColor or Accent
                if isSearchedTarget then color = HighlightColor end

                local showCham = Settings.PlayerChams or (Settings.AutoHighlightNearest and isNearest) or (Settings.TargetChams and isSearchedTarget)
                local existingCham = char:FindFirstChild("H3Highlight")
                if showCham then
                    if not existingCham then
                        existingCham = Instance.new("Highlight"); existingCham.Name = "H3Highlight"; existingCham.OutlineColor = Color3.new(1,1,1); existingCham.FillTransparency = 0.6; existingCham.OutlineTransparency = 0; existingCham.Parent = char
                    end
                    if existingCham.FillColor ~= color then existingCham.FillColor = color end
                else
                    if existingCham then existingCham:Destroy() end
                end

                if Settings.Radar and myRoot then local rel = root.Position - myRoot.Position; local yaw = math.atan2(-camFwd.X, -camFwd.Z); local cosY, sinY = math.cos(-yaw), math.sin(-yaw); local rx = (rel.X * cosY - rel.Z * sinY) / math.max(1, Settings.RadarRange) * (Settings.RadarSize/2); local rz = (rel.X * sinY + rel.Z * cosY) / math.max(1, Settings.RadarRange) * (Settings.RadarSize/2); local mag = math.sqrt(rx * rx + rz * rz); local maxR = (Settings.RadarSize/2) - 4; if mag > maxR then rx = rx / mag * maxR; rz = rz / mag * maxR end; blip.Visible = true; blip.Position = UDim2.new(0.5, rx, 0.5, rz); blip.BackgroundColor3 = color else blip.Visible = false end
                local alpha = 1 - math.exp(-math.clamp(Settings.Smoothness, 1, 60) * dt); entry.smoothPos = entry.smoothPos and entry.smoothPos:Lerp(root.Position, alpha) or root.Position
                local topWorld = (head and head.Position or (entry.smoothPos + Vector3.new(0, 2.5, 0))) + Vector3.new(0, 0.6, 0); local botWorld = entry.smoothPos - Vector3.new(0, 3, 0)
                local rootScreen, rootOnScreen = cam:WorldToViewportPoint(entry.smoothPos); local topScreen = cam:WorldToViewportPoint(topWorld); local botScreen = cam:WorldToViewportPoint(botWorld)
                if not rootOnScreen or rootScreen.Z <= 0 then entry.holder.Visible = false; continue end
                entry.holder.Visible = true; local boxHeight = math.clamp(math.abs(botScreen.Y - topScreen.Y), 14, 500); local boxWidth = math.clamp(boxHeight * 0.58, 10, 350); local centerX = rootScreen.X; local centerY = (topScreen.Y + botScreen.Y) * 0.5; local useCorners = Settings.CornerBoxes and not Settings.Boxes
                local showBox = Settings.Boxes or (Settings.TargetBox and isSearchedTarget); entry.box.Visible = showBox and not useCorners
                if showBox and not useCorners then entry.box.Size = UDim2.fromOffset(boxWidth, boxHeight); entry.box.Position = UDim2.fromOffset(centerX - boxWidth * 0.5, centerY - boxHeight * 0.5); entry.boxStroke.Color = color; entry.boxStroke.Thickness = Settings.BoxThickness end
                if useCorners then local cl = Settings.CornerBoxLength; local t = Settings.BoxThickness; local x = centerX - boxWidth * 0.5; local y = centerY - boxHeight * 0.5; DrawCorner(entry.corners.TL_v, entry.corners.TL_h, x, y, boxWidth, boxHeight, cl, t, color, false, false); DrawCorner(entry.corners.TR_v, entry.corners.TR_h, x + boxWidth, y, boxWidth, boxHeight, cl, t, color, false, true); DrawCorner(entry.corners.BL_v, entry.corners.BL_h, x, y + boxHeight, boxWidth, boxHeight, cl, t, color, true, false); DrawCorner(entry.corners.BR_v, entry.corners.BR_h, x + boxWidth, y + boxHeight, boxWidth, boxHeight, cl, t, color, true, true) else for _, c in pairs(entry.corners) do c.Visible = false end end
                entry.hpBack.Visible = Settings.HealthBar
                if Settings.HealthBar then local ratio = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1); local barW = Settings.HealthBarWidth; entry.hpBack.Size = UDim2.fromOffset(barW, boxHeight); entry.hpBack.Position = UDim2.fromOffset(centerX - boxWidth * 0.5 - barW - 4, centerY - boxHeight * 0.5); entry.hpFill.Size = UDim2.new(1, 0, ratio, 0); entry.hpFill.Position = UDim2.new(0, 0, 1 - ratio, 0); entry.hpFill.BackgroundColor3 = Color3.fromRGB(255, 65, 80):Lerp(Color3.fromRGB(75, 230, 125), ratio) end
                
                local showWeapon = Settings.WeaponESP or (Settings.NearestWeaponESP and isNearest) or (Settings.TargetWeaponESP and isSearchedTarget)
                local showBackpack = Settings.BackpackESP or (Settings.NearestBackpackESP and isNearest) or (Settings.TargetBackpackESP and isSearchedTarget)
                if showWeapon or showBackpack then entry.weaponTime = entry.weaponTime + dt; if entry.weaponTime >= 0.25 then entry.weaponTime = 0; if showWeapon then local tool = char:FindFirstChildOfClass("Tool"); entry.weaponName = tool and tool.Name or nil else entry.weaponName = nil end; if showBackpack then local bp = player:FindFirstChildOfClass("Backpack"); local bpTools = {}; if bp then for _, t in ipairs(bp:GetChildren()) do if t:IsA("Tool") then table.insert(bpTools, t.Name) end end end; entry.backpackNames = #bpTools > 0 and table.concat(bpTools, ", ") or nil else entry.backpackNames = nil end end else entry.weaponName = nil; entry.backpackNames = nil end
                
                local lines = {}; if Settings.Names then table.insert(lines, player.DisplayName) end; if Settings.Teams then table.insert(lines, "[" .. (player.Team and player.Team.Name or "NO TEAM") .. "]") end; if Settings.HealthText then table.insert(lines, "HP: " .. math.floor(hum.Health)) end; if entry.weaponName then table.insert(lines, "[ " .. entry.weaponName .. " ]") end; if entry.backpackNames then table.insert(lines, "BP: " .. entry.backpackNames) end; if Settings.Distance then local dVal = (Settings.DistanceUnit == "METERS") and (distStuds * 0.28) or distStuds; local distText = dVal >= 1000 and string.format("%dk", math.floor(dVal / 1000)) or (dVal >= 100 and string.format("%d", math.floor(dVal)) or string.format("%.1f", dVal)); table.insert(lines, distText .. " " .. ((Settings.DistanceUnit == "METERS") and "m" or "st")) end; if Settings.SpeedESP then local vel = root.Velocity; table.insert(lines, string.format("%.0f st/s", math.sqrt(vel.X * vel.X + vel.Z * vel.Z))) end
                entry.infoLabel.Visible = (#lines > 0); if #lines > 0 then entry.infoLabel.Text = table.concat(lines, " | "); entry.infoLabel.TextSize = Settings.DistanceTextSize; entry.infoLabel.TextColor3 = color; entry.infoLabel.Size = UDim2.fromOffset(math.max(boxWidth + 40, 120), 22); entry.infoLabel.Position = UDim2.fromOffset(centerX - entry.infoLabel.Size.X.Offset * 0.5, centerY + boxHeight * 0.5 + 3) end
                if Settings.AccountAgeESP then local age = player.AccountAge; local ageText = age < 365 and age .. "d" or math.floor(age/365) .. "y"; entry.ageLabel.Visible = true; entry.ageLabel.Text = ageText; entry.ageLabel.Size = UDim2.fromOffset(40, 14); entry.ageLabel.Position = UDim2.fromOffset(centerX - 20, topScreen.Y - 16) else entry.ageLabel.Visible = false end
                if Settings.HeadDots and head then local headScreen, headOnScreen = cam:WorldToViewportPoint(head.Position); if headOnScreen and headScreen.Z > 0 then entry.headDot.Visible = true; entry.headDot.Size = UDim2.fromOffset(Settings.HeadDotSize, Settings.HeadDotSize); entry.headDot.Position = UDim2.fromOffset(headScreen.X, headScreen.Y); entry.headDot.BackgroundColor3 = color else entry.headDot.Visible = false end else entry.headDot.Visible = false end
                if Settings.Lines or (Settings.AutoTracerNearest and isNearest) or (Settings.TargetTracer and isSearchedTarget) then local startPt = Settings.Animated and Vector2.new(vpSize.X * 0.5 + math.sin(os.clock() * 4) * 80, vpSize.Y) or Vector2.new(vpSize.X * 0.5, vpSize.Y); DrawLineFrame(entry.tracer, startPt, Vector2.new(centerX, centerY + boxHeight * 0.5), Settings.TracerThickness, color, Settings.TracerTransparency) else entry.tracer.Visible = false end
                for _, bLine in ipairs(entry.boneLines) do bLine.Visible = false end
                if Settings.Skeleton then local bones = char:FindFirstChild("UpperTorso") and R15Bones or R6Bones; local lineIdx = 0; for _, pair in ipairs(bones) do if lineIdx >= #entry.boneLines then break end; local pA = char:FindFirstChild(pair[1]); local pB = char:FindFirstChild(pair[2]); if pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then local sA, visA = cam:WorldToViewportPoint(pA.Position); local sB, visB = cam:WorldToViewportPoint(pB.Position); if visA and visB and sA.Z > 0 and sB.Z > 0 then lineIdx = lineIdx + 1; DrawLineFrame(entry.boneLines[lineIdx], Vector2.new(sA.X, sA.Y), Vector2.new(sB.X, sB.Y), Settings.SkeletonThickness, color, 0.1) end end end end
            end
        end
    end)

    Connect(UserInputService.InputChanged, function(input) if SpectatingPlayer and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then SpectateYaw = SpectateYaw - input.Delta.X * 0.012; SpectatePitch = math.clamp(SpectatePitch + input.Delta.Y * 0.012, -1.5, 1.5) end end)
    Connect(UserInputService.InputBegan, function(input, gameProcessed)
        if gameProcessed then return end
        if input.KeyCode == Enum.KeyCode.Backspace and SpectatingPlayer then SpectatingPlayer = nil; SpectateExitBtn.Visible = false; cam.CameraType = Enum.CameraType.Custom; PlayClick(); return end
        if input.KeyCode == Enum.KeyCode.RightShift then Window.Visible = not Window.Visible; PlayClick(); return end
        if input.UserInputType == Enum.UserInputType.Keyboard then
            if ListeningFor then Keybinds[ListeningFor] = (input.KeyCode == Enum.KeyCode.Escape) and false or input.KeyCode; for _, act in ipairs(KeybindActions) do if act.id == ListeningFor then KeybindButtons[ListeningFor].Text = "  " .. act.label .. ": " .. (Keybinds[ListeningFor] and Keybinds[ListeningFor].Name or "NONE") end end; ListeningFor = nil; PlayClick(); return end
            for actionId, boundKey in pairs(Keybinds) do if boundKey and input.KeyCode == boundKey then if actionId == "ToggleMenu" then Window.Visible = not Window.Visible elseif Settings[actionId] ~= nil then Settings[actionId] = not Settings[actionId]; PlayClick() end end end
        end
    end)

    -- Hit Sound Hook
    LocalPlayer.CharacterAdded:Connect(function(char)
        local hum = char:WaitForChild("Humanoid")
        local lastHealth = hum.Health
        hum.HealthChanged:Connect(function(health)
            if health < lastHealth and Settings.HitSound then
                PlayHitSound()
            end
            lastHealth = health
        end)
    end)

    task.spawn(function() local lastFpsState = Settings.FPSBooster; while Running do if Settings.FPSBooster ~= lastFpsState then ApplyFPSBoost(Settings.FPSBooster); lastFpsState = Settings.FPSBooster end; task.wait(1) end end)
    RefreshPlayers()
end)
