--[[
    Cuk-Binzz FPS Hub V5.2 | CYBER HACKER + PRO GAMER VIP (Bản Hoàn Thiện Đã Fix Lỗi Khởi Tạo & Menu)
    - Khắc phục lỗi mất menu / dừng sớm khi mouse chưa sẵn sàng hoặc gọi từ loadstring
    - Tách biệt snapshot RenderStepped & Heartbeat, bảo toàn va chạm map khi FixLag
    - Dọn sạch 100% kết nối, Highlight, ESP, Instance tạm, Hook và trạng thái vật lý khi Unload
]]

local genv = (type(getgenv) == "function" and getgenv()) or _G
if type(genv.CBV5_Unload) == "function" then
    pcall(genv.CBV5_Unload)
end

local function Has(f)
    return type(f) == "function"
end

local TAG = tostring(math.random(100000, 999999))
local function Tag(n)
    return n .. "_" .. TAG
end

local function Pcall(f, ...)
    local ok, a, b = pcall(f, ...)
    if ok then
        return a, b
    end
    return nil, nil
end

local function IsValidInst(o)
    if typeof(o) ~= "Instance" then
        return false
    end
    local ok, p = pcall(function()
        return o.Parent
    end)
    return ok and p ~= nil
end

local clonerefF = Has(cloneref) and cloneref or function(x)
    return x
end

local function Svc(n)
    return Pcall(function()
        return clonerefF(game:GetService(n))
    end)
end

local Players = Svc("Players")
if not Players then
    return
end

local lp = Players.LocalPlayer
if not lp then
    local okWait = pcall(function()
        if not Players.LocalPlayer then
            Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
        end
    end)
    if okWait then
        lp = Players.LocalPlayer
    end
end
if not lp then
    return
end

local RS = Svc("RunService")
local UIS = Svc("UserInputService")
local TS = Svc("TweenService")
local VU = Svc("VirtualUser")
local Lighting = Svc("Lighting")
local HttpS = Svc("HttpService")
local Stats = Svc("Stats")
local CoreGui = Svc("CoreGui")
local TeleportS = Svc("TeleportService")
local VIM = Svc("VirtualInputManager")

local isTouchDevice = false
Pcall(function()
    isTouchDevice = (UIS and UIS.TouchEnabled and not UIS.KeyboardEnabled) or false
end)

local Camera = nil
local mouse = nil
local function GetMouseObj()
    if IsValidInst(mouse) then
        return mouse
    end
    local m = Pcall(function()
        return lp:GetMouse()
    end)
    if IsValidInst(m) then
        mouse = m
    end
    return mouse
end
GetMouseObj()

local Alive = true
local Conns = {}
local function Track(c)
    if c then
        Conns[#Conns + 1] = c
    end
    return c
end

local Unload

local function GetCam()
    local c = nil
    local ok = pcall(function()
        c = workspace.CurrentCamera
    end)
    if ok and c and IsValidInst(c) then
        Camera = c
        return c
    end
    if Camera and IsValidInst(Camera) then
        return Camera
    end
    return nil
end

local function GetTerrain()
    local t = nil
    local ok = pcall(function()
        t = workspace.Terrain
    end)
    if ok and t and IsValidInst(t) then
        return t
    end
    return nil
end

GetCam()

--============================================================
-- 1. TRẠNG THÁI (MẶC ĐỊNH TẮT TOÀN BỘ)
--============================================================
local S = {
    -- Ngắm bắn
    Aimbot = false,
    AimMode = "Luôn bật",
    AimMethod = "Camera",
    AimPart = "Đầu",
    AimFOV = 130,
    AimStrength = 85,
    AimMaxDist = 1000,
    Sticky = true,
    Prediction = false,
    PredMult = 100,
    TeamCheck = true,
    VisibleCheck = true,
    ShowFOV = false,

    -- Ngắm ẩn
    Silent = false,
    SilentFOV = 150,
    SilentPart = "Đầu",
    SilentSpeed = 100,
    HitChance = 100,
    ShowSilentFOV = false,

    -- Tự bắn & Giật
    AutoShoot = false,
    AutoRadius = 30,
    FireInterval = 40,
    Trigger = false,
    TrigDelay = 50,
    AntiRecoil = false,
    RecoilPull = 3,

    -- Hạ gục tự động (Kill Fly & Tele Kill)
    KillFlyMenu = false,
    KillFlyActive = false,
    KillFlyHeight = 85,
    TeleKillMenu = false,
    TeleKillActive = false,
    TeleKillDelay = 120,
    TeleKillKnife = true,

    -- Hiển thị (ESP, Radar, Tâm ngắm)
    ESP = false,
    ESPBox = true,
    ESPName = true,
    ESPHealth = true,
    ESPDist = true,
    ESPChams = false,
    ESPTracer = false,
    ESPTeam = false,
    ESPMaxDist = 1200,
    ESPColor = 1,
    Radar = false,
    RadarRange = 200,
    Crosshair = false,
    CrossStyle = "Chữ thập",
    CrossGap = 5,
    CrossSize = 12,
    CrossThick = 2,
    CrossColor = 1,
    ShowHud = false,

    -- Thế giới & Giảm lag
    Fullbright = false,
    FixLag = false,
    FPSUnlock = false,
    FPSCap = 120,

    -- Di chuyển
    Speed = false,
    SpeedVal = 45,
    SpeedMethod = "Dịch chuyển ngắn",
    Fly = false,
    FlySpeed = 70,
    NoClip = false,
    InfJump = false,
    JumpBoost = false,
    JumpVal = 80,
    Bhop = false,
    SpinBot = false,
    SpinSpeed = 10,

    -- Tiện ích
    AntiAFK = false,
}

local Setters = {}
local nosave = {
    Fly = true,
    Silent = true,
    KillFlyActive = true,
    TeleKillActive = true,
}

--============================================================
-- 2. QUẢN LÝ NHÂN VẬT & KHÔI PHỤC TRẠNG THÁI VẬT LÝ
--============================================================
local char, hrp, hum
local wsApplied, origWalk = false, nil
local jpApplied, origJump = false, nil
local ncOrig, ncActive = {}, false
local charToken = 0

local function IsCharAlive()
    if not IsValidInst(char) or not IsValidInst(hrp) or not IsValidInst(hum) then
        return false
    end
    local ok, hp = pcall(function()
        return hum.Health
    end)
    return ok and type(hp) == "number" and hp > 0
end

local function ClearFlyObjects(c)
    if not c then
        return
    end
    Pcall(function()
        local root = c:FindFirstChild("HumanoidRootPart")
        if root then
            for _, child in ipairs(root:GetChildren()) do
                if child:IsA("BodyGyro") or child:IsA("BodyVelocity") then
                    if child.Name:find("FlyG_") or child.Name:find("FlyV_") then
                        child:Destroy()
                    end
                end
            end
        end
        for _, child in ipairs(c:GetChildren()) do
            if child:IsA("BodyGyro") or child:IsA("BodyVelocity") then
                if child.Name:find("FlyG_") or child.Name:find("FlyV_") then
                    child:Destroy()
                end
            end
        end
    end)
end

local function RestoreNoClip()
    if not ncActive then
        ncOrig = {}
        return
    end
    Pcall(function()
        for p, v in pairs(ncOrig) do
            if IsValidInst(p) and p:IsA("BasePart") then
                p.CanCollide = v
            end
        end
    end)
    ncOrig = {}
    ncActive = false
end

local function ApplyNoClipStep()
    if not IsValidInst(char) then
        return
    end
    Pcall(function()
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then
                if ncOrig[p] == nil then
                    ncOrig[p] = p.CanCollide
                end
                if p.CanCollide then
                    p.CanCollide = false
                end
            end
        end
    end)
    ncActive = true
end

local function BindChar(c)
    if not c then
        return
    end
    charToken = charToken + 1
    local token = charToken
    RestoreNoClip()
    ClearFlyObjects(char)

    char = c
    hrp = nil
    hum = nil
    wsApplied, origWalk = false, nil
    jpApplied, origJump = false, nil
    ncOrig, ncActive = {}, false
    ClearFlyObjects(c)

    task.spawn(function()
        local r = Pcall(function()
            return c:WaitForChild("HumanoidRootPart", 15)
        end)
        local h = Pcall(function()
            return c:WaitForChild("Humanoid", 15)
        end)
        if not Alive or token ~= charToken or char ~= c then
            return
        end
        if IsValidInst(r) then
            hrp = r
        end
        if IsValidInst(h) then
            hum = h
        end
        if S.SpinBot and IsValidInst(hum) then
            Pcall(function()
                hum.AutoRotate = false
            end)
        end
    end)
end

local function UnbindChar()
    charToken = charToken + 1
    RestoreNoClip()
    ClearFlyObjects(char)
    char, hrp, hum = nil, nil, nil
    wsApplied, origWalk = false, nil
    jpApplied, origJump = false, nil
end

if lp.Character then
    BindChar(lp.Character)
end
Track(lp.CharacterAdded:Connect(function(c)
    if Alive then
        BindChar(c)
    end
end))
Track(lp.CharacterRemoving:Connect(function()
    if not Alive then
        return
    end
    UnbindChar()
end))

--============================================================
-- 3. BỘ ĐỆM TÁCH BIỆT RENDER & HEARTBEAT + HỖ TRỢ MỤC TIÊU
--============================================================
local function Clamp(v, a, b)
    return math.max(a, math.min(b, v))
end

local pingMs = 50
local Vel = {}

local rayParams = RaycastParams.new()
do
    local ok = pcall(function()
        rayParams.FilterType = Enum.RaycastFilterType.Exclude
    end)
    if not ok then
        pcall(function()
            rayParams.FilterType = Enum.RaycastFilterType.Blacklist
        end)
    end
end
rayParams.IgnoreWater = true

local PlayerList, PlayerListT = {}, 0
local function GetPlayersCached()
    local now = os.clock()
    if now - PlayerListT > 0.25 or #PlayerList == 0 then
        local ok, list = pcall(function()
            return Players:GetPlayers()
        end)
        if ok and type(list) == "table" then
            PlayerList = list
            PlayerListT = now
        end
    end
    return PlayerList
end

local function IsEnemy(p)
    if not p or not IsValidInst(p) or p == lp then
        return false
    end
    if S.TeamCheck then
        local a1 = Pcall(function()
            return p:GetAttribute("Team")
        end)
        local a2 = Pcall(function()
            return lp:GetAttribute("Team")
        end)
        if a1 ~= nil and a2 ~= nil then
            return a1 ~= a2
        end
        local t1 = Pcall(function()
            return p.Team
        end)
        local t2 = Pcall(function()
            return lp.Team
        end)
        if t1 and t2 and t1 == t2 then
            return false
        end
    end
    return true
end

local rayDirty, rayLast = true, 0
local function MarkRayDirty()
    rayDirty = true
end

local function RefreshRayFilter(force)
    local now = os.clock()
    if not force and (not rayDirty or now - rayLast < 0.5) then
        return
    end
    rayDirty, rayLast = false, now
    Pcall(function()
        local list = {}
        local cam = GetCam()
        if IsValidInst(cam) then
            list[#list + 1] = cam
        end
        if IsValidInst(char) then
            list[#list + 1] = char
        end
        for _, p in ipairs(GetPlayersCached()) do
            if p ~= lp and IsValidInst(p.Character) and not IsEnemy(p) then
                list[#list + 1] = p.Character
            end
        end
        rayParams.FilterDescendantsInstances = list
    end)
end

local visCache = setmetatable({}, { __mode = "k" })
local function IsVisible(part, c, p, camRef)
    local cam = camRef or GetCam()
    if not IsValidInst(cam) or not IsValidInst(part) then
        return true
    end
    local now = os.clock()
    local e = p and visCache[p]
    if e and now - e.t < 0.1 and e.part == part then
        return e.v
    end
    local v = true
    Pcall(function()
        local cp = cam.CFrame.Position
        local res = workspace:Raycast(cp, part.Position - cp, rayParams)
        v = (res == nil) or (IsValidInst(c) and res.Instance:IsDescendantOf(c))
    end)
    if p then
        visCache[p] = { t = now, v = v, part = part }
    end
    return v
end

local function GetRoot(c)
    if not IsValidInst(c) then
        return nil
    end
    local r = c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart
    return IsValidInst(r) and r or nil
end

local function GetTorso(c)
    if not IsValidInst(c) then
        return nil
    end
    local t = c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") or GetRoot(c)
    return IsValidInst(t) and t or nil
end

local function GetHead(c)
    if not IsValidInst(c) then
        return nil
    end
    local hd = c:FindFirstChild("Head")
    return IsValidInst(hd) and hd or nil
end

local function PickPart(c, mode, camRef, centerVec)
    if not IsValidInst(c) then
        return nil
    end
    if mode == "Đầu" then
        return GetHead(c) or GetRoot(c)
    elseif mode == "Thân" then
        return GetTorso(c)
    end
    local cam = camRef or GetCam()
    local best, bd = nil, math.huge
    if not IsValidInst(cam) then
        return GetRoot(c)
    end
    local vp = cam.ViewportSize
    local cen = centerVec or Vector2.new(vp.X / 2, vp.Y / 2)
    for _, n in ipairs({ "Head", "UpperTorso", "Torso", "HumanoidRootPart" }) do
        local pt = c:FindFirstChild(n)
        if IsValidInst(pt) then
            local v = cam:WorldToViewportPoint(pt.Position)
            if v.Z > 0 then
                local d = (Vector2.new(v.X, v.Y) - cen).Magnitude
                if d < bd then
                    bd = d
                    best = pt
                end
            end
        end
    end
    return best or GetRoot(c)
end

local function PredPos(p, part, forcePred)
    if not IsValidInst(part) then
        return nil
    end
    if not (S.Prediction or forcePred) then
        return part.Position
    end
    local t = Vel[p]
    if not t then
        return part.Position
    end
    local mult = S.Prediction and (S.PredMult / 100) or 1
    local lead = Clamp(pingMs / 1000 * 0.55 + 0.025, 0, 0.4) * mult
    return part.Position + t.vel * lead
end

local function IsTargetValidAlive(p)
    if not p or not IsValidInst(p) or not IsEnemy(p) then
        return false
    end
    local c = p.Character
    if not IsValidInst(c) then
        return false
    end
    local r = GetRoot(c)
    if not r then
        return false
    end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not IsValidInst(h) or h.Health <= 0 then
        return false
    end
    return true
end

local function CreateStageSnapshot()
    return {
        stamp = -1,
        entries = {},
        myPos = Vector3.zero,
        cam = nil,
        camCF = CFrame.identity,
        vp = Vector2.new(1280, 720),
        center = Vector2.new(640, 360),
    }
end

local RenderSnap = CreateStageSnapshot()
local PhysicsSnap = CreateStageSnapshot()

local function BuildStageSnapshot(targetSnap, now, cam, includeScreen)
    if targetSnap.stamp == now and #targetSnap.entries > 0 then
        return targetSnap
    end
    targetSnap.stamp = now
    targetSnap.cam = cam
    if IsValidInst(cam) then
        targetSnap.camCF = cam.CFrame
        targetSnap.vp = cam.ViewportSize
        targetSnap.center = Vector2.new(targetSnap.vp.X / 2, targetSnap.vp.Y / 2)
    end
    targetSnap.myPos = (IsValidInst(hrp) and hrp.Position) or targetSnap.camCF.Position

    local list = GetPlayersCached()
    local out = {}
    for _, p in ipairs(list) do
        if p and IsValidInst(p) and p ~= lp then
            local c = p.Character
            if IsValidInst(c) then
                local root = GetRoot(c)
                local head = GetHead(c)
                local torso = GetTorso(c)
                local humObj = c:FindFirstChildOfClass("Humanoid")
                local aliveFlag = (root ~= nil) and (not IsValidInst(humObj) or humObj.Health > 0)
                if aliveFlag and root then
                    local enemyFlag = IsEnemy(p)
                    local dist = (root.Position - targetSnap.myPos).Magnitude
                    local screenPt, onScreen = nil, false
                    if includeScreen and IsValidInst(cam) then
                        local v = cam:WorldToViewportPoint(root.Position)
                        if v.Z > 0 then
                            screenPt = Vector2.new(v.X, v.Y)
                            onScreen = (v.X >= -60 and v.X <= targetSnap.vp.X + 60 and v.Y >= -60 and v.Y <= targetSnap.vp.Y + 60)
                        end
                    end
                    out[#out + 1] = {
                        plr = p,
                        char = c,
                        root = root,
                        head = head,
                        torso = torso,
                        hum = humObj,
                        enemy = enemyFlag,
                        dist = dist,
                        screenPt = screenPt,
                        onScreen = onScreen,
                    }
                end
            end
        end
    end
    targetSnap.entries = out
    return targetSnap
end

local lockPlr, aimData, silentTarget = nil, nil, nil
local silentCurrentPos = nil

local function EvalEntry(e, fov, partMode, checkVis, cam, centerVec)
    if not e or not e.enemy then
        return nil
    end
    if e.dist > S.AimMaxDist then
        return nil
    end
    local part = nil
    if partMode == "Đầu" then
        part = e.head or e.root
    elseif partMode == "Thân" then
        part = e.torso or e.root
    else
        part = PickPart(e.char, partMode, cam, centerVec)
    end
    if not IsValidInst(part) or not IsValidInst(cam) then
        return nil
    end
    local ok, res = pcall(function()
        local pos = part.Position
        local v = cam:WorldToViewportPoint(pos)
        if v.Z <= 0 then
            return nil
        end
        local cen = centerVec or Vector2.new(cam.ViewportSize.X / 2, cam.ViewportSize.Y / 2)
        local sd = (Vector2.new(v.X, v.Y) - cen).Magnitude
        if sd > fov then
            return nil
        end
        if checkVis and not IsVisible(part, e.char, e.plr, cam) then
            return nil
        end
        return {
            plr = e.plr,
            part = part,
            char = e.char,
            dist = e.dist,
            sdist = sd,
            pos = PredPos(e.plr, part, false) or pos,
        }
    end)
    if ok then
        return res
    end
    return nil
end

local function ComputeTarget(fov, partMode, sticky, checkVis, snap)
    local cam = snap.cam or GetCam()
    if not IsValidInst(cam) then
        return nil
    end
    if sticky and lockPlr and IsValidInst(lockPlr) then
        for _, e in ipairs(snap.entries) do
            if e.plr == lockPlr then
                local d = EvalEntry(e, fov * 1.35, partMode, checkVis, cam, snap.center)
                if d then
                    return d
                end
                break
            end
        end
    end
    local best = nil
    for _, e in ipairs(snap.entries) do
        local d = EvalEntry(e, fov, partMode, checkVis, cam, snap.center)
        if d and (not best or d.sdist < best.sdist) then
            best = d
        end
    end
    return best
end

--============================================================
-- 4. BẮN TỰ ĐỘNG & CHỐNG KẸT CHUỘT
--============================================================
local firing, wantFire, lastClick = false, false, 0
local fireGen = 0

local function RawRelease()
    Pcall(function()
        if Has(mouse1release) then
            mouse1release()
        end
    end)
end

local function SetFire(on)
    if on == firing then
        return
    end
    firing = on
    fireGen = fireGen + 1
    local ok = pcall(function()
        if Has(mouse1press) and Has(mouse1release) then
            if on then
                mouse1press()
            else
                mouse1release()
            end
        elseif VIM then
            local cam = GetCam()
            if not IsValidInst(cam) then
                return
            end
            local vp = cam.ViewportSize
            VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, on, game, 0)
        elseif VU then
            local cam = GetCam()
            if not IsValidInst(cam) then
                return
            end
            if on then
                VU:Button1Down(Vector2.new(0, 0), cam.CFrame)
            else
                VU:Button1Up(Vector2.new(0, 0), cam.CFrame)
            end
        end
    end)
    if not ok then
        firing = false
        RawRelease()
    end
end

local function PulseAttack()
    Pcall(function()
        if IsValidInst(char) then
            local tool = char:FindFirstChildOfClass("Tool")
            if IsValidInst(tool) then
                tool:Activate()
            end
        end
        if Has(mouse1click) then
            mouse1click()
        elseif Has(mouse1press) and Has(mouse1release) then
            mouse1press()
            task.defer(mouse1release)
        elseif VIM then
            local cam = GetCam()
            if IsValidInst(cam) then
                local vp = cam.ViewportSize
                VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 0)
                VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 0)
            end
        end
    end)
end

local function UpdateFire(now)
    if wantFire then
        local iv = S.FireInterval / 1000
        if iv <= 0 then
            SetFire(true)
            PulseAttack()
        elseif not firing and now - lastClick >= iv then
            lastClick = now
            SetFire(true)
            PulseAttack()
            local g = fireGen
            task.delay(0.03, function()
                if Alive and g == fireGen then
                    SetFire(false)
                end
            end)
        end
    elseif firing then
        SetFire(false)
    end
end

local function CrosshairEnemy()
    local cam = GetCam()
    if not IsValidInst(cam) then
        return nil
    end
    local pl = nil
    Pcall(function()
        local cf = cam.CFrame
        local res = workspace:Raycast(cf.Position, cf.LookVector * 2000, rayParams)
        if not res or not IsValidInst(res.Instance) then
            return
        end
        local m = res.Instance
        for _ = 1, 8 do
            if not m then
                break
            end
            if m:IsA("Model") then
                local p = Players:GetPlayerFromCharacter(m)
                if p then
                    if IsEnemy(p) then
                        local h = m:FindFirstChildOfClass("Humanoid")
                        if not h or h.Health > 0 then
                            pl = p
                        end
                    end
                    return
                end
            end
            m = m.Parent
        end
    end)
    return pl
end

--============================================================
-- 5. HOOK NGẮM ẨN (SILENT AIM + BAY BẮN KHÓA ĐẦU)
--============================================================
local hooksOK = false
local oldIndex, oldNamecall

local function ShouldRedirect(origin, dir)
    if S.HitChance < 100 and math.random(1, 100) > S.HitChance then
        return false
    end
    local cam = GetCam()
    if not IsValidInst(cam) then
        return false
    end
    local cf = cam.CFrame
    if (origin - cf.Position).Magnitude > 20 then
        return false
    end
    if dir.Magnitude < 3 then
        return false
    end
    return dir.Unit:Dot(cf.LookVector) > 0.35
end

local function UninstallHooks()
    if not hooksOK then
        return
    end
    hooksOK = false
    if oldIndex then
        Pcall(function()
            hookmetamethod(game, "__index", oldIndex)
        end)
        oldIndex = nil
    end
    if oldNamecall then
        Pcall(function()
            hookmetamethod(game, "__namecall", oldNamecall)
        end)
        oldNamecall = nil
    end
end

local function InstallHooks()
    if hooksOK then
        return true
    end
    if not (Has(hookmetamethod) and Has(getnamecallmethod) and Has(checkcaller)) then
        return false
    end

    local ok = pcall(function()
        local wrap = Has(newcclosure) and newcclosure or function(f)
            return f
        end

        local prevIndex
        prevIndex = hookmetamethod(game, "__index", wrap(function(self, key)
            local mObj = GetMouseObj()
            if Alive and hooksOK and not checkcaller() and (S.Silent or S.KillFlyActive) and mObj and self == mObj then
                local aimPos = silentCurrentPos or (silentTarget and silentTarget.pos)
                if aimPos then
                    if key == "Hit" then
                        return CFrame.new(aimPos)
                    end
                    if key == "Target" and silentTarget and IsValidInst(silentTarget.part) then
                        return silentTarget.part
                    end
                end
            end
            return prevIndex(self, key)
        end))
        oldIndex = prevIndex

        local prevNamecall
        prevNamecall = hookmetamethod(game, "__namecall", wrap(function(self, ...)
            if Alive and hooksOK and not checkcaller() and (S.Silent or S.KillFlyActive) and self == workspace then
                local aimPos = silentCurrentPos or (silentTarget and silentTarget.pos)
                if aimPos then
                    local method = getnamecallmethod()
                    if method == "Raycast" then
                        local a = table.pack(...)
                        local origin, dir = a[1], a[2]
                        if typeof(origin) == "Vector3" and typeof(dir) == "Vector3"
                            and (S.KillFlyActive or ShouldRedirect(origin, dir))
                            and dir.Magnitude > 1e-4 then
                            a[2] = (aimPos - origin).Unit * dir.Magnitude
                            return prevNamecall(self, table.unpack(a, 1, a.n))
                        end
                    elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
                        or method == "FindPartOnRayWithWhitelist" then
                        local a = table.pack(...)
                        local ray = a[1]
                        if typeof(ray) == "Ray"
                            and (S.KillFlyActive or ShouldRedirect(ray.Origin, ray.Direction))
                            and ray.Direction.Magnitude > 1e-4 then
                            a[1] = Ray.new(ray.Origin, (aimPos - ray.Origin).Unit * ray.Direction.Magnitude)
                            return prevNamecall(self, table.unpack(a, 1, a.n))
                        end
                    end
                end
            end
            return prevNamecall(self, ...)
        end))
        oldNamecall = prevNamecall

        hooksOK = true
    end)

    if not ok then
        hooksOK = false
        oldIndex, oldNamecall = nil, nil
    end
    return hooksOK
end

--============================================================
-- 6. BẢNG MÀU CYBER HACKER + GAMER VIP CÓ KIỂM SOÁT
--============================================================
local Theme = {
    Bg = Color3.fromRGB(7, 10, 18),
    Panel = Color3.fromRGB(12, 18, 32),
    Card = Color3.fromRGB(17, 25, 44),
    CardHov = Color3.fromRGB(23, 34, 58),
    Stroke = Color3.fromRGB(0, 188, 224),
    Text = Color3.fromRGB(240, 248, 255),
    Dim = Color3.fromRGB(145, 168, 198),
    Accent = Color3.fromRGB(0, 229, 255),
    Accent2 = Color3.fromRGB(156, 88, 255),
    Matrix = Color3.fromRGB(16, 235, 142),
    Green = Color3.fromRGB(16, 235, 142),
    Red = Color3.fromRGB(255, 68, 102),
    Amber = Color3.fromRGB(255, 196, 56),
    Off = Color3.fromRGB(36, 48, 74),
}

local TI = TweenInfo.new(0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

local function New(class, props, parent)
    local o = Instance.new(class)
    if props then
        for k, v in pairs(props) do
            pcall(function()
                o[k] = v
            end)
        end
    end
    if parent then
        pcall(function()
            o.Parent = parent
        end)
    end
    return o
end

local function Round(o, r)
    return New("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end

local function Stroke(o, col, th, tr)
    return New("UIStroke", {
        Color = col,
        Thickness = th or 1,
        Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end

local function KillOld()
    local hosts = {}
    if CoreGui then
        hosts[#hosts + 1] = CoreGui
    end
    if Has(gethui) then
        local h = Pcall(function()
            return gethui()
        end)
        if h then
            hosts[#hosts + 1] = h
        end
    end
    local pg = Pcall(function()
        return lp:FindFirstChild("PlayerGui")
    end)
    if pg then
        hosts[#hosts + 1] = pg
    end

    for _, h in ipairs(hosts) do
        for _, n in ipairs({ "CBV4", "CBRadar", "CBV5", "CBV5ESP" }) do
            Pcall(function()
                local o = h:FindFirstChild(n)
                if o then
                    o:Destroy()
                end
            end)
        end
        for _, child in ipairs(h:GetChildren()) do
            if child:IsA("ScreenGui") and (child.Name:find("V5VIP_") or child.Name:find("CBV5_")) then
                Pcall(function()
                    child:Destroy()
                end)
            end
        end
    end
end
KillOld()

local Gui = New("ScreenGui", {
    Name = Tag("V5VIP"),
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
    DisplayOrder = 999,
}, nil)

if Has(protectgui) then
    Pcall(function()
        protectgui(Gui)
    end)
end
if syn and syn.protect_gui then
    Pcall(function()
        syn.protect_gui(Gui)
    end)
end

do
    local mounted = false
    if isTouchDevice then
        local pg = Pcall(function()
            return lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
        end)
        if pg and pcall(function() Gui.Parent = pg end) and Gui.Parent then
            mounted = true
        end
    end
    if not mounted then
        local ok = pcall(function()
            Gui.Parent = (Has(gethui) and gethui()) or CoreGui
        end)
        if not ok or not Gui.Parent then
            Pcall(function()
                Gui.Parent = lp:FindFirstChild("PlayerGui") or lp:WaitForChild("PlayerGui", 5)
            end)
        end
    end
end

--============================================================
-- 7. THÔNG BÁO NHANH (OBJECT POOLING TỐI ĐA 4 THẺ)
--============================================================
local NotifyBox = New("Frame", {
    Size = UDim2.fromOffset(264, 174),
    Position = UDim2.new(1, -274, 1, -184),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 90,
}, Gui)

New("UIListLayout", {
    Padding = UDim.new(0, 6),
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, NotifyBox)

local MAX_NOTIFY = 4
local notifyPool = {}
local notifySeq = 0

for i = 1, MAX_NOTIFY do
    local card = New("Frame", {
        Size = UDim2.new(1, 0, 0, 34),
        BackgroundColor3 = Theme.Panel,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        Visible = false,
        LayoutOrder = i,
        ZIndex = 91,
    }, NotifyBox)
    Round(card, 9)
    local st = Stroke(card, Theme.Accent, 1.3, 0.18)
    local bar = New("Frame", {
        Size = UDim2.fromOffset(4, 22),
        Position = UDim2.new(0, 6, 0.5, -11),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
        ZIndex = 92,
    }, card)
    Round(bar, 2)
    local lbl = New("TextLabel", {
        Size = UDim2.new(1, -20, 1, 0),
        Position = UDim2.fromOffset(16, 0),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 92,
    }, card)
    notifyPool[i] = {
        frame = card,
        stroke = st,
        bar = bar,
        label = lbl,
        busy = false,
        token = 0,
    }
end

local function AcquireNotifySlot()
    for i = 1, MAX_NOTIFY do
        if not notifyPool[i].busy then
            return notifyPool[i]
        end
    end
    local oldest = notifyPool[1]
    for i = 2, MAX_NOTIFY do
        if notifyPool[i].token < oldest.token then
            oldest = notifyPool[i]
        end
    end
    return oldest
end

local function Notify(msg, isOn)
    if not Alive then
        return
    end
    local slot = AcquireNotifySlot()
    if not slot or not IsValidInst(slot.frame) then
        return
    end
    notifySeq = notifySeq + 1
    local myToken = notifySeq
    slot.busy = true
    slot.token = myToken
    local col = (isOn == true) and Theme.Matrix or (isOn == false) and Theme.Red or Theme.Accent

    Pcall(function()
        slot.frame.LayoutOrder = myToken
        slot.label.Text = tostring(msg or "")
        slot.bar.BackgroundColor3 = col
        slot.stroke.Color = col
        slot.stroke.Transparency = 0.15
        slot.frame.BackgroundTransparency = 0.04
        slot.frame.Visible = true
    end)

    task.delay(2.0, function()
        if not Alive or slot.token ~= myToken or not IsValidInst(slot.frame) then
            return
        end
        if TS then
            Pcall(function()
                local tw = TS:Create(slot.frame, TweenInfo.new(0.16), { BackgroundTransparency = 1 })
                tw:Play()
            end)
            task.wait(0.16)
        end
        if slot.token == myToken and IsValidInst(slot.frame) then
            Pcall(function()
                slot.frame.Visible = false
                slot.frame.BackgroundTransparency = 0.04
            end)
            slot.busy = false
        end
    end)
end

--============================================================
-- 8. LỚP HIỂN THỊ: VÒNG PHẠM VI / TÂM NGẮM / ĐƯỜNG KẺ
--============================================================
local function MakeRing(col)
    local r = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(240, 240),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 3,
    }, Gui)
    Round(r, 9999)
    Stroke(r, col, 1.5)
    return r
end

local AimRing = MakeRing(Theme.Accent)
local SilentRing = MakeRing(Theme.Accent2)

local function UpdateRings()
    AimRing.Size = UDim2.fromOffset(S.AimFOV * 2, S.AimFOV * 2)
    AimRing.Visible = S.ShowFOV
    SilentRing.Size = UDim2.fromOffset(S.SilentFOV * 2, S.SilentFOV * 2)
    SilentRing.Visible = S.ShowSilentFOV
end

local CrossBox = New("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 4,
}, Gui)

local crossParts = {}
local CROSS_COLORS = {
    Color3.fromRGB(244, 248, 255),
    Color3.fromRGB(255, 68, 102),
    Color3.fromRGB(16, 235, 142),
    Color3.fromRGB(255, 204, 56),
    Color3.fromRGB(0, 229, 255),
    Color3.fromRGB(156, 88, 255),
}

local function BuildCrosshair()
    for _, f in ipairs(crossParts) do
        Pcall(function()
            f:Destroy()
        end)
    end
    crossParts = {}
    CrossBox.Visible = S.Crosshair
    if not S.Crosshair then
        return
    end

    local col = CROSS_COLORS[S.CrossColor] or CROSS_COLORS[1]
    local gap, sz, thk = S.CrossGap, S.CrossSize, S.CrossThick

    local function Line(ox, oy, w, h, rot)
        local f = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(w, h),
            Position = UDim2.new(0.5, ox, 0.5, oy),
            BackgroundColor3 = col,
            BorderSizePixel = 0,
            Rotation = rot or 0,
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
    if st == "Chữ thập" then
        Line(0, -d, thk, sz)
        Line(0, d, thk, sz)
        Line(-d, 0, sz, thk)
        Line(d, 0, sz, thk)
    elseif st == "Chấm tròn" then
        Dot(thk * 3)
    elseif st == "Chữ T" then
        Line(0, d, thk, sz)
        Line(-d, 0, sz, thk)
        Line(d, 0, sz, thk)
    elseif st == "Chữ X" then
        local off = d * 0.7071
        for _, sx in ipairs({ -1, 1 }) do
            for _, sy in ipairs({ -1, 1 }) do
                Line(sx * off, sy * off, thk, sz, (sx * sy < 0) and 45 or -45)
            end
        end
    elseif st == "Vòng tròn" then
        local dia = (gap + sz) * 2
        local ring = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Size = UDim2.fromOffset(dia, dia),
            Position = UDim2.fromScale(0.5, 0.5),
            BackgroundTransparency = 1,
            BorderSizePixel = 0,
        }, CrossBox)
        Round(ring, 9999)
        Stroke(ring, col, thk)
        crossParts[#crossParts + 1] = ring
        Dot(thk * 2)
    end
end

local TracerLayer = New("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 2,
}, Gui)

--============================================================
-- 9. NHÌN XUYÊN NGƯỜI CHƠI (ESP 2D + HIGHLIGHT ỔN ĐỊNH)
--============================================================
local ESPBoxLayer = New("Frame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 2,
}, Gui)

local ESPObjs = {}
local ESP_COLORS = {
    Color3.fromRGB(255, 68, 102),
    Color3.fromRGB(255, 176, 32),
    Color3.fromRGB(16, 235, 142),
    Color3.fromRGB(0, 229, 255),
    Color3.fromRGB(240, 248, 255),
    Color3.fromRGB(156, 88, 255),
}
local TEAM_COLOR = Color3.fromRGB(16, 235, 142)

local function BuildESP(p)
    local o = {}
    o.box = New("Frame", {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 2,
    }, ESPBoxLayer)
    o.boxStroke = Stroke(o.box, Color3.new(1, 0, 0), 1.5)

    o.name = New("TextLabel", {
        Size = UDim2.new(1, 110, 0, 14),
        Position = UDim2.new(0.5, 0, 0, -15),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        Text = p.Name,
        TextColor3 = Color3.new(1, 1, 1),
        TextStrokeTransparency = 0.25,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        Visible = false,
        ZIndex = 3,
    }, o.box)

    o.hpBg = New("Frame", {
        Size = UDim2.new(0, 3, 1, 0),
        Position = UDim2.new(0, -6, 0, 0),
        BackgroundColor3 = Color3.fromRGB(20, 20, 25),
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 3,
    }, o.box)

    o.hpFill = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(16, 235, 142),
        BorderSizePixel = 0,
        ZIndex = 4,
    }, o.hpBg)

    o.dist = New("TextLabel", {
        Size = UDim2.new(1, 110, 0, 13),
        Position = UDim2.new(0.5, 0, 1, 2),
        AnchorPoint = Vector2.new(0.5, 0),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Color3.fromRGB(255, 224, 96),
        TextStrokeTransparency = 0.25,
        TextSize = 10,
        Font = Enum.Font.GothamBold,
        Visible = false,
        ZIndex = 3,
    }, o.box)

    o.hl = New("Highlight", {
        Enabled = false,
        FillTransparency = 0.58,
        OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, Gui)

    o.tr = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BorderSizePixel = 0,
        BackgroundColor3 = Color3.new(1, 0, 0),
        Visible = false,
        Size = UDim2.fromOffset(0, 1),
        ZIndex = 2,
    }, TracerLayer)

    ESPObjs[p] = o
    return o
end

local function HideESP(o)
    if not o then
        return
    end
    Pcall(function()
        if o.box then
            o.box.Visible = false
        end
        if o.hl then
            o.hl.Enabled = false
            o.hl.Adornee = nil
        end
        if o.tr then
            o.tr.Visible = false
        end
    end)
end

local function DestroyESP(p)
    local o = ESPObjs[p]
    if not o then
        return
    end
    ESPObjs[p] = nil
    Pcall(function()
        if o.hl then
            o.hl.Enabled = false
            o.hl.Adornee = nil
            o.hl:Destroy()
        end
        if o.box then
            o.box:Destroy()
        end
        if o.tr then
            o.tr:Destroy()
        end
    end)
end

local function DestroyAllESP()
    for p in pairs(ESPObjs) do
        DestroyESP(p)
    end
    ESPObjs = {}
end

Track(Players.PlayerRemoving:Connect(function(p)
    if not Alive then
        return
    end
    DestroyESP(p)
    Vel[p] = nil
    visCache[p] = nil
    MarkRayDirty()
end))

Track(Players.PlayerAdded:Connect(function()
    if Alive then
        MarkRayDirty()
    end
end))

local function UpdateESP(snap)
    if not S.ESP then
        for _, o in pairs(ESPObjs) do
            HideESP(o)
        end
        return
    end
    local cam = (snap and snap.cam) or GetCam()
    if not IsValidInst(cam) then
        return
    end
    local vp = (snap and snap.vp) or cam.ViewportSize
    local baseCol = ESP_COLORS[S.ESPColor] or ESP_COLORS[1]
    local seenPlr = {}

    local entries = (snap and snap.entries) or {}
    for _, e in ipairs(entries) do
        local p = e.plr
        seenPlr[p] = true
        local o = ESPObjs[p]
        local c = e.char
        local root = e.root
        local h = e.hum
        local enemy = e.enemy
        local show = IsValidInst(root) and (enemy or S.ESPTeam) and (not IsValidInst(h) or h.Health > 0)
        local dist = e.dist or 0
        if show and dist > S.ESPMaxDist then
            show = false
        end

        if show then
            if not o then
                o = BuildESP(p)
            end
            local col = enemy and baseCol or TEAM_COLOR

            if S.ESPChams and IsValidInst(c) then
                if o.hl.Adornee ~= c then
                    o.hl.Adornee = c
                end
                o.hl.FillColor = col
                o.hl.OutlineColor = col
                o.hl.Enabled = true
            else
                o.hl.Enabled = false
                o.hl.Adornee = nil
            end

            local cenV = cam:WorldToViewportPoint(root.Position)
            if cenV.Z > 0 then
                local topV, onTop = cam:WorldToViewportPoint(root.Position + Vector3.new(0, 3.2, 0))
                local botV, onBot = cam:WorldToViewportPoint(root.Position - Vector3.new(0, 3.2, 0))
                if onTop or onBot then
                    local boxH = math.max(math.abs(botV.Y - topV.Y), 14)
                    local boxW = math.max(boxH * 0.58, 10)
                    o.box.Position = UDim2.fromOffset(cenV.X - boxW / 2, topV.Y)
                    o.box.Size = UDim2.fromOffset(boxW, boxH)
                    o.box.Visible = true
                    o.boxStroke.Transparency = S.ESPBox and 0 or 1
                    o.boxStroke.Color = col

                    o.name.Visible = S.ESPName
                    o.name.Text = p.Name
                    o.dist.Visible = S.ESPDist
                    o.dist.Text = math.floor(dist) .. "m"

                    o.hpBg.Visible = S.ESPHealth and IsValidInst(h)
                    if IsValidInst(h) and h.MaxHealth > 0 then
                        local pct = Clamp(h.Health / h.MaxHealth, 0, 1)
                        o.hpFill.Size = UDim2.fromScale(1, pct)
                        o.hpFill.BackgroundColor3 = pct > 0.6 and Color3.fromRGB(16, 235, 142)
                            or pct > 0.3 and Color3.fromRGB(255, 185, 32) or Color3.fromRGB(255, 68, 102)
                    end

                    if S.ESPTracer then
                        local a = Vector2.new(vp.X / 2, vp.Y)
                        local b = Vector2.new(cenV.X, botV.Y)
                        local dv = b - a
                        o.tr.Position = UDim2.fromOffset((a.X + b.X) / 2, (a.Y + b.Y) / 2)
                        o.tr.Size = UDim2.fromOffset(dv.Magnitude, 1.5)
                        o.tr.Rotation = math.deg(math.atan2(dv.Y, dv.X))
                        o.tr.BackgroundColor3 = col
                        o.tr.Visible = true
                    else
                        o.tr.Visible = false
                    end
                else
                    o.box.Visible = false
                    o.tr.Visible = false
                end
            else
                o.box.Visible = false
                o.tr.Visible = false
            end
        elseif o then
            HideESP(o)
        end
    end

    for p, o in pairs(ESPObjs) do
        if not seenPlr[p] then
            HideESP(o)
        end
    end
end

--============================================================
-- 10. BẢN ĐỒ QUÉT (RADAR CYBER HUD)
--============================================================
local RADAR_R = 72
local RadarFrame = New("Frame", {
    Size = UDim2.fromOffset(RADAR_R * 2 + 12, RADAR_R * 2 + 30),
    Position = UDim2.new(1, -(RADAR_R * 2 + 24), 0, 56),
    BackgroundColor3 = Theme.Bg,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
    Visible = false,
    ZIndex = 5,
}, Gui)
Round(RadarFrame, 12)
Stroke(RadarFrame, Theme.Accent, 1.35, 0.15)

local RadarHdr = New("TextButton", {
    Size = UDim2.new(1, 0, 0, 22),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    Text = "  ◈ BẢN ĐỒ QUÉT",
    TextColor3 = Theme.Accent,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, RadarFrame)
Round(RadarHdr, 10)

local RadarCircle = New("Frame", {
    Size = UDim2.fromOffset(RADAR_R * 2, RADAR_R * 2),
    Position = UDim2.fromOffset(6, 24),
    BackgroundColor3 = Color3.fromRGB(8, 14, 26),
    BorderSizePixel = 0,
}, RadarFrame)
Round(RadarCircle, 9999)
Stroke(RadarCircle, Theme.Accent, 1.1, 0.35)

local radarRingMid = New("Frame", {
    Size = UDim2.fromOffset(RADAR_R, RADAR_R),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
}, RadarCircle)
Round(radarRingMid, 9999)
Stroke(radarRingMid, Theme.Accent, 1, 0.65)

New("Frame", {
    Size = UDim2.new(1, 0, 0, 1),
    Position = UDim2.fromScale(0, 0.5),
    BackgroundColor3 = Color3.fromRGB(0, 95, 140),
    BorderSizePixel = 0,
}, RadarCircle)

New("Frame", {
    Size = UDim2.new(0, 1, 1, 0),
    Position = UDim2.fromScale(0.5, 0),
    BackgroundColor3 = Color3.fromRGB(0, 95, 140),
    BorderSizePixel = 0,
}, RadarCircle)

Round(New("Frame", {
    Size = UDim2.fromOffset(7, 7),
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = Theme.Matrix,
    BorderSizePixel = 0,
    ZIndex = 3,
}, RadarCircle), 9999)

New("Frame", {
    Size = UDim2.fromOffset(2, 12),
    AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.fromScale(0.5, 0.5),
    BackgroundColor3 = Theme.Matrix,
    BorderSizePixel = 0,
    ZIndex = 3,
}, RadarCircle)

local RadarDots = {}
local function GetDot(i)
    local d = RadarDots[i]
    if d then
        return d
    end
    d = New("Frame", {
        Size = UDim2.fromOffset(6, 6),
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Theme.Red,
        BorderSizePixel = 0,
        Visible = false,
        ZIndex = 2,
    }, RadarCircle)
    Round(d, 9999)
    RadarDots[i] = d
    return d
end

local function UpdateRadar(snap)
    if not S.Radar or not IsValidInst(hrp) then
        for _, d in ipairs(RadarDots) do
            d.Visible = false
        end
        return
    end
    local cam = (snap and snap.cam) or GetCam()
    if not IsValidInst(cam) then
        return
    end
    local cf = (snap and snap.camCF) or cam.CFrame
    local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if fwd.Magnitude < 0.01 then
        fwd = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z)
    end
    if fwd.Magnitude < 0.01 then
        return
    end
    fwd = fwd.Unit
    local right = Vector3.new(-fwd.Z, 0, fwd.X)
    local scale = RADAR_R / S.RadarRange
    local origin = hrp.Position
    local n = 0
    local entries = (snap and snap.entries) or {}
    for _, e in ipairs(entries) do
        local enemy = e.enemy
        local root = e.root
        local h = e.hum
        if IsValidInst(root) and (enemy or S.ESPTeam) and (not IsValidInst(h) or h.Health > 0) then
            local diff = root.Position - origin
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
                dot.BackgroundColor3 = enemy and Theme.Red or TEAM_COLOR
                dot.Visible = true
            end
        end
    end
    for i = n + 1, #RadarDots do
        RadarDots[i].Visible = false
    end
end

--============================================================
-- 11. DI CHUYỂN / GIẢM LAG SIÊU MẠNH / KHÓA KHUNG HÌNH
--============================================================
local function EnsureFly()
    if not IsValidInst(hrp) or not IsValidInst(hum) then
        return
    end
    Pcall(function()
        if not hrp:FindFirstChild(Tag("FlyG")) then
            New("BodyGyro", {
                Name = Tag("FlyG"),
                MaxTorque = Vector3.new(9e9, 9e9, 9e9),
                D = 100,
            }, hrp)
        end
        if not hrp:FindFirstChild(Tag("FlyV")) then
            New("BodyVelocity", {
                Name = Tag("FlyV"),
                MaxForce = Vector3.new(9e9, 9e9, 9e9),
                Velocity = Vector3.zero,
            }, hrp)
        end
        hum.PlatformStand = true
    end)
end

local function StopFly()
    if IsValidInst(hrp) then
        Pcall(function()
            local a = hrp:FindFirstChild(Tag("FlyG"))
            if a then
                a:Destroy()
            end
            local b = hrp:FindFirstChild(Tag("FlyV"))
            if b then
                b:Destroy()
            end
        end)
    end
    ClearFlyObjects(char)
    if IsValidInst(hum) then
        Pcall(function()
            hum.PlatformStand = false
        end)
    end
end

local LightSnap, TerrainSnap, QualitySnap, SkyHidden = nil, nil, nil, nil
local fpsCapApplied = false

local function SnapLighting()
    if LightSnap or not Lighting then
        return
    end
    Pcall(function()
        LightSnap = {
            Brightness = Lighting.Brightness,
            ClockTime = Lighting.ClockTime,
            FogEnd = Lighting.FogEnd,
            GlobalShadows = Lighting.GlobalShadows,
            Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient,
            FogStart = Lighting.FogStart,
            ShadowSoftness = Lighting.ShadowSoftness,
            EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
            EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
        }
    end)
    local t = GetTerrain()
    if t then
        Pcall(function()
            TerrainSnap = {
                WaterWaveSize = t.WaterWaveSize,
                WaterWaveSpeed = t.WaterWaveSpeed,
                WaterReflectance = t.WaterReflectance,
                WaterTransparency = t.WaterTransparency,
                Decoration = t.Decoration,
            }
        end)
    end
end

local function RestoreLighting()
    if not LightSnap or not Lighting then
        return
    end
    Pcall(function()
        for k, v in pairs(LightSnap) do
            Lighting[k] = v
        end
    end)
    LightSnap = nil
end

local function RestoreTerrain()
    if not TerrainSnap then
        return
    end
    local t = GetTerrain()
    if t then
        Pcall(function()
            for k, v in pairs(TerrainSnap) do
                t[k] = v
            end
        end)
    end
    TerrainSnap = nil
end

local function ApplyFullbright(on)
    if not Lighting then
        return
    end
    if on then
        SnapLighting()
        Pcall(function()
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.FogEnd = 1e6
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.fromRGB(178, 178, 178)
            Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        end)
    elseif not S.FixLag then
        RestoreLighting()
    end
end

local lagOrig = setmetatable({}, { __mode = "k" })
local lagFx = {}
local lagAtm = nil
local lagClouds = nil
local lagConn = nil
local lagToken = 0
local lagGcRunning = false

local function IsCharacterDescendant(o)
    if IsValidInst(char) and o:IsDescendantOf(char) then
        return true
    end
    local p = o.Parent
    while p and p ~= workspace do
        if p:IsA("Model") and Players:GetPlayerFromCharacter(p) then
            return true
        end
        p = p.Parent
    end
    return false
end

local function IsDecorativeObject(o)
    local n = o.Name:lower()
    if n:find("tree") or n:find("leaf") or n:find("leaves") or n:find("bush") or n:find("grass")
        or n:find("plant") or n:find("flower") or n:find("foliage") or n:find("debris")
        or n:find("rock") or n:find("prop") or n:find("decor") or n:find("detail")
        or n:find("trash") or n:find("pebble") or n:find("weed") or n:find("vine") then
        return true
    end
    local p = o.Parent
    if p and (p:IsA("Folder") or (p:IsA("Model") and not Players:GetPlayerFromCharacter(p))) then
        local pn = p.Name:lower()
        if pn:find("foliage") or pn:find("decor") or pn:find("props") or pn:find("trees")
            or pn:find("grass") or pn:find("nature") or pn:find("detail") or pn:find("particles") then
            return true
        end
    end
    return false
end

local function LagApply(o)
    if not IsValidInst(o) then
        return
    end
    Pcall(function()
        if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam")
            or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
            if lagOrig[o] == nil then
                lagOrig[o] = { t = "en", v = o.Enabled }
            end
            o.Enabled = false
        elseif o:IsA("Decal") or o:IsA("Texture") then
            if lagOrig[o] == nil then
                lagOrig[o] = { t = "tr", v = o.Transparency }
            end
            o.Transparency = 1
        elseif o:IsA("SurfaceGui") or o:IsA("BillboardGui") then
            if not IsCharacterDescendant(o) then
                if lagOrig[o] == nil then
                    lagOrig[o] = { t = "en", v = o.Enabled }
                end
                o.Enabled = false
            end
        elseif o:IsA("PointLight") or o:IsA("SurfaceLight") or o:IsA("SpotLight") then
            if lagOrig[o] == nil then
                lagOrig[o] = { t = "en", v = o.Enabled }
            end
            o.Enabled = false
        elseif o:IsA("SpecialMesh") then
            if not IsCharacterDescendant(o) and o.TextureId ~= "" then
                if lagOrig[o] == nil then
                    lagOrig[o] = { t = "sm", tx = o.TextureId }
                end
                o.TextureId = ""
            end
        elseif o:IsA("BasePart") and not o:IsA("Terrain") and not IsCharacterDescendant(o) then
            local isMesh = o:IsA("MeshPart")
            local isDecor = IsDecorativeObject(o)
            if lagOrig[o] == nil then
                lagOrig[o] = {
                    t = "pt",
                    m = o.Material,
                    s = o.CastShadow,
                    ref = o.Reflectance,
                    ct = o.CanTouch,
                    cq = o.CanQuery,
                    tr = o.Transparency,
                    tx = isMesh and o.TextureID or nil,
                    rf = isMesh and o.RenderFidelity or nil,
                }
            end
            o.Material = Enum.Material.SmoothPlastic
            o.CastShadow = false
            o.Reflectance = 0
            if isMesh then
                o.TextureID = ""
                pcall(function()
                    o.RenderFidelity = Enum.RenderFidelity.Performance
                end)
            end
            if isDecor and not o.CanCollide then
                o.CanTouch = false
                o.CanQuery = false
                if o.Transparency < 1 then
                    o.Transparency = 1
                end
            elseif not o.CanCollide then
                o.CanTouch = false
            end
        end
    end)
end

local function RestoreLagObjects()
    for o, d in pairs(lagOrig) do
        if IsValidInst(o) then
            Pcall(function()
                if d.t == "en" then
                    o.Enabled = d.v
                elseif d.t == "tr" then
                    o.Transparency = d.v
                elseif d.t == "sm" then
                    o.TextureId = d.tx
                elseif d.t == "pt" then
                    o.Material = d.m
                    o.CastShadow = d.s
                    o.Reflectance = d.ref
                    o.CanTouch = d.ct
                    o.CanQuery = d.cq
                    o.Transparency = d.tr
                    if o:IsA("MeshPart") then
                        if d.tx ~= nil then
                            o.TextureID = d.tx
                        end
                        if d.rf ~= nil then
                            pcall(function()
                                o.RenderFidelity = d.rf
                            end)
                        end
                    end
                end
            end)
        end
    end
    lagOrig = setmetatable({}, { __mode = "k" })
    for fx, v in pairs(lagFx) do
        if IsValidInst(fx) then
            Pcall(function()
                fx.Enabled = v
            end)
        end
    end
    lagFx = {}
    if lagAtm and IsValidInst(lagAtm.obj) then
        Pcall(function()
            lagAtm.obj.Density = lagAtm.d
            lagAtm.obj.Haze = lagAtm.h
            lagAtm.obj.Glare = lagAtm.g
        end)
    end
    lagAtm = nil
    if lagClouds and IsValidInst(lagClouds.obj) then
        Pcall(function()
            lagClouds.obj.Enabled = lagClouds.en
        end)
    end
    lagClouds = nil
    if SkyHidden and Lighting and SkyHidden.Parent == nil then
        Pcall(function()
            SkyHidden.Parent = Lighting
        end)
    end
    SkyHidden = nil
end

local function ApplyFixLag(on)
    lagToken = lagToken + 1
    local token = lagToken

    if on then
        SnapLighting()
        if QualitySnap == nil and Has(settings) then
            QualitySnap = Pcall(function()
                return settings().Rendering.QualityLevel
            end)
        end
        Pcall(function()
            settings().Rendering.QualityLevel = Enum.QualityLevel.Level01
        end)
        Pcall(function()
            if Lighting then
                Lighting.GlobalShadows = false
                Lighting.FogEnd = 1e6
                Lighting.FogStart = 1e6
                Lighting.ShadowSoftness = 0
                Lighting.EnvironmentDiffuseScale = 0
                Lighting.EnvironmentSpecularScale = 0
                local atm = Lighting:FindFirstChildOfClass("Atmosphere")
                if atm and not lagAtm then
                    lagAtm = { obj = atm, d = atm.Density, h = atm.Haze, g = atm.Glare }
                    atm.Density = 0
                    atm.Haze = 0
                    atm.Glare = 0
                end
                local sky = Lighting:FindFirstChildOfClass("Sky")
                if sky and not SkyHidden then
                    SkyHidden = sky
                    sky.Parent = nil
                end
                for _, fx in ipairs(Lighting:GetChildren()) do
                    if fx:IsA("PostEffect") or fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect")
                        or fx:IsA("SunRaysEffect") or fx:IsA("DepthOfFieldEffect") or fx:IsA("BloomEffect") then
                        if lagFx[fx] == nil then
                            lagFx[fx] = fx.Enabled
                        end
                        fx.Enabled = false
                    end
                end
            end
        end)
        Pcall(function()
            local t = GetTerrain()
            if t then
                t.WaterWaveSize = 0
                t.WaterWaveSpeed = 0
                t.WaterReflectance = 0
                t.WaterTransparency = 1
                t.Decoration = false
                local cl = t:FindFirstChildOfClass("Clouds")
                if cl and not lagClouds then
                    lagClouds = { obj = cl, en = cl.Enabled }
                    cl.Enabled = false
                end
            end
        end)
        if lagConn then
            lagConn:Disconnect()
            lagConn = nil
        end
        lagConn = workspace.DescendantAdded:Connect(function(o)
            if Alive and S.FixLag and token == lagToken then
                LagApply(o)
            end
        end)
        task.spawn(function()
            local ok, list = pcall(function()
                return workspace:GetDescendants()
            end)
            if not ok or not list then
                return
            end
            local batchSize = isTouchDevice and 160 or 320
            for i = 1, #list do
                if token ~= lagToken or not Alive or not S.FixLag then
                    return
                end
                LagApply(list[i])
                if i % batchSize == 0 then
                    task.wait()
                end
            end
            if token == lagToken and Alive and S.FixLag then
                Pcall(function()
                    collectgarbage("collect")
                end)
            end
        end)
        if not lagGcRunning then
            lagGcRunning = true
            task.spawn(function()
                while Alive and S.FixLag and token == lagToken do
                    task.wait(18)
                    if Alive and S.FixLag and token == lagToken then
                        Pcall(function()
                            collectgarbage("step", 160)
                        end)
                    else
                        break
                    end
                end
                lagGcRunning = false
            end)
        end
    else
        if lagConn then
            lagConn:Disconnect()
            lagConn = nil
        end
        RestoreLagObjects()
        if QualitySnap ~= nil then
            local q = QualitySnap
            Pcall(function()
                settings().Rendering.QualityLevel = q
            end)
            QualitySnap = nil
        end
        if S.Fullbright then
            ApplyFullbright(true)
        else
            RestoreLighting()
        end
        RestoreTerrain()
    end
end

local function ApplyFPSCap(forceRestore)
    if not Has(setfpscap) then
        return
    end
    if forceRestore or not S.FPSUnlock then
        if fpsCapApplied then
            Pcall(function()
                setfpscap(60)
            end)
            fpsCapApplied = false
        end
        return
    end
    local cap = Clamp(tonumber(S.FPSCap) or 120, 30, 360)
    Pcall(function()
        setfpscap(cap)
    end)
    fpsCapApplied = true
end

--============================================================
-- 12. KÉO THẢ NÚT NỔI & GIAO DIỆN CYBER HACKER CAO CẤP
--============================================================
local activeDragRelease = nil
local sliderUpdate, sliderPage = nil, nil

local function ResetAllInputInteractions()
    if activeDragRelease then
        Pcall(activeDragRelease)
        activeDragRelease = nil
    end
    if sliderPage and IsValidInst(sliderPage) then
        Pcall(function()
            sliderPage.ScrollingEnabled = true
        end)
    end
    sliderUpdate, sliderPage = nil, nil
end

local function MakeDraggable(handle, target)
    local st = { moved = false }
    local dragging, sp, sw = false, nil, nil
    local moveThreshold = isTouchDevice and 9 or 7

    local function stopDrag()
        dragging = false
        if activeDragRelease == stopDrag then
            activeDragRelease = nil
        end
    end

    Track(handle.InputBegan:Connect(function(i)
        if not Alive then
            return
        end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            dragging = true
            st.moved = false
            sp = i.Position
            sw = target.Position
            activeDragRelease = stopDrag
        end
    end))

    Track(UIS.InputChanged:Connect(function(i)
        if not Alive or not dragging then
            return
        end
        if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
            local d = i.Position - sp
            if d.Magnitude > moveThreshold then
                st.moved = true
            end
            if st.moved and IsValidInst(target) then
                target.Position = UDim2.new(sw.X.Scale, sw.X.Offset + d.X, sw.Y.Scale, sw.Y.Offset + d.Y)
            end
        end
    end))

    Track(UIS.InputEnded:Connect(function(i)
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            stopDrag()
        end
    end))

    Track(UIS.WindowFocusReleased:Connect(function()
        stopDrag()
    end))

    return st
end

local HudFrame = New("TextButton", {
    Size = UDim2.fromOffset(186, 32),
    Position = UDim2.new(0.5, -93, 0, 8),
    BackgroundColor3 = Theme.Panel,
    BackgroundTransparency = 0.05,
    BorderSizePixel = 0,
    Text = "⚡ KHUNG: -- | TRỄ: --",
    TextColor3 = Theme.Matrix,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    Visible = false,
    ZIndex = 65,
}, Gui)
Round(HudFrame, 9)
Stroke(HudFrame, Theme.Accent, 1.35, 0.12)
MakeDraggable(HudFrame, HudFrame)

local function MakeFloatingActionBtn(labelText, initPos, accentCol)
    local btnW = isTouchDevice and 156 or 148
    local btnH = isTouchDevice and 42 or 38
    local btn = New("TextButton", {
        Size = UDim2.fromOffset(btnW, btnH),
        Position = initPos,
        BackgroundColor3 = Theme.Panel,
        BackgroundTransparency = 0.04,
        BorderSizePixel = 0,
        Text = "    " .. labelText .. ": TẮT",
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
        Visible = false,
        ZIndex = 70,
    }, Gui)
    Round(btn, 11)
    local st = Stroke(btn, accentCol or Theme.Stroke, 1.5, 0.15)
    local dot = New("Frame", {
        Size = UDim2.fromOffset(8, 8),
        Position = UDim2.new(0, 9, 0.5, -4),
        BackgroundColor3 = Theme.Red,
        BorderSizePixel = 0,
        ZIndex = 71,
    }, btn)
    Round(dot, 4)

    local dragState = MakeDraggable(btn, btn)
    local function setVisual(on)
        btn.Text = "    " .. labelText .. (on and ": BẬT" or ": TẮT")
        btn.BackgroundColor3 = on and Color3.fromRGB(11, 42, 38) or Theme.Panel
        btn.TextColor3 = on and Theme.Matrix or Theme.Text
        st.Color = on and Theme.Matrix or (accentCol or Theme.Stroke)
        st.Transparency = on and 0.05 or 0.2
        dot.BackgroundColor3 = on and Theme.Matrix or Theme.Red
    end
    return btn, dragState, setVisual
end

local KillFlyBtn, killFlyDrag, SetKillFlyBtnVisual = MakeFloatingActionBtn("Bay bắn", UDim2.new(0, 14, 0.49, 0), Theme.Accent)
local TeleKillBtn, teleKillDrag, SetTeleKillBtnVisual = MakeFloatingActionBtn("Dịch chuyển giết", UDim2.new(0, 14, 0.59, 0), Theme.Accent2)

--============================================================
-- 13. LOGIC BAY BẮN HẠ GỤC (KILL FLY) & DỊCH CHUYỂN HẠ GỤC (TELE KILL)
--============================================================
local killFlySavedCFrame = nil
local killFlyLockedTarget = nil
local teleKillLockedTarget = nil
local killFlyLockTime = 0
local teleKillLockTime = 0
local lastSwitchTime = 0
local lastExcludedPlr = nil
local pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
local pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
local pendingCamLookPos = nil

local function PickNextEnemyTarget(excludePlr, nowClock, sourceEntries)
    local tNow = nowClock or os.clock()
    local best, bestScore = nil, math.huge
    local myPos = (IsValidInst(hrp) and hrp.Position) or Vector3.zero
    local entries = sourceEntries or PhysicsSnap.entries

    for _, e in ipairs(entries) do
        local p = e.plr
        if e.enemy and IsTargetValidAlive(p) then
            local r = e.root or GetRoot(p.Character)
            if IsValidInst(r) then
                local d = (r.Position - myPos).Magnitude
                local penalty = 0
                if p == excludePlr then
                    penalty = penalty + 5000
                elseif p == lastExcludedPlr and (tNow - lastSwitchTime) < 2.2 then
                    penalty = penalty + 1200
                end
                local score = d + penalty
                if score < bestScore then
                    bestScore = score
                    best = p
                end
            end
        end
    end

    if not best then
        for _, p in ipairs(GetPlayersCached()) do
            if IsTargetValidAlive(p) then
                local r = GetRoot(p.Character)
                if IsValidInst(r) then
                    local d = (r.Position - myPos).Magnitude
                    local score = d + ((p == excludePlr) and 5000 or 0)
                    if score < bestScore then
                        bestScore = score
                        best = p
                    end
                end
            end
        end
    end

    if best and excludePlr and best ~= excludePlr then
        lastExcludedPlr = excludePlr
        lastSwitchTime = tNow
    end
    return best
end

local function EquipKnifeTool()
    if not IsValidInst(char) or not S.TeleKillKnife then
        return
    end
    Pcall(function()
        local cur = char:FindFirstChildOfClass("Tool")
        if IsValidInst(cur) then
            local n = cur.Name:lower()
            if n:find("knife") or n:find("dao") or n:find("blade") or n:find("sword") or n:find("melee") then
                return
            end
        end
        local bp = lp:FindFirstChild("Backpack")
        if not IsValidInst(bp) then
            return
        end
        local fallback = nil
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                local n = t.Name:lower()
                if n:find("knife") or n:find("dao") or n:find("blade") or n:find("sword") or n:find("melee") then
                    if IsValidInst(hum) then
                        hum:EquipTool(t)
                    end
                    return
                end
                if not fallback then
                    fallback = t
                end
            end
        end
        if fallback and IsValidInst(hum) then
            hum:EquipTool(fallback)
        end
    end)
end

local function ToggleKillFlyActive(state)
    S.KillFlyActive = state and true or false
    SetKillFlyBtnVisual(S.KillFlyActive)
    pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
    pendingCamLookPos = nil
    killFlyLockTime = 0
    if S.KillFlyActive then
        if S.TeleKillActive then
            S.TeleKillActive = false
            teleKillLockedTarget = nil
            teleKillLockTime = 0
            pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
            SetTeleKillBtnVisual(false)
            if not S.NoClip then
                RestoreNoClip()
            end
        end
        InstallHooks()
        killFlyLockedTarget = nil
        if IsValidInst(hrp) and not killFlySavedCFrame then
            killFlySavedCFrame = hrp.CFrame
        end
        Notify("Bay bắn hạ gục: BẬT", true)
    else
        killFlyLockedTarget = nil
        silentCurrentPos = nil
        silentTarget = nil
        SetFire(false)
        if not S.Fly then
            StopFly()
        end
        if not S.Silent then
            UninstallHooks()
        end
        if killFlySavedCFrame and IsValidInst(hrp) then
            Pcall(function()
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                hrp.CFrame = killFlySavedCFrame
            end)
        end
        killFlySavedCFrame = nil
        Notify("Bay bắn hạ gục: TẮT", false)
    end
end

local function ToggleTeleKillActive(state)
    S.TeleKillActive = state and true or false
    SetTeleKillBtnVisual(S.TeleKillActive)
    pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
    pendingCamLookPos = nil
    teleKillLockTime = 0
    if S.TeleKillActive then
        if S.KillFlyActive then
            S.KillFlyActive = false
            killFlyLockedTarget = nil
            killFlyLockTime = 0
            pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
            silentCurrentPos = nil
            silentTarget = nil
            SetFire(false)
            if not S.Fly then
                StopFly()
            end
            if not S.Silent then
                UninstallHooks()
            end
            killFlySavedCFrame = nil
            SetKillFlyBtnVisual(false)
        end
        teleKillLockedTarget = nil
        EquipKnifeTool()
        Notify("Dịch chuyển hạ gục: BẬT", true)
    else
        teleKillLockedTarget = nil
        SetFire(false)
        if not S.NoClip then
            RestoreNoClip()
        end
        Notify("Dịch chuyển hạ gục: TẮT", false)
    end
end

Track(KillFlyBtn.MouseButton1Click:Connect(function()
    if Alive and not killFlyDrag.moved then
        ToggleKillFlyActive(not S.KillFlyActive)
    end
end))

Track(TeleKillBtn.MouseButton1Click:Connect(function()
    if Alive and not teleKillDrag.moved then
        ToggleTeleKillActive(not S.TeleKillActive)
    end
end))

--============================================================
-- 14. CỬA SỔ MENU CHÍNH (CYBER HACKER + GAMER VIP - 100% TIẾNG VIỆT)
--============================================================
local Win = New("Frame", {
    Name = "w",
    AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(512, 344),
    BackgroundColor3 = Theme.Bg,
    BorderSizePixel = 0,
    ClipsDescendants = true,
    Active = true,
    Visible = true,
    ZIndex = 50,
}, Gui)
Round(Win, 15)
local WinStroke = Stroke(Win, Theme.Accent, 1.6, 0.1)
local WinScale = New("UIScale", {}, Win)

local function FitScale()
    local cam = GetCam()
    local vp = (IsValidInst(cam) and cam.ViewportSize) or Vector2.new(1280, 720)
    if vp.X <= 4 or vp.Y <= 4 then
        local g = Gui.AbsoluteSize
        if g.X > 4 and g.Y > 4 then
            vp = g
        end
    end
    local minScale = isTouchDevice and 0.48 or 0.52
    WinScale.Scale = Clamp(math.min(vp.Y / 368, vp.X / 532, 1), minScale, 1)
end
FitScale()

local Hdr = New("TextButton", {
    Size = UDim2.new(1, 0, 0, 44),
    BackgroundColor3 = Theme.Panel,
    BorderSizePixel = 0,
    Text = "",
    AutoButtonColor = false,
}, Win)

local hdrLine = New("Frame", {
    Size = UDim2.new(1, 0, 0, 2),
    Position = UDim2.new(0, 0, 1, -2),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
}, Hdr)
New("UIGradient", {
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Theme.Accent),
        ColorSequenceKeypoint.new(0.55, Theme.Matrix),
        ColorSequenceKeypoint.new(1, Theme.Accent2),
    }),
}, hdrLine)

local Badge = New("Frame", {
    Size = UDim2.fromOffset(40, 22),
    Position = UDim2.fromOffset(12, 11),
    BackgroundColor3 = Theme.Accent,
    BorderSizePixel = 0,
}, Hdr)
Round(Badge, 6)
New("UIGradient", {
    Color = ColorSequence.new(Theme.Accent, Theme.Accent2),
}, Badge)
New("TextLabel", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Text = "VIP",
    TextColor3 = Color3.fromRGB(7, 10, 18),
    TextSize = 11,
    Font = Enum.Font.GothamBlack,
}, Badge)

local title = New("TextLabel", {
    Size = UDim2.new(0, 188, 1, -2),
    Position = UDim2.fromOffset(58, 0),
    BackgroundTransparency = 1,
    Text = "CUK-BINZZ  FPS  V5.2",
    TextColor3 = Theme.Text,
    TextSize = 14,
    Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Hdr)
New("UIGradient", {
    Color = ColorSequence.new(Theme.Accent, Theme.Matrix),
}, title)

local StatFPS = New("TextLabel", {
    Size = UDim2.fromOffset(92, 16),
    Position = UDim2.new(1, -134, 0, 6),
    BackgroundTransparency = 1,
    Text = "KHUNG: --",
    TextColor3 = Theme.Matrix,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Hdr)

local StatPing = New("TextLabel", {
    Size = UDim2.fromOffset(92, 16),
    Position = UDim2.new(1, -134, 0, 22),
    BackgroundTransparency = 1,
    Text = "ĐỘ TRỄ: --",
    TextColor3 = Theme.Amber,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Hdr)

local StatTgt = New("TextLabel", {
    Size = UDim2.fromOffset(132, 18),
    Position = UDim2.new(1, -270, 0, 13),
    BackgroundTransparency = 1,
    Text = "",
    TextColor3 = Theme.Accent,
    TextSize = 11,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, Hdr)

local CloseBtn = New("TextButton", {
    Size = UDim2.fromOffset(30, 30),
    Position = UDim2.new(1, -38, 0, 7),
    BackgroundColor3 = Theme.Red,
    Text = "✕",
    TextColor3 = Color3.new(1, 1, 1),
    TextSize = 13,
    Font = Enum.Font.GothamBold,
    BorderSizePixel = 0,
}, Hdr)
Round(CloseBtn, 8)
MakeDraggable(Hdr, Win)

local SidePanel = New("Frame", {
    Size = UDim2.new(0, 122, 1, -66),
    Position = UDim2.fromOffset(8, 48),
    BackgroundColor3 = Theme.Panel,
    BackgroundTransparency = 0.15,
    BorderSizePixel = 0,
}, Win)
Round(SidePanel, 10)
Stroke(SidePanel, Theme.Stroke, 1, 0.35)

local Side = New("ScrollingFrame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = isTouchDevice and 4 or 3,
    ScrollBarImageColor3 = Theme.Accent,
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    CanvasSize = UDim2.new(0, 0, 0, 0),
}, SidePanel)
New("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder,
}, Side)
New("UIPadding", {
    PaddingLeft = UDim.new(0, 6),
    PaddingRight = UDim.new(0, 6),
    PaddingTop = UDim.new(0, 6),
    PaddingBottom = UDim.new(0, 6),
}, Side)

local Content = New("Frame", {
    Size = UDim2.new(1, -142, 1, -66),
    Position = UDim2.fromOffset(136, 48),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
}, Win)

local StatusLbl = New("TextLabel", {
    Size = UDim2.new(1, -18, 0, 16),
    Position = UDim2.new(0, 10, 1, -17),
    BackgroundTransparency = 1,
    Text = "Sẵn sàng | Shift phải / Insert = Ẩn hiện | Ctrl + Backspace = Tắt khẩn cấp",
    TextColor3 = Theme.Dim,
    TextSize = 10,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Left,
    TextTruncate = Enum.TextTruncate.AtEnd,
}, Win)

local function SetStatus(t)
    if Alive then
        Pcall(function()
            StatusLbl.Text = t
        end)
    end
end

local Pages, TabBtns, TabStrokes, Order = {}, {}, {}, {}
local function SelectTab(name)
    ResetAllInputInteractions()
    for n, pg in pairs(Pages) do
        pg.Visible = (n == name)
    end
    for n, b in pairs(TabBtns) do
        local on = (n == name)
        if TS then
            Pcall(function()
                TS:Create(b, TI, {
                    BackgroundColor3 = on and Theme.Accent or Theme.Card,
                    TextColor3 = on and Color3.fromRGB(7, 10, 18) or Theme.Dim,
                }):Play()
            end)
        else
            b.BackgroundColor3 = on and Theme.Accent or Theme.Card
            b.TextColor3 = on and Color3.fromRGB(7, 10, 18) or Theme.Dim
        end
        if TabStrokes[n] then
            TabStrokes[n].Color = on and Theme.Accent or Theme.Stroke
            TabStrokes[n].Transparency = on and 0.05 or 0.45
        end
    end
end

local tabCount = 0
local function NewTab(name)
    tabCount = tabCount + 1
    local btn = New("TextButton", {
        Size = UDim2.new(1, 0, 0, isTouchDevice and 34 or 32),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        Text = name,
        TextColor3 = Theme.Dim,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        LayoutOrder = tabCount,
        AutoButtonColor = false,
    }, Side)
    Round(btn, 8)
    TabStrokes[name] = Stroke(btn, Theme.Stroke, 1, 0.45)

    local pg = New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        Visible = false,
        ScrollBarThickness = isTouchDevice and 4 or 3,
        ScrollBarImageColor3 = Theme.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.new(0, 0, 0, 0),
    }, Content)
    New("UIListLayout", {
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, pg)
    New("UIPadding", {
        PaddingRight = UDim.new(0, 6),
        PaddingTop = UDim.new(0, 2),
        PaddingBottom = UDim.new(0, 8),
    }, pg)
    Pages[name] = pg
    TabBtns[name] = btn
    Track(btn.MouseButton1Click:Connect(function()
        if Alive then
            SelectTab(name)
        end
    end))
    return pg
end

local function NextOrder(page)
    Order[page] = (Order[page] or 0) + 1
    return Order[page]
end

local function MkRow(page, h)
    local r = New("Frame", {
        Size = UDim2.new(1, 0, 0, h),
        BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0,
        LayoutOrder = NextOrder(page),
    }, page)
    Round(r, 9)
    local st = Stroke(r, Theme.Stroke, 1, 0.42)
    local barH = math.max(h - 14, 10)
    local accentBar = New("Frame", {
        Size = UDim2.fromOffset(3, barH),
        Position = UDim2.new(0, 4, 0.5, -barH / 2),
        BackgroundColor3 = Theme.Accent,
        BackgroundTransparency = 0.55,
        BorderSizePixel = 0,
    }, r)
    Round(accentBar, 2)
    return r, st, accentBar
end

local function RowLabel(row, text, w)
    return New("TextLabel", {
        Size = UDim2.new(w or 0.68, -14, 0, 20),
        Position = UDim2.fromOffset(13, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Text,
        TextSize = 11,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
end

local function AddSection(page, text)
    local holder = New("Frame", {
        Size = UDim2.new(1, 0, 0, 22),
        BackgroundTransparency = 1,
        LayoutOrder = NextOrder(page),
    }, page)
    local bar = New("Frame", {
        Size = UDim2.fromOffset(4, 13),
        Position = UDim2.new(0, 2, 0.5, -6.5),
        BackgroundColor3 = Theme.Matrix,
        BorderSizePixel = 0,
    }, holder)
    Round(bar, 2)
    New("TextLabel", {
        Size = UDim2.new(1, -14, 1, 0),
        Position = UDim2.fromOffset(11, 0),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Accent,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left,
    }, holder)
end

local function AddNote(page, text, h)
    New("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 30),
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = Theme.Dim,
        TextSize = 10,
        Font = Enum.Font.Gotham,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = NextOrder(page),
    }, page)
end

local function SafeCb(cb, v)
    if not cb then
        return
    end
    pcall(cb, v)
end

local function AddToggle(page, label, key, cb, silentNotify)
    local rowH = isTouchDevice and 38 or 36
    local row, rowStroke, accentBar = MkRow(page, rowH)
    local lb = RowLabel(row, label, 0.72)
    lb.Position = UDim2.new(0, 13, 0.5, -10)

    local pill = New("Frame", {
        Size = UDim2.fromOffset(58, 22),
        Position = UDim2.new(1, -66, 0.5, -11),
        BackgroundColor3 = Theme.Off,
        BorderSizePixel = 0,
    }, row)
    Round(pill, 11)
    local pillStroke = Stroke(pill, Theme.Stroke, 1, 0.45)

    local kn = New("Frame", {
        Size = UDim2.fromOffset(16, 16),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, pill)
    Round(kn, 8)

    local stateTxt = New("TextLabel", {
        Size = UDim2.fromOffset(30, 22),
        Position = UDim2.new(0, 23, 0, 0),
        BackgroundTransparency = 1,
        Text = "TẮT",
        TextColor3 = Theme.Dim,
        TextSize = 9,
        Font = Enum.Font.GothamBlack,
    }, pill)

    local function render(v)
        stateTxt.Text = v and "BẬT" or "TẮT"
        stateTxt.Position = v and UDim2.fromOffset(4, 0) or UDim2.fromOffset(24, 0)
        stateTxt.TextColor3 = v and Color3.fromRGB(7, 10, 18) or Theme.Dim
        if TS then
            Pcall(function()
                TS:Create(pill, TI, { BackgroundColor3 = v and Theme.Matrix or Theme.Off }):Play()
                TS:Create(kn, TI, { Position = v and UDim2.fromOffset(39, 3) or UDim2.fromOffset(3, 3) }):Play()
                TS:Create(pillStroke, TI, { Color = v and Theme.Matrix or Theme.Stroke, Transparency = v and 0.1 or 0.45 }):Play()
                TS:Create(rowStroke, TI, { Color = v and Theme.Accent or Theme.Stroke, Transparency = v and 0.15 or 0.42 }):Play()
                TS:Create(accentBar, TI, { BackgroundColor3 = v and Theme.Matrix or Theme.Accent, BackgroundTransparency = v and 0.1 or 0.55 }):Play()
            end)
        else
            pill.BackgroundColor3 = v and Theme.Matrix or Theme.Off
            kn.Position = v and UDim2.fromOffset(39, 3) or UDim2.fromOffset(3, 3)
            pillStroke.Color = v and Theme.Matrix or Theme.Stroke
            rowStroke.Color = v and Theme.Accent or Theme.Stroke
            accentBar.BackgroundColor3 = v and Theme.Matrix or Theme.Accent
        end
    end

    local function set(v, fromUser)
        if not Alive then
            return
        end
        S[key] = v and true or false
        render(S[key])
        if fromUser and not silentNotify then
            Notify(label .. (S[key] and ": BẬT" or ": TẮT"), S[key])
        end
        SafeCb(cb, S[key])
    end

    local btn = New("TextButton", {
        Size = UDim2.fromScale(1, 1),
        BackgroundTransparency = 1,
        Text = "",
    }, row)
    Track(btn.MouseButton1Click:Connect(function()
        if Alive then
            set(not S[key], true)
        end
    end))
    Setters[key] = function(v)
        set(v, false)
    end
    render(S[key])
end

Track(UIS.InputChanged:Connect(function(i)
    if not Alive or not sliderUpdate then
        return
    end
    if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
        Pcall(sliderUpdate, i.Position.X)
    end
end))

Track(UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        if sliderPage and IsValidInst(sliderPage) then
            Pcall(function()
                sliderPage.ScrollingEnabled = true
            end)
        end
        sliderUpdate, sliderPage = nil, nil
    end
end))

Track(UIS.WindowFocusReleased:Connect(function()
    if sliderPage and IsValidInst(sliderPage) then
        Pcall(function()
            sliderPage.ScrollingEnabled = true
        end)
    end
    sliderUpdate, sliderPage = nil, nil
end))

local function AddSlider(page, label, key, mn, mx, step, cb, suffix)
    suffix = suffix or ""
    local row = MkRow(page, isTouchDevice and 48 or 44)
    local lb = RowLabel(row, label, 0.66)
    lb.Position = UDim2.fromOffset(13, 4)

    local val = New("TextLabel", {
        Size = UDim2.new(0.34, -12, 0, 20),
        Position = UDim2.new(0.66, 0, 0, 4),
        BackgroundTransparency = 1,
        Text = "",
        TextColor3 = Theme.Matrix,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)

    local hit = New("TextButton", {
        Size = UDim2.new(1, -26, 0, isTouchDevice and 26 or 22),
        Position = UDim2.fromOffset(13, 21),
        BackgroundTransparency = 1,
        Text = "",
        AutoButtonColor = false,
    }, row)

    local bar = New("Frame", {
        Size = UDim2.new(1, 0, 0, 6),
        Position = UDim2.new(0, 0, 0.5, -3),
        BackgroundColor3 = Theme.Off,
        BorderSizePixel = 0,
    }, hit)
    Round(bar, 3)

    local fill = New("Frame", {
        Size = UDim2.fromScale(0, 1),
        BackgroundColor3 = Theme.Accent,
        BorderSizePixel = 0,
    }, bar)
    Round(fill, 3)
    New("UIGradient", {
        Color = ColorSequence.new(Theme.Accent, Theme.Accent2),
    }, fill)

    local knobSize = isTouchDevice and 16 or 14
    local knob = New("Frame", {
        Size = UDim2.fromOffset(knobSize, knobSize),
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
    }, bar)
    Round(knob, knobSize / 2)
    Stroke(knob, Theme.Accent, 1.5)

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

    Track(hit.InputBegan:Connect(function(i)
        if not Alive then
            return
        end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliderUpdate, sliderPage = fromX, page
            page.ScrollingEnabled = false
            fromX(i.Position.X)
        end
    end))

    Setters[key] = set
    render()
end

local function AddCycle(page, label, key, options, cb)
    local row = MkRow(page, isTouchDevice and 38 or 36)
    local lb = RowLabel(row, label, 0.46)
    lb.Position = UDim2.new(0, 13, 0.5, -10)

    local btn = New("TextButton", {
        Size = UDim2.fromOffset(136, 26),
        Position = UDim2.new(1, -144, 0.5, -13),
        BackgroundColor3 = Theme.Panel,
        Text = tostring(S[key]),
        TextColor3 = Theme.Accent,
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
    Round(btn, 7)
    Stroke(btn, Theme.Accent, 1.1, 0.3)

    local function set(v)
        S[key] = v
        btn.Text = tostring(v)
        SafeCb(cb, v)
    end

    Track(btn.MouseButton1Click:Connect(function()
        if not Alive then
            return
        end
        local idx = 1
        for i, o in ipairs(options) do
            if o == S[key] then
                idx = i
            end
        end
        set(options[idx % #options + 1])
    end))

    Setters[key] = set
end

local function AddColors(page, label, key, colors, cb)
    local count = (type(colors) == "table" and #colors) or 0
    local perRow = isTouchDevice and 5 or 6
    local rowsCount = math.max(1, math.ceil(count / math.max(perRow, 1)))
    local totalH = 26 + rowsCount * 26 + (rowsCount - 1) * 4

    local row = MkRow(page, totalH)
    local lb = RowLabel(row, label, 0.92)
    lb.Position = UDim2.fromOffset(13, 4)

    local paletteHolder = New("Frame", {
        Size = UDim2.new(1, -24, 0, rowsCount * 26 + (rowsCount - 1) * 4),
        Position = UDim2.fromOffset(13, 24),
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
    }, row)

    New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Wraps = true,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
    }, paletteHolder)

    local strokes = {}
    for i, c in ipairs(colors) do
        local b = New("TextButton", {
            Size = UDim2.fromOffset(30, 24),
            BackgroundColor3 = c,
            Text = "",
            AutoButtonColor = false,
            BorderSizePixel = 0,
            LayoutOrder = i,
        }, paletteHolder)
        Round(b, 6)
        strokes[i] = Stroke(b, Color3.new(1, 1, 1), 2)
        Track(b.MouseButton1Click:Connect(function()
            if Alive and Setters[key] then
                Setters[key](i)
            end
        end))
    end

    local function render(v)
        for i, st in ipairs(strokes) do
            st.Enabled = (i == v)
        end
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
        Size = UDim2.new(1, 0, 0, isTouchDevice and 38 or 34),
        BackgroundColor3 = col or Color3.fromRGB(14, 92, 148),
        Text = label,
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 11,
        Font = Enum.Font.GothamBold,
        BorderSizePixel = 0,
        LayoutOrder = NextOrder(page),
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, page)
    Round(b, 9)
    Stroke(b, Theme.Accent, 1, 0.55)
    Track(b.MouseButton1Click:Connect(function()
        if Alive then
            SafeCb(cb)
        end
    end))
end

-- ---------------- TAB 1: NGẮM BẮN ----------------
local tAim = NewTab("🎯 Ngắm bắn")
AddSection(tAim, "TỰ ĐỘNG NGẮM")
AddToggle(tAim, "Bật tự động ngắm", "Aimbot")
AddCycle(tAim, "Chế độ kích hoạt", "AimMode", { "Luôn bật", "Giữ chuột phải", "Giữ chuột trái" })
AddCycle(tAim, "Kiểu ngắm", "AimMethod", { "Camera", "Chuột" }, function(v)
    if v == "Chuột" and not Has(mousemoverel) then
        SetStatus("Kiểu chuột cần mousemoverel -> tự dùng Camera")
    end
end)
AddCycle(tAim, "Bộ phận ngắm", "AimPart", { "Đầu", "Thân", "Gần tâm nhất" })
AddSlider(tAim, "Phạm vi vòng ngắm", "AimFOV", 20, 500, 5, UpdateRings, " px")
AddSlider(tAim, "Tốc độ & độ chặt ngắm", "AimStrength", 1, 100, 1, nil, "%")
AddSlider(tAim, "Khoảng cách tối đa", "AimMaxDist", 50, 2000, 50, nil, " m")
AddToggle(tAim, "Khóa chặt mục tiêu", "Sticky")
AddToggle(tAim, "Dự đoán đường chạy", "Prediction")
AddSlider(tAim, "Hệ số dự đoán", "PredMult", 0, 300, 10, nil, "%")
AddSection(tAim, "BỘ LỌC MỤC TIÊU")
AddToggle(tAim, "Bỏ qua đồng đội", "TeamCheck")
AddToggle(tAim, "Kiểm tra vật cản / tường", "VisibleCheck")
AddToggle(tAim, "Hiện vòng phạm vi ngắm", "ShowFOV", UpdateRings)

-- ---------------- TAB 2: CHIẾN ĐẤU & HẠ GỤC ----------------
local tCmb = NewTab("⚔️ Chiến đấu")
AddSection(tCmb, "NGẮM ẨN")
AddToggle(tCmb, "Bật ngắm ẩn", "Silent", function(v)
    if v then
        local ok = InstallHooks()
        SetStatus(ok and "Ngắm ẩn: Đã kích hoạt" or "Ngắm ẩn: Trình thực thi không hỗ trợ hook")
        if not ok then
            Setters.Silent(false)
        end
    else
        silentTarget = nil
        if not S.KillFlyActive then
            silentCurrentPos = nil
            UninstallHooks()
        end
        SetStatus("Ngắm ẩn: Đã tắt")
    end
end)
AddCycle(tCmb, "Bộ phận ngắm ẩn", "SilentPart", { "Đầu", "Thân", "Gần tâm nhất" })
AddSlider(tCmb, "Tốc độ phản hồi ngắm ẩn", "SilentSpeed", 5, 100, 1, nil, "%")
AddSlider(tCmb, "Phạm vi ngắm ẩn", "SilentFOV", 20, 600, 5, UpdateRings, " px")
AddSlider(tCmb, "Tỷ lệ trúng đạn", "HitChance", 1, 100, 1, nil, "%")
AddToggle(tCmb, "Hiện vòng ngắm ẩn", "ShowSilentFOV", UpdateRings)

AddSection(tCmb, "BAY BẮN & DỊCH CHUYỂN HẠ GỤC")
AddToggle(tCmb, "Hiện nút nổi Bay bắn (Kill Fly)", "KillFlyMenu", function(v)
    KillFlyBtn.Visible = v
    if not v and S.KillFlyActive then
        ToggleKillFlyActive(false)
    end
end)
AddSlider(tCmb, "Độ cao bay trên trời", "KillFlyHeight", 30, 300, 5, nil, " m")
AddToggle(tCmb, "Hiện nút nổi Dịch chuyển giết (Tele Kill)", "TeleKillMenu", function(v)
    TeleKillBtn.Visible = v
    if not v and S.TeleKillActive then
        ToggleTeleKillActive(false)
    end
end)
AddSlider(tCmb, "Độ trễ nhịp chém Tele Kill", "TeleKillDelay", 30, 600, 10, nil, " ms")
AddToggle(tCmb, "Tự cầm dao khi Dịch chuyển giết", "TeleKillKnife")

AddSection(tCmb, "TỰ BẮN & GIẢM GIẬT")
AddToggle(tCmb, "Tự bắn khi gần tâm", "AutoShoot")
AddSlider(tCmb, "Độ lệch cho phép bắn", "AutoRadius", 5, 120, 5, nil, " px")
AddSlider(tCmb, "Nhịp bắn (0 = giữ liên tục)", "FireInterval", 0, 300, 10, nil, " ms")
AddToggle(tCmb, "Tự bóp cò khi khớp tâm", "Trigger")
AddSlider(tCmb, "Độ trễ bóp cò", "TrigDelay", 0, 300, 10, nil, " ms")
AddToggle(tCmb, "Chống giật súng", "AntiRecoil")
AddSlider(tCmb, "Lực ghìm tâm", "RecoilPull", 1, 15, 1)

-- ---------------- TAB 3: HIỂN THỊ ----------------
local tVis = NewTab("👁️ Hiển thị")
AddSection(tVis, "NHÌN XUYÊN NGƯỜI CHƠI")
AddToggle(tVis, "Bật nhìn xuyên người chơi", "ESP")
AddToggle(tVis, "Khung bao nhân vật", "ESPBox")
AddToggle(tVis, "Tên người chơi", "ESPName")
AddToggle(tVis, "Thanh máu", "ESPHealth")
AddToggle(tVis, "Khoảng cách", "ESPDist")
AddToggle(tVis, "Tô sáng xuyên tường", "ESPChams")
AddToggle(tVis, "Đường kẻ chỉ hướng", "ESPTracer")
AddToggle(tVis, "Hiện cả đồng đội", "ESPTeam")
AddSlider(tVis, "Tầm nhìn tối đa", "ESPMaxDist", 100, 3000, 100, nil, " m")
AddColors(tVis, "Màu hiển thị", "ESPColor", ESP_COLORS)

AddSection(tVis, "BẢN ĐỒ QUÉT & CHỈ SỐ")
AddToggle(tVis, "Bật bản đồ quét (Radar)", "Radar", function(v)
    RadarFrame.Visible = v
    if not v then
        for _, d in ipairs(RadarDots) do
            d.Visible = false
        end
    end
end)
AddSlider(tVis, "Phạm vi quét bản đồ", "RadarRange", 50, 600, 10, nil, " m")
AddToggle(tVis, "Bảng chỉ số khung hình & trễ rời", "ShowHud", function(v)
    HudFrame.Visible = v
end)

AddSection(tVis, "TÂM NGẮM GIỮA MÀN HÌNH")
AddToggle(tVis, "Bật tâm ngắm ảo", "Crosshair", BuildCrosshair)
AddCycle(tVis, "Kiểu tâm ngắm", "CrossStyle", { "Chữ thập", "Chấm tròn", "Chữ T", "Chữ X", "Vòng tròn" }, BuildCrosshair)
AddSlider(tVis, "Khoảng hở tâm", "CrossGap", 0, 24, 1, BuildCrosshair)
AddSlider(tVis, "Kích thước tâm", "CrossSize", 3, 40, 1, BuildCrosshair)
AddSlider(tVis, "Độ dày nét", "CrossThick", 1, 6, 1, BuildCrosshair)
AddColors(tVis, "Màu tâm ngắm", "CrossColor", CROSS_COLORS, BuildCrosshair)

-- ---------------- TAB 4: DI CHUYỂN ----------------
local tMov = NewTab("⚡ Di chuyển")
AddSection(tMov, "TỐC ĐỘ & NHẢY")
AddToggle(tMov, "Tăng tốc chạy", "Speed")
AddCycle(tMov, "Kiểu tăng tốc", "SpeedMethod", { "Dịch chuyển ngắn", "Tốc độ chạy gốc" })
AddSlider(tMov, "Mức tốc độ", "SpeedVal", 16, 220, 2)
AddToggle(tMov, "Tăng lực nhảy", "JumpBoost")
AddSlider(tMov, "Độ cao nhảy", "JumpVal", 50, 250, 5)
AddToggle(tMov, "Nhảy vô hạn trên không", "InfJump")
AddToggle(tMov, "Nhảy liên tục (giữ phím nhảy)", "Bhop")

AddSection(tMov, "BAY & XUYÊN TƯỜNG")
AddToggle(tMov, "Bay tự do", "Fly", function(v)
    if v then
        EnsureFly()
    else
        StopFly()
    end
end)
AddSlider(tMov, "Tốc độ bay", "FlySpeed", 10, 250, 5)
AddToggle(tMov, "Đi xuyên tường", "NoClip", function(v)
    if not v and not S.TeleKillActive then
        RestoreNoClip()
    end
end)
AddToggle(tMov, "Xoay tròn nhân vật", "SpinBot", function(v)
    if IsValidInst(hum) then
        Pcall(function()
            hum.AutoRotate = not v
        end)
    end
end)
AddSlider(tMov, "Tốc độ xoay", "SpinSpeed", 1, 20, 1)

AddSection(tMov, "DỊCH CHUYỂN NHANH")
AddButton(tMov, "Dịch chuyển tới kẻ địch gần nhất", function()
    if not IsValidInst(hrp) then
        return
    end
    local best, bd = nil, math.huge
    for _, p in ipairs(GetPlayersCached()) do
        if IsEnemy(p) and IsValidInst(p.Character) then
            local r = GetRoot(p.Character)
            local h = p.Character:FindFirstChildOfClass("Humanoid")
            if r and (not IsValidInst(h) or h.Health > 0) then
                local d = (r.Position - hrp.Position).Magnitude
                if d < bd then
                    best, bd = r, d
                end
            end
        end
    end
    if best then
        Pcall(function()
            hrp.CFrame = best.CFrame * CFrame.new(0, 0, 3)
        end)
        Notify("Đã dịch chuyển tới địch gần nhất", true)
    else
        Notify("Không tìm thấy mục tiêu", false)
    end
end, Color3.fromRGB(78, 42, 148))

AddButton(tMov, "Dịch chuyển tới vị trí con trỏ", function()
    local mObj = GetMouseObj()
    if not IsValidInst(hrp) or not mObj then
        return
    end
    Pcall(function()
        hrp.CFrame = CFrame.new(mObj.Hit.Position + Vector3.new(0, 4, 0))
    end)
end, Color3.fromRGB(56, 44, 118))

-- ---------------- TAB 5: TỐI ƯU & GIẢM LAG ----------------
local tOpt = NewTab("🚀 Tối ưu")
AddSection(tOpt, "GIẢM LAG SIÊU MẠNH")
AddToggle(tOpt, "Giảm lag tối đa (bảo toàn va chạm map)", "FixLag", function(v)
    ApplyFixLag(v)
end)
AddToggle(tOpt, "Làm sáng toàn bản đồ", "Fullbright", function(v)
    ApplyFullbright(v)
end)
AddButton(tOpt, "Dọn sạch hiệu ứng hạt & giải phóng RAM ngay", function()
    task.spawn(function()
        local ok, list = pcall(function()
            return workspace:GetDescendants()
        end)
        if not ok or not list then
            return
        end
        local stepBatch = isTouchDevice and 200 or 400
        for i = 1, #list do
            if not Alive then
                return
            end
            local o = list[i]
            if IsValidInst(o) and (o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam")
                or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles")) then
                Pcall(function()
                    o.Enabled = false
                end)
            end
            if i % stepBatch == 0 then
                task.wait()
            end
        end
        Pcall(function()
            collectgarbage("step", 160)
        end)
        Notify("Đã dọn hiệu ứng & giải phóng bộ nhớ", true)
    end)
end, Color3.fromRGB(12, 118, 92))

AddSection(tOpt, "MỞ KHÓA KHUNG HÌNH")
AddToggle(tOpt, "Bật giới hạn khung hình (FPS Cap)", "FPSUnlock", function()
    ApplyFPSCap(false)
end)
AddSlider(tOpt, "Giới hạn khung hình tối đa", "FPSCap", 30, 360, 10, function()
    if S.FPSUnlock then
        ApplyFPSCap(false)
    end
end, " FPS")
AddNote(tOpt, "Khi TẮT, script không ép trần FPS của trình thực thi. Khi BẬT, giới hạn tối đa phụ thuộc thiết bị và executor.", 28)

-- ---------------- TAB 6: HỆ THỐNG & AN TOÀN ----------------
local tMsc = NewTab("🛡️ Hệ thống")
AddSection(tMsc, "TIỆN ÍCH & CẤU HÌNH")
AddToggle(tMsc, "Chống treo máy bị ngắt kết nối", "AntiAFK")

local CFG_FILE = "cbv5_vip_vi_config.json"
AddButton(tMsc, "Lưu cấu hình hiện tại", function()
    if not Has(writefile) then
        Notify("Trình thực thi không hỗ trợ lưu file", false)
        return
    end
    local out = {}
    for k in pairs(Setters) do
        if not nosave[k] then
            out[k] = S[k]
        end
    end
    local ok = pcall(function()
        writefile(CFG_FILE, (HttpS and HttpS:JSONEncode(out)) or "{}")
    end)
    Notify(ok and "Đã lưu cấu hình thành công" or "Lưu cấu hình thất bại", ok)
end)

AddButton(tMsc, "Nạp cấu hình đã lưu", function()
    if not Has(readfile) then
        Notify("Trình thực thi không hỗ trợ đọc file", false)
        return
    end
    if Has(isfile) and not isfile(CFG_FILE) then
        Notify("Chưa có file cấu hình nào", false)
        return
    end
    local ok, data = pcall(function()
        return (HttpS and HttpS:JSONDecode(readfile(CFG_FILE))) or nil
    end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if Setters[k] and not nosave[k] and type(v) == type(S[k]) then
                pcall(Setters[k], v)
            end
        end
        Notify("Đã nạp cấu hình", true)
    else
        Notify("Đọc cấu hình thất bại", false)
    end
end)

AddButton(tMsc, "Vào lại máy chủ hiện tại", function()
    if not TeleportS then
        return
    end
    Pcall(function()
        TeleportS:Teleport(game.PlaceId, lp)
    end)
end, Color3.fromRGB(132, 82, 16))

AddSection(tMsc, "BẢO VỆ & KHẨN CẤP")
AddButton(tMsc, "TẮT KHẨN CẤP — Gỡ sạch & khôi phục gốc", function()
    if Unload then
        Unload()
    end
end, Theme.Red)
AddNote(tMsc, "Mọi chức năng mặc định TẮT khi mở. Bấm Tắt khẩn cấp (hoặc Ctrl + Backspace) sẽ gỡ toàn bộ hook, vòng lặp và trả game về nguyên trạng.", 36)

--============================================================
-- 15. NÚT MỞ MENU NỔI (VIP) & PHÍM TẮT
--============================================================
local function ToggleMenu()
    ResetAllInputInteractions()
    Win.Visible = not Win.Visible
end

Track(CloseBtn.MouseButton1Click:Connect(function()
    if Alive then
        ResetAllInputInteractions()
        Win.Visible = false
    end
end))

local Float = New("TextButton", {
    Size = UDim2.fromOffset(50, 50),
    Position = UDim2.new(0, 14, 0.36, 0),
    BackgroundColor3 = Theme.Panel,
    Text = "VIP",
    TextColor3 = Theme.Accent,
    TextSize = 13,
    Font = Enum.Font.GothamBlack,
    BorderSizePixel = 0,
    AutoButtonColor = false,
    ZIndex = 60,
}, Gui)
Round(Float, 25)
local FloatStroke = Stroke(Float, Theme.Accent, 1.8, 0.05)

local floatInner = New("Frame", {
    Size = UDim2.new(1, -6, 1, -6),
    Position = UDim2.fromOffset(3, 3),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ZIndex = 61,
}, Float)
Round(floatInner, 22)
Stroke(floatInner, Theme.Matrix, 1, 0.35)

local floatState = MakeDraggable(Float, Float)
Track(Float.MouseButton1Click:Connect(function()
    if Alive and not floatState.moved then
        ToggleMenu()
    end
end))

Track(UIS.InputBegan:Connect(function(i, gp)
    if gp or not Alive then
        return
    end
    if i.KeyCode == Enum.KeyCode.RightShift or i.KeyCode == Enum.KeyCode.Insert then
        ToggleMenu()
    elseif i.KeyCode == Enum.KeyCode.Backspace and (UIS:IsKeyDown(Enum.KeyCode.RightControl) or UIS:IsKeyDown(Enum.KeyCode.LeftControl)) then
        if Unload then
            Unload()
        end
    end
end))

MakeDraggable(RadarHdr, RadarFrame)

SelectTab("🎯 Ngắm bắn")
UpdateRings()
BuildCrosshair()

--============================================================
-- 16. VÒNG LẶP THỜI GIAN THỰC (RENDERSTEPPED + HEARTBEAT TÁCH BIỆT)
--============================================================
local function AimActive()
    if S.AimMode == "Luôn bật" then
        return true
    end
    if not UIS then
        return false
    end
    if S.AimMode == "Giữ chuột phải" then
        return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
    end
    return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local accX, accY, recoilAcc = 0, 0, 0
local function ApplyAim(d, dt, camRef)
    local cam = camRef or GetCam()
    if not IsValidInst(cam) or not d or not IsValidInst(d.part) then
        return
    end
    local s = Clamp(S.AimStrength / 100, 0.03, 1)
    local alpha = (s >= 0.96) and 1 or (1 - (1 - s) ^ (dt * 60))
    if S.AimMethod == "Chuột" and Has(mousemoverel) then
        local v = cam:WorldToViewportPoint(d.pos)
        if v.Z > 0 then
            local vp = cam.ViewportSize
            local a = math.min(alpha, 0.85)
            accX = accX + (v.X - vp.X / 2) * a
            accY = accY + (v.Y - vp.Y / 2) * a
            local mx = accX >= 0 and math.floor(accX) or math.ceil(accX)
            local my = accY >= 0 and math.floor(accY) or math.ceil(accY)
            accX = accX - mx
            accY = accY - my
            if mx ~= 0 or my ~= 0 then
                pcall(mousemoverel, mx, my)
            end
        end
    else
        local cf = cam.CFrame
        pcall(function()
            local goal = CFrame.lookAt(cf.Position, d.pos)
            cam.CFrame = (alpha >= 1) and goal or cf:Lerp(goal, alpha)
        end)
    end
end

local fpsCount, fpsLast = 0, os.clock()
local trigSeen, trigDelay = nil, 0
local espLast, radarLast, scaleLast = 0, 0, 0
local cyberPhase = 0
local killFlyLastShot = 0
local teleKillLastAttack = 0

local CYBER_PALETTE = {
    Theme.Accent,
    Color3.fromRGB(0, 242, 198),
    Theme.Matrix,
    Color3.fromRGB(82, 152, 255),
    Theme.Accent2,
}

local function SampleCyberColor(t)
    local n = #CYBER_PALETTE
    local scaled = (t % 1) * n
    local idx = math.floor(scaled) + 1
    local frac = scaled - math.floor(scaled)
    local c1 = CYBER_PALETTE[idx] or Theme.Accent
    local c2 = CYBER_PALETTE[(idx % n) + 1] or Theme.Matrix
    return c1:Lerp(c2, frac)
end

local function OnRender(dt)
    if not Alive then
        return
    end
    local now = os.clock()
    local cam = GetCam()
    local snap = BuildStageSnapshot(RenderSnap, now, cam, true)

    local cyberRate = isTouchDevice and 0.09 or 0.16
    cyberPhase = (cyberPhase + dt * cyberRate) % 1
    Pcall(function()
        local cyberCol = SampleCyberColor(cyberPhase)
        WinStroke.Color = cyberCol
        FloatStroke.Color = cyberCol
    end)

    fpsCount = fpsCount + 1
    if now - fpsLast >= 0.45 then
        local fps = math.floor(fpsCount / (now - fpsLast) + 0.5)
        fpsCount, fpsLast = 0, now
        Pcall(function()
            if Stats then
                pingMs = Stats.Network.ServerStatsItem["Data Ping"]:GetValue()
            end
        end)
        local pFloor = math.floor(pingMs)
        local fpsCol = fps >= 50 and Theme.Matrix or fps >= 30 and Theme.Amber or Theme.Red
        Pcall(function()
            StatFPS.Text = "KHUNG: " .. fps
            StatFPS.TextColor3 = fpsCol
            StatPing.Text = "ĐỘ TRỄ: " .. pFloor .. "ms"

            local activeName = nil
            if S.KillFlyActive and IsValidInst(killFlyLockedTarget) then
                activeName = "Bay bắn: " .. killFlyLockedTarget.Name
            elseif S.TeleKillActive and IsValidInst(teleKillLockedTarget) then
                activeName = "Tele: " .. teleKillLockedTarget.Name
            elseif aimData and IsValidInst(aimData.plr) then
                activeName = "Mục tiêu: " .. aimData.plr.Name
            end
            StatTgt.Text = activeName or ""

            if HudFrame.Visible then
                HudFrame.Text = "⚡ KHUNG: " .. fps .. " | TRỄ: " .. pFloor .. "ms"
                HudFrame.TextColor3 = fpsCol
            end
        end)
        if now - scaleLast > 0.5 then
            scaleLast = now
            Pcall(FitScale)
        end
    end

    if not IsValidInst(cam) then
        return
    end

    local alive = IsCharAlive()
    RefreshRayFilter()

    if alive and S.KillFlyActive then
        if killFlyLockedTarget and IsValidInst(killFlyLockedTarget.Character) then
            local tChar = killFlyLockedTarget.Character
            local tHead = GetHead(tChar) or GetRoot(tChar)
            if IsValidInst(tHead) then
                local predHeadPos = PredPos(killFlyLockedTarget, tHead, true) or tHead.Position
                silentCurrentPos = predHeadPos
                silentTarget = {
                    plr = killFlyLockedTarget,
                    part = tHead,
                    char = tChar,
                    pos = predHeadPos,
                }
                pendingCamLookPos = predHeadPos

                local shotIv = math.max(S.FireInterval / 1000, 0.05)
                if now - killFlyLastShot >= shotIv then
                    killFlyLastShot = now
                    PulseAttack()
                end
            end
        else
            silentCurrentPos = nil
            silentTarget = nil
            pendingCamLookPos = nil
        end
    else
        silentCurrentPos = nil
        silentTarget = nil
    end

    if alive and S.TeleKillActive then
        if teleKillLockedTarget and IsValidInst(teleKillLockedTarget.Character) then
            local tChar = teleKillLockedTarget.Character
            local tHead = GetHead(tChar) or GetRoot(tChar)
            if IsValidInst(tHead) then
                pendingCamLookPos = tHead.Position
            end
        else
            pendingCamLookPos = nil
        end
    end

    if (S.KillFlyActive or S.TeleKillActive) and alive and pendingCamLookPos then
        Pcall(function()
            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pendingCamLookPos)
        end)
    end

    aimData = nil
    if alive and (S.Aimbot or S.AutoShoot) and not S.KillFlyActive and not S.TeleKillActive then
        aimData = ComputeTarget(S.AimFOV, S.AimPart, S.Sticky, S.VisibleCheck, snap)
    end
    lockPlr = aimData and aimData.plr or nil

    if alive and S.Silent and hooksOK and not S.KillFlyActive then
        silentTarget = ComputeTarget(S.SilentFOV, S.SilentPart, false, S.VisibleCheck, snap)
        if silentTarget then
            local sp = Clamp(S.SilentSpeed / 100, 0.05, 1)
            local a = (sp >= 0.96) and 1 or (1 - (1 - sp) ^ (dt * 60))
            if not silentCurrentPos or a >= 1 then
                silentCurrentPos = silentTarget.pos
            else
                silentCurrentPos = silentCurrentPos:Lerp(silentTarget.pos, a)
            end
        else
            silentCurrentPos = nil
        end
    elseif not S.KillFlyActive then
        silentTarget = nil
        silentCurrentPos = nil
    end

    if S.Aimbot and aimData and AimActive() and not S.KillFlyActive and not S.TeleKillActive then
        ApplyAim(aimData, dt, cam)
    end

    if S.AntiRecoil and Has(mousemoverel) and (firing or (UIS and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))) then
        recoilAcc = recoilAcc + S.RecoilPull * dt * 60
        local m = math.floor(recoilAcc)
        if m >= 1 then
            recoilAcc = recoilAcc - m
            pcall(mousemoverel, 0, m)
        end
    else
        recoilAcc = 0
    end

    local want = false
    if alive then
        if S.KillFlyActive then
            want = (killFlyLockedTarget ~= nil)
        elseif not S.TeleKillActive then
            if S.AutoShoot and aimData and aimData.sdist <= S.AutoRadius then
                want = true
            end
            if S.Trigger then
                if CrosshairEnemy() then
                    if not trigSeen then
                        trigSeen = now
                        trigDelay = (S.TrigDelay / 1000) * (0.75 + math.random() * 0.5)
                    end
                    if now - trigSeen >= trigDelay then
                        want = true
                    end
                else
                    trigSeen = nil
                end
            else
                trigSeen = nil
            end
        end
    end
    wantFire = want
    UpdateFire(now)

    local espStep = isTouchDevice and 0.045 or 0.025
    local radarStep = isTouchDevice and 0.12 or 0.08
    if now - espLast >= espStep then
        espLast = now
        Pcall(UpdateESP, snap)
    end
    if now - radarLast >= radarStep then
        radarLast = now
        Pcall(UpdateRadar, snap)
    end
end

local lastFB = 0
local function OnHeartbeat(dt)
    if not Alive then
        return
    end
    local now = os.clock()
    local cam = GetCam()
    local snap = BuildStageSnapshot(PhysicsSnap, now, cam, false)
    local players = GetPlayersCached()

    local activeSet = {}
    for _, p in ipairs(players) do
        if IsValidInst(p) then
            activeSet[p] = true
        end
    end
    for k in pairs(Vel) do
        if not activeSet[k] then
            Vel[k] = nil
        end
    end

    if S.Prediction or S.KillFlyActive then
        for _, e in ipairs(snap.entries) do
            local p = e.plr
            local r = e.root
            if IsValidInst(r) then
                local v = Vel[p]
                if v then
                    local dtv = now - v.t
                    if dtv > 0 then
                        local inst = (r.Position - v.pos) / dtv
                        if inst.Magnitude > 140 then
                            inst = Vector3.zero
                        end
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
    elseif next(Vel) then
        Vel = {}
    end

    if S.Fullbright and now - lastFB > 0.5 then
        lastFB = now
        ApplyFullbright(true)
    end

    if not IsValidInst(hum) or not IsValidInst(hrp) then
        killFlyLockedTarget = nil
        teleKillLockedTarget = nil
        return
    end

    if S.KillFlyActive and hum.Health > 0 then
        if not IsTargetValidAlive(killFlyLockedTarget) or (killFlyLockTime > 0 and (now - killFlyLockTime) > 8.0) then
            local prev = killFlyLockedTarget
            killFlyLockedTarget = PickNextEnemyTarget(prev, now, snap.entries)
            killFlyLockTime = now
        end
        if killFlyLockedTarget and IsValidInst(killFlyLockedTarget.Character) then
            local tChar = killFlyLockedTarget.Character
            local tHead = GetHead(tChar) or GetRoot(tChar)
            if IsValidInst(tHead) then
                local predHeadPos = PredPos(killFlyLockedTarget, tHead, true) or tHead.Position
                local skyPos = tHead.Position + Vector3.new(0, S.KillFlyHeight, 0)
                pendingKillFlyPos = skyPos
                pendingKillFlyLookAt = predHeadPos
                Pcall(function()
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    hrp.CFrame = CFrame.lookAt(pendingKillFlyPos, pendingKillFlyLookAt)
                end)
            end
        elseif killFlySavedCFrame then
            pendingKillFlyPos = killFlySavedCFrame.Position + Vector3.new(0, S.KillFlyHeight, 0)
            pendingKillFlyLookAt = pendingKillFlyPos + killFlySavedCFrame.LookVector
            Pcall(function()
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                hrp.CFrame = CFrame.lookAt(pendingKillFlyPos, pendingKillFlyLookAt)
            end)
        end
        return
    else
        killFlyLockedTarget = nil
        killFlyLockTime = 0
        pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
    end

    if S.TeleKillActive and hum.Health > 0 then
        ApplyNoClipStep()
        if not IsTargetValidAlive(teleKillLockedTarget) or (teleKillLockTime > 0 and (now - teleKillLockTime) > 8.0) then
            local prev = teleKillLockedTarget
            teleKillLockedTarget = PickNextEnemyTarget(prev, now, snap.entries)
            teleKillLockTime = now
        end
        if teleKillLockedTarget and IsValidInst(teleKillLockedTarget.Character) then
            local tChar = teleKillLockedTarget.Character
            local tRoot = GetRoot(tChar)
            if IsValidInst(tRoot) then
                local stickCFrame = tRoot.CFrame * CFrame.new(0, 0.3, 2.3)
                pendingTeleKillCFrame = stickCFrame
                pendingTeleKillLookAt = tRoot.Position
                Pcall(function()
                    hrp.AssemblyLinearVelocity = Vector3.zero
                    hrp.AssemblyAngularVelocity = Vector3.zero
                    hrp.CFrame = CFrame.lookAt(pendingTeleKillCFrame.Position, pendingTeleKillLookAt)
                end)
                local atkIv = math.max(S.TeleKillDelay / 1000, 0.04)
                if now - teleKillLastAttack >= atkIv then
                    teleKillLastAttack = now
                    EquipKnifeTool()
                    PulseAttack()
                end
            end
        else
            pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
            Pcall(function()
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
            end)
        end
        return
    else
        teleKillLockedTarget = nil
        teleKillLockTime = 0
        pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
    end

    if S.Speed and S.SpeedMethod == "Tốc độ chạy gốc" then
        if not wsApplied then
            origWalk = hum.WalkSpeed
            wsApplied = true
        end
        Pcall(function()
            hum.WalkSpeed = S.SpeedVal
        end)
    elseif wsApplied then
        Pcall(function()
            hum.WalkSpeed = origWalk or 16
        end)
        wsApplied = false
    end

    if S.JumpBoost then
        if not jpApplied then
            origJump = hum.UseJumpPower and hum.JumpPower or hum.JumpHeight
            jpApplied = true
        end
        Pcall(function()
            if hum.UseJumpPower then
                hum.JumpPower = S.JumpVal
            else
                hum.JumpHeight = S.JumpVal * 0.15
            end
        end)
    elseif jpApplied then
        Pcall(function()
            if hum.UseJumpPower then
                hum.JumpPower = origJump or 50
            else
                hum.JumpHeight = origJump or 7.2
            end
        end)
        jpApplied = false
    end

    if S.Speed and S.SpeedMethod == "Dịch chuyển ngắn" and not S.Fly then
        local md = hum.MoveDirection
        if md.Magnitude > 0.05 then
            Pcall(function()
                hrp.CFrame = hrp.CFrame + md.Unit * math.max(S.SpeedVal - 16, 0) * dt
            end)
        end
    end

    if S.Bhop and UIS and UIS:IsKeyDown(Enum.KeyCode.Space) and hum.FloorMaterial ~= Enum.Material.Air then
        Pcall(function()
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end)
    end

    if S.SpinBot and not S.Fly then
        Pcall(function()
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(S.SpinSpeed * 60) * dt, 0)
        end)
    end

    if S.Fly then
        EnsureFly()
        local bv = hrp:FindFirstChild(Tag("FlyV"))
        local bg = hrp:FindFirstChild(Tag("FlyG"))
        if IsValidInst(bv) and IsValidInst(bg) then
            Pcall(function()
                local activeCam = snap.cam or GetCam()
                if not IsValidInst(activeCam) then
                    return
                end
                local cf = activeCam.CFrame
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
                if UIS and UIS:IsKeyDown(Enum.KeyCode.Space) then
                    vel = vel + Vector3.new(0, S.FlySpeed, 0)
                end
                if UIS and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then
                    vel = vel - Vector3.new(0, S.FlySpeed, 0)
                end
                bv.Velocity = vel
            end)
        end
    end

    if S.NoClip and IsValidInst(char) then
        ApplyNoClipStep()
    elseif ncActive and not S.TeleKillActive then
        RestoreNoClip()
    end
end

local function OnJump()
    if Alive and S.InfJump and IsValidInst(hum) then
        Pcall(function()
            hum:ChangeState(Enum.HumanoidStateType.Jumping)
        end)
    end
end

if UIS then
    Track(UIS.JumpRequest:Connect(OnJump))
end

Track(lp.Idled:Connect(function()
    if not (Alive and S.AntiAFK) or not VU then
        return
    end
    Pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end)
end))

local hardErr = 0
local function Guard(fn)
    return function(dt)
        if not Alive then
            return
        end
        local ok = pcall(fn, dt)
        if not ok then
            hardErr = hardErr + 1
            if hardErr >= 30 and Alive then
                if Unload then
                    Pcall(Unload)
                end
            end
        else
            if hardErr > 0 then
                hardErr = hardErr - 1
            end
        end
    end
end

local RENDER_NAME = Tag("aim")
if RS then
    Pcall(function()
        RS:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, Guard(OnRender))
    end)
    Track(RS.Heartbeat:Connect(Guard(OnHeartbeat)))
end

--============================================================
-- 17. TẮT KHẨN CẤP & DỌN SẠCH TOÀN BỘ
--============================================================
Unload = function()
    if not Alive then
        return
    end
    Alive = false

    ResetAllInputInteractions()
    pcall(SetFire, false)
    RawRelease()
    fireGen = fireGen + 1

    if RS then
        Pcall(function()
            RS:UnbindFromRenderStep(RENDER_NAME)
        end)
    end
    UninstallHooks()

    for _, c in ipairs(Conns) do
        Pcall(function()
            c:Disconnect()
        end)
    end
    Conns = {}

    Pcall(StopFly)
    ClearFlyObjects(lp.Character)
    if IsValidInst(hum) then
        Pcall(function()
            hum.AutoRotate = true
            hum.PlatformStand = false
            if wsApplied then
                hum.WalkSpeed = origWalk or 16
            end
            if jpApplied then
                if hum.UseJumpPower then
                    hum.JumpPower = origJump or 50
                else
                    hum.JumpHeight = origJump or 7.2
                end
            end
        end)
    end
    RestoreNoClip()

    ApplyFPSCap(true)
    S.Fullbright = false
    S.FixLag = false
    Pcall(ApplyFullbright, false)
    Pcall(ApplyFixLag, false)
    Pcall(RestoreLighting)
    Pcall(RestoreTerrain)

    if lagConn then
        Pcall(function()
            lagConn:Disconnect()
        end)
        lagConn = nil
    end
    lagToken = lagToken + 1
    lagGcRunning = false

    for _, pg in pairs(Pages) do
        Pcall(function()
            pg.ScrollingEnabled = true
        end)
    end
    Pcall(DestroyAllESP)
    Pcall(function()
        Gui:Destroy()
    end)

    silentTarget, silentCurrentPos, aimData, lockPlr = nil, nil, nil, nil
    killFlyLockedTarget, teleKillLockedTarget = nil, nil
    killFlyLockTime, teleKillLockTime = 0, 0
    lastExcludedPlr, lastSwitchTime = nil, 0
    pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
    pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
    pendingCamLookPos = nil
    RenderSnap.entries = {}
    RenderSnap.stamp = -1
    PhysicsSnap.entries = {}
    PhysicsSnap.stamp = -1
    Vel = {}
    PlayerList = {}
    if genv.CBV5_Unload == Unload then
        genv.CBV5_Unload = nil
    end
end
genv.CBV5_Unload = Unload

Notify("Cuk-Binzz V5.2 VIP đã sẵn sàng!", true)
