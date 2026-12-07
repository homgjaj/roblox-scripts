--[[
    Cuk-Binzz FPS Hub V5 | VIP PRO MAX
    base V4 by Binzz99 | rewrite full

    Menu: RightShift / Insert hoac nut tron "CB" (keo duoc, dung duoc tren mobile)

    Executor can co (tuy tinh nang):
      Silent Aim      -> hookmetamethod + getnamecallmethod
      Aim Mouse mode  -> mousemoverel
      Anti-Recoil     -> mousemoverel
      Auto fire       -> mouse1press/mouse1release (fallback VirtualInputManager / VirtualUser)
      Save/Load       -> writefile/readfile/isfile
]]

local genv = (getgenv and getgenv()) or _G
if genv.CBV5_Unload then pcall(genv.CBV5_Unload) end

local cloneref = cloneref or function(x) return x end
local function Svc(n) return cloneref(game:GetService(n)) end

local Players  = Svc("Players")
local RS       = Svc("RunService")
local UIS      = Svc("UserInputService")
local TS       = Svc("TweenService")
local VU       = Svc("VirtualUser")
local Lighting = Svc("Lighting")
local HttpS    = Svc("HttpService")
local Stats    = Svc("Stats")
local CoreGui  = Svc("CoreGui")
local TeleportS = Svc("TeleportService")
local VIM
pcall(function() VIM = Svc("VirtualInputManager") end)

local Camera = workspace.CurrentCamera
local lp     = Players.LocalPlayer
local mouse  = lp:GetMouse()

local Alive = true
local Conns = {}
local function Track(c) Conns[#Conns + 1] = c; return c end
Track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    Camera = workspace.CurrentCamera
end))

-- ============================================================
--  STATE
-- ============================================================
local S = {
    -- aimbot
    Aimbot = false, AimMode = "Always", AimMethod = "Camera", AimPart = "Head",
    AimFOV = 120, AimStrength = 60, AimMaxDist = 1000, Sticky = true,
    Prediction = false, PredMult = 100,
    TeamCheck = true, VisibleCheck = true, ShowFOV = false,
    -- silent aim
    Silent = false, SilentFOV = 150, SilentPart = "Head", HitChance = 100, ShowSilentFOV = false,
    -- fire
    AutoShoot = false, AutoRadius = 30, FireInterval = 60,
    Trigger = false, TrigDelay = 60,
    AntiRecoil = false, RecoilPull = 3,
    -- visuals
    ESP = false, ESPBox = true, ESPName = true, ESPHealth = true, ESPDist = true,
    ESPChams = false, ESPTracer = false, ESPTeam = false, ESPMaxDist = 1000, ESPColor = 1,
    Radar = false, RadarRange = 200,
    Crosshair = false, CrossStyle = "Classic", CrossGap = 5, CrossSize = 12, CrossThick = 2, CrossColor = 1,
    Fullbright = false, FixLag = false,
    -- movement
    Speed = false, SpeedVal = 40, SpeedMethod = "CFrame",
    Fly = false, FlySpeed = 60, NoClip = false, InfJump = false, Bhop = false,
    SpinBot = false, SpinSpeed = 10,
    -- misc
    AntiAFK = true,
}
local Setters = {}
local nosave = { Fly = true }

-- ============================================================
--  CHARACTER
-- ============================================================
local char, hrp, hum
local wsApplied, origWalk = false, nil
local ncOrig, ncActive = {}, false

local function BindChar(c)
    char = c
    hrp = nil
    hum = nil
    task.spawn(function()
        local r = c:WaitForChild("HumanoidRootPart", 15)
        local h = c:WaitForChild("Humanoid", 15)
        if c ~= char then return end
        hrp, hum = r, h
        wsApplied = false
        if S.SpinBot and hum then hum.AutoRotate = false end
    end)
end
if lp.Character then BindChar(lp.Character) end
Track(lp.CharacterAdded:Connect(BindChar))

-- ============================================================
--  HELPERS / TARGETING
-- ============================================================
local function Clamp(v, a, b) return math.max(a, math.min(b, v)) end

local pingMs = 50
local Vel = {}

local function IsEnemy(p)
    if p == lp then return false end
    if S.TeamCheck then
        local a1, a2 = p:GetAttribute("Team"), lp:GetAttribute("Team")
        if a1 ~= nil and a2 ~= nil then return a1 ~= a2 end
        if lp.Team and p.Team and lp.Team == p.Team then return false end
    end
    return true
end

local function GetRoot(c)
    return c and (c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart)
end
local function GetTorso(c)
    return c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") or GetRoot(c)
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
rayParams.IgnoreWater = true

local function RefreshRayFilter()
    local list = { Camera }
    if char then list[#list + 1] = char end
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character and not IsEnemy(p) then
            list[#list + 1] = p.Character
        end
    end
    rayParams.FilterDescendantsInstances = list
end

local function IsVisible(part, c)
    local cp = Camera.CFrame.Position
    local res = workspace:Raycast(cp, part.Position - cp, rayParams)
    return res == nil or res.Instance:IsDescendantOf(c)
end

local function PickPart(c, mode)
    if mode == "Head" then
        return c:FindFirstChild("Head") or GetRoot(c)
    elseif mode == "Torso" then
        return GetTorso(c)
    end
    local best, bd = nil, math.huge
    local vp = Camera.ViewportSize
    local cen = Vector2.new(vp.X / 2, vp.Y / 2)
    for _, n in ipairs({ "Head", "UpperTorso", "Torso", "HumanoidRootPart" }) do
        local pt = c:FindFirstChild(n)
        if pt then
            local v = Camera:WorldToViewportPoint(pt.Position)
            if v.Z > 0 then
                local d = (Vector2.new(v.X, v.Y) - cen).Magnitude
                if d < bd then bd = d; best = pt end
            end
        end
    end
    return best or GetRoot(c)
end

local function PredPos(p, part)
    if not S.Prediction then return part.Position end
    local t = Vel[p]
    if not t then return part.Position end
    local lead = Clamp(pingMs / 1000 * 0.5 + 0.02, 0, 0.35) * (S.PredMult / 100)
    return part.Position + t.vel * lead
end

local lockPlr, aimData, silentTarget = nil, nil, nil

local function Eval(p, fov, partMode)
    if not IsEnemy(p) then return nil end
    local c = p.Character
    if not c then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h and h.Health <= 0 then return nil end
    local part = PickPart(c, partMode)
    if not part then return nil end
    local pos = part.Position
    local dist = (pos - Camera.CFrame.Position).Magnitude
    if dist > S.AimMaxDist then return nil end
    local v = Camera:WorldToViewportPoint(pos)
    if v.Z <= 0 then return nil end
    local vp = Camera.ViewportSize
    local sd = (Vector2.new(v.X, v.Y) - Vector2.new(vp.X / 2, vp.Y / 2)).Magnitude
    if sd > fov then return nil end
    if S.VisibleCheck and not IsVisible(part, c) then return nil end
    return { plr = p, part = part, char = c, dist = dist, sdist = sd, pos = PredPos(p, part) }
end

local function ComputeTarget(fov, partMode, sticky)
    if sticky and lockPlr and lockPlr.Parent then
        local d = Eval(lockPlr, fov * 1.25, partMode)
        if d then return d end
    end
    local best = nil
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            local d = Eval(p, fov, partMode)
            if d and (not best or d.sdist < best.sdist) then best = d end
        end
    end
    return best
end

-- ============================================================
--  FIRE (autoshoot / triggerbot)
-- ============================================================
local firing, wantFire, lastClick = false, false, 0

local function SetFire(on)
    if on == firing then return end
    firing = on
    pcall(function()
        if mouse1press and mouse1release then
            if on then mouse1press() else mouse1release() end
        elseif VIM then
            local vp = Camera.ViewportSize
            VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, on, game, 0)
        else
            if on then
                VU:Button1Down(Vector2.new(0, 0), Camera.CFrame)
            else
                VU:Button1Up(Vector2.new(0, 0), Camera.CFrame)
            end
        end
    end)
end

local function UpdateFire(now)
    if wantFire then
        local iv = S.FireInterval / 1000
        if iv <= 0 then
            SetFire(true)
        elseif not firing and now - lastClick >= iv then
            lastClick = now
            SetFire(true)
            task.delay(0.035, function() SetFire(false) end)
        end
    elseif firing then
        SetFire(false)
    end
end

local function CrosshairEnemy()
    local cf = Camera.CFrame
    local res = workspace:Raycast(cf.Position, cf.LookVector * 2000, rayParams)
    if not res then return nil end
    local m = res.Instance
    for _ = 1, 8 do
        if not m then break end
        if m:IsA("Model") then
            local pl = Players:GetPlayerFromCharacter(m)
            if pl then
                if IsEnemy(pl) then
                    local h = m:FindFirstChildOfClass("Humanoid")
                    if not h or h.Health > 0 then return pl end
                end
                return nil
            end
        end
        m = m.Parent
    end
    return nil
end

-- ============================================================
--  SILENT AIM HOOKS
-- ============================================================
local hooksOK = false
local oldIndex, oldNamecall

local function ShouldRedirect(origin, dir)
    if S.HitChance < 100 and math.random(1, 100) > S.HitChance then return false end
    local cf = Camera.CFrame
    if (origin - cf.Position).Magnitude > 15 then return false end
    if dir.Magnitude < 5 then return false end
    return dir.Unit:Dot(cf.LookVector) > 0.5
end

local function InstallHooks()
    if hooksOK then return end
    if not (hookmetamethod and getnamecallmethod) then return end
    pcall(function()
        local wrap = newcclosure or function(f) return f end
        local chk = checkcaller or function() return false end

        oldIndex = hookmetamethod(game, "__index", wrap(function(self, key)
            if Alive and S.Silent and silentTarget and self == mouse and not chk() then
                if key == "Hit" then return CFrame.new(silentTarget.pos) end
                if key == "Target" then return silentTarget.part end
            end
            return oldIndex(self, key)
        end))

        oldNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            if Alive and S.Silent and silentTarget and self == workspace and not chk() then
                local method = getnamecallmethod()
                if method == "Raycast" then
                    local a = table.pack(...)
                    local origin, dir = a[1], a[2]
                    if typeof(origin) == "Vector3" and typeof(dir) == "Vector3" and ShouldRedirect(origin, dir) then
                        a[2] = (silentTarget.pos - origin).Unit * dir.Magnitude
                        return oldNamecall(self, table.unpack(a, 1, a.n))
                    end
                elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
                    or method == "FindPartOnRayWithWhitelist" then
                    local a = table.pack(...)
                    local ray = a[1]
                    if typeof(ray) == "Ray" and ShouldRedirect(ray.Origin, ray.Direction) then
                        a[1] = Ray.new(ray.Origin, (silentTarget.pos - ray.Origin).Unit * ray.Direction.Magnitude)
                        return oldNamecall(self, table.unpack(a, 1, a.n))
                    end
                end
            end
            return oldNamecall(self, ...)
        end))
        hooksOK = true
    end)
end

-- ============================================================
--  UI BASICS
-- ============================================================
local Theme = {
    Bg = Color3.fromRGB(12, 12, 20), Panel = Color3.fromRGB(19, 19, 31), Row = Color3.fromRGB(25, 25, 41),
    Stroke = Color3.fromRGB(46, 46, 74), Text = Color3.fromRGB(236, 236, 250), Dim = Color3.fromRGB(140, 140, 172),
    Accent = Color3.fromRGB(0, 200, 255), Accent2 = Color3.fromRGB(150, 90, 255), Off = Color3.fromRGB(52, 52, 78),
}
local TI = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

local function New(class, props, parent)
    local o = Instance.new(class)
    for k, v in pairs(props) do o[k] = v end
    if parent then o.Parent = parent end
    return o
end
local function Round(o, r) return New("UICorner", { CornerRadius = UDim.new(0, r) }, o) end
local function Stroke(o, col, th)
    return New("UIStroke", { Color = col, Thickness = th or 1, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }, o)
end

local function KillOld()
    local hosts = {}
    pcall(function() hosts[#hosts + 1] = CoreGui end)
    pcall(function() if gethui then hosts[#hosts + 1] = gethui() end end)
    pcall(function() hosts[#hosts + 1] = lp:FindFirstChild("PlayerGui") end)
    for _, h in ipairs(hosts) do
        for _, n in ipairs({ "CBV4", "CBRadar", "CBV5", "CBV5ESP" }) do
            pcall(function()
                local o = h:FindFirstChild(n)
                if o then o:Destroy() end
            end)
        end
    end
end
KillOld()

local Gui = New("ScreenGui", {
    Name = "CBV5", ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
})
pcall(function() if syn and syn.protect_gui then syn.protect_gui(Gui) end end)
do
    local ok = pcall(function() Gui.Parent = (gethui and gethui()) or CoreGui end)
    if not ok or not Gui.Parent then Gui.Parent = lp:WaitForChild("PlayerGui") end
end

-- ============================================================
--  OVERLAYS: FOV rings, crosshair, tracers
-- ============================================================
local function MakeRing(col)
    local r = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(240, 240), BackgroundTransparency = 1, BorderSizePixel = 0,
        Visible = false, ZIndex = 3,
    }, Gui)
    Round(r, 9999)
    Stroke(r, col, 1.6)
    return r
end
local AimRing = MakeRing(Color3.fromRGB(0, 220, 255))
local SilentRing = MakeRing(Color3.fromRGB(190, 100, 255))

local function UpdateRings()
    AimRing.Size = UDim2.fromOffset(S.AimFOV * 2, S.AimFOV * 2)
    AimRing.Visible = S.ShowFOV
    SilentRing.Size = UDim2.fromOffset(S.SilentFOV * 2, S.SilentFOV * 2)
    SilentRing.Visible = S.ShowSilentFOV
end

local CrossBox = New("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 4,
}, Gui)
local crossParts = {}
local CROSS_COLORS = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 255, 90),
    Color3.fromRGB(255, 225, 0), Color3.fromRGB(0, 220, 255), Color3.fromRGB(190, 100, 255),
}

local function BuildCrosshair()
    for _, f in ipairs(crossParts) do pcall(function() f:Destroy() end) end
    crossParts = {}
    CrossBox.Visible = S.Crosshair
    if not S.Crosshair then return end

    local col = CROSS_COLORS[S.CrossColor] or CROSS_COLORS[1]
    local gap, sz, thk = S.CrossGap, S.CrossSize, S.CrossThick

    local function Line(ox, oy, w, h, rot)
        local f = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w, h),
            Position = UDim2.new(0.5, ox, 0.5, oy), BackgroundColor3 = col,
            BorderSizePixel = 0, Rotation = rot or 0,
        }, CrossBox)
        crossParts[#crossParts + 1] = f
        return f
    end
    local function Dot(size)
        local f = Line(0, 0, size, size, 0)
        Round(f, 9999)
    end

    local st = S.CrossStyle
    local d = gap + sz / 2
    if st == "Classic" then
        Line(0, -d, thk, sz); Line(0, d, thk, sz); Line(-d, 0, sz, thk); Line(d, 0, sz, thk)
    elseif st == "Dot" then
        Dot(thk * 3)
    elseif st == "T" then
        Line(0, d, thk, sz); Line(-d, 0, sz, thk); Line(d, 0, sz, thk)
    elseif st == "X" then
        local off = d * 0.7071
        for _, sx in ipairs({ -1, 1 }) do
            for _, sy in ipairs({ -1, 1 }) do
                Line(sx * off, sy * off, thk, sz, (sx * sy < 0) and 45 or -45)
            end
        end
    elseif st == "Circle" then
        local dia = (gap + sz) * 2
        local ring = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(dia, dia),
            Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0,
        }, CrossBox)
        Round(ring, 9999)
        Stroke(ring, col, thk)
        crossParts[#crossParts + 1] = ring
        Dot(thk * 2)
    end
end

local TracerLayer = New("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2,
}, Gui)

-- ============================================================
--  ESP
-- ============================================================
local ESPFolder = New("Folder", { Name = "CBV5ESP" })
ESPFolder.Parent = Gui.Parent
local ESPObjs = {}
local ESP_COLORS = {
    Color3.fromRGB(255, 60, 60), Color3.fromRGB(255, 170, 0), Color3.fromRGB(80, 255, 120),
    Color3.fromRGB(0, 200, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 100, 255),
}
local TEAM_COLOR = Color3.fromRGB(80, 255, 120)

local function BuildESP(p)
    local o = {}
    o.bb = New("BillboardGui", {
        Name = p.Name, AlwaysOnTop = true, Size = UDim2.new(4, 0, 6, 0),
        StudsOffset = Vector3.new(0, 0.3, 0), LightInfluence = 0, ResetOnSpawn = false, Enabled = false,
    }, ESPFolder)
    o.box = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0 }, o.bb)
    o.boxStroke = Stroke(o.box, Color3.new(1, 0, 0), 1.5)
    o.name = New("TextLabel", {
        Size = UDim2.new(1, 120, 0, 14), Position = UDim2.new(0, -60, 0, -16), BackgroundTransparency = 1,
        Text = p.Name, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.3,
        TextSize = 12, Font = Enum.Font.GothamBold,
    }, o.bb)
    o.hpBg = New("Frame", {
        Size = UDim2.new(0, 4, 1, 0), Position = UDim2.new(0, -8, 0, 0),
        BackgroundColor3 = Color3.fromRGB(30, 30, 30), BorderSizePixel = 0,
    }, o.bb)
    o.hpFill = New("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 220, 60), BorderSizePixel = 0,
    }, o.hpBg)
    o.dist = New("TextLabel", {
        Size = UDim2.new(1, 120, 0, 14), Position = UDim2.new(0, -60, 1, 2), BackgroundTransparency = 1,
        Text = "", TextColor3 = Color3.fromRGB(255, 230, 100), TextStrokeTransparency = 0.3,
        TextSize = 11, Font = Enum.Font.GothamBold,
    }, o.bb)
    o.hl = New("Highlight", {
        Enabled = false, FillTransparency = 0.55, OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, ESPFolder)
    o.tr = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 0, 0),
        Visible = false, Size = UDim2.fromOffset(0, 1),
    }, TracerLayer)
    ESPObjs[p] = o
    return o
end

local function HideESP(o)
    o.bb.Enabled = false
    o.hl.Enabled = false
    o.tr.Visible = false
end

local function DestroyESP(p)
    local o = ESPObjs[p]
    if not o then return end
    ESPObjs[p] = nil
    pcall(function() o.bb:Destroy() end)
    pcall(function() o.hl:Destroy() end)
    pcall(function() o.tr:Destroy() end)
end
Track(Players.PlayerRemoving:Connect(function(p)
    DestroyESP(p)
    Vel[p] = nil
end))

local function UpdateESP()
    if not S.ESP then
        for _, o in pairs(ESPObjs) do HideESP(o) end
        return
    end
    local cam = Camera
    local vp = cam.ViewportSize
    local baseCol = ESP_COLORS[S.ESPColor] or ESP_COLORS[1]

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp then
            local o = ESPObjs[p]
            local c = p.Character
            local root = c and GetRoot(c)
            local h = c and c:FindFirstChildOfClass("Humanoid")
            local enemy = IsEnemy(p)
            local show = root ~= nil and (enemy or S.ESPTeam) and (not h or h.Health > 0)
            local dist = 0
            if show then
                dist = (root.Position - cam.CFrame.Position).Magnitude
                if dist > S.ESPMaxDist then show = false end
            end

            if show then
                if not o then o = BuildESP(p) end
                local col = enemy and baseCol or TEAM_COLOR
                if o.bb.Adornee ~= root then o.bb.Adornee = root end
                o.bb.MaxDistance = S.ESPMaxDist
                o.bb.Enabled = S.ESPBox or S.ESPName or S.ESPHealth or S.ESPDist
                o.box.Visible = S.ESPBox
                o.boxStroke.Color = col
                o.name.Visible = S.ESPName
                o.name.Text = p.Name
                o.dist.Visible = S.ESPDist
                o.dist.Text = math.floor(dist) .. "m"
                o.hpBg.Visible = S.ESPHealth and h ~= nil
                if h and h.MaxHealth > 0 then
                    local pct = Clamp(h.Health / h.MaxHealth, 0, 1)
                    o.hpFill.Size = UDim2.fromScale(1, pct)
                    o.hpFill.BackgroundColor3 = pct > 0.6 and Color3.fromRGB(0, 220, 60)
                        or pct > 0.3 and Color3.fromRGB(255, 180, 0) or Color3.fromRGB(255, 40, 40)
                end
                if S.ESPChams then
                    if o.hl.Adornee ~= c then o.hl.Adornee = c end
                    o.hl.FillColor = col
                    o.hl.OutlineColor = col
                    o.hl.Enabled = true
                else
                    o.hl.Enabled = false
                end
                local v = cam:WorldToViewportPoint(root.Position)
                if S.ESPTracer and v.Z > 0 then
                    local a = Vector2.new(vp.X / 2, vp.Y)
                    local b = Vector2.new(v.X, v.Y)
                    local dv = b - a
                    o.tr.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
                    o.tr.Size = UDim2.fromOffset(dv.Magnitude, 1.5)
                    o.tr.Rotation = math.deg(math.atan2(dv.Y, dv.X))
                    o.tr.BackgroundColor3 = col
                    o.tr.Visible = true
                else
                    o.tr.Visible = false
                end
            elseif o then
                HideESP(o)
            end
        end
    end
end

-- ============================================================
--  RADAR
-- ============================================================
local RADAR_R = 70
local RadarFrame = New("Frame", {
    Size = UDim2.fromOffset(RADAR_R * 2 + 12, RADAR_R * 2 + 26),
    Position = UDim2.new(1, -(RADAR_R * 2 + 22), 0, 54),
    BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.1, BorderSizePixel = 0, Visible = false, ZIndex = 5,
}, Gui)
Round(RadarFrame, 10)
Stroke(RadarFrame, Theme.Accent, 1.2)
local RadarHdr = New("TextButton", {
    Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, AutoButtonColor = false,
    Text = "  RADAR", TextColor3 = Theme.Accent, TextSize = 10, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, RadarFrame)
Round(RadarHdr, 10)
local RadarCircle = New("Frame", {
    Size = UDim2.fromOffset(RADAR_R * 2, RADAR_R * 2), Position = UDim2.fromOffset(6, 20),
    BackgroundColor3 = Color3.fromRGB(8, 8, 26), BorderSizePixel = 0,
}, RadarFrame)
Round(RadarCircle, 9999)
Stroke(RadarCircle, Color3.fromRGB(0, 80, 160), 1)
New("Frame", { Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, 0.5),
    BackgroundColor3 = Color3.fromRGB(0, 55, 110), BorderSizePixel = 0 }, RadarCircle)
New("Frame", { Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromScale(0.5, 0),
    BackgroundColor3 = Color3.fromRGB(0, 55, 110), BorderSizePixel = 0 }, RadarCircle)
Round(New("Frame", { Size = UDim2.fromOffset(7, 7), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(0, 220, 100),
    BorderSizePixel = 0, ZIndex = 3 }, RadarCircle), 9999)
New("Frame", { Size = UDim2.fromOffset(2, 11), AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(0, 255, 120),
    BorderSizePixel = 0, ZIndex = 3 }, RadarCircle)

local RadarDots = {}
local function GetDot(i)
    local d = RadarDots[i]
    if d then return d end
    d = New("Frame", {
        Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(255, 60, 60),
        BorderSizePixel = 0, Visible = false, ZIndex = 2,
    }, RadarCircle)
    Round(d, 9999)
    RadarDots[i] = d
    return d
end

local function UpdateRadar()
    if not S.Radar or not hrp then
        for _, d in ipairs(RadarDots) do d.Visible = false end
        return
    end
    local cf = Camera.CFrame
    local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if fwd.Magnitude < 0.01 then fwd = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z) end
    if fwd.Magnitude < 0.01 then return end
    fwd = fwd.Unit
    local right = Vector3.new(-fwd.Z, 0, fwd.X)
    local scale = RADAR_R / S.RadarRange
    local n = 0
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character then
            local enemy = IsEnemy(p)
            local root = GetRoot(p.Character)
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if root and (enemy or S.ESPTeam) and (not h or h.Health > 0) then
                local diff = root.Position - hrp.Position
                if Vector3.new(diff.X, 0, diff.Z).Magnitude <= S.RadarRange then
                    n = n + 1
                    local dot = GetDot(n)
                    local px = diff:Dot(right) * scale
                    local py = -diff:Dot(fwd) * scale
                    local m = math.sqrt(px * px + py * py)
                    if m > RADAR_R - 4 then
                        px = px / m * (RADAR_R - 4)
                        py = py / m * (RADAR_R - 4)
                    end
                    dot.Position = UDim2.new(0.5, px, 0.5, py)
                    dot.BackgroundColor3 = enemy and Color3.fromRGB(255, 60, 60) or TEAM_COLOR
                    dot.Visible = true
                end
            end
        end
    end
    for i = n + 1, #RadarDots do RadarDots[i].Visible = false end
end

-- ============================================================
--  MOVEMENT HELPERS
-- ============================================================
local function EnsureFly()
    if not hrp or not hrp.Parent or not hum then return end
    if not hrp:FindFirstChild("CBFlyG") then
        New("BodyGyro", { Name = "CBFlyG", MaxTorque = Vector3.new(9e9, 9e9, 9e9), D = 100 }, hrp)
    end
    if not hrp:FindFirstChild("CBFlyV") then
        New("BodyVelocity", { Name = "CBFlyV", MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero }, hrp)
    end
    hum.PlatformStand = true
end

local function StopFly()
    if hrp then
        local a = hrp:FindFirstChild("CBFlyG")
        if a then a:Destroy() end
        local b = hrp:FindFirstChild("CBFlyV")
        if b then b:Destroy() end
    end
    if hum then hum.PlatformStand = false end
end

-- ============================================================
--  WORLD: fullbright / fix lag
-- ============================================================
local fbOrig = nil
local function ApplyFullbright(on)
    if on then
        if not fbOrig then
            fbOrig = {
                Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
                GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
                OutdoorAmbient = Lighting.OutdoorAmbient,
            }
        end
        Lighting.Brightness = 2
        Lighting.ClockTime = 14
        Lighting.FogEnd = 1e6
        Lighting.GlobalShadows = false
        Lighting.Ambient = Color3.fromRGB(178, 178, 178)
        Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
    elseif fbOrig then
        for k, v in pairs(fbOrig) do
            pcall(function() Lighting[k] = v end)
        end
        fbOrig = nil
    end
end

local lagOrig = setmetatable({}, { __mode = "k" })
local lagFx = {}
local lagConn = nil
local lagMisc = nil

local function LagApply(o)
    pcall(function()
        if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
            if lagOrig[o] == nil then lagOrig[o] = o.Enabled end
            o.Enabled = false
        elseif o:IsA("BasePart") and not (char and o:IsDescendantOf(char)) then
            if lagOrig[o] == nil then lagOrig[o] = { o.Material, o.CastShadow } end
            o.Material = Enum.Material.SmoothPlastic
            o.CastShadow = false
        end
    end)
end

local function ApplyFixLag(on)
    if on then
        if not lagMisc then
            lagMisc = { shadows = Lighting.GlobalShadows }
            pcall(function()
                local t = workspace.Terrain
                lagMisc.wave, lagMisc.speed, lagMisc.refl, lagMisc.trans =
                    t.WaterWaveSize, t.WaterWaveSpeed, t.WaterReflectance, t.WaterTransparency
            end)
        end
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        pcall(function() Lighting.GlobalShadows = false end)
        for _, fx in ipairs(Lighting:GetChildren()) do
            if fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect") or fx:IsA("SunRaysEffect")
                or fx:IsA("DepthOfFieldEffect") or fx:IsA("BloomEffect") then
                if lagFx[fx] == nil then lagFx[fx] = fx.Enabled end
                fx.Enabled = false
            end
        end
        pcall(function()
            local t = workspace.Terrain
            t.WaterWaveSize = 0; t.WaterWaveSpeed = 0; t.WaterReflectance = 0
        end)
        if lagConn then lagConn:Disconnect() end
        lagConn = workspace.DescendantAdded:Connect(function(o)
            if S.FixLag then LagApply(o) end
        end)
        task.spawn(function()
            local list = workspace:GetDescendants()
            for i = 1, #list do
                if not (S.FixLag and Alive) then break end
                LagApply(list[i])
                if i % 400 == 0 then task.wait() end
            end
        end)
    else
        if lagConn then lagConn:Disconnect(); lagConn = nil end
        for o, v in pairs(lagOrig) do
            pcall(function()
                if type(v) == "boolean" then
                    o.Enabled = v
                else
                    o.Material = v[1]
                    o.CastShadow = v[2]
                end
            end)
        end
        lagOrig = setmetatable({}, { __mode = "k" })
        for fx, v in pairs(lagFx) do pcall(function() fx.Enabled = v end) end
        lagFx = {}
        pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
        if lagMisc then
            pcall(function() Lighting.GlobalShadows = lagMisc.shadows end)
            pcall(function()
                local t = workspace.Terrain
                t.WaterWaveSize = lagMisc.wave or t.WaterWaveSize
                t.WaterWaveSpeed = lagMisc.speed or t.WaterWaveSpeed
                t.WaterReflectance = lagMisc.refl or t.WaterReflectance
            end)
            lagMisc = nil
        end
    end
end

-- ============================================================
--  MENU
-- ============================================================
local Win = New("Frame", {
    Name = "Win", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(450, 300), BackgroundColor3 = Theme.Bg, BorderSizePixel = 0,
    ClipsDescendants = true, Active = true, Visible = true, ZIndex = 50,
}, Gui)
Round(Win, 12)
Stroke(Win, Theme.Stroke, 1.4)
local WinScale = New("UIScale", {}, Win)
local function FitScale()
    local vp = Camera.ViewportSize
    WinScale.Scale = Clamp(math.min(vp.Y / 330, vp.X / 470, 1), 0.5, 1)
end
FitScale()
Track(Camera:GetPropertyChangedSignal("ViewportSize"):Connect(FitScale))

local function MakeDraggable(handle, target)
    local st = { moved = false }
    local dragging, sp, sw = false, nil, nil
    handle.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true; st.moved = false; sp = i.Position; sw = target.Position
        end
    end)
    Track(UIS.InputChanged:Connect(function(i)
        if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement
            or i.UserInputType == Enum.UserInputType.Touch) then
            local d = i.Position - sp
            if d.Magnitude > 6 then st.moved = true end
            if st.moved then
                target.Position = UDim2.new(sw.X.Scale, sw.X.Offset + d.X, sw.Y.Scale, sw.Y.Offset + d.Y)
            end
        end
    end))
    Track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = false
        end
    end))
    return st
end

local Hdr = New("TextButton", {
    Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
    Text = "", AutoButtonColor = false,
}, Win)
local hdrLine = New("Frame", {
    Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
}, Hdr)
New("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.Accent2) }, hdrLine)
local title = New("TextLabel", {
    Size = UDim2.new(0, 170, 1, -2), Position = UDim2.fromOffset(12, 0), BackgroundTransparency = 1,
    Text = "CUK-BINZZ  V5  VIP", TextColor3 = Color3.new(1, 1, 1), TextSize = 15, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Hdr)
New("UIGradient", { Color = ColorSequence.new(Theme.Accent, Theme.Accent2) }, title)

local StatFPS = New("TextLabel", {
    Size = UDim2.fromOffset(64, 14), Position = UDim2.new(1, -128, 0, 4), BackgroundTransparency = 1,
    Text = "FPS --", TextColor3 = Color3.fromRGB(0, 255, 120), TextSize = 11, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Hdr)
local StatPing = New("TextLabel", {
    Size = UDim2.fromOffset(64, 14), Position = UDim2.new(1, -128, 0, 17), BackgroundTransparency = 1,
    Text = "PING --", TextColor3 = Color3.fromRGB(255, 180, 0), TextSize = 11, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Hdr)
local StatTgt = New("TextLabel", {
    Size = UDim2.fromOffset(120, 14), Position = UDim2.new(1, -254, 0, 10), BackgroundTransparency = 1,
    Text = "", TextColor3 = Color3.fromRGB(255, 225, 0), TextSize = 10, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
}, Hdr)
local CloseBtn = New("TextButton", {
    Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -32, 0, 5), BackgroundColor3 = Color3.fromRGB(170, 28, 40),
    Text = "X", TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
}, Hdr)
Round(CloseBtn, 6)
MakeDraggable(Hdr, Win)

local Side = New("Frame", {
    Size = UDim2.new(0, 92, 1, -54), Position = UDim2.fromOffset(0, 36), BackgroundTransparency = 1, BorderSizePixel = 0,
}, Win)
New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, Side)
New("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 4), PaddingTop = UDim.new(0, 6) }, Side)

local Content = New("Frame", {
    Size = UDim2.new(1, -98, 1, -56), Position = UDim2.fromOffset(94, 38), BackgroundTransparency = 1, BorderSizePixel = 0,
}, Win)

local StatusLbl = New("TextLabel", {
    Size = UDim2.new(1, -12, 0, 16), Position = UDim2.new(0, 8, 1, -17), BackgroundTransparency = 1,
    Text = "ready | RightShift / Insert = an/hien menu", TextColor3 = Theme.Dim, TextSize = 10, Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Win)
local function SetStatus(t) StatusLbl.Text = t end

local Pages, TabBtns, Order = {}, {}, {}
local function SelectTab(name)
    for n, pg in pairs(Pages) do pg.Visible = (n == name) end
    for n, b in pairs(TabBtns) do
        local on = (n == name)
        b.BackgroundColor3 = on and Theme.Accent or Theme.Row
        b.TextColor3 = on and Color3.fromRGB(8, 8, 16) or Theme.Dim
    end
end
local tabCount = 0
local function NewTab(name)
    tabCount = tabCount + 1
    local btn = New("TextButton", {
        Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = Theme.Row, BorderSizePixel = 0, Text = name,
        TextColor3 = Theme.Dim, TextSize = 12, Font = Enum.Font.GothamBold, LayoutOrder = tabCount, AutoButtonColor = false,
    }, Side)
    Round(btn, 7)
    local pg = New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = 3, ScrollBarImageColor3 = Theme.Accent, AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
    }, Content)
    New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, pg)
    New("UIPadding", { PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 6) }, pg)
    Pages[name] = pg
    TabBtns[name] = btn
    btn.MouseButton1Click:Connect(function() SelectTab(name) end)
    return pg
end

local function NextOrder(page)
    Order[page] = (Order[page] or 0) + 1
    return Order[page]
end
local function MkRow(page, h)
    local r = New("Frame", {
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Theme.Row, BorderSizePixel = 0, LayoutOrder = NextOrder(page),
    }, page)
    Round(r, 8)
    return r
end
local function RowLabel(row, text, w)
    return New("TextLabel", {
        Size = UDim2.new(w or 0.62, 0, 0, 18), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = Theme.Text, TextSize = 12, Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, row)
end

local function AddSection(page, text)
    New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = text, TextColor3 = Theme.Accent,
        TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left, LayoutOrder = NextOrder(page),
    }, page)
end

local function AddNote(page, text, h)
    New("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 28), BackgroundTransparency = 1, Text = text, TextColor3 = Theme.Dim,
        TextSize = 10, Font = Enum.Font.Gotham, TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top, LayoutOrder = NextOrder(page),
    }, page)
end

local function SafeCb(cb, v)
    if not cb then return end
    local ok, err = pcall(cb, v)
    if not ok then warn("[CBV5] " .. tostring(err)) end
end

local function AddToggle(page, label, key, cb)
    local row = MkRow(page, 34)
    local lb = RowLabel(row, label)
    lb.Position = UDim2.new(0, 10, 0.5, -9)
    local sw = New("Frame", {
        Size = UDim2.fromOffset(40, 20), Position = UDim2.new(1, -48, 0.5, -10), BackgroundColor3 = Theme.Off, BorderSizePixel = 0,
    }, row)
    Round(sw, 10)
    local kn = New("Frame", {
        Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(3, 3), BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, sw)
    Round(kn, 7)
    local function render(v)
        TS:Create(sw, TI, { BackgroundColor3 = v and Theme.Accent or Theme.Off }):Play()
        TS:Create(kn, TI, { Position = v and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }):Play()
    end
    local function set(v)
        S[key] = v and true or false
        render(S[key])
        SafeCb(cb, S[key])
    end
    local btn = New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, row)
    btn.MouseButton1Click:Connect(function() set(not S[key]) end)
    Setters[key] = set
    render(S[key])
end

local sliderUpdate, sliderPage = nil, nil
Track(UIS.InputChanged:Connect(function(i)
    if sliderUpdate and (i.UserInputType == Enum.UserInputType.MouseMovement
        or i.UserInputType == Enum.UserInputType.Touch) then
        sliderUpdate(i.Position.X)
    end
end))
Track(UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        if sliderPage then sliderPage.ScrollingEnabled = true end
        sliderUpdate, sliderPage = nil, nil
    end
end))

local function AddSlider(page, label, key, mn, mx, step, cb, suffix)
    suffix = suffix or ""
    local row = MkRow(page, 42)
    local lb = RowLabel(row, label, 0.65)
    lb.Position = UDim2.fromOffset(10, 3)
    local val = New("TextLabel", {
        Size = UDim2.new(0.35, -12, 0, 18), Position = UDim2.new(0.65, 0, 0, 3), BackgroundTransparency = 1, Text = "",
        TextColor3 = Theme.Accent, TextSize = 12, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local hit = New("TextButton", {
        Size = UDim2.new(1, -20, 0, 20), Position = UDim2.fromOffset(10, 20), BackgroundTransparency = 1, Text = "",
        AutoButtonColor = false,
    }, row)
    local bar = New("Frame", {
        Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3), BackgroundColor3 = Theme.Off, BorderSizePixel = 0,
    }, hit)
    Round(bar, 3)
    local fill = New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, bar)
    Round(fill, 3)
    local knob = New("Frame", {
        Size = UDim2.fromOffset(12, 12), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, bar)
    Round(knob, 6)
    local function render()
        local r = Clamp((S[key] - mn) / (mx - mn), 0, 1)
        fill.Size = UDim2.fromScale(r, 1)
        knob.Position = UDim2.fromScale(r, 0.5)
        val.Text = tostring(S[key]) .. suffix
    end
    local function set(v)
        v = Clamp(math.floor(v / step + 0.5) * step, mn, mx)
        S[key] = v
        render()
        SafeCb(cb, v)
    end
    local function fromX(x)
        local r = Clamp((x - hit.AbsolutePosition.X) / math.max(hit.AbsoluteSize.X, 1), 0, 1)
        set(mn + (mx - mn) * r)
    end
    hit.InputBegan:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliderUpdate, sliderPage = fromX, page
            page.ScrollingEnabled = false
            fromX(i.Position.X)
        end
    end)
    Setters[key] = set
    render()
end

local function AddCycle(page, label, key, options, cb)
    local row = MkRow(page, 34)
    local lb = RowLabel(row, label, 0.5)
    lb.Position = UDim2.new(0, 10, 0.5, -9)
    local btn = New("TextButton", {
        Size = UDim2.fromOffset(112, 22), Position = UDim2.new(1, -120, 0.5, -11), BackgroundColor3 = Theme.Off,
        Text = tostring(S[key]), TextColor3 = Theme.Text, TextSize = 12, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
    }, row)
    Round(btn, 6)
    local function set(v)
        S[key] = v
        btn.Text = tostring(v)
        SafeCb(cb, v)
    end
    btn.MouseButton1Click:Connect(function()
        local idx = 1
        for i, o in ipairs(options) do
            if o == S[key] then idx = i end
        end
        set(options[idx % #options + 1])
    end)
    Setters[key] = set
end

local function AddColors(page, label, key, colors, cb)
    local row = MkRow(page, 46)
    local lb = RowLabel(row, label, 0.8)
    lb.Position = UDim2.fromOffset(10, 3)
    local strokes = {}
    for i, c in ipairs(colors) do
        local b = New("TextButton", {
            Size = UDim2.fromOffset(28, 18), Position = UDim2.fromOffset(10 + (i - 1) * 34, 24), BackgroundColor3 = c,
            Text = "", AutoButtonColor = false, BorderSizePixel = 0,
        }, row)
        Round(b, 5)
        local st = Stroke(b, Color3.new(1, 1, 1), 2)
        strokes[i] = st
        b.MouseButton1Click:Connect(function() Setters[key](i) end)
    end
    local function render(v)
        for i, st in ipairs(strokes) do st.Enabled = (i == v) end
    end
    Setters[key] = function(v)
        S[key] = v
        render(v)
        SafeCb(cb, v)
    end
    render(S[key])
end

local function AddButton(page, label, cb, col)
    local b = New("TextButton", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = col or Color3.fromRGB(0, 90, 150), Text = label,
        TextColor3 = Color3.new(1, 1, 1), TextSize = 12, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
        LayoutOrder = NextOrder(page),
    }, page)
    Round(b, 8)
    b.MouseButton1Click:Connect(function() SafeCb(cb) end)
end

-- ---------------- TAB: AIM ----------------
local tAim = NewTab("AIM")
AddSection(tAim, "AIMBOT")
AddToggle(tAim, "Aimbot", "Aimbot")
AddCycle(tAim, "Kich hoat", "AimMode", { "Always", "Hold RMB", "Hold LMB" })
AddCycle(tAim, "Kieu aim", "AimMethod", { "Camera", "Mouse" }, function(v)
    if v == "Mouse" and not mousemoverel then SetStatus("Mouse mode can mousemoverel -> se dung Camera") end
end)
AddCycle(tAim, "Vi tri", "AimPart", { "Head", "Torso", "Closest" })
AddSlider(tAim, "FOV", "AimFOV", 20, 500, 5, UpdateRings, " px")
AddSlider(tAim, "Do chat (Strength)", "AimStrength", 1, 100, 1, nil, "%")
AddSlider(tAim, "Khoang cach toi da", "AimMaxDist", 50, 2000, 50, nil, " st")
AddToggle(tAim, "Khoa muc tieu (Sticky)", "Sticky")
AddToggle(tAim, "Aim Prediction", "Prediction")
AddSlider(tAim, "Prediction x", "PredMult", 0, 300, 10, nil, "%")
AddSection(tAim, "BO LOC")
AddToggle(tAim, "Team Check", "TeamCheck")
AddToggle(tAim, "Visible Check (tuong)", "VisibleCheck")
AddToggle(tAim, "Hien vong FOV", "ShowFOV", UpdateRings)

-- ---------------- TAB: COMBAT ----------------
local tCmb = NewTab("COMBAT")
AddSection(tCmb, "SILENT AIM")
AddToggle(tCmb, "Silent Aim", "Silent", function(v)
    if v then
        InstallHooks()
        SetStatus(hooksOK and "silent aim: hook OK" or "silent aim: executor thieu hookmetamethod")
    end
end)
AddCycle(tCmb, "Vi tri", "SilentPart", { "Head", "Torso", "Closest" })
AddSlider(tCmb, "Silent FOV", "SilentFOV", 20, 600, 5, UpdateRings, " px")
AddSlider(tCmb, "Hit chance", "HitChance", 1, 100, 1, nil, "%")
AddToggle(tCmb, "Hien vong Silent FOV", "ShowSilentFOV", UpdateRings)
AddNote(tCmb, "Hook ca Mouse.Hit lan Raycast. Phu thuoc cach game ban dan.", 26)
AddSection(tCmb, "AUTO BAN")
AddToggle(tCmb, "Auto Shoot", "AutoShoot")
AddSlider(tCmb, "Ban khi lech <=", "AutoRadius", 5, 120, 5, nil, " px")
AddSlider(tCmb, "Toc do ban (0 = giu)", "FireInterval", 0, 300, 10, nil, " ms")
AddToggle(tCmb, "TriggerBot", "Trigger")
AddSlider(tCmb, "Trigger delay", "TrigDelay", 0, 300, 10, nil, " ms")
AddSection(tCmb, "RECOIL")
AddToggle(tCmb, "Anti-Recoil (keo chuot)", "AntiRecoil")
AddSlider(tCmb, "Luc keo", "RecoilPull", 1, 15, 1)
AddNote(tCmb, "Anti-Recoil can mousemoverel (PC).", 14)

-- ---------------- TAB: VISUALS ----------------
local tVis = NewTab("VISUALS")
AddSection(tVis, "ESP")
AddToggle(tVis, "ESP", "ESP")
AddToggle(tVis, "Box", "ESPBox")
AddToggle(tVis, "Ten", "ESPName")
AddToggle(tVis, "Mau", "ESPHealth")
AddToggle(tVis, "Khoang cach", "ESPDist")
AddToggle(tVis, "Chams (Highlight)", "ESPChams")
AddToggle(tVis, "Tracer", "ESPTracer")
AddToggle(tVis, "Hien dong doi", "ESPTeam")
AddSlider(tVis, "ESP max dist", "ESPMaxDist", 100, 3000, 100, nil, " st")
AddColors(tVis, "Mau ESP", "ESPColor", ESP_COLORS)
AddSection(tVis, "RADAR")
AddToggle(tVis, "Radar", "Radar", function(v)
    RadarFrame.Visible = v
    if not v then
        for _, d in ipairs(RadarDots) do d.Visible = false end
    end
end)
AddSlider(tVis, "Tam radar", "RadarRange", 50, 600, 10, nil, " st")
AddSection(tVis, "CROSSHAIR")
AddToggle(tVis, "Crosshair", "Crosshair", BuildCrosshair)
AddCycle(tVis, "Kieu", "CrossStyle", { "Classic", "Dot", "T", "X", "Circle" }, BuildCrosshair)
AddSlider(tVis, "Gap", "CrossGap", 0, 24, 1, BuildCrosshair)
AddSlider(tVis, "Size", "CrossSize", 3, 40, 1, BuildCrosshair)
AddSlider(tVis, "Thickness", "CrossThick", 1, 6, 1, BuildCrosshair)
AddColors(tVis, "Mau crosshair", "CrossColor", CROSS_COLORS, BuildCrosshair)
AddSection(tVis, "WORLD")
AddToggle(tVis, "Fullbright", "Fullbright", function(v) ApplyFullbright(v) end)
AddToggle(tVis, "Fix Lag", "FixLag", function(v) ApplyFixLag(v) end)
AddButton(tVis, "Tat Particles ngay", function()
    for _, o in ipairs(workspace:GetDescendants()) do
        pcall(function()
            if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
                o.Enabled = false
            end
        end)
    end
    SetStatus("da tat particles")
end, Color3.fromRGB(0, 100, 80))

-- ---------------- TAB: MOVE ----------------
local tMov = NewTab("MOVE")
AddSection(tMov, "TOC DO")
AddToggle(tMov, "Speed", "Speed")
AddCycle(tMov, "Kieu speed", "SpeedMethod", { "CFrame", "WalkSpeed" })
AddSlider(tMov, "Toc do", "SpeedVal", 16, 200, 2)
AddSection(tMov, "DI CHUYEN")
AddToggle(tMov, "Fly", "Fly", function(v)
    if v then EnsureFly() else StopFly() end
end)
AddSlider(tMov, "Fly speed", "FlySpeed", 10, 250, 5)
AddNote(tMov, "Fly: Space = len, Ctrl = xuong. Mobile: nhin len/xuong + joystick.", 26)
AddToggle(tMov, "NoClip", "NoClip")
AddToggle(tMov, "Infinite Jump", "InfJump")
AddToggle(tMov, "Bunny Hop (giu Space)", "Bhop")
AddToggle(tMov, "SpinBot", "SpinBot", function(v)
    if hum then hum.AutoRotate = not v end
end)
AddSlider(tMov, "Spin speed", "SpinSpeed", 1, 20, 1)
AddSection(tMov, "TELEPORT")
AddButton(tMov, "TP toi dich gan nhat", function()
    if not hrp then return end
    local best, bd = nil, math.huge
    for _, p in ipairs(Players:GetPlayers()) do
        if IsEnemy(p) and p.Character then
            local r = GetRoot(p.Character)
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if r and (not h or h.Health > 0) then
                local d = (r.Position - hrp.Position).Magnitude
                if d < bd then best, bd = r, d end
            end
        end
    end
    if best then
        hrp.CFrame = best.CFrame * CFrame.new(0, 0, 3)
        SetStatus("da TP")
    else
        SetStatus("khong co dich")
    end
end, Color3.fromRGB(70, 30, 140))
AddButton(tMov, "TP toi diem chuot (Mouse.Hit)", function()
    if hrp then hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 4, 0)) end
end, Color3.fromRGB(60, 30, 110))

-- ---------------- TAB: MISC ----------------
local tMsc = NewTab("MISC")
AddSection(tMsc, "TIEN ICH")
AddToggle(tMsc, "Anti AFK", "AntiAFK")
local CFG_FILE = "CBV5_config.json"
AddButton(tMsc, "Luu config", function()
    if not writefile then SetStatus("executor khong co writefile"); return end
    local out = {}
    for k in pairs(Setters) do
        if not nosave[k] then out[k] = S[k] end
    end
    local ok = pcall(function() writefile(CFG_FILE, HttpS:JSONEncode(out)) end)
    SetStatus(ok and "da luu config" or "luu config loi")
end)
AddButton(tMsc, "Nap config", function()
    if not readfile then SetStatus("executor khong co readfile"); return end
    if isfile and not isfile(CFG_FILE) then SetStatus("chua co config"); return end
    local ok, data = pcall(function() return HttpS:JSONDecode(readfile(CFG_FILE)) end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if Setters[k] and not nosave[k] and type(v) == type(S[k]) then Setters[k](v) end
        end
        SetStatus("da nap config")
    else
        SetStatus("nap config loi")
    end
end)
AddButton(tMsc, "Rejoin server", function()
    pcall(function() TeleportS:Teleport(game.PlaceId, lp) end)
end, Color3.fromRGB(110, 70, 0))
local Unload
AddButton(tMsc, "Go script (Unload)", function() Unload() end, Color3.fromRGB(150, 20, 30))

-- ---------------- Menu toggle / float button ----------------
local function ToggleMenu() Win.Visible = not Win.Visible end
CloseBtn.MouseButton1Click:Connect(function() Win.Visible = false end)

local Float = New("TextButton", {
    Size = UDim2.fromOffset(38, 38), Position = UDim2.new(0, 10, 0.4, 0), BackgroundColor3 = Theme.Panel,
    Text = "CB", TextColor3 = Theme.Accent, TextSize = 13, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
    AutoButtonColor = false, ZIndex = 60,
}, Gui)
Round(Float, 19)
Stroke(Float, Theme.Accent, 1.6)
local floatState = MakeDraggable(Float, Float)
Float.MouseButton1Click:Connect(function()
    if not floatState.moved then ToggleMenu() end
end)
Track(UIS.InputBegan:Connect(function(i, gp)
    if gp then return end
    if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.Insert then ToggleMenu() end
end))
MakeDraggable(RadarHdr, RadarFrame)

SelectTab("AIM")
UpdateRings()
BuildCrosshair()

-- ============================================================
--  RUNTIME LOOPS
-- ============================================================
local function AimActive()
    if S.AimMode == "Always" then return true end
    if S.AimMode == "Hold RMB" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
    return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local accX, accY, recoilAcc = 0, 0, 0
local function ApplyAim(d, dt)
    local s = Clamp(S.AimStrength / 100, 0.02, 1)
    local alpha = (s >= 0.99) and 1 or (1 - (1 - s) ^ (dt * 60))
    if S.AimMethod == "Mouse" and mousemoverel then
        local v = Camera:WorldToViewportPoint(d.pos)
        if v.Z > 0 then
            local vp = Camera.ViewportSize
            local a = math.min(alpha, 0.7)
            accX = accX + (v.X - vp.X / 2) * a
            accY = accY + (v.Y - vp.Y / 2) * a
            local mx = accX >= 0 and math.floor(accX) or math.ceil(accX)
            local my = accY >= 0 and math.floor(accY) or math.ceil(accY)
            accX = accX - mx
            accY = accY - my
            if mx ~= 0 or my ~= 0 then mousemoverel(mx, my) end
        end
    else
        local cf = Camera.CFrame
        local goal = CFrame.lookAt(cf.Position, d.pos)
        Camera.CFrame = (alpha >= 1) and goal or cf:Lerp(goal, alpha)
    end
end

local fpsCount, fpsLast = 0, os.clock()
local trigSeen, trigDelay = nil, 0

local function OnRender(dt)
    if not Alive then return end
    local now = os.clock()

    fpsCount = fpsCount + 1
    if now - fpsLast >= 0.5 then
        local fps = math.floor(fpsCount / (now - fpsLast) + 0.5)
        fpsCount, fpsLast = 0, now
        StatFPS.Text = "FPS " .. fps
        StatFPS.TextColor3 = fps >= 50 and Color3.fromRGB(0, 255, 120)
            or fps >= 30 and Color3.fromRGB(255, 200, 0) or Color3.fromRGB(255, 60, 60)
        pcall(function() pingMs = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end)
        StatPing.Text = "PING " .. math.floor(pingMs)
    end

    local alive = hum ~= nil and hrp ~= nil and hum.Health > 0
    RefreshRayFilter()

    aimData = nil
    if alive and (S.Aimbot or S.AutoShoot) then
        aimData = ComputeTarget(S.AimFOV, S.AimPart, S.Sticky)
    end
    lockPlr = aimData and aimData.plr or nil
    if alive and S.Silent then
        silentTarget = ComputeTarget(S.SilentFOV, S.SilentPart, false)
    else
        silentTarget = nil
    end
    StatTgt.Text = aimData and aimData.plr.Name or ""

    if S.Aimbot and aimData and AimActive() then ApplyAim(aimData, dt) end

    if S.AntiRecoil and mousemoverel
        and (firing or UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)) then
        recoilAcc = recoilAcc + S.RecoilPull * dt * 60
        local m = math.floor(recoilAcc)
        if m >= 1 then
            recoilAcc = recoilAcc - m
            mousemoverel(0, m)
        end
    else
        recoilAcc = 0
    end

    local want = false
    if alive then
        if S.AutoShoot and aimData and aimData.sdist <= S.AutoRadius then want = true end
        if S.Trigger then
            if CrosshairEnemy() then
                if not trigSeen then
                    trigSeen = now
                    trigDelay = (S.TrigDelay / 1000) * (0.75 + math.random() * 0.5)
                end
                if now - trigSeen >= trigDelay then want = true end
            else
                trigSeen = nil
            end
        else
            trigSeen = nil
        end
    end
    wantFire = want
    UpdateFire(now)

    UpdateESP()
    UpdateRadar()
end

local lastFB = 0
local function OnHeartbeat(dt)
    if not Alive then return end
    local now = os.clock()

    if S.Prediction then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= lp then
                local c = p.Character
                local r = c and GetRoot(c)
                if r then
                    local v = Vel[p]
                    if v then
                        local dtv = now - v.t
                        if dtv > 0 then
                            local inst = (r.Position - v.pos) / dtv
                            if inst.Magnitude > 120 then inst = Vector3.zero end
                            inst = Vector3.new(inst.X, inst.Y * 0.5, inst.Z)
                            v.vel = v.vel:Lerp(inst, 0.35)
                        end
                        v.pos = r.Position
                        v.t = now
                    else
                        Vel[p] = { pos = r.Position, t = now, vel = Vector3.zero }
                    end
                else
                    Vel[p] = nil
                end
            end
        end
    elseif next(Vel) then
        Vel = {}
    end

    if S.Fullbright and now - lastFB > 0.5 then
        lastFB = now
        ApplyFullbright(true)
    end

    if not hum or not hrp or not hrp.Parent then return end

    if S.Speed and S.SpeedMethod == "WalkSpeed" then
        if not wsApplied then origWalk = hum.WalkSpeed; wsApplied = true end
        hum.WalkSpeed = S.SpeedVal
    elseif wsApplied then
        hum.WalkSpeed = origWalk or 16
        wsApplied = false
    end
    if S.Speed and S.SpeedMethod == "CFrame" and not S.Fly then
        local md = hum.MoveDirection
        if md.Magnitude > 0.05 then
            hrp.CFrame = hrp.CFrame + md.Unit * math.max(S.SpeedVal - 16, 0) * dt
        end
    end

    if S.Bhop and UIS:IsKeyDown(Enum.KeyCode.Space) and hum.FloorMaterial ~= Enum.Material.Air then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end

    if S.SpinBot and not S.Fly then
        hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(S.SpinSpeed * 60) * dt, 0)
    end

    if S.Fly then
        EnsureFly()
        local bv = hrp:FindFirstChild("CBFlyV")
        local bg = hrp:FindFirstChild("CBFlyG")
        if bv and bg then
            local cf = Camera.CFrame
            local md = hum.MoveDirection
            local flat = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
            local vel = Vector3.zero
            if flat.Magnitude > 0.01 then
                local fl = flat.Unit
                if md.Magnitude > 0.05 then
                    local fr = Vector3.new(-fl.Z, 0, fl.X)
                    vel = cf.LookVector * md:Dot(fl) + cf.RightVector * md:Dot(fr)
                end
                bg.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + fl)
            end
            vel = vel * S.FlySpeed
            if UIS:IsKeyDown(Enum.KeyCode.Space) then vel = vel + Vector3.new(0, S.FlySpeed, 0) end
            if UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vel = vel - Vector3.new(0, S.FlySpeed, 0) end
            bv.Velocity = vel
        end
    end
end

Track(RS.Stepped:Connect(function()
    if not Alive then return end
    if S.NoClip and char then
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then
                if ncOrig[p] == nil then ncOrig[p] = p.CanCollide end
                p.CanCollide = false
            end
        end
        ncActive = true
    elseif ncActive then
        for p, v in pairs(ncOrig) do
            if p.Parent then p.CanCollide = v end
        end
        ncOrig = {}
        ncActive = false
    end
end))

Track(UIS.JumpRequest:Connect(function()
    if Alive and S.InfJump and hum then
        hum:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end))

Track(lp.Idled:Connect(function()
    if Alive and S.AntiAFK then
        pcall(function()
            VU:CaptureController()
            VU:ClickButton2(Vector2.new())
        end)
    end
end))

local errShown = false
RS:BindToRenderStep("CBV5Aim", Enum.RenderPriority.Camera.Value + 1, function(dt)
    local ok, err = pcall(OnRender, dt)
    if not ok and not errShown then
        errShown = true
        warn("[CBV5] render: " .. tostring(err))
    end
end)
local hbErr = false
Track(RS.Heartbeat:Connect(function(dt)
    local ok, err = pcall(OnHeartbeat, dt)
    if not ok and not hbErr then
        hbErr = true
        warn("[CBV5] heartbeat: " .. tostring(err))
    end
end))

-- ============================================================
--  UNLOAD
-- ============================================================
Unload = function()
    if not Alive then return end
    SetFire(false)
    Alive = false
    pcall(function() RS:UnbindFromRenderStep("CBV5Aim") end)
    for _, c in ipairs(Conns) do pcall(function() c:Disconnect() end) end
    Conns = {}
    StopFly()
    if hum then
        pcall(function()
            hum.AutoRotate = true
            if wsApplied then hum.WalkSpeed = origWalk or 16 end
        end)
    end
    for p, v in pairs(ncOrig) do pcall(function() p.CanCollide = v end) end
    ApplyFullbright(false)
    ApplyFixLag(false)
    for p in pairs(ESPObjs) do DestroyESP(p) end
    pcall(function() ESPFolder:Destroy() end)
    pcall(function() Gui:Destroy() end)
    genv.CBV5_Unload = nil
end
genv.CBV5_Unload = Unload

SetStatus("V5 load xong | RightShift / Insert = an/hien menu")
print("[CBV5] loaded")
