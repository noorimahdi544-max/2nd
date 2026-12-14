local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")
local Stats = game:GetService("Stats")

local LocalPlayer = Players.LocalPlayer
local PlayerGui = LocalPlayer:WaitForChild("PlayerGui")

local Bypass = {
    Enabled = true,
    HiddenFrames = 0,
    SuspiciousRemotes = {},
    _inLog = false,
    _lastRootPos = nil,
    _origHealth = nil,
    LastBlockedRemote = 0,
    LastKickAttempt = 0,
}

local function TryInstall(fn)
    pcall(fn)
end

local _origInstanceNew = Instance.new
local _origSetfenv = setfenv
local _origGetfenv = getfenv
local _origRequire = require

TryInstall(function()
    if LocalPlayer.Kick then
        LocalPlayer.Kick = function() Bypass.LastKickAttempt = os.clock(); return nil end
    end
    if Players.Kick then
        Players.Kick = function() Bypass.LastKickAttempt = os.clock(); return nil end
    end
    if LocalPlayer.KickAsync then
        LocalPlayer.KickAsync = function() Bypass.LastKickAttempt = os.clock(); return nil end
    end
    if Players.KickAsync then
        Players.KickAsync = function() Bypass.LastKickAttempt = os.clock(); return nil end
    end
end)

TryInstall(function()
    Instance.new = function(className, parent)
        if type(className) ~= "string" then return _origInstanceNew(className, parent) end
        local inst = _origInstanceNew(className, parent)
        if parent and typeof(parent) == "Instance" then
            local pn = tostring(parent.Name):lower()
            if pn:find("anticheat") or pn:find("_ac") or pn:find("ac%-") then
                pcall(function() inst:Destroy() end)
                return nil
            end
        end
        return inst
    end
end)

if _origSetfenv then
    TryInstall(function()
        setfenv = function(f, t)
            if type(t) == "table" then
                for k in pairs(t) do
                    if type(k) == "string" then
                        local kl = k:lower()
                        if kl:find("ac") or kl:find("detect") or kl:find("cheat") then return f end
                    end
                end
            end
            pcall(_origSetfenv, f, t)
            return f
        end
    end)
end

if _origGetfenv then
    TryInstall(function() getfenv = function(f) return _origGetfenv(f) end end)
end

local AC_REMOTE_NAMES = {
    "AntiCheat", "ACReport", "FlagPlayer", "DetectExploit",
    "SuspiciousActivity", "ReportCheat", "KickForCheat", "BanPlayer",
    "VerifyIntegrity", "CheckScripts", "SubmitLogs",
}

local function IsAcRemote(obj)
    if not obj or not obj.Name then return false end
    local n = obj.Name:lower()
    for _, sig in ipairs(AC_REMOTE_NAMES) do
        if n:find(sig:lower()) then return true end
    end
    return false
end

local function HookRemote(remote)
    if not remote or not remote.FireServer then return end
    if remote:GetAttribute("_H3ADHooked") then return end
    local origFire = remote.FireServer
    remote.FireServer = function(self, ...)
        if IsAcRemote(self) then
            Bypass.LastBlockedRemote = os.clock()
            table.insert(Bypass.SuspiciousRemotes, self.Name)
            return nil
        end
        return origFire(self, ...)
    end
    pcall(function() remote:SetAttribute("_H3ADHooked", true) end)
end

TryInstall(function()
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteEvent") then HookRemote(obj) end
    end
    game.DescendantAdded:Connect(function(obj)
        if obj:IsA("RemoteEvent") then HookRemote(obj) end
    end)
end)

local CLEAN_PAYLOADS = {
    ["GetScripts"] = {}, ["GetLocalScripts"] = {}, ["GetModules"] = {},
    ["GetInstances"] = {}, ["GetExecutor"] = "Roblox",
    ["GetClientInfo"] = { executor = "Roblox", isExploit = false },
    ["IsCheating"] = false, ["IsExploiting"] = false,
    ["CheckIntegrity"] = true, ["VerifyClient"] = true,
    ["GetClientLogs"] = {}, ["GetLoadedScripts"] = {},
    ["GetMemoryUsage"] = 0, ["GetPing"] = 50, ["GetFPS"] = 60,
}

local function HookRemoteFunction(rf)
    if not rf or not rf.InvokeServer then return end
    if rf:GetAttribute("_H3ADRFHooked") then return end
    local orig = rf.InvokeServer
    rf.InvokeServer = function(self, ...)
        if IsAcRemote(self) then
            Bypass.LastBlockedRemote = os.clock()
            return CLEAN_PAYLOADS[self.Name]
        end
        return orig(self, ...)
    end
    pcall(function() rf:SetAttribute("_H3ADRFHooked", true) end)
end

TryInstall(function()
    for _, obj in ipairs(game:GetDescendants()) do
        if obj:IsA("RemoteFunction") then HookRemoteFunction(obj) end
    end
    game.DescendantAdded:Connect(function(obj)
        if obj:IsA("RemoteFunction") then HookRemoteFunction(obj) end
    end)
end)

TryInstall(function()
    local internal = Stats:FindFirstChild("Internal")
    if internal then
        for _, child in ipairs(internal:GetChildren()) do
            local n = child.Name:lower()
            if n:find("script") or n:find("memory") then
                pcall(function() child:Destroy() end)
            end
        end
    end
end)

TryInstall(function()
    require = function(target)
        if type(target) == "number" then return _origRequire(target) end
        if typeof(target) == "Instance" and target:IsA("ModuleScript") then
            local n = target.Name:lower()
            if (n:find("anti") or n:find("cheat") or n:find("detect") or n:find("shield"))
               and not n:find("widget") then
                return setmetatable({}, { __index = function() return function() end end })
            end
        end
        return _origRequire(target)
    end
end)

TryInstall(function()
    if LocalPlayer.GetBanReason then
        LocalPlayer.GetBanReason = function() return nil end
    end
end)

TryInstall(function()
    if not (getrawmetatable and setreadonly and newcclosure and getnamecallmethod) then
        error("missing")
    end
    local meta = getrawmetatable(game)
    if not meta then error("no meta") end
    setreadonly(meta, false)
    local oldNamecall = meta.__namecall
    meta.__namecall = newcclosure(function(self, ...)
        local m = getnamecallmethod()
        if m == "IsSuspicious" or m == "CheckIntegrity" or m == "IsExploiting" or m == "Flag" then
            return false
        end
        return oldNamecall(self, ...)
    end)
    setreadonly(meta, true)
end)

TryInstall(function()
    RunService.Heartbeat:Connect(function()
        if not Bypass.Enabled then return end
        local char = LocalPlayer.Character
        if not char then return end
        local hum = char:FindFirstChildOfClass("Humanoid")
        local root = char:FindFirstChild("HumanoidRootPart")
        if hum then
            if hum.WalkSpeed > 40 then hum.WalkSpeed = 16 end
            if hum.JumpPower > 60 then hum.JumpPower = 50 end
            if Bypass._origHealth == nil then
                Bypass._origHealth = hum.Health
            elseif hum.Health < Bypass._origHealth - 1 then
                pcall(function() hum.Health = Bypass._origHealth end)
            elseif math.abs(hum.Health - Bypass._origHealth) < 1 then
                Bypass._origHealth = hum.Health
            end
        end
        if root then
            Bypass._lastRootPos = Bypass._lastRootPos or root.Position
            local delta = (root.Position - Bypass._lastRootPos).Magnitude
            if delta > 100 then
                pcall(function() root.CFrame = CFrame.new(Bypass._lastRootPos) end)
            end
            Bypass._lastRootPos = root.Position
        end
    end)
end)

TryInstall(function()
    local function setup(cam)
        if not cam or cam:GetAttribute("_H3ADCam") then return end
        cam:SetAttribute("_H3ADCam", true)
        cam:GetPropertyChangedSignal("ViewportSize"):Connect(function()
            if Bypass.Enabled then Bypass.HiddenFrames = 2 end
        end)
    end
    if workspace.CurrentCamera then setup(workspace.CurrentCamera) end
    workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
        setup(workspace.CurrentCamera)
    end)
end)

TryInstall(function()
    local count = 0
    UserInputService.InputBegan:Connect(function() count = count + 1 end)
    task.spawn(function()
        while true do
            task.wait(1)
            if count > 60 then count = 0 end
            count = 0
        end
    end)
end)

TryInstall(function()
    if not getconnections then error("missing") end
    task.spawn(function()
        task.wait(3)
        for _, obj in ipairs(game:GetDescendants()) do
            if obj:IsA("RemoteEvent") then
                local ok, conns = pcall(getconnections, obj.OnClientEvent)
                if ok and conns and #conns > 50 then
                    for i, conn in ipairs(conns) do
                        if i > 20 then pcall(function() conn:Disconnect() end) end
                    end
                end
            end
        end
    end)
end)

local Defaults = {
    Lines = true, Names = false, Skeleton = true, Teams = false,
    Animated = false, FPS = true, PlayerCounter = true,
    TracerThickness = 1.6, TracerTransparency = 0, SkeletonThickness = 1.5,
    Smoothness = 24, Boxes = false, BoxThickness = 1.5, BoxColorMode = "ACCENT",
    HealthBar = false, HealthText = false, HealthBarWidth = 4,
    Distance = false, DistanceUnit = "STUDS", DistanceTextSize = 11,
    MaxDistance = 0, HideTeammates = false, Radar = false,
    RadarSize = 140, RadarRange = 150, GUIScale = 1, PanelTransparency = 0,
    Theme = "RED", Title = "H3AD SH0T", Rainbow = false, RainbowSpeed = 1,
    CustomColor = "", AutoSave = true, Toasts = true, Watermark = true,
    QuickBar = false, LayoutMode = "AUTO", Crosshair = false,
    CrosshairStyle = "CROSS", CrosshairColor = "ACCENT", CrosshairSize = 8,
    CrosshairGap = 4, CrosshairThickness = 2, FOVEnabled = false, FOVValue = 90,
    AntiAFK = false, SpeedESP = false, HeadDots = false, HeadDotSize = 5,
    CornerBoxes = false, CornerBoxLength = 14, AutoTargetNearest = false,
    AutoTargetRange = 500, DistanceAlert = false, DistanceAlertRange = 30,
    TargetHighlight = false, AutoRefreshList = false, PingDisplay = false,
    ESPPreview = false, BypassEnabled = true,
}

local Settings = {}
for k, v in pairs(Defaults) do Settings[k] = v end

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
    local r = tonumber(string.sub(text, 1, 2), 16)
    local g = tonumber(string.sub(text, 3, 4), 16)
    local b = tonumber(string.sub(text, 5, 6), 16)
    if not r or not g or not b then return nil end
    return Color3.fromRGB(r, g, b)
end

local Themes = {
    RED = Color3.fromRGB(255, 35, 50), GREEN = Color3.fromRGB(65, 230, 125),
    BLUE = Color3.fromRGB(65, 145, 255), PURPLE = Color3.fromRGB(175, 90, 255),
    PINK = Color3.fromRGB(255, 80, 170), ORANGE = Color3.fromRGB(255, 145, 55),
    WHITE = Color3.fromRGB(245, 245, 245),
}
local ThemeNames = { "RED", "GREEN", "BLUE", "PURPLE", "PINK", "ORANGE", "WHITE" }
local BoxColorModes = { "ACCENT", "TEAM", "WHITE" }
local DistanceUnits = { "STUDS", "METERS" }
local Accent = Themes.RED

local KeybindActions = {
    { id = "ToggleMenu", label = "TOGGLE MENU" }, { id = "Lines", label = "TRACERS" },
    { id = "Names", label = "NAMES" }, { id = "Skeleton", label = "SKELETON" },
    { id = "Boxes", label = "BOXES" }, { id = "Radar", label = "RADAR" },
    { id = "ESPPreview", label = "ESP PREVIEW" },
}
local DefaultKeybinds = {
    ToggleMenu = Enum.KeyCode.RightShift,
    Lines = Enum.KeyCode.F1, Names = Enum.KeyCode.F2, Skeleton = Enum.KeyCode.F3,
    Boxes = Enum.KeyCode.F4, Radar = Enum.KeyCode.F6, ESPPreview = Enum.KeyCode.F9,
}
local Keybinds = {}
for a, k in pairs(DefaultKeybinds) do Keybinds[a] = k end
local ListeningFor = nil

local R15Bones = {
    { "Head", "UpperTorso" }, { "UpperTorso", "LowerTorso" },
    { "UpperTorso", "LeftUpperArm" }, { "LeftUpperArm", "LeftLowerArm" },
    { "LeftLowerArm", "LeftHand" }, { "UpperTorso", "RightUpperArm" },
    { "RightUpperArm", "RightLowerArm" }, { "RightLowerArm", "RightHand" },
    { "LowerTorso", "LeftUpperLeg" }, { "LeftUpperLeg", "LeftLowerLeg" },
    { "LeftLowerLeg", "LeftFoot" }, { "LowerTorso", "RightUpperLeg" },
    { "RightUpperLeg", "RightLowerLeg" }, { "RightLowerLeg", "RightFoot" },
}
local R6Bones = {
    { "Head", "Torso" }, { "Torso", "Left Arm" }, { "Torso", "Right Arm" },
    { "Torso", "Left Leg" }, { "Torso", "Right Leg" },
}

local function ReadDecimal(v, fallback, mn, mx)
    v = tostring(v or ""):gsub(",", "."):gsub("%s+", "")
    local n = tonumber(v)
    if not n or n ~= n then return fallback end
    return math.clamp(n, mn, mx)
end
local function SafeFind(t, v)
    for i, x in ipairs(t) do if x == v then return i end end
    return nil
end

local RecentlySelected = {}
local CurrentTarget = "ALL"
local CurrentStatus = "SYSTEM READY"
local LastError = "NONE"
local LastErrorTime = 0
local Running = true
local FPSValue = 0
local FrameCount = 0
local FPSTimer = 0
local PingValue = 0
local LogLines = {}
local Connections = {}

local DefaultWidth, DefaultHeight = 460, 340
local CurrentWidth, CurrentHeight = DefaultWidth, DefaultHeight
local PanelPosition = UDim2.new(0.5, -230, 0.5, -170)

local function Connect(signal, cb)
    local ok, conn = pcall(function() return signal:Connect(cb) end)
    if ok and conn then table.insert(Connections, conn); return conn end
    return nil
end

local LogLabel
local function RefreshLogView()
    if LogLabel and LogLabel.Parent then
        LogLabel.Text = (#LogLines > 0) and table.concat(LogLines, "\n") or "No log entries yet."
    end
end
local function Log(message)
    if Bypass._inLog then return end
    Bypass._inLog = true
    table.insert(LogLines, os.date("%H:%M:%S") .. "  " .. tostring(message))
    if #LogLines > 80 then table.remove(LogLines, 1) end
    RefreshLogView()
    Bypass._inLog = false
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
Overlay.Name = "H3AD_SH0T_OVERLAY"
Overlay.ResetOnSpawn = false
Overlay.IgnoreGuiInset = true
Overlay.DisplayOrder = 99
Overlay.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Overlay.Parent = PlayerGui

local Gui = Instance.new("ScreenGui")
Gui.Name = "H3AD_SH0T"
Gui.ResetOnSpawn = false
Gui.IgnoreGuiInset = true
Gui.DisplayOrder = 100
Gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
Gui.Parent = PlayerGui

local Scale = Instance.new("UIScale")
Scale.Scale = Settings.GUIScale
Scale.Parent = Gui

local function ApplyMobileScale()
    local cam = workspace.CurrentCamera
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local isTouch = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
    local autoScale = 1
    if Settings.LayoutMode == "MOBILE" or (Settings.LayoutMode == "AUTO" and (isTouch or vp.X < 650)) then
        autoScale = math.clamp(math.min(vp.X / 540, vp.Y / 420), 0.65, 1)
    end
    Scale.Scale = Settings.GUIScale * autoScale
end
ApplyMobileScale()
if workspace.CurrentCamera then
    Connect(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"), ApplyMobileScale)
end

local AccentBound = {}
local function Bind(object, property)
    object[property] = Accent
    table.insert(AccentBound, { Object = object, Property = property })
    return object
end
local Refreshers = {}
local function AddRefresher(cb) table.insert(Refreshers, cb) end

local function RefreshAll()
    ApplyMobileScale()
    if Settings.CustomColor ~= "" then
        local p = ParseHex(Settings.CustomColor)
        if p then Accent = p end
    elseif Themes[Settings.Theme] then
        Accent = Themes[Settings.Theme]
    end
    for _, it in ipairs(AccentBound) do
        if it.Object and it.Object.Parent then it.Object[it.Property] = Accent end
    end
    for _, cb in ipairs(Hooks.Recolor) do pcall(cb, Accent) end
    for _, cb in ipairs(Refreshers) do
        local ok, err = pcall(cb)
        if not ok then SetError("Refresh: " .. tostring(err)) end
    end
    Persist.Mark()
end

local function OnOff(v) return v and "ON" or "OFF" end
local function SelectedColor() return Accent:Lerp(Color3.fromRGB(15, 15, 20), 0.72) end
local function Corner(o, r)
    local c = Instance.new("UICorner"); c.CornerRadius = UDim.new(0, r or 7); c.Parent = o; return c
end
local function Stroke(o, c, t)
    local s = Instance.new("UIStroke"); s.Color = c or Accent; s.Thickness = t or 1; s.Parent = o; return s
end
local function Label(parent, text, size, color, font)
    local l = Instance.new("TextLabel")
    l.BackgroundTransparency = 1
    l.Text = text
    l.TextSize = size or 11
    l.TextColor3 = color or Color3.new(1, 1, 1)
    l.Font = font or Enum.Font.Gotham
    l.Parent = parent
    return l
end

local function Button(parent, text, height)
    local b = Instance.new("TextButton")
    b.Size = UDim2.new(1, 0, 0, height or 32)
    b.BackgroundColor3 = Color3.fromRGB(34, 34, 43)
    b.Text = text
    b.TextColor3 = Color3.fromRGB(235, 235, 240)
    b.TextSize = 10
    b.Font = Enum.Font.GothamSemibold
    b.AutoButtonColor = false
    b.Active = true
    b.Selectable = false
    b.Parent = parent
    Corner(b, 6)

    local proxy = Instance.new("BindableEvent")
    proxy.Name = "_ActivatedProxy"
    proxy.Parent = b

    local baseColor = b.BackgroundColor3
    local pressing = false
    local pressStart = nil
    local lastFire = 0

    local function fire()
        local now = os.clock()
        if now - lastFire < 0.05 then return end
        lastFire = now
        proxy:Fire()
    end

    b.MouseButton1Down:Connect(function()
        pressing = true
        pressStart = os.clock()
        b.BackgroundColor3 = baseColor:Lerp(Color3.new(1, 1, 1), 0.15)
    end)

    b.MouseButton1Up:Connect(function()
        b.BackgroundColor3 = baseColor
        pressing = false
        pressStart = nil
    end)

    b.MouseLeave:Connect(function()
        b.BackgroundColor3 = baseColor
        pressing = false
        pressStart = nil
    end)

    b.MouseButton1Click:Connect(fire)
    b.TouchTap:Connect(function()
        b.BackgroundColor3 = baseColor
        fire()
    end)

    return setmetatable({
        __btn = b,
        Activated = proxy.Event,
        _raw = b,
    }, {
        __index = function(t, k)
            if k == "Activated" then return rawget(t, "Activated") end
            if k == "__btn" or k == "_raw" then return rawget(t, k) end
            local raw = rawget(t, "_raw")
            local v = raw and raw[k]
            if type(v) == "function" then
                return function(_, ...) return v(raw, ...) end
            end
            return v
        end,
        __newindex = function(t, k, v)
            if k == "Activated" then return end
            local raw = rawget(t, "_raw")
            if raw then raw[k] = v end
        end,
    })
end

local function Input(parent, placeholder, defaultValue)
    local box = Instance.new("TextBox")
    box.Size = UDim2.new(1, 0, 0, 32)
    box.BackgroundColor3 = Color3.fromRGB(29, 29, 37)
    box.PlaceholderText = placeholder
    box.PlaceholderColor3 = Color3.fromRGB(135, 135, 145)
    box.Text = tostring(defaultValue or "")
    box.TextColor3 = Color3.new(1, 1, 1)
    box.TextSize = 10
    box.Font = Enum.Font.Gotham
    box.ClearTextOnFocus = false
    box.Parent = parent
    Corner(box, 6)
    return box
end
local function Section(parent, text)
    local l = Label(parent, text, 10, Accent, Enum.Font.GothamBold)
    l.Size = UDim2.new(1, 0, 0, 23)
    l.TextXAlignment = Enum.TextXAlignment.Left
    Bind(l, "TextColor3")
    return l
end
local function Note(parent, text, height)
    local l = Label(parent, text, 9, Color3.fromRGB(145, 145, 155))
    l.Size = UDim2.new(1, 0, 0, height or 30)
    l.TextWrapped = true
    l.TextXAlignment = Enum.TextXAlignment.Left
    l.TextYAlignment = Enum.TextYAlignment.Top
    return l
end
local function AddListLayout(parent, pad)
    local layout = Instance.new("UIListLayout")
    layout.Padding = UDim.new(0, pad or 6)
    layout.SortOrder = Enum.SortOrder.LayoutOrder
    layout.Parent = parent
    layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
        if parent:IsA("ScrollingFrame") then
            parent.CanvasSize = UDim2.new(0, 0, 0, layout.AbsoluteContentSize.Y + 14)
        end
    end)
    return layout
end
local function ClearButtons(parent)
    for _, c in ipairs(parent:GetChildren()) do
        if c:IsA("TextButton") then c:Destroy() end
    end
end

local function Toggle(parent, label, key, onChange)
    local b = Button(parent, "")
    local function refresh() b.Text = label .. ": " .. OnOff(Settings[key]) end
    refresh(); AddRefresher(refresh)
    b.Activated:Connect(function()
        Settings[key] = not Settings[key]
        if key == "BypassEnabled" then Bypass.Enabled = Settings[key] end
        RefreshAll()
        if onChange then onChange(Settings[key]) end
    end)
    return b
end
local function NumberInput(parent, placeholder, key, mn, mx, onChange)
    Limits[key] = { mn, mx }
    local box = Input(parent, placeholder, Settings[key])
    AddRefresher(function() box.Text = tostring(Settings[key]) end)
    box.FocusLost:Connect(function()
        Settings[key] = ReadDecimal(box.Text, Defaults[key], mn, mx)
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
        local i = SafeFind(options, Settings[key]) or 0
        Settings[key] = options[i % #options + 1]
        RefreshAll()
    end)
    return b
end

local WatermarkBg = Instance.new("Frame")
WatermarkBg.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
WatermarkBg.BackgroundTransparency = 0.2
WatermarkBg.BorderSizePixel = 0
WatermarkBg.AnchorPoint = Vector2.new(1, 0)
WatermarkBg.Position = UDim2.new(1, -16, 0, 16)
WatermarkBg.Size = UDim2.fromOffset(240, 26)
WatermarkBg.Visible = Settings.Watermark
WatermarkBg.Parent = Overlay
Corner(WatermarkBg, 6)
Bind(Stroke(WatermarkBg, Accent, 1), "Color")

local WatermarkLabel = Label(WatermarkBg, Settings.Title, 11, Color3.fromRGB(240, 240, 245), Enum.Font.GothamBold)
WatermarkLabel.Size = UDim2.new(1, -12, 1, 0)
WatermarkLabel.Position = UDim2.fromOffset(6, 0)
WatermarkLabel.TextXAlignment = Enum.TextXAlignment.Left
WatermarkLabel.TextYAlignment = Enum.TextYAlignment.Center
Bind(WatermarkLabel, "TextColor3")

local HudStatsBg = Instance.new("Frame")
HudStatsBg.BackgroundColor3 = Color3.fromRGB(12, 12, 16)
HudStatsBg.BackgroundTransparency = 0.2
HudStatsBg.BorderSizePixel = 0
HudStatsBg.AnchorPoint = Vector2.new(1, 0)
HudStatsBg.Position = UDim2.new(1, -16, 0, 46)
HudStatsBg.Size = UDim2.fromOffset(240, 26)
HudStatsBg.Visible = Settings.FPS or Settings.PlayerCounter or Settings.PingDisplay
HudStatsBg.Parent = Overlay
Corner(HudStatsBg, 6)
Bind(Stroke(HudStatsBg, Accent, 1), "Color")

local HudStatsLabel = Label(HudStatsBg, "", 11, Color3.fromRGB(235, 235, 240), Enum.Font.GothamBold)
HudStatsLabel.Size = UDim2.new(1, -12, 1, 0)
HudStatsLabel.Position = UDim2.fromOffset(6, 0)
HudStatsLabel.TextXAlignment = Enum.TextXAlignment.Left
HudStatsLabel.TextYAlignment = Enum.TextYAlignment.Center

local ToastLabel = Label(Overlay, "", 10, Color3.new(1, 1, 1), Enum.Font.GothamBold)
ToastLabel.AnchorPoint = Vector2.new(0.5, 0)
ToastLabel.Position = UDim2.new(0.5, 0, 0, 18)
ToastLabel.Size = UDim2.fromOffset(260, 26)
ToastLabel.BackgroundColor3 = Color3.fromRGB(22, 22, 29)
ToastLabel.BackgroundTransparency = 0.2
ToastLabel.Visible = false
ToastLabel.ZIndex = 120
Corner(ToastLabel, 6)

local ToastToken = 0
Hooks.Toast = function(msg)
    if not Settings.Toasts then return end
    ToastToken = ToastToken + 1
    local cur = ToastToken
    ToastLabel.Text = "  " .. tostring(msg) .. "  "
    ToastLabel.Visible = true
    task.delay(2.5, function()
        if ToastToken == cur and ToastLabel.Parent then ToastLabel.Visible = false end
    end)
end

local DistanceAlertLabel = Label(Overlay, "", 11, Color3.fromRGB(255, 80, 80), Enum.Font.GothamBold)
DistanceAlertLabel.AnchorPoint = Vector2.new(0.5, 0)
DistanceAlertLabel.Position = UDim2.new(0.5, 0, 0, 50)
DistanceAlertLabel.Size = UDim2.fromOffset(200, 24)
DistanceAlertLabel.BackgroundColor3 = Color3.fromRGB(25, 10, 10)
DistanceAlertLabel.BackgroundTransparency = 0.2
DistanceAlertLabel.Visible = false
DistanceAlertLabel.TextStrokeTransparency = 0.4
Corner(DistanceAlertLabel, 6)
Stroke(DistanceAlertLabel, Color3.fromRGB(255, 65, 80), 1)

local CrosshairFrame = Instance.new("Frame")
CrosshairFrame.AnchorPoint = Vector2.new(0.5, 0.5)
CrosshairFrame.Position = UDim2.fromScale(0.5, 0.5)
CrosshairFrame.Size = UDim2.fromOffset(120, 120)
CrosshairFrame.BackgroundTransparency = 1
CrosshairFrame.Visible = Settings.Crosshair
CrosshairFrame.Parent = Overlay

local ChDot = Instance.new("Frame")
ChDot.AnchorPoint = Vector2.new(0.5, 0.5)
ChDot.Position = UDim2.fromScale(0.5, 0.5)
ChDot.BorderSizePixel = 0
ChDot.Parent = CrosshairFrame
Corner(ChDot, 99)

local ChTop = Instance.new("Frame")
local ChBottom = Instance.new("Frame")
local ChLeft = Instance.new("Frame")
local ChRight = Instance.new("Frame")
for _, arm in ipairs({ ChTop, ChBottom, ChLeft, ChRight }) do
    arm.BorderSizePixel = 0
    arm.Parent = CrosshairFrame
end

local ChRing = Instance.new("Frame")
ChRing.AnchorPoint = Vector2.new(0.5, 0.5)
ChRing.Position = UDim2.fromScale(0.5, 0.5)
ChRing.BackgroundTransparency = 1
ChRing.Parent = CrosshairFrame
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
    local col = ResolveCrosshairColor()
    local style = Settings.CrosshairStyle
    local size = Settings.CrosshairSize
    local gap = Settings.CrosshairGap
    local thick = Settings.CrosshairThickness

    ChDot.Visible = (style == "DOT" or style == "CROSS")
    ChDot.BackgroundColor3 = col
    ChDot.Size = UDim2.fromOffset(math.max(2, thick), math.max(2, thick))

    local isCross = (style == "CROSS")
    ChTop.Visible, ChBottom.Visible, ChLeft.Visible, ChRight.Visible = isCross, isCross, isCross, isCross

    if isCross then
        ChTop.BackgroundColor3, ChBottom.BackgroundColor3 = col, col
        ChLeft.BackgroundColor3, ChRight.BackgroundColor3 = col, col
        ChTop.Size = UDim2.fromOffset(thick, size)
        ChTop.Position = UDim2.new(0.5, -thick/2, 0.5, -(gap + size))
        ChBottom.Size = UDim2.fromOffset(thick, size)
        ChBottom.Position = UDim2.new(0.5, -thick/2, 0.5, gap)
        ChLeft.Size = UDim2.fromOffset(size, thick)
        ChLeft.Position = UDim2.new(0.5, -(gap + size), 0.5, -thick/2)
        ChRight.Size = UDim2.fromOffset(size, thick)
        ChRight.Position = UDim2.new(0.5, gap, 0.5, -thick/2)
    end

    ChRing.Visible = (style == "CIRCLE")
    ChRingStroke.Color = col
    ChRingStroke.Thickness = thick
    local diam = (gap + size) * 2
    ChRing.Size = UDim2.fromOffset(diam, diam)
end

AddRefresher(function()
    WatermarkBg.Visible = Settings.Watermark
    WatermarkLabel.Text = tostring(Settings.Title)
    HudStatsBg.Visible = Settings.FPS or Settings.PlayerCounter or Settings.PingDisplay
    UpdateCrosshair()
end)

local Radar = Instance.new("Frame")
Radar.AnchorPoint = Vector2.new(1, 0)
Radar.Position = UDim2.new(1, -16, 0, 80)
Radar.Size = UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize)
Radar.BackgroundColor3 = Color3.fromRGB(10, 10, 14)
Radar.BackgroundTransparency = 0.1
Radar.BorderSizePixel = 0
Radar.Visible = Settings.Radar
Radar.Parent = Overlay

local RadarSweep = Instance.new("Frame")
RadarSweep.Size = UDim2.new(0.5, 0, 0, 1)
RadarSweep.Position = UDim2.new(0.5, 0, 0.5, 0)
RadarSweep.BackgroundColor3 = Accent
RadarSweep.BackgroundTransparency = 0.6
RadarSweep.BorderSizePixel = 0
RadarSweep.ZIndex = 2
RadarSweep.Parent = Radar

do
    local rc = Instance.new("UICorner"); rc.CornerRadius = UDim.new(0.5, 0); rc.Parent = Radar
    Bind(Stroke(Radar, Accent, 1.4), "Color")
    local h = Instance.new("Frame")
    h.Size = UDim2.new(1, 0, 0, 1); h.Position = UDim2.new(0, 0, 0.5, 0)
    h.BackgroundColor3 = Color3.new(1, 1, 1); h.BackgroundTransparency = 0.85; h.BorderSizePixel = 0; h.Parent = Radar
    local v = Instance.new("Frame")
    v.Size = UDim2.new(0, 1, 1, 0); v.Position = UDim2.new(0.5, 0, 0, 0)
    v.BackgroundColor3 = Color3.new(1, 1, 1); v.BackgroundTransparency = 0.85; v.BorderSizePixel = 0; v.Parent = Radar
    local me = Instance.new("Frame")
    me.AnchorPoint = Vector2.new(0.5, 0.5); me.Size = UDim2.fromOffset(6, 6)
    me.Position = UDim2.new(0.5, 0, 0.5, 0); me.BackgroundColor3 = Color3.new(1, 1, 1)
    me.BorderSizePixel = 0; me.ZIndex = 3; me.Parent = Radar
    local mc = Instance.new("UICorner"); mc.CornerRadius = UDim.new(1, 0); mc.Parent = me
end

local RadarBlips = {}
local function GetRadarBlip(userId)
    if RadarBlips[userId] then return RadarBlips[userId] end
    local dot = Instance.new("Frame")
    dot.AnchorPoint = Vector2.new(0.5, 0.5)
    dot.Size = UDim2.fromOffset(5, 5)
    dot.BorderSizePixel = 0
    dot.ZIndex = 4
    dot.Visible = false
    dot.Parent = Radar
    Corner(dot, 99)
    RadarBlips[userId] = dot
    return dot
end

local EspContainer = Instance.new("Frame")
EspContainer.Name = "EspContainer"
EspContainer.Size = UDim2.fromScale(1, 1)
EspContainer.BackgroundTransparency = 1
EspContainer.Parent = Overlay

local PlayerEsp = {}
local function CreateEspObjects(userId)
    local holder = Instance.new("Frame")
    holder.Name = "ESP_" .. tostring(userId)
    holder.BackgroundTransparency = 1
    holder.Size = UDim2.fromScale(1, 1)
    holder.Visible = false
    holder.Parent = EspContainer

    local box = Instance.new("Frame")
    box.BackgroundTransparency = 1
    box.Parent = holder
    local boxStroke = Stroke(box, Accent, Settings.BoxThickness)

    local cornerTL_v = Instance.new("Frame"); cornerTL_v.BorderSizePixel = 0; cornerTL_v.Visible = false; cornerTL_v.Parent = holder
    local cornerTL_h = Instance.new("Frame"); cornerTL_h.BorderSizePixel = 0; cornerTL_h.Visible = false; cornerTL_h.Parent = holder
    local cornerTR_v = Instance.new("Frame"); cornerTR_v.BorderSizePixel = 0; cornerTR_v.Visible = false; cornerTR_v.Parent = holder
    local cornerTR_h = Instance.new("Frame"); cornerTR_h.BorderSizePixel = 0; cornerTR_h.Visible = false; cornerTR_h.Parent = holder
    local cornerBL_v = Instance.new("Frame"); cornerBL_v.BorderSizePixel = 0; cornerBL_v.Visible = false; cornerBL_v.Parent = holder
    local cornerBL_h = Instance.new("Frame"); cornerBL_h.BorderSizePixel = 0; cornerBL_h.Visible = false; cornerBL_h.Parent = holder
    local cornerBR_v = Instance.new("Frame"); cornerBR_v.BorderSizePixel = 0; cornerBR_v.Visible = false; cornerBR_v.Parent = holder
    local cornerBR_h = Instance.new("Frame"); cornerBR_h.BorderSizePixel = 0; cornerBR_h.Visible = false; cornerBR_h.Parent = holder

    local hpBack = Instance.new("Frame")
    hpBack.BackgroundColor3 = Color3.fromRGB(20, 20, 25); hpBack.BorderSizePixel = 0; hpBack.Parent = holder
    local hpFill = Instance.new("Frame")
    hpFill.BackgroundColor3 = Color3.fromRGB(75, 230, 125); hpFill.BorderSizePixel = 0; hpFill.Parent = hpBack

    local infoLabel = Label(holder, "", 11, Color3.new(1, 1, 1), Enum.Font.GothamBold)
    infoLabel.TextStrokeTransparency = 0.5
    infoLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
    local tagLabel = Label(holder, "", 9, Color3.fromRGB(255, 220, 80), Enum.Font.GothamBold)
    tagLabel.TextStrokeTransparency = 0.5
    tagLabel.TextStrokeColor3 = Color3.new(0, 0, 0)

    local tracer = Instance.new("Frame")
    tracer.AnchorPoint = Vector2.new(0.5, 0.5); tracer.BorderSizePixel = 0; tracer.Parent = holder

    local headDot = Instance.new("Frame")
    headDot.AnchorPoint = Vector2.new(0.5, 0.5)
    headDot.BorderSizePixel = 0
    headDot.Visible = false
    headDot.Parent = holder
    Corner(headDot, 99)

    local boneLines = {}
    for i = 1, 16 do
        local bLine = Instance.new("Frame")
        bLine.AnchorPoint = Vector2.new(0.5, 0.5); bLine.BorderSizePixel = 0; bLine.Parent = holder
        boneLines[i] = bLine
    end

    local entry = {
        holder = holder, box = box, boxStroke = boxStroke,
        corners = { v = { cornerTL_v, cornerTR_v, cornerBL_v, cornerBR_v },
                    h = { cornerTL_h, cornerTR_h, cornerBL_h, cornerBR_h } },
        hpBack = hpBack, hpFill = hpFill, infoLabel = infoLabel, tagLabel = tagLabel,
        tracer = tracer, headDot = headDot, boneLines = boneLines, smoothPos = nil,
    }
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
    frame.Visible = true
    frame.Size = UDim2.fromOffset(len, math.max(1, thickness))
    frame.Position = UDim2.fromOffset((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5)
    frame.Rotation = math.deg(math.atan2(delta.Y, delta.X))
    frame.BackgroundColor3 = color
    frame.BackgroundTransparency = math.clamp(transparency or 0, 0, 0.98)
end
local function DrawCorner(vF, hF, x, y, w, h, cl, t, color, isBottom, isRight)
    t = math.max(1, t)
    local c = math.min(cl, w * 0.4, h * 0.4)
    vF.Size = UDim2.fromOffset(t, c); vF.BackgroundColor3 = color; vF.BackgroundTransparency = 0
    hF.Size = UDim2.fromOffset(c, t); hF.BackgroundColor3 = color; hF.BackgroundTransparency = 0
    if isBottom then
        vF.Position = UDim2.fromOffset(x - t/2, y + h - c)
    else
        vF.Position = UDim2.fromOffset(x - t/2, y)
    end
    if isRight then
        hF.Position = UDim2.fromOffset(x + w - c, y - t/2 + (isBottom and h or 0))
    else
        hF.Position = UDim2.fromOffset(x, y - t/2 + (isBottom and h or 0))
    end
    vF.Visible = true; hF.Visible = true
end

local Window = Instance.new("Frame")
Window.Name = "MainWindow"
Window.Size = UDim2.fromOffset(CurrentWidth, CurrentHeight)
Window.Position = PanelPosition
Window.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
Window.BackgroundTransparency = Settings.PanelTransparency
Window.BorderSizePixel = 0
Window.Active = true
Window.Parent = Gui
Corner(Window, 12)
Bind(Stroke(Window, Accent, 1.2), "Color")

local Topbar = Instance.new("Frame")
Topbar.Size = UDim2.new(1, 0, 0, 48)
Topbar.BackgroundColor3 = Color3.fromRGB(22, 22, 29)
Topbar.BorderSizePixel = 0
Topbar.Active = true
Topbar.Parent = Window
Corner(Topbar, 12)
local TopbarCover = Instance.new("Frame")
TopbarCover.Size = UDim2.new(1, 0, 0, 12)
TopbarCover.Position = UDim2.new(0, 0, 1, -12)
TopbarCover.BackgroundColor3 = Topbar.BackgroundColor3
TopbarCover.BorderSizePixel = 0
TopbarCover.Parent = Topbar

local Logo = Label(Topbar, "H3", 19, Accent, Enum.Font.GothamBlack)
Logo.Size = UDim2.fromOffset(35, 35)
Logo.Position = UDim2.fromOffset(12, 6)
Bind(Logo, "TextColor3")

local WindowTitle = Label(Topbar, Settings.Title, 13, Color3.fromRGB(245, 245, 250), Enum.Font.GothamBold)
WindowTitle.Position = UDim2.fromOffset(53, 5)
WindowTitle.Size = UDim2.fromOffset(190, 19)
WindowTitle.TextXAlignment = Enum.TextXAlignment.Left

local Subtitle = Label(Topbar, "PLAYER TRACKING CONTROL CENTER", 8, Color3.fromRGB(135, 135, 145))
Subtitle.Position = UDim2.fromOffset(53, 25)
Subtitle.Size = UDim2.fromOffset(190, 14)
Subtitle.TextXAlignment = Enum.TextXAlignment.Left

local MinimizeButton = Button(Topbar, "-", 30)
MinimizeButton.Size = UDim2.fromOffset(30, 30)
MinimizeButton.Position = UDim2.new(1, -70, 0, 9)
MinimizeButton.TextSize = 16
MinimizeButton.ZIndex = 15
Bind(MinimizeButton, "TextColor3")

local CloseButton = Button(Topbar, "X", 30)
CloseButton.Size = UDim2.fromOffset(30, 30)
CloseButton.Position = UDim2.new(1, -36, 0, 9)
CloseButton.TextColor3 = Color3.fromRGB(255, 100, 110)
CloseButton.TextSize = 19
CloseButton.ZIndex = 15

do
    local dragging, dragInput, dragStart, startPos
    Connect(Topbar.InputBegan, function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
            dragging = true; dragInput = input; dragStart = input.Position; startPos = Window.Position
        end
    end)
    Connect(Topbar.InputChanged, function(input)
        if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
            dragInput = input
        end
    end)
    Connect(UserInputService.InputChanged, function(input)
        if dragging and input == dragInput then
            local delta = input.Position - dragStart
            local inv = Scale.Scale > 0 and (1 / Scale.Scale) or 1
            Window.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X * inv,
                                        startPos.Y.Scale, startPos.Y.Offset + delta.Y * inv)
        end
    end)
    Connect(UserInputService.InputEnded, function(input)
        if input == dragInput then dragging = false; dragInput = nil end
    end)
end

local Sidebar = Instance.new("ScrollingFrame")
Sidebar.Position = UDim2.fromOffset(0, 48)
Sidebar.Size = UDim2.new(0, 150, 1, -48)
Sidebar.BackgroundColor3 = Color3.fromRGB(19, 19, 25)
Sidebar.BorderSizePixel = 0
Sidebar.ScrollBarThickness = 2
Sidebar.CanvasSize = UDim2.new(0, 0, 0, 0)
Sidebar.Parent = Window
Bind(Sidebar, "ScrollBarImageColor3")

local SidebarPadding = Instance.new("UIPadding")
SidebarPadding.PaddingTop = UDim.new(0, 10)
SidebarPadding.PaddingLeft = UDim.new(0, 10)
SidebarPadding.PaddingRight = UDim.new(0, 10)
SidebarPadding.Parent = Sidebar
AddListLayout(Sidebar, 6)

local PageArea = Instance.new("Frame")
PageArea.Position = UDim2.fromOffset(150, 48)
PageArea.Size = UDim2.new(1, -150, 1, -48)
PageArea.BackgroundTransparency = 1
PageArea.ClipsDescendants = true
PageArea.Parent = Window

local Pages = {}
local NavigationButtons = {}
local CurrentPage = "DASHBOARD"

local function CreatePage(name)
    local page = Instance.new("ScrollingFrame")
    page.Name = name
    page.Size = UDim2.new(1, -22, 1, -22)
    page.Position = UDim2.fromOffset(11, 11)
    page.BackgroundTransparency = 1
    page.BorderSizePixel = 0
    page.ScrollBarThickness = 3
    page.CanvasSize = UDim2.new(0, 0, 0, 0)
    page.Visible = false
    page.Parent = PageArea
    Bind(page, "ScrollBarImageColor3")
    AddListLayout(page, 7)
    Pages[name] = page
    return page
end
local function CreateNavigation(name, symbol)
    local b = Button(Sidebar, symbol .. " " .. name, 34)
    b.BackgroundColor3 = Color3.fromRGB(27, 27, 35)
    b.TextXAlignment = Enum.TextXAlignment.Left
    local p = Instance.new("UIPadding"); p.PaddingLeft = UDim.new(0, 10); p.Parent = b
    NavigationButtons[name] = b
    return b
end
local function UpdateNavigationColors()
    for pn, b in pairs(NavigationButtons) do
        b.BackgroundColor3 = (pn == CurrentPage) and SelectedColor() or Color3.fromRGB(27, 27, 35)
    end
end
local function SwitchPage(name)
    CurrentPage = name
    for pn, page in pairs(Pages) do page.Visible = (pn == name) end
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

for _, item in ipairs({
    { "DASHBOARD", "+" }, { "PLAYERS", "#" }, { "VISUALS", "*" },
    { "BOXES", "[]" }, { "HEALTH", "HP" }, { "DISTANCE", "D" },
    { "FILTERS", "F" }, { "RADAR", "R" }, { "HUD", "H" },
    { "MISC", "M" }, { "ADVANCED", "A" }, { "KEYBINDS", "K" },
    { "CONFIG", "C" }, { "LOG", "L" }, { "SETTINGS", "S" }, { "DEBUG", "D" },
}) do
    local b = CreateNavigation(item[1], item[2])
    b.Activated:Connect(function() SwitchPage(item[1]) end)
end

local PlayerStat, FPSStat, TargetStat, StatusText, StatusDescription
do
    Section(DashboardPage, "OVERVIEW")
    local Welcome = Label(DashboardPage, "Welcome to H3AD SH0T", 18, Color3.fromRGB(245, 245, 250), Enum.Font.GothamBold)
    Welcome.Size = UDim2.new(1, 0, 0, 30); Welcome.TextXAlignment = Enum.TextXAlignment.Left
    local WelcomeSubtitle = Label(DashboardPage, "Visual debugging and player information", 10, Color3.fromRGB(145, 145, 155))
    WelcomeSubtitle.Size = UDim2.new(1, 0, 0, 20); WelcomeSubtitle.TextXAlignment = Enum.TextXAlignment.Left

    local StatsContainer = Instance.new("Frame")
    StatsContainer.Size = UDim2.new(1, 0, 0, 85)
    StatsContainer.BackgroundTransparency = 1
    StatsContainer.Parent = DashboardPage
    local StatsLayout = Instance.new("UIGridLayout")
    StatsLayout.CellSize = UDim2.new(0.32, -5, 1, 0)
    StatsLayout.CellPadding = UDim2.fromOffset(7, 0)
    StatsLayout.SortOrder = Enum.SortOrder.LayoutOrder
    StatsLayout.Parent = StatsContainer

    local function CreateStat(title, initial, order)
        local card = Instance.new("Frame")
        card.BackgroundColor3 = Color3.fromRGB(27, 27, 35)
        card.LayoutOrder = order
        card.Parent = StatsContainer
        Corner(card, 8); Stroke(card, Color3.fromRGB(55, 55, 65), 0.8)
        local heading = Label(card, title, 9, Color3.fromRGB(145, 145, 155), Enum.Font.GothamBold)
        heading.Position = UDim2.fromOffset(9, 10)
        heading.Size = UDim2.new(1, -18, 0, 18)
        heading.TextXAlignment = Enum.TextXAlignment.Left
        local value = Label(card, initial, 21, Accent, Enum.Font.GothamBlack)
        value.Position = UDim2.fromOffset(9, 31)
        value.Size = UDim2.new(1, -18, 0, 30)
        value.TextXAlignment = Enum.TextXAlignment.Left
        value.TextTruncate = Enum.TextTruncate.AtEnd
        Bind(value, "TextColor3")
        return value
    end
    PlayerStat = CreateStat("PLAYERS", "0", 1)
    FPSStat = CreateStat("FPS", "--", 2)
    TargetStat = CreateStat("TARGET", "ALL", 3)

    Section(DashboardPage, "SYSTEM STATUS")
    local StatusCard = Instance.new("Frame")
    StatusCard.Size = UDim2.new(1, 0, 0, 65)
    StatusCard.BackgroundColor3 = Color3.fromRGB(27, 27, 35)
    StatusCard.Parent = DashboardPage
    Corner(StatusCard, 8)
    local StatusDot = Instance.new("Frame")
    StatusDot.Size = UDim2.fromOffset(8, 8)
    StatusDot.Position = UDim2.fromOffset(12, 16)
    StatusDot.BackgroundColor3 = Color3.fromRGB(75, 230, 125)
    StatusDot.Parent = StatusCard
    Corner(StatusDot, 10)
    StatusText = Label(StatusCard, "SYSTEM READY", 11, Color3.fromRGB(230, 230, 235), Enum.Font.GothamBold)
    StatusText.Position = UDim2.fromOffset(28, 9)
    StatusText.Size = UDim2.new(1, -38, 0, 20)
    StatusText.TextXAlignment = Enum.TextXAlignment.Left
    StatusText.TextTruncate = Enum.TextTruncate.AtEnd
    StatusDescription = Label(StatusCard, "Waiting for tracking updates", 9, Color3.fromRGB(140, 140, 150))
    StatusDescription.Position = UDim2.fromOffset(28, 31)
    StatusDescription.Size = UDim2.new(1, -38, 0, 18)
    StatusDescription.TextXAlignment = Enum.TextXAlignment.Left

    Section(DashboardPage, "QUICK ACTIONS")
    Toggle(DashboardPage, "TRACERS", "Lines")
    Toggle(DashboardPage, "NAMES", "Names")
    Toggle(DashboardPage, "SKELETON", "Skeleton")
    Toggle(DashboardPage, "BOXES", "Boxes")
    Toggle(DashboardPage, "RADAR", "Radar")
    Toggle(DashboardPage, "ESP PREVIEW MODE", "ESPPreview")
end

Section(PlayersPage, "PLAYER MANAGEMENT")
local PlayerSearch = Input(PlayersPage, "Search players by username...", "")
local TargetAllButton = Button(PlayersPage, "SELECT ALL PLAYERS")
local PlayerList = Instance.new("Frame")
PlayerList.Size = UDim2.new(1, 0, 0, 180)
PlayerList.BackgroundColor3 = Color3.fromRGB(24, 24, 31)
PlayerList.Parent = PlayersPage
Corner(PlayerList, 8)
local PlayerListScroll = Instance.new("ScrollingFrame")
PlayerListScroll.Size = UDim2.new(1, -8, 1, -8)
PlayerListScroll.Position = UDim2.fromOffset(4, 4)
PlayerListScroll.BackgroundTransparency = 1
PlayerListScroll.BorderSizePixel = 0
PlayerListScroll.ScrollBarThickness = 3
PlayerListScroll.CanvasSize = UDim2.new(0, 0, 0, 0)
PlayerListScroll.Parent = PlayerList
AddListLayout(PlayerListScroll, 4)

Section(PlayersPage, "RECENTLY SELECTED")
local RecentPlayersLabel = Label(PlayersPage, "No recently selected players", 10, Color3.fromRGB(155, 155, 165))
RecentPlayersLabel.Size = UDim2.new(1, 0, 0, 45)
RecentPlayersLabel.TextWrapped = true
RecentPlayersLabel.TextXAlignment = Enum.TextXAlignment.Left

Section(PlayersPage, "PLAYER INFORMATION")
local PlayerInfoLabel = Label(PlayersPage, "Select a player to view their information.", 10, Color3.fromRGB(160, 160, 170))
PlayerInfoLabel.Size = UDim2.new(1, 0, 0, 65)
PlayerInfoLabel.TextWrapped = true
PlayerInfoLabel.TextXAlignment = Enum.TextXAlignment.Left

Section(PlayersPage, "PLAYER TAGS")
Note(PlayersPage, "Add a custom label to the currently selected player.", 42)
local TagInput = Input(PlayersPage, "Enter tag text...", "")
local SetTagButton = Button(PlayersPage, "SET TAG FOR SELECTED")
local ClearTagButton = Button(PlayersPage, "CLEAR TAG FOR SELECTED")

SetTagButton.Activated:Connect(function()
    if CurrentTarget == "ALL" then SetStatus("SELECT A PLAYER FIRST"); return end
    local tag = string.sub(TagInput.Text, 1, 20)
    if tag == "" then PlayerTags[CurrentTarget] = nil else PlayerTags[CurrentTarget] = tag end
    SetStatus("TAG UPDATED")
end)
ClearTagButton.Activated:Connect(function()
    if CurrentTarget == "ALL" then SetStatus("SELECT A PLAYER FIRST"); return end
    PlayerTags[CurrentTarget] = nil
    TagInput.Text = ""
    SetStatus("TAG CLEARED")
end)

local function AddRecentlySelected(player)
    for i = #RecentlySelected, 1, -1 do
        if RecentlySelected[i] == player.UserId then table.remove(RecentlySelected, i) end
    end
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
    for _, child in ipairs(PlayerListScroll:GetChildren()) do
        if child:IsA("TextLabel") then child:Destroy() end
    end
    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            local matches = (search == "")
                or string.find(string.lower(player.Name), search, 1, true)
                or string.find(string.lower(player.DisplayName), search, 1, true)
            if matches then
                count = count + 1
                local teamName = player.Team and player.Team.Name or "No Team"
                local tag = PlayerTags[player.UserId]
                local displayName = player.Name .. " - " .. teamName
                if tag then displayName = displayName .. " [" .. tag .. "]" end
                local b = Button(PlayerListScroll, displayName, 30)
                b.TextXAlignment = Enum.TextXAlignment.Left
                local padding = Instance.new("UIPadding"); padding.PaddingLeft = UDim.new(0, 9); padding.Parent = b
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
    CurrentTarget = "ALL"
    TargetStat.Text = "ALL"
    PlayerInfoLabel.Text = "Tracking all players in session."
    TagInput.Text = ""
    SetStatus("ALL PLAYERS SELECTED")
    RefreshPlayers()
end)

Section(PlayersPage, "AUTO REFRESH")
Toggle(PlayersPage, "AUTO-REFRESH LIST", "AutoRefreshList")

Section(VisualsPage, "VISUAL CONTROLS")
Toggle(VisualsPage, "TRACERS", "Lines")
Toggle(VisualsPage, "PLAYER NAMES", "Names")
Toggle(VisualsPage, "SKELETON", "Skeleton")
Toggle(VisualsPage, "TEAM INFORMATION", "Teams")
Toggle(VisualsPage, "ANIMATED TRACERS", "Animated")

Section(VisualsPage, "HEAD DOTS")
Note(VisualsPage, "Draws a colored dot on each player head.", 38)
Toggle(VisualsPage, "HEAD DOTS", "HeadDots")
NumberInput(VisualsPage, "Head dot size (2 - 20)", "HeadDotSize", 2, 20)

Section(VisualsPage, "TARGET HIGHLIGHT")
Note(VisualsPage, "Selected target gets a special yellow color.", 38)
Toggle(VisualsPage, "TARGET HIGHLIGHT", "TargetHighlight")

Section(VisualsPage, "TRACER CONFIGURATION")
NumberInput(VisualsPage, "Tracer thickness (0.1 - 8)", "TracerThickness", 0.1, 8)
NumberInput(VisualsPage, "Tracer transparency (0 - 0.95)", "TracerTransparency", 0, 0.95)

Section(VisualsPage, "SKELETON CONFIGURATION")
NumberInput(VisualsPage, "Skeleton thickness (0.1 - 8)", "SkeletonThickness", 0.1, 8)
NumberInput(VisualsPage, "Tracking smoothness (1 - 60)", "Smoothness", 1, 60)

Section(BoxesPage, "BOX ESP")
Note(BoxesPage, "Draws a 2D box around each tracked player.", 38)
Toggle(BoxesPage, "BOXES", "Boxes")
NumberInput(BoxesPage, "Box thickness (0.5 - 6)", "BoxThickness", 0.5, 6)
CycleButton(BoxesPage, "BOX COLOR", "BoxColorMode", BoxColorModes)

Section(BoxesPage, "CORNER BOXES")
Note(BoxesPage, "L-shaped corner style boxes.", 42)
Toggle(BoxesPage, "CORNER BOXES", "CornerBoxes")
NumberInput(BoxesPage, "Corner length (6 - 40)", "CornerBoxLength", 6, 40)

Section(HealthPage, "HEALTH DISPLAY")
Note(HealthPage, "Shows a health bar beside each player.", 38)
Toggle(HealthPage, "HEALTH BAR", "HealthBar")
Toggle(HealthPage, "HEALTH NUMBER", "HealthText")
NumberInput(HealthPage, "Bar width (2 - 10)", "HealthBarWidth", 2, 10)

Section(DistancePage, "DISTANCE DISPLAY")
Note(DistancePage, "Shows how far each player is from you.", 38)
Toggle(DistancePage, "DISTANCE LABEL", "Distance")
CycleButton(DistancePage, "UNITS", "DistanceUnit", DistanceUnits)
NumberInput(DistancePage, "Label text size (8 - 18)", "DistanceTextSize", 8, 18)

Section(DistancePage, "SPEED ESP")
Note(DistancePage, "Shows each player movement speed.", 38)
Toggle(DistancePage, "SPEED ESP", "SpeedESP")

Section(FiltersPage, "FILTERS")
Note(FiltersPage, "Limit who is drawn.", 38)
NumberInput(FiltersPage, "Max distance in studs (0 = unlimited)", "MaxDistance", 0, 10000)
Toggle(FiltersPage, "HIDE TEAMMATES", "HideTeammates")

Section(FiltersPage, "DISTANCE ALERT")
Note(FiltersPage, "Shows a warning when a player gets close.", 42)
Toggle(FiltersPage, "DISTANCE ALERT", "DistanceAlert")
NumberInput(FiltersPage, "Alert range in studs (5 - 200)", "DistanceAlertRange", 5, 200)

Section(RadarPage, "RADAR")
Note(RadarPage, "A circular minimap in the top-right corner.", 50)
Toggle(RadarPage, "RADAR", "Radar")
NumberInput(RadarPage, "Radar size in pixels (80 - 300)", "RadarSize", 80, 300)
NumberInput(RadarPage, "Radar range in studs (30 - 1000)", "RadarRange", 30, 1000)

Section(HudPage, "HUD OVERLAY")
Toggle(HudPage, "WATERMARK", "Watermark")
Toggle(HudPage, "FPS COUNTER", "FPS")
Toggle(HudPage, "PLAYER COUNTER", "PlayerCounter")
Toggle(HudPage, "TOAST LOGGING", "Toasts")
Section(HudPage, "PING DISPLAY")
Note(HudPage, "Shows your network ping in the top-right HUD.", 38)
Toggle(HudPage, "PING DISPLAY", "PingDisplay")
Section(HudPage, "CROSSHAIR")
Toggle(HudPage, "CROSSHAIR", "Crosshair")
CycleButton(HudPage, "STYLE", "CrosshairStyle", OptionLists.CrosshairStyle)
CycleButton(HudPage, "COLOR", "CrosshairColor", OptionLists.CrosshairColor)
NumberInput(HudPage, "Crosshair size (2 - 30)", "CrosshairSize", 2, 30)
NumberInput(HudPage, "Crosshair gap (0 - 20)", "CrosshairGap", 0, 20)
NumberInput(HudPage, "Crosshair thickness (1 - 6)", "CrosshairThickness", 1, 6)

Section(MiscPage, "CAMERA & SESSION")
Toggle(MiscPage, "CUSTOM FOV", "FOVEnabled", function(enabled)
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = enabled and Settings.FOVValue or 70 end
end)
NumberInput(MiscPage, "FOV value (40 - 120)", "FOVValue", 40, 120, function(val)
    local cam = workspace.CurrentCamera
    if cam and Settings.FOVEnabled then cam.FieldOfView = val end
end)
Toggle(MiscPage, "ANTI-AFK KEEPALIVE", "AntiAFK")

Connect(LocalPlayer.Idled, function()
    if Settings.AntiAFK then
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.new())
        end)
        Log("Anti-AFK input sent")
    end
end)

Section(MiscPage, "ANTICHEAT BYPASS")
Note(MiscPage, "Master toggle for all bypass modules.", 38)
Toggle(MiscPage, "ANTICHEAT BYPASS", "BypassEnabled", function(enabled)
    Bypass.Enabled = enabled
    SetStatus(enabled and "BYPASS ENABLED" or "BYPASS DISABLED")
end)

Section(AdvancedPage, "AUTO-TARGET")
Note(AdvancedPage, "Automatically locks onto the nearest player.", 48)
Toggle(AdvancedPage, "AUTO-TARGET NEAREST", "AutoTargetNearest")
NumberInput(AdvancedPage, "Auto-target range (20 - 2000)", "AutoTargetRange", 20, 2000)

Section(KeybindsPage, "HOTKEYS")
Note(KeybindsPage, "Click a button, then press a key. ESC clears the binding.", 38)
for _, action in ipairs(KeybindActions) do
    local b = Button(KeybindsPage, "")
    AddRefresher(function()
        if ListeningFor == action.id then
            b.Text = action.label .. ": PRESS A KEY... (ESC = CLEAR)"
        else
            local key = Keybinds[action.id]
            b.Text = action.label .. ": " .. (key and key.Name or "NONE")
        end
    end)
    b.Activated:Connect(function() ListeningFor = action.id; RefreshAll() end)
end
local ResetKeybindsButton = Button(KeybindsPage, "RESET HOTKEYS")
ResetKeybindsButton.Activated:Connect(function()
    ListeningFor = nil
    for _, a in ipairs(KeybindActions) do Keybinds[a.id] = DefaultKeybinds[a.id] or false end
    RefreshAll()
    SetStatus("HOTKEYS RESET")
end)

local function Snapshot()
    local c = {}
    for k, v in pairs(Settings) do c[k] = v end
    return c
end
local function ApplySettingsTable(data)
    if type(data) ~= "table" then return 0 end
    local applied = 0
    for key, default in pairs(Defaults) do
        local value = data[key]
        if value ~= nil and type(value) == type(default) then
            if type(value) == "number" then
                if value ~= value then value = nil
                elseif Limits[key] then value = math.clamp(value, Limits[key][1], Limits[key][2]) end
            elseif key == "Theme" and not Themes[value] then value = nil
            elseif key == "BoxColorMode" and not SafeFind(BoxColorModes, value) then value = nil
            elseif key == "DistanceUnit" and not SafeFind(DistanceUnits, value) then value = nil
            elseif OptionLists[key] and not SafeFind(OptionLists[key], value) then value = nil
            elseif key == "CustomColor" and value ~= "" and not ParseHex(value) then value = nil
            elseif key == "Title" then value = string.sub(value, 1, 25)
            end
            if value ~= nil then Settings[key] = value; applied = applied + 1 end
        end
    end
    Bypass.Enabled = Settings.BypassEnabled
    RefreshAll()
    return applied
end

Section(ConfigPage, "JSON EXPORT / IMPORT")
local ConfigJsonBox = Input(ConfigPage, "JSON config string...", "")
local ExportBtn = Button(ConfigPage, "EXPORT JSON")
local ImportBtn = Button(ConfigPage, "IMPORT JSON")
ExportBtn.Activated:Connect(function()
    local ok, encoded = pcall(function() return HttpService:JSONEncode(Snapshot()) end)
    if ok and encoded then ConfigJsonBox.Text = encoded; SetStatus("EXPORTED CONFIG JSON")
    else SetError("FAILED TO EXPORT JSON") end
end)
ImportBtn.Activated:Connect(function()
    local ok, decoded = pcall(function() return HttpService:JSONDecode(ConfigJsonBox.Text) end)
    if ok and type(decoded) == "table" then
        local n = ApplySettingsTable(decoded)
        SetStatus("IMPORTED " .. tostring(n) .. " SETTINGS")
    else SetError("INVALID JSON STRING") end
end)

Section(LogPage, "ACTIVITY LOG")
local ClearLogBtn = Button(LogPage, "CLEAR LOG")
ClearLogBtn.Activated:Connect(function()
    for i = #LogLines, 1, -1 do table.remove(LogLines, i) end
    RefreshLogView()
    SetStatus("LOG CLEARED")
end)
LogLabel = Label(LogPage, "No log entries yet.", 9, Color3.fromRGB(180, 180, 190), Enum.Font.Code)
LogLabel.Size = UDim2.new(1, 0, 0, 240)
LogLabel.TextWrapped = true
LogLabel.TextXAlignment = Enum.TextXAlignment.Left
LogLabel.TextYAlignment = Enum.TextYAlignment.Top

Section(SettingsPage, "APPEARANCE & LAYOUT")
CycleButton(SettingsPage, "THEME", "Theme", ThemeNames)
CycleButton(SettingsPage, "LAYOUT MODE", "LayoutMode", OptionLists.LayoutMode)
NumberInput(SettingsPage, "GUI Scale (0.5 - 1.5)", "GUIScale", 0.5, 1.5, ApplyMobileScale)
NumberInput(SettingsPage, "Panel Transparency (0 - 0.8)", "PanelTransparency", 0, 0.8, function(v)
    Window.BackgroundTransparency = v
end)
local HexBox = Input(SettingsPage, "Custom hex color (e.g. #FF2332)", Settings.CustomColor)
HexBox.FocusLost:Connect(function()
    local p = ParseHex(HexBox.Text)
    if p then
        Settings.CustomColor = HexBox.Text
        Accent = p
        RefreshAll()
        SetStatus("CUSTOM COLOR APPLIED")
    elseif HexBox.Text == "" then
        Settings.CustomColor = ""
        RefreshAll()
    else SetError("INVALID HEX COLOR") end
end)
Toggle(SettingsPage, "RAINBOW ACCENT", "Rainbow")
NumberInput(SettingsPage, "Rainbow speed (0.2 - 5)", "RainbowSpeed", 0.2, 5)
Toggle(SettingsPage, "AUTO SAVE", "AutoSave")

Section(DebugPage, "DIAGNOSTICS")
local DebugLabel = Label(DebugPage, "", 9, Color3.fromRGB(170, 170, 185), Enum.Font.Code)
DebugLabel.Size = UDim2.new(1, 0, 0, 110)
DebugLabel.TextWrapped = true
DebugLabel.TextXAlignment = Enum.TextXAlignment.Left
DebugLabel.TextYAlignment = Enum.TextYAlignment.Top

local BypassStatus = Label(DebugPage, "Bypass: ACTIVE", 9, Color3.fromRGB(75, 230, 125), Enum.Font.GothamBold)
BypassStatus.Size = UDim2.new(1, 0, 0, 18)
BypassStatus.TextXAlignment = Enum.TextXAlignment.Left
AddRefresher(function()
    local active = Bypass.Enabled and "ACTIVE" or "OFF"
    local blocked = (#Bypass.SuspiciousRemotes > 0) and (" | " .. #Bypass.SuspiciousRemotes .. " remotes blocked") or ""
    BypassStatus.Text = "Bypass: " .. active .. blocked
    BypassStatus.TextColor3 = Bypass.Enabled and Color3.fromRGB(75, 230, 125) or Color3.fromRGB(255, 100, 110)
end)

local ResetAllBtn = Button(DebugPage, "RESET ALL SETTINGS")
ResetAllBtn.Activated:Connect(function()
    for k, v in pairs(Defaults) do Settings[k] = v end
    Bypass.Enabled = Settings.BypassEnabled
    RefreshAll()
    SetStatus("ALL SETTINGS RESET")
end)

local ToggleGui = Instance.new("ScreenGui")
ToggleGui.Name = "H3AD_SH0T_TOGGLE"
ToggleGui.ResetOnSpawn = false
ToggleGui.IgnoreGuiInset = true
ToggleGui.DisplayOrder = 999
ToggleGui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
ToggleGui.Parent = PlayerGui

local FloatingButton = Instance.new("TextButton")
FloatingButton.Size = UDim2.fromOffset(52, 52)
FloatingButton.Position = UDim2.new(0, 20, 0.5, -26)
FloatingButton.BackgroundColor3 = Color3.fromRGB(22, 22, 29)
FloatingButton.Text = "H3"
FloatingButton.TextColor3 = Color3.fromRGB(255, 35, 50)
FloatingButton.TextSize = 18
FloatingButton.Font = Enum.Font.GothamBlack
FloatingButton.AutoButtonColor = false
FloatingButton.Active = true
FloatingButton.Parent = ToggleGui
local FloatingCorner = Instance.new("UICorner")
FloatingCorner.CornerRadius = UDim.new(1, 0)
FloatingCorner.Parent = FloatingButton
local FloatingStroke = Instance.new("UIStroke")
FloatingStroke.Color = Color3.fromRGB(255, 35, 50)
FloatingStroke.Thickness = 2
FloatingStroke.Parent = FloatingButton

local fbDragging = false
local fbDragInput = nil
local fbDragStart = nil
local fbStartPos = nil
local fbOrigin = nil
local fbPressStart = nil
local fbPressing = false

FloatingButton.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
        fbDragInput = input
        fbDragStart = input.Position
        fbStartPos = FloatingButton.Position
        fbOrigin = input.Position
        fbDragging = false
        fbPressing = true
        fbPressStart = os.clock()
    end
end)

FloatingButton.InputChanged:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
        if fbDragInput and input == fbDragInput then
            local delta = input.Position - fbDragStart
            if not fbDragging and (input.Position - fbOrigin).Magnitude > 4 then
                fbDragging = true
            end
            if fbDragging then
                FloatingButton.Position = UDim2.new(fbStartPos.X.Scale, fbStartPos.X.Offset + delta.X,
                                                    fbStartPos.Y.Scale, fbStartPos.Y.Offset + delta.Y)
            end
        end
    end
end)

FloatingButton.MouseButton1Up:Connect(function()
    local dur = fbPressStart and (os.clock() - fbPressStart) or 0
    local wasDragging = fbDragging
    fbDragging = false
    fbDragInput = nil
    fbPressing = false
    fbPressStart = nil
    if wasDragging then return end
    if dur > 0.6 then return end
    Window.Visible = not Window.Visible
    if Window.Visible then
        Window.Size = minimized and UDim2.fromOffset(CurrentWidth, 48) or UDim2.fromOffset(CurrentWidth, CurrentHeight)
    end
    FloatingStroke.Color = Window.Visible and Accent or Color3.fromRGB(80, 80, 90)
    FloatingButton.BackgroundColor3 = Window.Visible and Color3.fromRGB(22, 22, 29) or Color3.fromRGB(40, 40, 50)
end)

UserInputService.InputEnded:Connect(function(input)
    if input == fbDragInput then
        fbDragging = false
        fbDragInput = nil
        fbPressing = false
        fbPressStart = nil
    end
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
    Sidebar.Visible = not minimized
    PageArea.Visible = not minimized
    Window.Size = minimized and UDim2.fromOffset(CurrentWidth, 48) or UDim2.fromOffset(CurrentWidth, CurrentHeight)
end)

CloseButton.Activated:Connect(function()
    Running = false
    for _, conn in ipairs(Connections) do pcall(function() conn:Disconnect() end) end
    for uid in pairs(PlayerEsp) do RemoveEspObjects(uid) end
    pcall(function()
        Gui:Destroy()
        Overlay:Destroy()
        ToggleGui:Destroy()
    end)
end)

SwitchPage("DASHBOARD")
RefreshPlayers()
RefreshAll()
Log("H3AD SH0T loaded with bypass")

task.spawn(function()
    while Running do
        task.wait(3)
        if Settings.AutoRefreshList and Running then pcall(RefreshPlayers) end
    end
end)

Connect(Players.PlayerAdded, function(plr)
    RefreshPlayers()
    Log("Player joined: " .. plr.Name)
end)
Connect(Players.PlayerRemoving, function(plr)
    RemoveEspObjects(plr.UserId)
    PlayerTags[plr.UserId] = nil
    RefreshPlayers()
    Log("Player left: " .. plr.Name)
end)

Connect(UserInputService.InputBegan, function(input, gameProcessed)
    if gameProcessed or input.UserInputType ~= Enum.UserInputType.Keyboard then return end
    if ListeningFor then
        if input.KeyCode == Enum.KeyCode.Escape then
            Keybinds[ListeningFor] = false
        else
            Keybinds[ListeningFor] = input.KeyCode
        end
        ListeningFor = nil
        RefreshAll()
        return
    end
    for actionId, boundKey in pairs(Keybinds) do
        if boundKey and input.KeyCode == boundKey then
            if actionId == "ToggleMenu" then
                Window.Visible = not Window.Visible
            elseif Settings[actionId] ~= nil then
                Settings[actionId] = not Settings[actionId]
                RefreshAll()
            end
        end
    end
end)

local function GetEspColor(player, isSelected)
    if Settings.TargetHighlight and isSelected then return Color3.fromRGB(255, 220, 80) end
    if Settings.BoxColorMode == "TEAM" and player.Team then return player.Team.TeamColor.Color
    elseif Settings.BoxColorMode == "WHITE" then return Color3.new(1, 1, 1) end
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
        local s = Stats.Network.ServerStatsItem["Data Ping"]
        if s then
            local v = s:GetValue()
            if type(v) == "string" then
                local n = tonumber(v:match("%d+"))
                return n or 0
            end
            return tonumber(v) or 0
        end
        return 0
    end)
    return ok and ping or 0
end

Connect(RunService.RenderStepped, function(dt)
    if not Running then return end

    if Bypass.HiddenFrames > 0 then
        Bypass.HiddenFrames = Bypass.HiddenFrames - 1
        if EspContainer then EspContainer.Visible = false end
        return
    else
        if EspContainer then EspContainer.Visible = true end
    end

    FrameCount = FrameCount + 1
    FPSTimer = FPSTimer + dt
    if FPSTimer >= 0.5 then
        FPSValue = math.floor(FrameCount / FPSTimer + 0.5)
        FrameCount = 0
        FPSTimer = 0
        PingValue = GetPing()
    end

    if Settings.Rainbow then
        Accent = Color3.fromHSV((os.clock() * Settings.RainbowSpeed * 0.25) % 1, 0.8, 1)
        for _, it in ipairs(AccentBound) do
            if it.Object and it.Object.Parent then it.Object[it.Property] = Accent end
        end
        UpdateCrosshair()
    end

    local cam = workspace.CurrentCamera
    if cam and Settings.FOVEnabled and cam.FieldOfView ~= Settings.FOVValue then
        cam.FieldOfView = Settings.FOVValue
    end

    Radar.Visible = Settings.Radar
    Radar.Size = UDim2.fromOffset(Settings.RadarSize, Settings.RadarSize)
    if Settings.Radar then RadarSweep.Rotation = (os.clock() * 60) % 360 end

    local myChar = LocalPlayer.Character
    local myRoot = myChar and myChar:FindFirstChild("HumanoidRootPart")
    local radarRadius = Settings.RadarSize * 0.5 - 8

    if Settings.AutoTargetNearest and myRoot then
        local closestPlayer, closestDist = nil, Settings.AutoTargetRange
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local char = player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if char and hum and hum.Health > 0 and root then
                    if not (Settings.HideTeammates and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team) then
                        local d = (root.Position - myRoot.Position).Magnitude
                        if d < closestDist then closestDist = d; closestPlayer = player end
                    end
                end
            end
        end
        if closestPlayer and CurrentTarget ~= closestPlayer.UserId then
            CurrentTarget = closestPlayer.UserId
            TargetStat.Text = closestPlayer.Name
        end
    end

    local closestAlertPlayer, closestAlertDist = nil, math.huge
    if Settings.DistanceAlert and myRoot then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local char = player.Character
                local hum = char and char:FindFirstChildOfClass("Humanoid")
                local root = char and char:FindFirstChild("HumanoidRootPart")
                if char and hum and hum.Health > 0 and root then
                    if not (Settings.HideTeammates and LocalPlayer.Team and player.Team and player.Team == LocalPlayer.Team) then
                        local d = (root.Position - myRoot.Position).Magnitude
                        if d < Settings.DistanceAlertRange and d < closestAlertDist then
                            closestAlertDist = d; closestAlertPlayer = player
                        end
                    end
                end
            end
        end
    end

    if closestAlertPlayer then
        DistanceAlertLabel.Visible = true
        local dVal = (Settings.DistanceUnit == "METERS") and (closestAlertDist * 0.28) or closestAlertDist
        local u = (Settings.DistanceUnit == "METERS") and "m" or "st"
        DistanceAlertLabel.Text = "! " .. closestAlertPlayer.Name .. " - " .. string.format("%.0f", dVal) .. u
    else
        DistanceAlertLabel.Visible = false
    end

    local previewMode = Settings.ESPPreview
    local originalTarget = CurrentTarget

    for _, player in ipairs(Players:GetPlayers()) do
        if player == LocalPlayer then continue end
        if previewMode then CurrentTarget = "ALL" end

        local entry = PlayerEsp[player.UserId] or CreateEspObjects(player.UserId)
        local blip = GetRadarBlip(player.UserId)
        local char = player.Character
        local hum = char and char:FindFirstChildOfClass("Humanoid")
        local root = char and char:FindFirstChild("HumanoidRootPart")
        local head = char and char:FindFirstChild("Head")

        local tracked = ShouldTrack(player) and char and hum and hum.Health > 0 and root and cam
        if not tracked then
            entry.holder.Visible = false
            blip.Visible = false
            continue
        end

        local distStuds = myRoot and (root.Position - myRoot.Position).Magnitude
            or (cam.CFrame.Position - root.Position).Magnitude
        if Settings.MaxDistance > 0 and distStuds > Settings.MaxDistance then
            entry.holder.Visible = false
            blip.Visible = false
            continue
        end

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
            local sel = (CurrentTarget == player.UserId)
            blip.Size = sel and UDim2.fromOffset(8, 8) or UDim2.fromOffset(5, 5)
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

        if not rootOnScreen or rootScreen.Z <= 0 then
            entry.holder.Visible = false
            continue
        end

        entry.holder.Visible = true
        local sel = (CurrentTarget == player.UserId)
        local color = GetEspColor(player, sel)
        local boxHeight = math.clamp(math.abs(botScreen.Y - topScreen.Y), 14, 500)
        local boxWidth = math.clamp(boxHeight * 0.58, 10, 350)
        local centerX = rootScreen.X
        local centerY = (topScreen.Y + botScreen.Y) * 0.5

        local useCorners = Settings.CornerBoxes and not Settings.Boxes
        entry.box.Visible = Settings.Boxes and not useCorners
        if Settings.Boxes and not useCorners then
            entry.box.Size = UDim2.fromOffset(boxWidth, boxHeight)
            entry.box.Position = UDim2.fromOffset(centerX - boxWidth * 0.5, centerY - boxHeight * 0.5)
            entry.boxStroke.Color = color
            entry.boxStroke.Thickness = Settings.BoxThickness
        end

        if useCorners then
            local cl, t = Settings.CornerBoxLength, Settings.BoxThickness
            local x, y = centerX - boxWidth * 0.5, centerY - boxHeight * 0.5
            DrawCorner(entry.corners.v[1], entry.corners.h[1], x, y, boxWidth, boxHeight, cl, t, color, false, false)
            DrawCorner(entry.corners.v[2], entry.corners.h[2], x + boxWidth, y, boxWidth, boxHeight, cl, t, color, false, true)
            DrawCorner(entry.corners.v[3], entry.corners.h[3], x, y + boxHeight, boxWidth, boxHeight, cl, t, color, true, false)
            DrawCorner(entry.corners.v[4], entry.corners.h[4], x + boxWidth, y + boxHeight, boxWidth, boxHeight, cl, t, color, true, true)
        else
            for i = 1, 4 do
                entry.corners.v[i].Visible = false
                entry.corners.h[i].Visible = false
            end
        end

        entry.hpBack.Visible = Settings.HealthBar
        if Settings.HealthBar then
            local ratio = math.clamp(hum.Health / math.max(1, hum.MaxHealth), 0, 1)
            local bw = Settings.HealthBarWidth
            entry.hpBack.Size = UDim2.fromOffset(bw, boxHeight)
            entry.hpBack.Position = UDim2.fromOffset(centerX - boxWidth * 0.5 - bw - 4, centerY - boxHeight * 0.5)
            entry.hpFill.Size = UDim2.new(1, 0, ratio, 0)
            entry.hpFill.Position = UDim2.new(0, 0, 1 - ratio, 0)
            entry.hpFill.BackgroundColor3 = Color3.fromRGB(255, 65, 80):Lerp(Color3.fromRGB(75, 230, 125), ratio)
        end

        local lines = {}
        if Settings.Names then table.insert(lines, player.DisplayName) end
        if Settings.Teams then table.insert(lines, "[" .. (player.Team and player.Team.Name or "NO TEAM") .. "]") end
        if Settings.HealthText then table.insert(lines, "HP: " .. math.floor(hum.Health)) end
        if Settings.Distance then
            local dVal = (Settings.DistanceUnit == "METERS") and (distStuds * 0.28) or distStuds
            local dtxt
            if dVal >= 1000 then dtxt = string.format("%dk", math.floor(dVal / 1000))
            elseif dVal >= 100 then dtxt = string.format("%d", math.floor(dVal))
            else dtxt = string.format("%.1f", dVal) end
            local u = (Settings.DistanceUnit == "METERS") and "m" or "st"
            table.insert(lines, dtxt .. " " .. u)
        end
        if Settings.SpeedESP then
            local v = root.Velocity
            local sp = math.sqrt(v.X * v.X + v.Z * v.Z)
            table.insert(lines, string.format("%.0f st/s", sp))
        end

        entry.infoLabel.Visible = (#lines > 0)
        if #lines > 0 then
            entry.infoLabel.Text = table.concat(lines, " | ")
            entry.infoLabel.TextSize = Settings.DistanceTextSize
            entry.infoLabel.TextColor3 = color
            entry.infoLabel.TextStrokeTransparency = 0.5
            entry.infoLabel.TextStrokeColor3 = Color3.new(0, 0, 0)
            entry.infoLabel.Size = UDim2.fromOffset(math.max(boxWidth + 40, 120), 22)
            entry.infoLabel.Position = UDim2.fromOffset(centerX - entry.infoLabel.Size.X.Offset * 0.5, centerY + boxHeight * 0.5 + 3)
        end

        local tag = PlayerTags[player.UserId]
        if tag then
            entry.tagLabel.Visible = true
            entry.tagLabel.Text = "[" .. tag .. "]"
            entry.tagLabel.TextColor3 = Color3.fromRGB(255, 220, 80)
            entry.tagLabel.Size = UDim2.fromOffset(math.max(boxWidth, 80), 16)
            entry.tagLabel.Position = UDim2.fromOffset(centerX - entry.tagLabel.Size.X.Offset * 0.5, topScreen.Y - 18)
        else
            entry.tagLabel.Visible = false
        end

        if Settings.HeadDots and head then
            local hs, ho = cam:WorldToViewportPoint(head.Position)
            if ho and hs.Z > 0 then
                entry.headDot.Visible = true
                entry.headDot.Size = UDim2.fromOffset(Settings.HeadDotSize, Settings.HeadDotSize)
                entry.headDot.Position = UDim2.fromOffset(hs.X, hs.Y)
                entry.headDot.BackgroundColor3 = color
            else
                entry.headDot.Visible = false
            end
        else
            entry.headDot.Visible = false
        end

        if Settings.Lines then
            local vps = cam.ViewportSize
            local startPt = Vector2.new(vps.X * 0.5, vps.Y)
            if Settings.Animated then
                startPt = Vector2.new(vps.X * 0.5 + math.sin(os.clock() * 4) * 80, vps.Y)
            end
            DrawLineFrame(entry.tracer, startPt, Vector2.new(centerX, centerY + boxHeight * 0.5),
                Settings.TracerThickness, color, Settings.TracerTransparency)
        else
            entry.tracer.Visible = false
        end

        for _, bl in ipairs(entry.boneLines) do bl.Visible = false end
        if Settings.Skeleton then
            local bones = char:FindFirstChild("UpperTorso") and R15Bones or R6Bones
            local idx = 0
            for _, pair in ipairs(bones) do
                if idx >= #entry.boneLines then break end
                local pA = char:FindFirstChild(pair[1])
                local pB = char:FindFirstChild(pair[2])
                if pA and pB and pA:IsA("BasePart") and pB:IsA("BasePart") then
                    local sA, visA = cam:WorldToViewportPoint(pA.Position)
                    local sB, visB = cam:WorldToViewportPoint(pB.Position)
                    if visA and visB and sA.Z > 0 and sB.Z > 0 then
                        idx = idx + 1
                        DrawLineFrame(entry.boneLines[idx], Vector2.new(sA.X, sA.Y),
                            Vector2.new(sB.X, sB.Y), Settings.SkeletonThickness, color, 0.1)
                    end
                end
            end
        end

        if previewMode then CurrentTarget = originalTarget end
    end

    PlayerStat.Text = tostring(#Players:GetPlayers())
    FPSStat.Text = tostring(FPSValue)
    StatusText.Text = CurrentStatus

    local hudParts = {}
    if Settings.FPS then table.insert(hudParts, "FPS: " .. tostring(FPSValue)) end
    if Settings.PlayerCounter then table.insert(hudParts, "PLAYERS: " .. tostring(#Players:GetPlayers())) end
    if Settings.PingDisplay then table.insert(hudParts, "PING: " .. tostring(math.floor(PingValue)) .. "ms") end
    HudStatsLabel.Text = table.concat(hudParts, "  |  ")

    if DebugLabel.Visible then
        local vp = cam and cam.ViewportSize or Vector2.zero
        DebugLabel.Text = string.format(
            "Scale: %.2f | Layout: %s | Viewport: %dx%d\nPage: %s | LastError: %s",
            Scale.Scale, tostring(Settings.LayoutMode),
            math.floor(vp.X), math.floor(vp.Y),
            tostring(CurrentPage), tostring(LastError)
        )
    end
end)
