--[[
    Cuk-Binzz FPS Hub V5.3 | VIP PRO MAX (Bản Hoàn Thiện Tiếng Việt)
    - Giao diện 100% Tiếng Việt, phong cách Cyber Hacker + Gamer VIP, tối ưu màn hình cảm ứng
    - An toàn nil / Parent / Health ở mọi điểm truy cập (Camera, Terrain, Character, Humanoid, Tool, PlayerGui)
    - Bộ đệm dữ liệu người chơi dùng chung cho ESP / Radar / Aimbot / Silent Aim / Kill Fly / Tele Kill
    - Kill Fly & Tele Kill: khóa mục tiêu có trễ chống nhảy qua lại, bám mượt, tách nhịp Heartbeat / RenderStepped
    - Giảm lag siêu mạnh: khôi phục đầy đủ Material / CastShadow / Reflectance / CanTouch / CanQuery /
      Transparency / TextureID / RenderFidelity / SpecialMesh.TextureId + ánh sáng / bầu trời / sương mù /
      hậu kỳ / nước, chặn triệt để coroutine quét cũ khi bật tắt liên tục
    - Thông báo dùng Object Pooling (tối đa 4 thẻ cố định), bảng màu dùng UIListLayout ngang
    - Mặc định TẮT toàn bộ khi mới chạy. Tắt khẩn cấp: Ctrl + Backspace
]]

local genv = (type(getgenv) == "function" and getgenv()) or _G
if type(genv.CBV5_Unload) == "function" then pcall(genv.CBV5_Unload) end

-- Bảng gộp hàm (tránh vượt giới hạn 200 biến local của Luau)
local Fn = {}

function Fn.Has(f) return type(f) == "function" end
local TAG = tostring(math.random(100000, 999999))
function Fn.Tag(n) return n .. "_" .. TAG end

function Fn.Pcall(f, ...)
    local ok, a, b = pcall(f, ...)
    if ok then return a, b end
    return nil
end

local clonerefF = Fn.Has(cloneref) and cloneref or function(x) return x end
function Fn.Svc(n)
    local ok, s = pcall(function() return clonerefF(game:GetService(n)) end)
    if ok and s then return s end
    return nil
end

local Players = Fn.Svc("Players")
if not Players then return end
local lp = Players.LocalPlayer
if not lp then return end

local RS        = Fn.Svc("RunService")
local UIS       = Fn.Svc("UserInputService")
local TS        = Fn.Svc("TweenService")
local VU        = Fn.Svc("VirtualUser")
local Lighting  = Fn.Svc("Lighting")
local HttpS     = Fn.Svc("HttpService")
local Stats     = Fn.Svc("Stats")
local CoreGui   = Fn.Svc("CoreGui")
local TeleportS = Fn.Svc("TeleportService")
local VIM       = Fn.Svc("VirtualInputManager")

local isTouchDevice = false
Fn.Pcall(function()
    isTouchDevice = (UIS and UIS.TouchEnabled and not UIS.KeyboardEnabled) or false
end)

--============================================================
-- 0. TIỆN ÍCH AN TOÀN MÔI TRƯỜNG (CAMERA / TERRAIN / NHÂN VẬT)
--============================================================
local Camera = nil
local mouse = Fn.Pcall(function() return lp:GetMouse() end)

function Fn.GetCam()
    local c
    Fn.Pcall(function() c = workspace.CurrentCamera end)
    if c then Camera = c end
    return Camera or c
end

function Fn.GetTerrain()
    local t
    Fn.Pcall(function() t = workspace.Terrain end)
    return t
end

function Fn.SafeParent(o)
    if not o then return nil end
    local p
    Fn.Pcall(function() p = o.Parent end)
    return p
end

function Fn.GetPlayerGui()
    local pg
    Fn.Pcall(function() pg = lp:FindFirstChildOfClass("PlayerGui") end)
    if not pg then
        Fn.Pcall(function() pg = lp:WaitForChild("PlayerGui", 5) end)
    end
    return pg
end

function Fn.Clamp(v, a, b) return math.max(a, math.min(b, v)) end

local Alive = true
local Conns = {}
function Fn.Track(c)
    if c then Conns[#Conns + 1] = c end
    return c
end

-- Khai báo trước các hàm được dùng chéo giữa các phần
-- (gom vao bang Fn)
-- (gom vao bang Fn)
-- (gom vao bang Fn)
-- (gom vao bang Fn)
-- (gom vao bang Fn)
local SetKillFlyBtnVisual, SetTeleKillBtnVisual
local KillFlyBtn, TeleKillBtn, KillFlyDrag, TeleKillDrag

--============================================================
-- 1. TRẠNG THÁI (MẶC ĐỊNH TẮT TOÀN BỘ)
--============================================================
local S = {
    -- Ngắm bắn
    Aimbot = false, AimMode = "Luôn bật", AimMethod = "Camera", AimPart = "Đầu",
    AimFOV = 130, AimStrength = 85, AimMaxDist = 1000, Sticky = true,
    Prediction = false, PredMult = 100,
    TeamCheck = true, VisibleCheck = true, ShowFOV = false,
    -- Ngắm ẩn
    Silent = false, SilentFOV = 150, SilentPart = "Đầu", SilentSpeed = 100, HitChance = 100,
    ShowSilentFOV = false,
    -- Tự bắn & giật
    AutoShoot = false, AutoRadius = 30, FireInterval = 40,
    Trigger = false, TrigDelay = 50,
    AntiRecoil = false, RecoilPull = 3,
    -- Hạ gục tự động
    KillFlyMenu = false, KillFlyActive = false, KillFlyHeight = 85, KillFlySmooth = 70,
    TeleKillMenu = false, TeleKillActive = false, TeleKillDelay = 120, TeleKillKnife = true,
    TeleKillSmooth = 70,
    -- Hiển thị
    ESP = false, ESPBox = true, ESPName = true, ESPHealth = true, ESPDist = true,
    ESPChams = false, ESPTracer = false, ESPTeam = false, ESPMaxDist = 1200, ESPColor = 1,
    Radar = false, RadarRange = 200,
    Crosshair = false, CrossStyle = "Chữ thập", CrossGap = 5, CrossSize = 12, CrossThick = 2, CrossColor = 1,
    ShowHud = false,
    -- Thế giới & giảm lag
    Fullbright = false, FixLag = false,
    FPSUnlock = false, FPSCap = 120,
    -- Di chuyển
    Speed = false, SpeedVal = 45, SpeedMethod = "Dịch chuyển ngắn",
    Fly = false, FlySpeed = 70, NoClip = false, InfJump = false, JumpBoost = false, JumpVal = 80,
    Bhop = false, SpinBot = false, SpinSpeed = 10,
    FollowTarget = false, FollowDist = 6,
    HitboxExpand = false, HitboxSize = 6,
    -- Tiện ích
    AntiAFK = false,
}

local Setters = {}
local nosave = {
    Fly = true, Silent = true, KillFlyActive = true, TeleKillActive = true,
    KillFlyMenu = true, TeleKillMenu = true,
}

--============================================================
-- 2. QUẢN LÝ NHÂN VẬT & KHÔI PHỤC TRẠNG THÁI VẬT LÝ
--============================================================
local char, hrp, hum
local wsApplied, origWalk = false, nil
local jpApplied, origJump, origJumpMode = false, nil, nil
local ncOrig, ncActive = {}, false
local charToken = 0
local hbOrig = {}

function Fn.ClearFlyObjects(c)
    if not c then return end
    Fn.Pcall(function()
        local root = c:FindFirstChild("HumanoidRootPart")
        if root then
            local a = root:FindFirstChild(Fn.Tag("FlyG"))
            if a then a:Destroy() end
            local b = root:FindFirstChild(Fn.Tag("FlyV"))
            if b then b:Destroy() end
        end
        local a2 = c:FindFirstChild(Fn.Tag("FlyG"))
        if a2 then a2:Destroy() end
        local b2 = c:FindFirstChild(Fn.Tag("FlyV"))
        if b2 then b2:Destroy() end
    end)
end

function Fn.RestoreNoClip()
    if not ncActive and next(ncOrig) == nil then return end
    Fn.Pcall(function()
        for p, v in pairs(ncOrig) do
            if p and Fn.SafeParent(p) then p.CanCollide = v end
        end
    end)
    ncOrig = {}
    ncActive = false
end

function Fn.ApplyNoClipStep()
    if not char then return end
    Fn.Pcall(function()
        for _, p in ipairs(char:GetDescendants()) do
            if p:IsA("BasePart") then
                if ncOrig[p] == nil then ncOrig[p] = p.CanCollide end
                if p.CanCollide then p.CanCollide = false end
            end
        end
    end)
    ncActive = true
end

function Fn.RestoreHitbox()
    Fn.Pcall(function()
        for part, d in pairs(hbOrig) do
            if part and Fn.SafeParent(part) then
                part.Size = d.s
                part.Transparency = d.t
                part.CanCollide = d.c
            end
        end
    end)
    hbOrig = {}
end

function Fn.ApplyHitbox()
    if not char then return end
    Fn.Pcall(function()
        local h = char:FindFirstChildOfClass("Humanoid")
        if not h or h.Health <= 0 then return end
        local size = Fn.Clamp(S.HitboxSize, 2, 24)
        for _, n in ipairs({ "HumanoidRootPart", "Head", "UpperTorso", "Torso", "LowerTorso" }) do
            local part = char:FindFirstChild(n)
            if part and part:IsA("BasePart") then
                if not hbOrig[part] then
                    hbOrig[part] = { s = part.Size, t = part.Transparency, c = part.CanCollide }
                end
                part.Size = Vector3.new(size, size, size)
                part.Transparency = 1
                part.CanCollide = false
            end
        end
    end)
end

function Fn.BindChar(c)
    if not c then return end
    charToken = charToken + 1
    local token = charToken
    char = c
    hrp = nil
    hum = nil
    wsApplied, origWalk = false, nil
    jpApplied, origJump, origJumpMode = false, nil, nil
    ncOrig, ncActive = {}, false
    hbOrig = {}
    Fn.ClearFlyObjects(c)

    task.spawn(function()
        local r = Fn.Pcall(function() return c:FindFirstChild("HumanoidRootPart") or c:WaitForChild("HumanoidRootPart", 15) end)
        local h = Fn.Pcall(function() return c:FindFirstChildOfClass("Humanoid") or c:WaitForChild("Humanoid", 15) end)
        if not Alive or token ~= charToken or char ~= c then return end
        hrp = (r and Fn.SafeParent(r)) and r or nil
        hum = (h and Fn.SafeParent(h)) and h or nil
        if S.SpinBot and hum then Fn.Pcall(function() hum.AutoRotate = false end) end
    end)
end

function Fn.UnbindChar()
    charToken = charToken + 1
    Fn.RestoreNoClip()
    Fn.RestoreHitbox()
    char, hrp, hum = nil, nil, nil
    wsApplied, origWalk = false, nil
    jpApplied, origJump, origJumpMode = false, nil, nil
end

if lp.Character then Fn.BindChar(lp.Character) end
Fn.Track(lp.CharacterAdded:Connect(function(c) if Alive then Fn.BindChar(c) end end))
Fn.Track(lp.CharacterRemoving:Connect(function()
    if not Alive then return end
    Fn.ClearFlyObjects(char)
    Fn.UnbindChar()
end))

--============================================================
-- 3. BỘ ĐỆM DỮ LIỆU DÙNG CHUNG (MỘT LẦN MỖI CHU KỲ)
--============================================================

local pingMs = 50
local Vel = {}

local rayParams = RaycastParams.new()
do
    local ok = pcall(function() rayParams.FilterType = Enum.RaycastFilterType.Exclude end)
    if not ok then pcall(function() rayParams.FilterType = Enum.RaycastFilterType.Blacklist end) end
end
rayParams.IgnoreWater = true

local PlayerList, PlayerListT = {}, 0
function Fn.GetPlayersCached()
    local now = os.clock()
    if now - PlayerListT > 0.25 or #PlayerList == 0 then
        local ok, list = pcall(function() return Players:GetPlayers() end)
        if ok and type(list) == "table" then
            PlayerList = list
            PlayerListT = now
        end
    end
    return PlayerList
end

function Fn.GetRoot(c)
    if not c or not Fn.SafeParent(c) then return nil end
    local r = c:FindFirstChild("HumanoidRootPart") or c:FindFirstChild("Torso") or c.PrimaryPart
    if r and Fn.SafeParent(r) then return r end
    return nil
end

function Fn.GetHead(c)
    if not c then return nil end
    local hd = c:FindFirstChild("Head")
    if hd and Fn.SafeParent(hd) then return hd end
    return Fn.GetRoot(c)
end

function Fn.GetTorso(c)
    if not c then return nil end
    local t = c:FindFirstChild("UpperTorso") or c:FindFirstChild("Torso") or c:FindFirstChild("LowerTorso")
    if t and Fn.SafeParent(t) then return t end
    return Fn.GetRoot(c)
end

function Fn.GetHum(c)
    if not c or not Fn.SafeParent(c) then return nil end
    local h = c:FindFirstChildOfClass("Humanoid")
    if h and Fn.SafeParent(h) then return h end
    return nil
end

function Fn.IsEnemy(p)
    if not p or p == lp then return false end
    if S.TeamCheck then
        local a1 = Fn.Pcall(function() return p:GetAttribute("Team") end)
        local a2 = Fn.Pcall(function() return lp:GetAttribute("Team") end)
        if a1 ~= nil and a2 ~= nil then return a1 ~= a2 end
        local t1 = Fn.Pcall(function() return p.Team end)
        local t2 = Fn.Pcall(function() return lp.Team end)
        if t1 and t2 and t1 == t2 then return false end
    end
    return true
end

-- Bộ đệm chung: mỗi chu kỳ chỉ lấy danh sách người chơi + trạng thái 1 lần
local Snap = { t = -1, list = {}, map = setmetatable({}, { __mode = "k" }) }

function Fn.BuildSnapshot(force)
    local now = os.clock()
    if not force and (now - Snap.t) < 0.018 then return Snap end
    Snap.t = now

    local cam = Fn.GetCam()
    local camPos = cam and cam.CFrame.Position or Vector3.zero
    local list = {}
    local map = setmetatable({}, { __mode = "k" })
    local plist = Fn.GetPlayersCached()

    for i = 1, #plist do
        local p = plist[i]
        if p and p ~= lp then
            local c = nil
            Fn.Pcall(function() c = p.Character end)
            local e = { plr = p, char = c, enemy = Fn.IsEnemy(p) }
            if c and Fn.SafeParent(c) then
                local root = Fn.GetRoot(c)
                local h = Fn.GetHum(c)
                e.root = root
                e.head = Fn.GetHead(c)
                e.torso = Fn.GetTorso(c)
                e.hum = h
                e.hp = h and h.Health or 0
                e.maxhp = h and h.MaxHealth or 100
                e.alive = (h == nil) or (h.Health > 0)
                if root then
                    local pos = root.Position
                    e.pos = pos
                    e.dist = (pos - camPos).Magnitude
                end
            end
            list[#list + 1] = e
            map[p] = e
        end
    end
    Snap.list = list
    Snap.map = map
    return Snap
end

function Fn.SnapOf(p)
    if not p then return nil end
    return Snap.map[p]
end

local rayDirty, rayLast = true, 0
function Fn.MarkRayDirty() rayDirty = true end

function Fn.RefreshRayFilter(force)
    local now = os.clock()
    if not force and (not rayDirty or now - rayLast < 0.5) then return end
    rayDirty, rayLast = false, now
    Fn.Pcall(function()
        local list = {}
        local cam = Fn.GetCam()
        if cam then list[#list + 1] = cam end
        if char then list[#list + 1] = char end
        for _, e in ipairs(Snap.list) do
            if e.char and not e.enemy then list[#list + 1] = e.char end
        end
        rayParams.FilterDescendantsInstances = list
    end)
end

local visCache = setmetatable({}, { __mode = "k" })
function Fn.IsVisible(part, c, p)
    local cam = Fn.GetCam()
    if not cam or not part or not Fn.SafeParent(part) then return true end
    local now = os.clock()
    local e = p and visCache[p]
    if e and (now - e.t) < 0.1 and e.part == part then return e.v end
    local v = true
    Fn.Pcall(function()
        local cp = cam.CFrame.Position
        local res = workspace:Raycast(cp, part.Position - cp, rayParams)
        v = (res == nil) or (c ~= nil and res.Instance:IsDescendantOf(c)) or (res.Instance == part)
    end)
    if p then visCache[p] = { t = now, v = v, part = part } end
    return v
end

function Fn.PickPart(c, mode)
    if not c then return nil end
    if mode == "Đầu" then
        return Fn.GetHead(c)
    elseif mode == "Thân" then
        return Fn.GetTorso(c)
    end
    local cam = Fn.GetCam()
    if not cam then return Fn.GetHead(c) end
    local vp = cam.ViewportSize
    local cen = Vector2.new(vp.X / 2, vp.Y / 2)
    local best, bd = nil, math.huge
    for _, n in ipairs({ "Head", "UpperTorso", "Torso", "HumanoidRootPart" }) do
        local pt = c:FindFirstChild(n)
        if pt and Fn.SafeParent(pt) then
            local v = cam:WorldToViewportPoint(pt.Position)
            if v.Z > 0 then
                local d = (Vector2.new(v.X, v.Y) - cen).Magnitude
                if d < bd then bd = d; best = pt end
            end
        end
    end
    return best or Fn.GetHead(c)
end

function Fn.PredPos(p, part, forcePred)
    if not part then return nil end
    if not (S.Prediction or forcePred) then return part.Position end
    local t = Vel[p]
    if not t then return part.Position end
    local mult = S.Prediction and (S.PredMult / 100) or 1
    local lead = Fn.Clamp(pingMs / 1000 * 0.55 + 0.025, 0, 0.4) * mult
    return part.Position + t.vel * lead
end

function Fn.IsTargetValidAlive(p)
    if not p or p == lp then return false end
    if not p.Parent or not Fn.IsEnemy(p) then return false end
    local c
    Fn.Pcall(function() c = p.Character end)
    if not c or not Fn.SafeParent(c) then return false end
    local h = Fn.GetHum(c)
    if h and h.Health <= 0 then return false end
    if not Fn.GetRoot(c) then return false end
    return true
end

local lockPlr, aimData, silentTarget = nil, nil, nil
local silentCurrentPos = nil

function Fn.Eval(p, fov, partMode, checkVis)
    if not Fn.IsEnemy(p) then return nil end
    local c
    Fn.Pcall(function() c = p.Character end)
    if not c or not Fn.SafeParent(c) then return nil end
    local h = Fn.GetHum(c)
    if h and h.Health <= 0 then return nil end
    local part = Fn.PickPart(c, partMode)
    if not part or not Fn.SafeParent(part) then return nil end
    local cam = Fn.GetCam()
    if not cam then return nil end
    local ok, res = pcall(function()
        local pos = part.Position
        local dist = (pos - cam.CFrame.Position).Magnitude
        if dist > S.AimMaxDist then return nil end
        local v = cam:WorldToViewportPoint(pos)
        if v.Z <= 0 then return nil end
        local vp = cam.ViewportSize
        local sd = (Vector2.new(v.X, v.Y) - Vector2.new(vp.X / 2, vp.Y / 2)).Magnitude
        if sd > fov then return nil end
        if checkVis and not Fn.IsVisible(part, c, p) then return nil end
        return { plr = p, part = part, char = c, dist = dist, sdist = sd, pos = Fn.PredPos(p, part, false) or pos }
    end)
    if ok then return res end
    return nil
end

function Fn.ComputeTarget(fov, partMode, sticky, checkVis)
    if sticky and lockPlr and Fn.IsTargetValidAlive(lockPlr) then
        local d = Fn.Eval(lockPlr, fov * 1.35, partMode, checkVis)
        if d then return d end
    end
    local best = nil
    Fn.BuildSnapshot(false)
    for _, e in ipairs(Snap.list) do
        local d = Fn.Eval(e.plr, fov, partMode, checkVis)
        if d and (not best or d.sdist < best.sdist) then best = d end
    end
    return best
end

--============================================================
-- 4. BẮN TỰ ĐỘNG & CHỐNG KẸT CHUỘT
--============================================================
local firing, wantFire, lastClick = false, false, 0
local fireGen = 0

function Fn.RawRelease()
    Fn.Pcall(function()
        if Fn.Has(mouse1release) then mouse1release() end
    end)
end

function Fn.SetFire(on)
    if on == firing then return end
    firing = on
    fireGen = fireGen + 1
    local ok = pcall(function()
        if Fn.Has(mouse1press) and Fn.Has(mouse1release) then
            if on then mouse1press() else mouse1release() end
        elseif VIM then
            local cam = Fn.GetCam()
            if not cam then return end
            local vp = cam.ViewportSize
            VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, on, game, 0)
        elseif VU then
            local cam = Fn.GetCam()
            if not cam then return end
            if on then
                VU:Button1Down(Vector2.new(0, 0), cam.CFrame)
            else
                VU:Button1Up(Vector2.new(0, 0), cam.CFrame)
            end
        end
    end)
    if not ok then
        firing = false
        Fn.RawRelease()
    end
end

function Fn.PulseAttack()
    Fn.Pcall(function()
        if char and Fn.SafeParent(char) then
            local tool = char:FindFirstChildOfClass("Tool")
            if tool and Fn.SafeParent(tool) then tool:Activate() end
        end
        if Fn.Has(mouse1click) then
            mouse1click()
        elseif Fn.Has(mouse1press) and Fn.Has(mouse1release) then
            mouse1press()
            task.defer(mouse1release)
        elseif VIM then
            local cam = Fn.GetCam()
            if cam then
                local vp = cam.ViewportSize
                VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, true, game, 0)
                VIM:SendMouseButtonEvent(vp.X / 2, vp.Y / 2, 0, false, game, 0)
            end
        end
    end)
end

function Fn.UpdateFire(now)
    if wantFire then
        local iv = S.FireInterval / 1000
        if iv <= 0 then
            Fn.SetFire(true)
            Fn.PulseAttack()
        elseif not firing and now - lastClick >= iv then
            lastClick = now
            Fn.SetFire(true)
            Fn.PulseAttack()
            local g = fireGen
            task.delay(0.03, function()
                if Alive and g == fireGen then Fn.SetFire(false) end
            end)
        end
    elseif firing then
        Fn.SetFire(false)
    end
end

function Fn.CrosshairEnemy()
    local cam = Fn.GetCam()
    if not cam then return nil end
    local pl = nil
    Fn.Pcall(function()
        local cf = cam.CFrame
        local res = workspace:Raycast(cf.Position, cf.LookVector * 2000, rayParams)
        if not res then return end
        local m = res.Instance
        for _ = 1, 8 do
            if not m then break end
            if m:IsA("Model") then
                local p = Players:GetPlayerFromCharacter(m)
                if p then
                    if Fn.IsEnemy(p) then
                        local h = Fn.GetHum(m)
                        if not h or h.Health > 0 then pl = p end
                    end
                    return
                end
            end
            m = Fn.SafeParent(m)
        end
    end)
    return pl
end

--============================================================
-- 5. HOOK NGẮM ẨN (SILENT AIM + BAY BẮN KHÓA ĐẦU)
--============================================================
local hooksOK = false
local oldIndex, oldNamecall

function Fn.ShouldRedirect(origin, dir)
    if S.HitChance < 100 and math.random(1, 100) > S.HitChance then return false end
    local cam = Fn.GetCam()
    if not cam then return false end
    local cf = cam.CFrame
    if (origin - cf.Position).Magnitude > 20 then return false end
    if dir.Magnitude < 3 then return false end
    return dir.Unit:Dot(cf.LookVector) > 0.35
end

function Fn.UninstallHooks()
    if not hooksOK then return end
    hooksOK = false
    if oldIndex then
        Fn.Pcall(function() hookmetamethod(game, "__index", oldIndex) end)
        oldIndex = nil
    end
    if oldNamecall then
        Fn.Pcall(function() hookmetamethod(game, "__namecall", oldNamecall) end)
        oldNamecall = nil
    end
end

function Fn.InstallHooks()
    if hooksOK then return true end
    if not (Fn.Has(hookmetamethod) and Fn.Has(getnamecallmethod) and Fn.Has(checkcaller)) then return false end

    local ok = pcall(function()
        local wrap = Fn.Has(newcclosure) and newcclosure or function(f) return f end

        local prevIndex
        prevIndex = hookmetamethod(game, "__index", wrap(function(self, key)
            if Alive and hooksOK and not checkcaller() and (S.Silent or S.KillFlyActive) and self == mouse then
                local aimPos = silentCurrentPos or (silentTarget and silentTarget.pos)
                if aimPos then
                    if key == "Hit" then return CFrame.new(aimPos) end
                    if key == "Target" and silentTarget and silentTarget.part and Fn.SafeParent(silentTarget.part) then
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
                            and (S.KillFlyActive or Fn.ShouldRedirect(origin, dir))
                            and dir.Magnitude > 1e-4 then
                            a[2] = (aimPos - origin).Unit * dir.Magnitude
                            return prevNamecall(self, table.unpack(a, 1, a.n))
                        end
                    elseif method == "FindPartOnRay" or method == "FindPartOnRayWithIgnoreList"
                        or method == "FindPartOnRayWithWhitelist" then
                        local a = table.pack(...)
                        local ray = a[1]
                        if typeof(ray) == "Ray"
                            and (S.KillFlyActive or Fn.ShouldRedirect(ray.Origin, ray.Direction))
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
-- 6. BẢNG MÀU CYBER HACKER + PRO GAMER VIP (100% TIẾNG VIỆT)
--============================================================
local Theme = {
    Bg       = Color3.fromRGB(6, 8, 14),
    Panel    = Color3.fromRGB(11, 14, 24),
    Card     = Color3.fromRGB(17, 21, 34),
    CardHov  = Color3.fromRGB(24, 30, 48),
    Stroke   = Color3.fromRGB(52, 62, 100),
    Text     = Color3.fromRGB(238, 243, 255),
    Dim      = Color3.fromRGB(138, 149, 186),
    Accent   = Color3.fromRGB(0, 240, 255),
    Accent2  = Color3.fromRGB(181, 75, 255),
    Green    = Color3.fromRGB(0, 255, 136),
    Red      = Color3.fromRGB(255, 62, 92),
    Amber    = Color3.fromRGB(255, 196, 40),
    Off      = Color3.fromRGB(38, 44, 66),
}
local TI = TweenInfo.new(0.16, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

function Fn.New(class, props, parent)
    local o = Instance.new(class)
    if props then
        for k, v in pairs(props) do
            pcall(function() o[k] = v end)
        end
    end
    if parent then pcall(function() o.Parent = parent end) end
    return o
end
function Fn.Round(o, r)
    return Fn.New("UICorner", { CornerRadius = UDim.new(0, r) }, o)
end
function Fn.Stroke(o, col, th, tr)
    return Fn.New("UIStroke", {
        Color = col, Thickness = th or 1, Transparency = tr or 0,
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
    }, o)
end
function Fn.Gradient(o, c1, c2, rot)
    return Fn.New("UIGradient", {
        Color = ColorSequence.new(c1, c2), Rotation = rot or 0,
    }, o)
end

function Fn.KillOld()
    local hosts = {}
    local hui = nil
    if Fn.Has(gethui) then hui = Fn.Pcall(function() return gethui() end) end
    if hui then hosts[#hosts + 1] = hui end
    if CoreGui then hosts[#hosts + 1] = CoreGui end
    local pg = Fn.GetPlayerGui()
    if pg then hosts[#hosts + 1] = pg end

    for _, h in ipairs(hosts) do
        for _, n in ipairs({ "CBV4", "CBRadar", "CBV5", "CBV5ESP", "CBV5VIP" }) do
            Fn.Pcall(function()
                local o = h:FindFirstChild(n)
                if o then o:Destroy() end
            end)
        end
    end
end
Fn.KillOld()

local Gui = Fn.New("ScreenGui", {
    Name = Fn.Tag("CBV5VIP"), ResetOnSpawn = false, IgnoreGuiInset = true,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling, DisplayOrder = 999,
}, nil)
if Fn.Has(protectgui) then Fn.Pcall(function() protectgui(Gui) end) end
if syn and syn.protect_gui then Fn.Pcall(function() syn.protect_gui(Gui) end) end
do
    local host = nil
    if Fn.Has(gethui) then host = Fn.Pcall(function() return gethui() end) end
    if not host then host = Fn.GetPlayerGui() end
    if host then Fn.Pcall(function() Gui.Parent = host end) end
    if not Fn.SafeParent(Gui) then Fn.Pcall(function() Gui.Parent = CoreGui end) end
end

--============================================================
-- 7. KÉO THẢ DÙNG CHUNG (1 BỘ XỬ LÝ DUY NHẤT, NHẸ CHO MÁY YẾU)
--============================================================
local activeDragRelease = nil
local sliderUpdate, sliderPage = nil, nil
local dragCtx = { target = nil, sp = nil, sw = nil, moved = false, thr = 7, state = nil }

function Fn.ResetAllInputInteractions()
    dragCtx.target, dragCtx.sp, dragCtx.sw, dragCtx.state = nil, nil, nil, nil
    if activeDragRelease then
        Fn.Pcall(activeDragRelease)
        activeDragRelease = nil
    end
    if sliderPage then
        Fn.Pcall(function() sliderPage.ScrollingEnabled = true end)
    end
    sliderUpdate, sliderPage = nil, nil
end

function Fn.MakeDraggable(handle, target)
    local st = { moved = false }
    local thr = isTouchDevice and 9 or 7
    Fn.Track(handle.InputBegan:Connect(function(i)
        if not Alive then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            st.moved = false
            dragCtx.target = target
            dragCtx.sp = i.Position
            dragCtx.sw = target.Position
            dragCtx.moved = false
            dragCtx.thr = thr
            dragCtx.state = st
            activeDragRelease = function()
                dragCtx.target, dragCtx.state = nil, nil
            end
        end
    end))
    return st
end

Fn.Track(UIS.InputChanged:Connect(function(i)
    if not Alive then return end
    if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
    if sliderUpdate then
        Fn.Pcall(sliderUpdate, i.Position.X)
        return
    end
    if not dragCtx.target then return end
    local d = i.Position - dragCtx.sp
    if d.Magnitude > dragCtx.thr then
        dragCtx.moved = true
        if dragCtx.state then dragCtx.state.moved = true end
    end
    if dragCtx.moved and dragCtx.target and Fn.SafeParent(dragCtx.target) then
        dragCtx.target.Position = UDim2.new(
            dragCtx.sw.X.Scale, dragCtx.sw.X.Offset + d.X,
            dragCtx.sw.Y.Scale, dragCtx.sw.Y.Offset + d.Y
        )
    end
end))

Fn.Track(UIS.InputEnded:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        if sliderPage then Fn.Pcall(function() sliderPage.ScrollingEnabled = true end) end
        sliderUpdate, sliderPage = nil, nil
        dragCtx.target, dragCtx.state = nil, nil
        if activeDragRelease then activeDragRelease = nil end
    end
end))

Fn.Track(UIS.WindowFocusReleased:Connect(function()
    Fn.ResetAllInputInteractions()
end))

--============================================================
-- 8. MÀN HÌNH CHỜ GỌN (TỰ TẮT SAU ~0.9 GIÂY)
--============================================================
local Splash = Fn.New("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(4, 6, 12),
    BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = 500,
}, Gui)
local splashBox = Fn.New("Frame", {
    AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(230, 74), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, ZIndex = 501,
}, Splash)
Fn.Round(splashBox, 12)
Fn.Stroke(splashBox, Theme.Accent, 1.6, 0.2)
local splashTitle = Fn.New("TextLabel", {
    Size = UDim2.new(1, 0, 0, 26), Position = UDim2.fromOffset(0, 12), BackgroundTransparency = 1,
    Text = "CUK-BINZZ  V5.3  VIP", TextColor3 = Theme.Text, TextSize = 15,
    Font = Enum.Font.GothamBlack, ZIndex = 502,
}, splashBox)
Fn.Gradient(splashTitle, Theme.Accent, Theme.Accent2)
local splashTrack = Fn.New("Frame", {
    Size = UDim2.new(1, -36, 0, 4), Position = UDim2.new(0, 18, 1, -26),
    BackgroundColor3 = Theme.Off, BorderSizePixel = 0, ZIndex = 502,
}, splashBox)
Fn.Round(splashTrack, 2)
local splashFill = Fn.New("Frame", {
    Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 503,
}, splashTrack)
Fn.Round(splashFill, 2)
Fn.Gradient(splashFill, Theme.Accent, Theme.Green)
task.spawn(function()
    Fn.Pcall(function()
        if TS then
            TS:Create(splashFill, TweenInfo.new(0.75, Enum.EasingStyle.Quad), { Size = UDim2.fromScale(1, 1) }):Play()
            task.wait(0.8)
            TS:Create(Splash, TweenInfo.new(0.22), { BackgroundTransparency = 1 }):Play()
            task.wait(0.24)
        else
            task.wait(0.6)
        end
    end)
    Fn.Pcall(function() Splash:Destroy() end)
end)

--============================================================
-- 9. THÔNG BÁO NHANH — OBJECT POOLING 4 THẺ CỐ ĐỊNH
--============================================================
local NotifyBox = Fn.New("Frame", {
    Size = UDim2.fromOffset(248, 176), Position = UDim2.new(1, -258, 1, -186),
    BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 90,
}, Gui)
Fn.New("UIListLayout", {
    Padding = UDim.new(0, 6), VerticalAlignment = Enum.VerticalAlignment.Bottom,
    SortOrder = Enum.SortOrder.LayoutOrder,
}, NotifyBox)

local MAX_NOTIFY = 4
local notifyPool, notifyCursor = {}, 0

for i = 1, MAX_NOTIFY do
    local card = Fn.New("Frame", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Theme.Panel,
        BackgroundTransparency = 0.06, BorderSizePixel = 0, ZIndex = 91, Visible = false,
    }, NotifyBox)
    Fn.Round(card, 9)
    local st = Fn.Stroke(card, Theme.Accent, 1.3, 0.15)
    local bar = Fn.New("Frame", {
        Size = UDim2.new(0, 4, 1, -10), Position = UDim2.fromOffset(5, 5),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0, ZIndex = 92,
    }, card)
    Fn.Round(bar, 2)
    local lb = Fn.New("TextLabel", {
        Size = UDim2.new(1, -18, 1, 0), Position = UDim2.fromOffset(14, 0),
        BackgroundTransparency = 1, Text = "", TextColor3 = Theme.Text,
        TextSize = 11, Font = Enum.Font.GothamBold, TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 92,
    }, card)
    notifyPool[i] = { card = card, bar = bar, label = lb, stroke = st, token = 0 }
end

function Fn.Notify(msg, isOn)
    if not Alive then return end
    notifyCursor = (notifyCursor % MAX_NOTIFY) + 1
    local n = notifyPool[notifyCursor]
    if not n then return end

    n.token = n.token + 1
    local myToken = n.token
    local col = (isOn == true) and Theme.Green or ((isOn == false) and Theme.Red or Theme.Accent)

    Fn.Pcall(function()
        n.card.Visible = true
        n.card.BackgroundTransparency = 0.06
        n.card.Position = UDim2.new(0, 8, 0, 0)
        n.label.Text = tostring(msg)
        n.bar.BackgroundColor3 = col
        n.stroke.Color = col
        n.stroke.Transparency = 0.15
        if TS then
            TS:Create(n.card, TI, { Position = UDim2.new(0, 0, 0, 0) }):Play()
        end
    end)

    task.delay(2.0, function()
        if not Alive or n.token ~= myToken then return end
        Fn.Pcall(function()
            if TS then
                local tw = TS:Create(n.card, TweenInfo.new(0.2), { BackgroundTransparency = 1 })
                tw:Play()
                tw.Completed:Wait()
            end
            if n.token == myToken then n.card.Visible = false end
        end)
    end)
end

--============================================================
-- 10. LỚP HIỂN THỊ: VÒNG PHẠM VI / TÂM NGẮM / ĐƯỜNG KẺ
--============================================================
function Fn.MakeRing(col)
    local r = Fn.New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromOffset(240, 240), BackgroundTransparency = 1, BorderSizePixel = 0,
        Visible = false, ZIndex = 3,
    }, Gui)
    Fn.Round(r, 9999)
    Fn.Stroke(r, col, 1.6)
    return r
end
local AimRing = Fn.MakeRing(Color3.fromRGB(0, 240, 255))
local SilentRing = Fn.MakeRing(Color3.fromRGB(190, 95, 255))

function Fn.UpdateRings()
    if AimRing then
        AimRing.Size = UDim2.fromOffset(S.AimFOV * 2, S.AimFOV * 2)
        AimRing.Visible = S.ShowFOV
    end
    if SilentRing then
        SilentRing.Size = UDim2.fromOffset(S.SilentFOV * 2, S.SilentFOV * 2)
        SilentRing.Visible = S.ShowSilentFOV
    end
end

local CrossBox = Fn.New("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 4,
}, Gui)
local crossParts = {}
local CROSS_COLORS = {
    Color3.fromRGB(255, 255, 255), Color3.fromRGB(255, 60, 60), Color3.fromRGB(60, 255, 90),
    Color3.fromRGB(255, 225, 0), Color3.fromRGB(0, 240, 255), Color3.fromRGB(190, 95, 255),
}

function Fn.BuildCrosshair()
    for _, f in ipairs(crossParts) do Fn.Pcall(function() f:Destroy() end) end
    crossParts = {}
    CrossBox.Visible = S.Crosshair
    if not S.Crosshair then return end

    local col = CROSS_COLORS[S.CrossColor] or CROSS_COLORS[1]
    local gap, sz, thk = S.CrossGap, S.CrossSize, S.CrossThick

    local function Line(ox, oy, w, h, rot)
        local f = Fn.New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(w, h),
            Position = UDim2.new(0.5, ox, 0.5, oy), BackgroundColor3 = col,
            BorderSizePixel = 0, Rotation = rot or 0,
        }, CrossBox)
        crossParts[#crossParts + 1] = f
        return f
    end
    local function Dot(size)
        local f = Line(0, 0, size, size, 0)
        Fn.Round(f, 9999)
    end

    local st = S.CrossStyle
    local d = gap + sz / 2
    if st == "Chữ thập" then
        Line(0, -d, thk, sz); Line(0, d, thk, sz); Line(-d, 0, sz, thk); Line(d, 0, sz, thk)
    elseif st == "Chấm tròn" then
        Dot(thk * 3)
    elseif st == "Chữ T" then
        Line(0, d, thk, sz); Line(-d, 0, sz, thk); Line(d, 0, sz, thk)
    elseif st == "Chữ X" then
        local off = d * 0.7071
        for _, sx in ipairs({ -1, 1 }) do
            for _, sy in ipairs({ -1, 1 }) do
                Line(sx * off, sy * off, thk, sz, (sx * sy < 0) and 45 or -45)
            end
        end
    elseif st == "Vòng tròn" then
        local dia = (gap + sz) * 2
        local ring = Fn.New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(dia, dia),
            Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, BorderSizePixel = 0,
        }, CrossBox)
        Fn.Round(ring, 9999)
        Fn.Stroke(ring, col, thk)
        crossParts[#crossParts + 1] = ring
        Dot(thk * 2)
    end
end

local TracerLayer = Fn.New("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2,
}, Gui)

--============================================================
-- 11. BẢNG CHỈ SỐ KHUNG HÌNH & ĐỘ TRỄ (KÉO THẢ ĐƯỢC)
--============================================================
local HudFrame = Fn.New("TextButton", {
    Size = UDim2.fromOffset(168, 28), Position = UDim2.new(0.5, -84, 0, 8),
    BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.08, BorderSizePixel = 0,
    Text = "KHUNG: -- | TRỄ: --", TextColor3 = Theme.Green,
    TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false, Visible = false, ZIndex = 65,
}, Gui)
Fn.Round(HudFrame, 9)
Fn.Stroke(HudFrame, Theme.Accent, 1.4, 0.1)
Fn.MakeDraggable(HudFrame, HudFrame)

--============================================================
-- 12. BẢN ĐỒ QUÉT (RADAR)
--============================================================
local RADAR_R = 68
local RadarFrame = Fn.New("Frame", {
    Size = UDim2.fromOffset(RADAR_R * 2 + 12, RADAR_R * 2 + 26),
    Position = UDim2.new(1, -(RADAR_R * 2 + 22), 0, 56),
    BackgroundColor3 = Theme.Bg, BackgroundTransparency = 0.08, BorderSizePixel = 0, Visible = false, ZIndex = 5,
}, Gui)
Fn.Round(RadarFrame, 10)
Fn.Stroke(RadarFrame, Theme.Accent, 1.3)

local RadarHdr = Fn.New("TextButton", {
    Size = UDim2.new(1, 0, 0, 18), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0, AutoButtonColor = false,
    Text = "  BẢN ĐỒ QUÉT", TextColor3 = Theme.Accent, TextSize = 10, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Left,
}, RadarFrame)
Fn.Round(RadarHdr, 10)

local RadarCircle = Fn.New("Frame", {
    Size = UDim2.fromOffset(RADAR_R * 2, RADAR_R * 2), Position = UDim2.fromOffset(6, 20),
    BackgroundColor3 = Color3.fromRGB(6, 9, 20), BorderSizePixel = 0,
}, RadarFrame)
Fn.Round(RadarCircle, 9999)
Fn.Stroke(RadarCircle, Color3.fromRGB(0, 90, 170), 1)
Fn.New("Frame", {
    Size = UDim2.new(1, 0, 0, 1), Position = UDim2.fromScale(0, 0.5),
    BackgroundColor3 = Color3.fromRGB(0, 60, 120), BorderSizePixel = 0,
}, RadarCircle)
Fn.New("Frame", {
    Size = UDim2.new(0, 1, 1, 0), Position = UDim2.fromScale(0.5, 0),
    BackgroundColor3 = Color3.fromRGB(0, 60, 120), BorderSizePixel = 0,
}, RadarCircle)
Fn.Round(Fn.New("Frame", {
    Size = UDim2.fromOffset(7, 7), AnchorPoint = Vector2.new(0.5, 0.5),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(0, 255, 136),
    BorderSizePixel = 0, ZIndex = 3,
}, RadarCircle), 9999)
Fn.New("Frame", {
    Size = UDim2.fromOffset(2, 11), AnchorPoint = Vector2.new(0.5, 1),
    Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = Color3.fromRGB(0, 255, 150),
    BorderSizePixel = 0, ZIndex = 3,
}, RadarCircle)

local RadarDots = {}
function Fn.GetDot(i)
    local d = RadarDots[i]
    if d then return d end
    d = Fn.New("Frame", {
        Size = UDim2.fromOffset(6, 6), AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = Color3.fromRGB(255, 65, 65), BorderSizePixel = 0, Visible = false, ZIndex = 2,
    }, RadarCircle)
    Fn.Round(d, 9999)
    RadarDots[i] = d
    return d
end

function Fn.UpdateRadar()
    if not S.Radar or not hrp or not Fn.SafeParent(hrp) then
        for _, d in ipairs(RadarDots) do d.Visible = false end
        return
    end
    local cam = Fn.GetCam()
    if not cam then return end
    local cf = cam.CFrame
    local fwd = Vector3.new(cf.LookVector.X, 0, cf.LookVector.Z)
    if fwd.Magnitude < 0.01 then fwd = Vector3.new(cf.UpVector.X, 0, cf.UpVector.Z) end
    if fwd.Magnitude < 0.01 then return end
    fwd = fwd.Unit
    local right = Vector3.new(-fwd.Z, 0, fwd.X)
    local scale = RADAR_R / math.max(S.RadarRange, 1)
    local origin = hrp.Position
    local n = 0

    Fn.BuildSnapshot(false)
    for _, e in ipairs(Snap.list) do
        if e.root and e.alive and (e.enemy or S.ESPTeam) then
            local diff = e.root.Position - origin
            if Vector3.new(diff.X, 0, diff.Z).Magnitude <= S.RadarRange then
                n = n + 1
                local dot = Fn.GetDot(n)
                local px = diff:Dot(right) * scale
                local py = -diff:Dot(fwd) * scale
                local m = math.sqrt(px * px + py * py)
                if m > RADAR_R - 4 then
                    px = px / m * (RADAR_R - 4)
                    py = py / m * (RADAR_R - 4)
                end
                dot.Position = UDim2.new(0.5, px, 0.5, py)
                dot.BackgroundColor3 = e.enemy and Color3.fromRGB(255, 65, 65) or Color3.fromRGB(0, 255, 136)
                dot.Visible = true
            end
        end
    end
    for i = n + 1, #RadarDots do RadarDots[i].Visible = false end
end

Fn.MakeDraggable(RadarHdr, RadarFrame)

--============================================================
-- 13. NHÌN XUYÊN NGƯỜI CHƠI (ESP 2D + HIGHLIGHT ỔN ĐỊNH)
--============================================================
local ESPBoxLayer = Fn.New("Frame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 2,
}, Gui)
local ESPObjs = {}
local ESP_COLORS = {
    Color3.fromRGB(255, 65, 65), Color3.fromRGB(255, 175, 0), Color3.fromRGB(70, 255, 125),
    Color3.fromRGB(0, 240, 255), Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 95, 255),
}
local TEAM_COLOR = Color3.fromRGB(70, 255, 125)

function Fn.BuildESP(p)
    local o = {}
    o.box = Fn.New("Frame", {
        BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, ZIndex = 2,
    }, ESPBoxLayer)
    o.boxStroke = Fn.Stroke(o.box, Color3.new(1, 0, 0), 1.5)

    o.name = Fn.New("TextLabel", {
        Size = UDim2.new(1, 120, 0, 14), Position = UDim2.new(0.5, 0, 0, -15),
        AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1,
        Text = p.Name, TextColor3 = Color3.new(1, 1, 1), TextStrokeTransparency = 0.25,
        TextSize = 11, Font = Enum.Font.GothamBold, Visible = false, ZIndex = 3,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, o.box)

    o.hpBg = Fn.New("Frame", {
        Size = UDim2.new(0, 3, 1, 0), Position = UDim2.new(0, -6, 0, 0),
        BackgroundColor3 = Color3.fromRGB(20, 20, 25), BorderSizePixel = 0, Visible = false, ZIndex = 3,
    }, o.box)
    o.hpFill = Fn.New("Frame", {
        AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 1),
        BackgroundColor3 = Color3.fromRGB(0, 230, 80), BorderSizePixel = 0, ZIndex = 4,
    }, o.hpBg)

    o.dist = Fn.New("TextLabel", {
        Size = UDim2.new(1, 120, 0, 13), Position = UDim2.new(0.5, 0, 1, 2),
        AnchorPoint = Vector2.new(0.5, 0), BackgroundTransparency = 1,
        Text = "", TextColor3 = Color3.fromRGB(255, 230, 100), TextStrokeTransparency = 0.25,
        TextSize = 10, Font = Enum.Font.GothamBold, Visible = false, ZIndex = 3,
    }, o.box)

    o.hl = Fn.New("Highlight", {
        Enabled = false, FillTransparency = 0.55, OutlineTransparency = 0,
        DepthMode = Enum.HighlightDepthMode.AlwaysOnTop,
    }, Gui)

    o.tr = Fn.New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5), BorderSizePixel = 0, BackgroundColor3 = Color3.new(1, 0, 0),
        Visible = false, Size = UDim2.fromOffset(0, 1), ZIndex = 2,
    }, TracerLayer)

    ESPObjs[p] = o
    return o
end

function Fn.HideESP(o)
    if not o then return end
    Fn.Pcall(function() o.box.Visible = false end)
    Fn.Pcall(function() o.hl.Enabled = false end)
    Fn.Pcall(function() o.tr.Visible = false end)
end

function Fn.DestroyESP(p)
    local o = ESPObjs[p]
    if not o then return end
    ESPObjs[p] = nil
    Fn.Pcall(function() if o.box then o.box:Destroy() end end)
    Fn.Pcall(function() if o.hl then o.hl:Destroy() end end)
    Fn.Pcall(function() if o.tr then o.tr:Destroy() end end)
end

function Fn.DestroyAllESP()
    for p in pairs(ESPObjs) do Fn.DestroyESP(p) end
    ESPObjs = {}
end

Fn.Track(Players.PlayerRemoving:Connect(function(p)
    if not Alive then return end
    Fn.DestroyESP(p)
    Vel[p] = nil
    visCache[p] = nil
    Fn.MarkRayDirty()
end))
Fn.Track(Players.PlayerAdded:Connect(function()
    if Alive then Fn.MarkRayDirty() end
end))

function Fn.UpdateESP()
    if not S.ESP then
        for _, o in pairs(ESPObjs) do Fn.HideESP(o) end
        return
    end
    local cam = Fn.GetCam()
    if not cam then return end
    local vp = cam.ViewportSize
    local cen = Vector2.new(vp.X / 2, vp.Y / 2)
    local baseCol = ESP_COLORS[S.ESPColor] or ESP_COLORS[1]

    Fn.BuildSnapshot(false)

    for _, e in ipairs(Snap.list) do
        local p = e.plr
        local o = ESPObjs[p]
        local show = e.root ~= nil and e.alive and (e.enemy or S.ESPTeam) and (e.dist or 0) <= S.ESPMaxDist

        if show then
            if not o then o = Fn.BuildESP(p) end
            local col = e.enemy and baseCol or TEAM_COLOR

            if S.ESPChams and e.char then
                if o.hl.Adornee ~= e.char then o.hl.Adornee = e.char end
                o.hl.FillColor = col
                o.hl.OutlineColor = col
                o.hl.Enabled = true
            else
                if o.hl.Enabled then o.hl.Enabled = false end
            end

            local topV, onTop = cam:WorldToViewportPoint(e.root.Position + Vector3.new(0, 3.2, 0))
            local botV, onBot = cam:WorldToViewportPoint(e.root.Position - Vector3.new(0, 3.2, 0))
            local cenV = cam:WorldToViewportPoint(e.root.Position)

            local onScreen = cenV.Z > 0 and botV.Y > -60 and topV.Y < vp.Y + 60
                and cenV.X > -80 and cenV.X < vp.X + 80

            if onScreen then
                local boxH = math.max(math.abs(botV.Y - topV.Y), 14)
                local boxW = math.max(boxH * 0.58, 10)
                o.box.Position = UDim2.fromOffset(cenV.X - boxW / 2, topV.Y)
                o.box.Size = UDim2.fromOffset(boxW, boxH)
                o.box.Visible = true
                o.boxStroke.Transparency = S.ESPBox and 0 or 1
                o.boxStroke.Color = col

                o.name.Visible = S.ESPName
                if S.ESPName then o.name.Text = p.Name end
                o.dist.Visible = S.ESPDist
                if S.ESPDist then o.dist.Text = math.floor(e.dist or 0) .. "m" end

                o.hpBg.Visible = S.ESPHealth and e.hum ~= nil
                if e.hum and e.hum.MaxHealth > 0 then
                    local pct = Fn.Clamp(e.hp / e.hum.MaxHealth, 0, 1)
                    o.hpFill.Size = UDim2.fromScale(1, pct)
                    o.hpFill.BackgroundColor3 = pct > 0.6 and Color3.fromRGB(0, 230, 80)
                        or (pct > 0.3 and Color3.fromRGB(255, 185, 0) or Color3.fromRGB(255, 45, 45))
                end

                if S.ESPTracer then
                    local a = Vector2.new(cen.X, vp.Y)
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
        elseif o then
            Fn.HideESP(o)
        end
    end

    -- Dọn ESP của người đã rời / đổi nhân vật (tránh rò rỉ)
    for p, o in pairs(ESPObjs) do
        if not p.Parent or not Snap.map[p] then
            Fn.DestroyESP(p)
        else
            local e = Snap.map[p]
            if e and not e.char and o.box.Visible then Fn.HideESP(o) end
        end
    end
end

--============================================================
-- 14. BAY TỰ DO / VẬT LÝ NHÂN VẬT
--============================================================
function Fn.EnsureFly()
    if not hrp or not Fn.SafeParent(hrp) or not hum then return end
    Fn.Pcall(function()
        if not hrp:FindFirstChild(Fn.Tag("FlyG")) then
            Fn.New("BodyGyro", {
                Name = Fn.Tag("FlyG"), MaxTorque = Vector3.new(9e9, 9e9, 9e9), D = 100, P = 3000,
            }, hrp)
        end
        if not hrp:FindFirstChild(Fn.Tag("FlyV")) then
            Fn.New("BodyVelocity", {
                Name = Fn.Tag("FlyV"), MaxForce = Vector3.new(9e9, 9e9, 9e9), Velocity = Vector3.zero, P = 3000,
            }, hrp)
        end
        hum.PlatformStand = true
    end)
end

function Fn.StopFly()
    if hrp and Fn.SafeParent(hrp) then
        Fn.Pcall(function()
            local a = hrp:FindFirstChild(Fn.Tag("FlyG"))
            if a then a:Destroy() end
            local b = hrp:FindFirstChild(Fn.Tag("FlyV"))
            if b then b:Destroy() end
        end)
    end
    if hum and Fn.SafeParent(hum) then Fn.Pcall(function() hum.PlatformStand = false end) end
end

--============================================================
-- 15. LÀM SÁNG BẢN ĐỒ / GIẢM LAG SIÊU MẠNH / KHÓA FPS
--============================================================
local LightSnap, TerrainSnap, QualitySnap, SkyHidden = nil, nil, nil, nil
local fpsCapApplied = false

function Fn.SnapLighting()
    if LightSnap or not Lighting then return end
    Fn.Pcall(function()
        LightSnap = {
            Brightness = Lighting.Brightness, ClockTime = Lighting.ClockTime, FogEnd = Lighting.FogEnd,
            GlobalShadows = Lighting.GlobalShadows, Ambient = Lighting.Ambient,
            OutdoorAmbient = Lighting.OutdoorAmbient, FogStart = Lighting.FogStart,
            ShadowSoftness = Lighting.ShadowSoftness, EnvironmentDiffuseScale = Lighting.EnvironmentDiffuseScale,
            EnvironmentSpecularScale = Lighting.EnvironmentSpecularScale,
        }
    end)
    local t = Fn.GetTerrain()
    if t then
        Fn.Pcall(function()
            TerrainSnap = {
                WaterWaveSize = t.WaterWaveSize, WaterWaveSpeed = t.WaterWaveSpeed,
                WaterReflectance = t.WaterReflectance, WaterTransparency = t.WaterTransparency,
                Decoration = t.Decoration,
            }
        end)
    end
end

function Fn.RestoreLighting()
    if not LightSnap or not Lighting then LightSnap = nil; return end
    Fn.Pcall(function()
        for k, v in pairs(LightSnap) do Lighting[k] = v end
    end)
    LightSnap = nil
end

function Fn.RestoreTerrain()
    if not TerrainSnap then return end
    local t = Fn.GetTerrain()
    if t then Fn.Pcall(function() for k, v in pairs(TerrainSnap) do t[k] = v end end) end
    TerrainSnap = nil
end

function Fn.ApplyFullbright(on)
    if not Lighting then return end
    if on then
        Fn.SnapLighting()
        Fn.Pcall(function()
            Lighting.Brightness = 2
            Lighting.ClockTime = 14
            Lighting.FogEnd = 1e6
            Lighting.GlobalShadows = false
            Lighting.Ambient = Color3.fromRGB(178, 178, 178)
            Lighting.OutdoorAmbient = Color3.fromRGB(178, 178, 178)
        end)
    else
        if not S.FixLag then Fn.RestoreLighting() end
    end
end

-- Lưu / khôi phục ĐẦY ĐỦ thuộc tính đối tượng bị tối ưu
local lagOrig = setmetatable({}, { __mode = "k" })
local lagFx = {}
local lagAtm = nil
local lagClouds = nil
local lagConn = nil
local lagToken = 0
local lagGcRunning = false
local lagScanning = false

function Fn.IsCharacterDescendant(o)
    if char and Fn.SafeParent(char) and o:IsDescendantOf(char) then return true end
    local p = Fn.SafeParent(o)
    local guard = 0
    while p and p ~= workspace and guard < 40 do
        guard = guard + 1
        if p:IsA("Model") then
            local pl = nil
            Fn.Pcall(function() pl = Players:GetPlayerFromCharacter(p) end)
            if pl then return true end
        end
        p = Fn.SafeParent(p)
    end
    return false
end

function Fn.IsDecorativeObject(o)
    local ok, res = pcall(function()
        local n = o.Name:lower()
        if n:find("tree") or n:find("leaf") or n:find("leaves") or n:find("bush") or n:find("grass")
            or n:find("plant") or n:find("flower") or n:find("foliage") or n:find("debris")
            or n:find("rock") or n:find("prop") or n:find("decor") or n:find("detail")
            or n:find("trash") or n:find("pebble") or n:find("weed") or n:find("vine") then
            return true
        end
        local p = Fn.SafeParent(o)
        if p and (p:IsA("Folder") or (p:IsA("Model"))) then
            local pn = p.Name:lower()
            if pn:find("foliage") or pn:find("decor") or pn:find("props") or pn:find("trees")
                or pn:find("grass") or pn:find("nature") or pn:find("detail") or pn:find("particles") then
                return true
            end
        end
        return false
    end)
    return ok and res or false
end

function Fn.LagApply(o)
    Fn.Pcall(function()
        if not o or not Fn.SafeParent(o) then return end

        if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam")
            or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
            if lagOrig[o] == nil then lagOrig[o] = { t = "en", v = o.Enabled } end
            o.Enabled = false

        elseif o:IsA("Decal") or o:IsA("Texture") then
            if lagOrig[o] == nil then lagOrig[o] = { t = "tr", v = o.Transparency } end
            o.Transparency = 1

        elseif o:IsA("SurfaceGui") or o:IsA("BillboardGui") then
            if not Fn.IsCharacterDescendant(o) then
                if lagOrig[o] == nil then lagOrig[o] = { t = "en", v = o.Enabled } end
                o.Enabled = false
            end

        elseif o:IsA("PointLight") or o:IsA("SurfaceLight") or o:IsA("SpotLight") then
            if lagOrig[o] == nil then lagOrig[o] = { t = "light", v = o.Enabled, s = o.Shadows } end
            o.Enabled = false
            o.Shadows = false

        elseif o:IsA("SpecialMesh") then
            if not Fn.IsCharacterDescendant(o) and o.TextureId ~= "" then
                if lagOrig[o] == nil then lagOrig[o] = { t = "sm", tx = o.TextureId } end
                o.TextureId = ""
            end

        elseif o:IsA("BasePart") and not o:IsA("Terrain") and not Fn.IsCharacterDescendant(o) then
            local isMesh = o:IsA("MeshPart")
            local isDecor = Fn.IsDecorativeObject(o)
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
                pcall(function() o.RenderFidelity = Enum.RenderFidelity.Performance end)
            end
            if isDecor then
                o.CanTouch = false
                o.CanQuery = false
                if not o.CanCollide and o.Transparency < 1 then
                    o.Transparency = 1
                end
            elseif not o.CanCollide then
                o.CanTouch = false
            end
        end
    end)
end

function Fn.RestoreLagObjects()
    for o, d in pairs(lagOrig) do
        if typeof(o) == "Instance" and Fn.SafeParent(o) then
            Fn.Pcall(function()
                if d.t == "en" then
                    o.Enabled = d.v
                elseif d.t == "tr" then
                    o.Transparency = d.v
                elseif d.t == "sm" then
                    o.TextureId = d.tx
                elseif d.t == "light" then
                    o.Enabled = d.v
                    if d.s ~= nil then o.Shadows = d.s end
                elseif d.t == "pt" then
                    o.Material = d.m
                    o.CastShadow = d.s
                    o.Reflectance = d.ref
                    o.CanTouch = d.ct
                    o.CanQuery = d.cq
                    o.Transparency = d.tr
                    if o:IsA("MeshPart") then
                        if d.tx ~= nil then o.TextureID = d.tx end
                        if d.rf ~= nil then pcall(function() o.RenderFidelity = d.rf end) end
                    end
                end
            end)
        end
    end
    lagOrig = setmetatable({}, { __mode = "k" })

    for fx, v in pairs(lagFx) do
        if typeof(fx) == "Instance" and Fn.SafeParent(fx) then
            Fn.Pcall(function() fx.Enabled = v end)
        end
    end
    lagFx = {}

    if lagAtm and lagAtm.obj and Fn.SafeParent(lagAtm.obj) then
        Fn.Pcall(function()
            lagAtm.obj.Density = lagAtm.d
            lagAtm.obj.Haze = lagAtm.h
            lagAtm.obj.Glare = lagAtm.g
        end)
    end
    lagAtm = nil

    if lagClouds and lagClouds.obj and Fn.SafeParent(lagClouds.obj) then
        Fn.Pcall(function()
            lagClouds.obj.Enabled = lagClouds.en
        end)
    end
    lagClouds = nil

    if SkyHidden and Fn.SafeParent(SkyHidden) == nil and Lighting then
        Fn.Pcall(function() SkyHidden.Parent = Lighting end)
    end
    SkyHidden = nil
end

function Fn.ApplyFixLag(on)
    lagToken = lagToken + 1
    local token = lagToken

    if on then
        Fn.SnapLighting()
        if QualitySnap == nil and Fn.Has(settings) then
            QualitySnap = Fn.Pcall(function() return settings().Rendering.QualityLevel end)
        end
        Fn.Pcall(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Level01 end)
        Fn.Pcall(function()
            Lighting.GlobalShadows = false
            Lighting.FogEnd = 1e6
            Lighting.FogStart = 1e6
            Lighting.ShadowSoftness = 0
            Lighting.EnvironmentDiffuseScale = 0
            Lighting.EnvironmentSpecularScale = 0
        end)
        Fn.Pcall(function()
            local atm = Lighting:FindFirstChildOfClass("Atmosphere")
            if atm and not lagAtm then
                lagAtm = { obj = atm, d = atm.Density, h = atm.Haze, g = atm.Glare }
                atm.Density = 0; atm.Haze = 0; atm.Glare = 0
            end
            local sky = Lighting:FindFirstChildOfClass("Sky")
            if sky and not SkyHidden then
                SkyHidden = sky
                sky.Parent = nil
            end
            for _, fx in ipairs(Lighting:GetChildren()) do
                if fx:IsA("PostEffect") or fx:IsA("BlurEffect") or fx:IsA("ColorCorrectionEffect")
                    or fx:IsA("SunRaysEffect") or fx:IsA("DepthOfFieldEffect") or fx:IsA("BloomEffect") then
                    if lagFx[fx] == nil then lagFx[fx] = fx.Enabled end
                    fx.Enabled = false
                end
            end
        end)
        Fn.Pcall(function()
            local t = Fn.GetTerrain()
            if not t then return end
            t.WaterWaveSize = 0; t.WaterWaveSpeed = 0; t.WaterReflectance = 0; t.WaterTransparency = 1
            t.Decoration = false
            local cl = t:FindFirstChildOfClass("Clouds")
            if cl and not lagClouds then
                lagClouds = { obj = cl, en = cl.Enabled }
                cl.Enabled = false
            end
        end)

        if lagConn then lagConn:Disconnect(); lagConn = nil end
        lagConn = workspace.DescendantAdded:Connect(function(o)
            if Alive and S.FixLag and token == lagToken then Fn.LagApply(o) end
        end)

        if lagScanning then
            -- đã có coroutine quét cũ: token mới sẽ tự làm nó dừng
            lagScanning = false
        end
        lagScanning = true
        task.spawn(function()
            local ok, list = pcall(function() return workspace:GetDescendants() end)
            if ok and list then
                local batchSize = isTouchDevice and 180 or 320
                for i = 1, #list do
                    if token ~= lagToken or not Alive or not S.FixLag then
                        lagScanning = false
                        return
                    end
                    Fn.LagApply(list[i])
                    if i % batchSize == 0 then task.wait() end
                end
            end
            if token == lagToken and Alive and S.FixLag then
                Fn.Pcall(function() collectgarbage("collect") end)
            end
            lagScanning = false
        end)

        if not lagGcRunning then
            lagGcRunning = true
            task.spawn(function()
                while Alive and S.FixLag and token == lagToken do
                    task.wait(15)
                    if Alive and S.FixLag and token == lagToken then
                        Fn.Pcall(function() collectgarbage("step", 200) end)
                    end
                end
                lagGcRunning = false
            end)
        end
    else
        if lagConn then lagConn:Disconnect(); lagConn = nil end
        Fn.RestoreLagObjects()
        if QualitySnap ~= nil then
            local q = QualitySnap
            Fn.Pcall(function() settings().Rendering.QualityLevel = q end)
            QualitySnap = nil
        end
        if LightSnap and not S.Fullbright then Fn.RestoreLighting() end
        if TerrainSnap then Fn.RestoreTerrain() end
    end
end

function Fn.ApplyFPSCap(forceRestore)
    if not Fn.Has(setfpscap) then return end
    if forceRestore or not S.FPSUnlock then
        if fpsCapApplied then
            Fn.Pcall(function() setfpscap(60) end)
            fpsCapApplied = false
        end
        return
    end
    local cap = Fn.Clamp(tonumber(S.FPSCap) or 120, 30, 360)
    Fn.Pcall(function() setfpscap(cap) end)
    fpsCapApplied = true
end

--============================================================
-- 16. NÚT NỔI THAO TÁC NHANH (KÉO THẢ ĐƯỢC, CẢM ỨNG + CHUỘT)
--============================================================
function Fn.MakeFloatingActionBtn(labelText, initPos)
    local btn = Fn.New("TextButton", {
        Size = UDim2.fromOffset(142, 38), Position = initPos,
        BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.04, BorderSizePixel = 0,
        Text = "    " .. labelText .. ": TẮT", TextColor3 = Theme.Text,
        TextSize = 11, Font = Enum.Font.GothamBold, AutoButtonColor = false,
        Visible = false, ZIndex = 70,
    }, Gui)
    Fn.Round(btn, 11)
    local st = Fn.Stroke(btn, Theme.Stroke, 1.6)
    local dot = Fn.New("Frame", {
        Size = UDim2.fromOffset(7, 7), Position = UDim2.new(0, 8, 0.5, -3.5),
        BackgroundColor3 = Theme.Red, BorderSizePixel = 0, ZIndex = 71,
    }, btn)
    Fn.Round(dot, 4)

    local dragState = Fn.MakeDraggable(btn, btn)
    local function setVisual(on)
        btn.Text = "    " .. labelText .. (on and ": BẬT" or ": TẮT")
        btn.BackgroundColor3 = on and Color3.fromRGB(10, 40, 34) or Theme.Panel
        btn.TextColor3 = on and Theme.Green or Theme.Text
        st.Color = on and Theme.Green or Theme.Stroke
        dot.BackgroundColor3 = on and Theme.Green or Theme.Red
    end
    return btn, dragState, setVisual
end

KillFlyBtn, KillFlyDrag, SetKillFlyBtnVisual = Fn.MakeFloatingActionBtn("Bay bắn", UDim2.new(0, 14, 0.50, 0))
TeleKillBtn, TeleKillDrag, SetTeleKillBtnVisual = Fn.MakeFloatingActionBtn("Dịch chuyển giết", UDim2.new(0, 14, 0.59, 0))

Fn.Track(KillFlyBtn.MouseButton1Click:Connect(function()
    if Alive and KillFlyDrag and not KillFlyDrag.moved then
        Fn.ToggleKillFlyActive(not S.KillFlyActive)
    end
end))
Fn.Track(TeleKillBtn.MouseButton1Click:Connect(function()
    if Alive and TeleKillDrag and not TeleKillDrag.moved then
        Fn.ToggleTeleKillActive(not S.TeleKillActive)
    end
end))

--============================================================
-- 17. KHÓA MỤC TIÊU (CHỐNG NHẢY QUA LẠI) + KILL FLY + TELE KILL
--============================================================
local killFlySavedCFrame = nil
local killFlyLockedTarget, teleKillLockedTarget = nil, nil
local pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
local pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
local pendingCamLookPos = nil
local lastSwitchT = 0
local SWITCH_HOLD = 0.65      -- giữ mục tiêu tối thiểu (giây)
local SWITCH_MARGIN = 1.45    -- chỉ đổi khi mục tiêu mới gần hơn 45%
local SWITCH_CYCLE = 1.8      -- tự chuyển sang người kế tiếp sau 1.8 giây

function Fn.PickNextEnemyTarget(excludePlr)
    local now = os.clock()
    Fn.BuildSnapshot(false)

    local myPos = (hrp and Fn.SafeParent(hrp) and hrp.Position) or Vector3.zero
    local best, bestD = nil, math.huge

    for _, e in ipairs(Snap.list) do
        if e.alive and e.enemy and e.root then
            local d = (e.root.Position - myPos).Magnitude
            if d < bestD then
                bestD = d
                best = e.plr
            end
        end
    end

    -- Ưu tiên giữ mục tiêu cũ nếu vẫn còn hợp lệ (tránh nhảy liên tục giữa 2 mục tiêu)
    if excludePlr and Fn.IsTargetValidAlive(excludePlr) then
        local r = Fn.GetRoot(excludePlr.Character)
        if r then
            local curD = (r.Position - myPos).Magnitude
            if not best or best == excludePlr then return excludePlr end
            if (now - lastSwitchT) < SWITCH_HOLD then return excludePlr end
            -- Đủ lâu rồi thì chuyển sang người kế tiếp (lần lượt qua từng người)
            if (now - lastSwitchT) > SWITCH_CYCLE then
                lastSwitchT = now
                return best
            end
            if curD > 420 then
                lastSwitchT = now
                return best
            end
            if curD <= bestD * SWITCH_MARGIN then return excludePlr end
        end
    end

    if best and best ~= excludePlr then lastSwitchT = now end
    return best
end

function Fn.EquipKnifeTool()
    if not char or not Fn.SafeParent(char) or not S.TeleKillKnife then return end
    Fn.Pcall(function()
        local cur = char:FindFirstChildOfClass("Tool")
        if cur and Fn.SafeParent(cur) then
            local n = cur.Name:lower()
            if n:find("knife") or n:find("dao") or n:find("blade") or n:find("sword") or n:find("melee") then
                return
            end
        end
        local bp = lp:FindFirstChild("Backpack")
        if not bp or not hum or not Fn.SafeParent(hum) then return end
        local fallback = nil
        for _, t in ipairs(bp:GetChildren()) do
            if t:IsA("Tool") then
                local n = t.Name:lower()
                if n:find("knife") or n:find("dao") or n:find("blade") or n:find("sword") or n:find("melee") then
                    hum:EquipTool(t)
                    return
                end
                if not fallback then fallback = t end
            end
        end
        if fallback then hum:EquipTool(fallback) end
    end)
end

function Fn.ToggleKillFlyActive(state)
    state = state and true or false
    if S.KillFlyActive == state then return end
    S.KillFlyActive = state
    SetKillFlyBtnVisual(S.KillFlyActive)
    pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
    pendingCamLookPos = nil
    lastSwitchT = 0

    if state then
        if S.TeleKillActive then Fn.ToggleTeleKillActive(false) end
        if not Fn.InstallHooks() then
            Fn.SetStatus("Bay bắn: trình thực thi không hỗ trợ hook (vẫn chạy camera)")
        end
        killFlyLockedTarget = nil
        if hrp and Fn.SafeParent(hrp) and not killFlySavedCFrame then
            killFlySavedCFrame = hrp.CFrame
        end
        Fn.Notify("Bay bắn hạ gục: BẬT", true)
    else
        killFlyLockedTarget = nil
        silentCurrentPos, silentTarget = nil, nil
        Fn.SetFire(false)
        if not S.Fly then Fn.StopFly() end
        if not S.Silent then Fn.UninstallHooks() end
        if killFlySavedCFrame and hrp and Fn.SafeParent(hrp) then
            Fn.Pcall(function()
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                hrp.CFrame = killFlySavedCFrame
            end)
        end
        killFlySavedCFrame = nil
        Fn.Notify("Bay bắn hạ gục: TẮT", false)
    end
end

function Fn.ToggleTeleKillActive(state)
    state = state and true or false
    if S.TeleKillActive == state then return end
    S.TeleKillActive = state
    SetTeleKillBtnVisual(S.TeleKillActive)
    pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
    pendingCamLookPos = nil
    lastSwitchT = 0

    if state then
        if S.KillFlyActive then Fn.ToggleKillFlyActive(false) end
        teleKillLockedTarget = nil
        Fn.EquipKnifeTool()
        Fn.Notify("Dịch chuyển hạ gục: BẬT", true)
    else
        teleKillLockedTarget = nil
        Fn.SetFire(false)
        if not S.NoClip then Fn.RestoreNoClip() end
        Fn.Notify("Dịch chuyển hạ gục: TẮT", false)
    end
end

-- Cập nhật vật lý Kill Fly trên Heartbeat (tách khỏi RenderStepped)
function Fn.UpdateKillFlyPhysics(dt)
    if not (S.KillFlyActive and hum and hrp and Fn.SafeParent(hrp) and hum and hum.Health > 0) then
        return false
    end

    if not Fn.IsTargetValidAlive(killFlyLockedTarget) then
        killFlyLockedTarget = Fn.PickNextEnemyTarget(killFlyLockedTarget)
    end

    local goalPos, lookPos = nil, nil

    if killFlyLockedTarget and killFlyLockedTarget.Character then
        local tChar = killFlyLockedTarget.Character
        local tHead = Fn.GetHead(tChar)
        local tRoot = Fn.GetRoot(tChar)
        if tHead and Fn.SafeParent(tHead) then
            local basePos = tHead.Position
            goalPos = basePos + Vector3.new(0, S.KillFlyHeight, 0)
            lookPos = Fn.PredPos(killFlyLockedTarget, tHead, true) or basePos
        elseif tRoot then
            goalPos = tRoot.Position + Vector3.new(0, S.KillFlyHeight, 0)
            lookPos = tRoot.Position
        end
    elseif killFlySavedCFrame then
        goalPos = killFlySavedCFrame.Position + Vector3.new(0, S.KillFlyHeight, 0)
        lookPos = goalPos + killFlySavedCFrame.LookVector * 10
    end

    if not goalPos then return true end

    local curPos = hrp.Position
    local s = Fn.Clamp(S.KillFlySmooth / 100, 0.05, 1)

    -- Nhảy xa (vừa bật / hồi sinh) thì áp ngay, sau đó bám mượt
    if (goalPos - curPos).Magnitude > 60 then
        pendingKillFlyPos = goalPos
    else
        local a = Fn.Clamp(dt * (3 + 22 * s), 0, 1)
        pendingKillFlyPos = curPos:Lerp(goalPos, a)
    end
    pendingKillFlyLookAt = lookPos

    Fn.Pcall(function()
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.AssemblyAngularVelocity = Vector3.zero
        hrp.CFrame = CFrame.lookAt(pendingKillFlyPos, pendingKillFlyLookAt)
    end)
    return true
end

-- Cập nhật vật lý Tele Kill trên Heartbeat
local teleKillLastAttack = 0
local noclipTick = 0
function Fn.UpdateTeleKillPhysics(dt, now)
    if not (S.TeleKillActive and hum and hrp and Fn.SafeParent(hrp) and hum and hum.Health > 0) then
        return false
    end

    noclipTick = noclipTick + dt
    if noclipTick >= 0.15 then
        noclipTick = 0
        Fn.ApplyNoClipStep()
    end

    if not Fn.IsTargetValidAlive(teleKillLockedTarget) then
        teleKillLockedTarget = Fn.PickNextEnemyTarget(teleKillLockedTarget)
    end

    if teleKillLockedTarget and teleKillLockedTarget.Character then
        local tChar = teleKillLockedTarget.Character
        local tRoot = Fn.GetRoot(tChar)
        if tRoot and Fn.SafeParent(tRoot) then
            local goal = (tRoot.CFrame * CFrame.new(0, 0.3, 2.3)).Position
            local curPos = hrp.Position
            local s = Fn.Clamp(S.TeleKillSmooth / 100, 0.05, 1)
            local finalPos
            if (goal - curPos).Magnitude > 40 then
                finalPos = goal
            else
                local a = Fn.Clamp(dt * (4 + 24 * s), 0, 1)
                finalPos = curPos:Lerp(goal, a)
            end
            pendingTeleKillCFrame = CFrame.new(finalPos)
            pendingTeleKillLookAt = tRoot.Position

            Fn.Pcall(function()
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.AssemblyAngularVelocity = Vector3.zero
                hrp.CFrame = CFrame.lookAt(finalPos, pendingTeleKillLookAt)
            end)

            local atkIv = math.max(S.TeleKillDelay / 1000, 0.04)
            if now - teleKillLastAttack >= atkIv then
                teleKillLastAttack = now
                Fn.EquipKnifeTool()
                Fn.PulseAttack()
            end
        end
    else
        pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
        Fn.Pcall(function()
            hrp.AssemblyLinearVelocity = Vector3.zero
            hrp.AssemblyAngularVelocity = Vector3.zero
        end)
    end
    return true
end

--============================================================
-- 18. CỬA SỔ MENU CHÍNH (CYBER HACKER + GAMER VIP, 100% TIẾNG VIỆT)
--============================================================
local Win = Fn.New("Frame", {
    Name = "w", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
    Size = UDim2.fromOffset(500, 342), BackgroundColor3 = Theme.Bg, BorderSizePixel = 0,
    ClipsDescendants = true, Active = true, Visible = true, ZIndex = 50,
}, Gui)
Fn.Round(Win, 15)
local WinStroke = Fn.Stroke(Win, Theme.Accent, 1.8)
local WinGlow = Fn.New("Frame", {
    Size = UDim2.new(1, 6, 1, 6), Position = UDim2.fromOffset(-3, -3),
    BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 49,
}, Win)
Fn.Round(WinGlow, 17)
local WinGlowStroke = Fn.Stroke(WinGlow, Theme.Accent2, 1, 0.6)
local WinScale = Fn.New("UIScale", {}, Win)

function Fn.FitScale()
    local cam = Fn.GetCam()
    local vp = cam and cam.ViewportSize or Vector2.new(1280, 720)
    local minScale = isTouchDevice and 0.46 or 0.52
    WinScale.Scale = Fn.Clamp(math.min(vp.Y / 368, vp.X / 522, 1), minScale, 1)
end
Fn.FitScale()

-- Thanh tiêu đề
local Hdr = Fn.New("TextButton", {
    Size = UDim2.new(1, 0, 0, 42), BackgroundColor3 = Theme.Panel, BorderSizePixel = 0,
    Text = "", AutoButtonColor = false,
}, Win)
local hdrLine = Fn.New("Frame", {
    Size = UDim2.new(1, 0, 0, 2), Position = UDim2.new(0, 0, 1, -2),
    BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
}, Hdr)
Fn.Gradient(hdrLine, Theme.Accent, Theme.Accent2)

-- Vạch terminal mô phỏng HUD chiến thuật
for i = 1, 3 do
    Fn.New("Frame", {
        Size = UDim2.fromOffset(24 - i * 5, 1), Position = UDim2.new(1, -34 - i * 28, 0, 8),
        BackgroundColor3 = Theme.Accent, BackgroundTransparency = 0.35 + i * 0.18, BorderSizePixel = 0,
    }, Hdr)
end

local Badge = Fn.New("Frame", {
    Size = UDim2.fromOffset(34, 18), Position = UDim2.fromOffset(12, 12),
    BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
}, Hdr)
Fn.Round(Badge, 5)
Fn.Gradient(Badge, Theme.Accent, Theme.Accent2)
Fn.New("TextLabel", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
    Text = "VIP", TextColor3 = Color3.fromRGB(6, 8, 14), TextSize = 10, Font = Enum.Font.GothamBlack,
}, Badge)

local title = Fn.New("TextLabel", {
    Size = UDim2.new(0, 190, 1, -2), Position = UDim2.fromOffset(52, 0), BackgroundTransparency = 1,
    Text = "CUK-BINZZ  FPS  V5.3", TextColor3 = Color3.new(1, 1, 1), TextSize = 15, Font = Enum.Font.GothamBlack,
    TextXAlignment = Enum.TextXAlignment.Left,
}, Hdr)
Fn.Gradient(title, Theme.Accent, Theme.Accent2)

local StatFPS = Fn.New("TextLabel", {
    Size = UDim2.fromOffset(88, 15), Position = UDim2.new(1, -128, 0, 6), BackgroundTransparency = 1,
    Text = "KHUNG: --", TextColor3 = Theme.Green, TextSize = 10, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Hdr)
local StatPing = Fn.New("TextLabel", {
    Size = UDim2.fromOffset(88, 15), Position = UDim2.new(1, -128, 0, 21), BackgroundTransparency = 1,
    Text = "ĐỘ TRỄ: --", TextColor3 = Theme.Amber, TextSize = 10, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right,
}, Hdr)
local StatTgt = Fn.New("TextLabel", {
    Size = UDim2.fromOffset(140, 16), Position = UDim2.new(1, -272, 0, 13), BackgroundTransparency = 1,
    Text = "", TextColor3 = Color3.fromRGB(255, 230, 80), TextSize = 10, Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right, TextTruncate = Enum.TextTruncate.AtEnd,
}, Hdr)

local CloseBtn = Fn.New("TextButton", {
    Size = UDim2.fromOffset(28, 28), Position = UDim2.new(1, -35, 0, 7), BackgroundColor3 = Theme.Red,
    Text = "✕", TextColor3 = Color3.new(1, 1, 1), TextSize = 13, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
}, Hdr)
Fn.Round(CloseBtn, 8)
Fn.MakeDraggable(Hdr, Win)

-- Thanh điều hướng trái
local SidePanel = Fn.New("Frame", {
    Size = UDim2.new(0, 114, 1, -62), Position = UDim2.fromOffset(6, 46),
    BackgroundColor3 = Theme.Panel, BackgroundTransparency = 0.25, BorderSizePixel = 0,
}, Win)
Fn.Round(SidePanel, 10)
Fn.Stroke(SidePanel, Theme.Stroke, 1, 0.35)

local Side = Fn.New("ScrollingFrame", {
    Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0,
    ScrollBarThickness = isTouchDevice and 4 or 2, ScrollBarImageColor3 = Theme.Accent,
    AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0),
}, SidePanel)
Fn.New("UIListLayout", { Padding = UDim.new(0, 5), SortOrder = Enum.SortOrder.LayoutOrder }, Side)
Fn.New("UIPadding", {
    PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
    PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
}, Side)

local Content = Fn.New("Frame", {
    Size = UDim2.new(1, -128, 1, -62), Position = UDim2.fromOffset(124, 46),
    BackgroundTransparency = 1, BorderSizePixel = 0,
}, Win)

local StatusLbl = Fn.New("TextLabel", {
    Size = UDim2.new(1, -16, 0, 16), Position = UDim2.new(0, 10, 1, -18), BackgroundTransparency = 1,
    Text = "Sẵn sàng | Shift phải / Insert = Ẩn hiện | Ctrl + Backspace = Tắt khẩn",
    TextColor3 = Theme.Dim, TextSize = 10, Font = Enum.Font.Gotham, TextXAlignment = Enum.TextXAlignment.Left,
}, Win)

function Fn.SetStatus(t)
    if Alive and StatusLbl then Fn.Pcall(function() StatusLbl.Text = tostring(t) end) end
end

local Pages, TabBtns, TabStrokes, Order = {}, {}, {}, {}
function Fn.SelectTab(name)
    Fn.ResetAllInputInteractions()
    for n, pg in pairs(Pages) do pg.Visible = (n == name) end
    for n, b in pairs(TabBtns) do
        local on = (n == name)
        if TS then
            Fn.Pcall(function()
                TS:Create(b, TI, {
                    BackgroundColor3 = on and Theme.Accent or Theme.Card,
                    TextColor3 = on and Color3.fromRGB(6, 8, 14) or Theme.Dim,
                }):Play()
            end)
        else
            b.BackgroundColor3 = on and Theme.Accent or Theme.Card
            b.TextColor3 = on and Color3.fromRGB(6, 8, 14) or Theme.Dim
        end
        if TabStrokes[n] then
            TabStrokes[n].Color = on and Theme.Accent or Theme.Stroke
            TabStrokes[n].Transparency = on and 0 or 0.45
        end
    end
end

local tabCount = 0
function Fn.NewTab(name)
    tabCount = tabCount + 1
    local btn = Fn.New("TextButton", {
        Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = Theme.Card, BorderSizePixel = 0, Text = name,
        TextColor3 = Theme.Dim, TextSize = 11, Font = Enum.Font.GothamBold,
        LayoutOrder = tabCount, AutoButtonColor = false,
    }, Side)
    Fn.Round(btn, 8)
    TabStrokes[name] = Fn.Stroke(btn, Theme.Stroke, 1, 0.45)

    local pg = Fn.New("ScrollingFrame", {
        Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false,
        ScrollBarThickness = isTouchDevice and 4 or 3, ScrollBarImageColor3 = Theme.Accent,
        AutomaticCanvasSize = Enum.AutomaticSize.Y, CanvasSize = UDim2.new(0, 0, 0, 0),
    }, Content)
    Fn.New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }, pg)
    Fn.New("UIPadding", {
        PaddingRight = UDim.new(0, 6), PaddingTop = UDim.new(0, 2), PaddingBottom = UDim.new(0, 10),
    }, pg)
    Pages[name] = pg
    TabBtns[name] = btn
    Fn.Track(btn.MouseButton1Click:Connect(function() if Alive then Fn.SelectTab(name) end end))
    return pg
end

function Fn.NextOrder(page)
    Order[page] = (Order[page] or 0) + 1
    return Order[page]
end

function Fn.MkRow(page, h)
    local r = Fn.New("Frame", {
        Size = UDim2.new(1, 0, 0, h), BackgroundColor3 = Theme.Card,
        BorderSizePixel = 0, LayoutOrder = Fn.NextOrder(page),
    }, page)
    Fn.Round(r, 9)
    local st = Fn.Stroke(r, Theme.Stroke, 1, 0.4)
    return r, st
end

function Fn.RowLabel(row, text, w)
    return Fn.New("TextLabel", {
        Size = UDim2.new(w or 0.66, 0, 0, 18), Position = UDim2.fromOffset(11, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = Theme.Text, TextSize = 11, Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
end

function Fn.AddSection(page, text)
    local holder = Fn.New("Frame", {
        Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, LayoutOrder = Fn.NextOrder(page),
    }, page)
    local bar = Fn.New("Frame", {
        Size = UDim2.fromOffset(3, 12), Position = UDim2.new(0, 2, 0.5, -6),
        BackgroundColor3 = Theme.Accent, BorderSizePixel = 0,
    }, holder)
    Fn.Round(bar, 2)
    local ico = Fn.New("Frame", {
        Size = UDim2.fromOffset(18, 1), Position = UDim2.new(1, -20, 0.5, 0),
        BackgroundColor3 = Theme.Accent2, BackgroundTransparency = 0.3, BorderSizePixel = 0,
    }, holder)
    Fn.New("TextLabel", {
        Size = UDim2.new(1, -40, 1, 0), Position = UDim2.fromOffset(10, 0), BackgroundTransparency = 1,
        Text = text, TextColor3 = Theme.Accent, TextSize = 11, Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
    }, holder)
end

function Fn.AddNote(page, text, h)
    Fn.New("TextLabel", {
        Size = UDim2.new(1, 0, 0, h or 28), BackgroundTransparency = 1, Text = text, TextColor3 = Theme.Dim,
        TextSize = 10, Font = Enum.Font.Gotham, TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
        LayoutOrder = Fn.NextOrder(page),
    }, page)
end

function Fn.SafeCb(cb, v)
    if not cb then return end
    pcall(cb, v)
end

function Fn.AddToggle(page, label, key, cb, silentNotify)
    local row, rowStroke = Fn.MkRow(page, 36)
    local lb = Fn.RowLabel(row, label)
    lb.Position = UDim2.new(0, 11, 0.5, -9)
    local sw = Fn.New("Frame", {
        Size = UDim2.fromOffset(42, 22), Position = UDim2.new(1, -50, 0.5, -11),
        BackgroundColor3 = Theme.Off, BorderSizePixel = 0,
    }, row)
    Fn.Round(sw, 11)
    local kn = Fn.New("Frame", {
        Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, sw)
    Fn.Round(kn, 8)

    local function render(v)
        if TS then
            Fn.Pcall(function() TS:Create(sw, TI, { BackgroundColor3 = v and Theme.Accent or Theme.Off }):Play() end)
            Fn.Pcall(function() TS:Create(kn, TI, { Position = v and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3) }):Play() end)
            Fn.Pcall(function() TS:Create(rowStroke, TI, { Color = v and Theme.Accent or Theme.Stroke, Transparency = v and 0.15 or 0.4 }):Play() end)
        else
            sw.BackgroundColor3 = v and Theme.Accent or Theme.Off
            kn.Position = v and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
            rowStroke.Color = v and Theme.Accent or Theme.Stroke
            rowStroke.Transparency = v and 0.15 or 0.4
        end
    end

    local function set(v, fromUser)
        if not Alive then return end
        S[key] = v and true or false
        render(S[key])
        if fromUser and not silentNotify then
            Fn.Notify(label .. (S[key] and ": BẬT" or ": TẮT"), S[key])
        end
        Fn.SafeCb(cb, S[key])
    end

    local btn = Fn.New("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "" }, row)
    Fn.Track(btn.MouseButton1Click:Connect(function() if Alive then set(not S[key], true) end end))
    Setters[key] = function(v) set(v, false) end
    render(S[key])
end

function Fn.AddSlider(page, label, key, mn, mx, step, cb, suffix)
    suffix = suffix or ""
    local row = Fn.MkRow(page, 44)
    local lb = Fn.RowLabel(row, label, 0.65)
    lb.Position = UDim2.fromOffset(11, 4)
    local val = Fn.New("TextLabel", {
        Size = UDim2.new(0.35, -12, 0, 18), Position = UDim2.new(0.65, 0, 0, 4), BackgroundTransparency = 1,
        Text = "", TextColor3 = Theme.Accent, TextSize = 11, Font = Enum.Font.GothamBold,
        TextXAlignment = Enum.TextXAlignment.Right,
    }, row)
    local hit = Fn.New("TextButton", {
        Size = UDim2.new(1, -22, 0, 24), Position = UDim2.fromOffset(11, 20),
        BackgroundTransparency = 1, Text = "", AutoButtonColor = false,
    }, row)
    local bar = Fn.New("Frame", {
        Size = UDim2.new(1, 0, 0, 6), Position = UDim2.new(0, 0, 0.5, -3),
        BackgroundColor3 = Theme.Off, BorderSizePixel = 0,
    }, hit)
    Fn.Round(bar, 3)
    local fill = Fn.New("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = Theme.Accent, BorderSizePixel = 0 }, bar)
    Fn.Round(fill, 3)
    Fn.Gradient(fill, Theme.Accent, Theme.Accent2)
    local knob = Fn.New("Frame", {
        Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5),
        BackgroundColor3 = Color3.new(1, 1, 1), BorderSizePixel = 0,
    }, bar)
    Fn.Round(knob, 7)
    Fn.Stroke(knob, Theme.Accent, 1.5)

    local span = math.max(mx - mn, 1)

    local function render()
        local r = Fn.Clamp((S[key] - mn) / span, 0, 1)
        fill.Size = UDim2.fromScale(r, 1)
        knob.Position = UDim2.fromScale(r, 0.5)
        val.Text = tostring(S[key]) .. suffix
    end
    local function set(v)
        v = Fn.Clamp(math.floor(v / step + 0.5) * step, mn, mx)
        S[key] = v
        render()
        Fn.SafeCb(cb, v)
    end
    local function fromX(x)
        local w = math.max(hit.AbsoluteSize.X, 1)
        local r = Fn.Clamp((x - hit.AbsolutePosition.X) / w, 0, 1)
        set(mn + span * r)
    end
    Fn.Track(hit.InputBegan:Connect(function(i)
        if not Alive then return end
        if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
            sliderUpdate, sliderPage = fromX, page
            page.ScrollingEnabled = false
            fromX(i.Position.X)
        end
    end))
    Setters[key] = set
    render()
end

function Fn.AddCycle(page, label, key, options, cb)
    local row = Fn.MkRow(page, 36)
    local lb = Fn.RowLabel(row, label, 0.46)
    lb.Position = UDim2.new(0, 11, 0.5, -9)
    local btn = Fn.New("TextButton", {
        Size = UDim2.fromOffset(132, 24), Position = UDim2.new(1, -140, 0.5, -12),
        BackgroundColor3 = Theme.Panel, Text = tostring(S[key]), TextColor3 = Theme.Accent,
        TextSize = 11, Font = Enum.Font.GothamBold, BorderSizePixel = 0,
        TextTruncate = Enum.TextTruncate.AtEnd,
    }, row)
    Fn.Round(btn, 7)
    Fn.Stroke(btn, Theme.Accent, 1, 0.35)

    local function set(v)
        S[key] = v
        btn.Text = tostring(v)
        Fn.SafeCb(cb, v)
    end
    Fn.Track(btn.MouseButton1Click:Connect(function()
        if not Alive then return end
        local idx = 1
        for i, o in ipairs(options) do
            if o == S[key] then idx = i end
        end
        set(options[idx % #options + 1])
    end))
    Setters[key] = set
    set(S[key])
end

-- Bảng màu: tự căn chỉnh bằng UIListLayout ngang, không tràn viền trên màn hình nhỏ
function Fn.AddColors(page, label, key, colors, cb)
    local row = Fn.MkRow(page, 52)
    local lb = Fn.RowLabel(row, label, 0.9)
    lb.Position = UDim2.fromOffset(11, 4)

    local holder = Fn.New("Frame", {
        Size = UDim2.new(1, -22, 0, 22), Position = UDim2.fromOffset(11, 24),
        BackgroundTransparency = 1, BorderSizePixel = 0,
    }, row)
    Fn.New("UIListLayout", {
        FillDirection = Enum.FillDirection.Horizontal,
        Padding = UDim.new(0, 6),
        SortOrder = Enum.SortOrder.LayoutOrder,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    }, holder)

    local strokes = {}
    for i, c in ipairs(colors) do
        local b = Fn.New("TextButton", {
            Size = UDim2.fromOffset(30, 20), BackgroundColor3 = c, Text = "",
            AutoButtonColor = false, BorderSizePixel = 0, LayoutOrder = i,
        }, holder)
        Fn.Round(b, 6)
        strokes[i] = Fn.Stroke(b, Color3.new(1, 1, 1), 2)
        Fn.Track(b.MouseButton1Click:Connect(function()
            if Alive and Setters[key] then Setters[key](i) end
        end))
    end

    local function render(v)
        for i, st in ipairs(strokes) do st.Enabled = (i == v) end
    end
    Setters[key] = function(v)
        S[key] = v
        render(v)
        Fn.SafeCb(cb, v)
    end
    render(S[key])
end

function Fn.AddButton(page, label, cb, col)
    local b = Fn.New("TextButton", {
        Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = col or Color3.fromRGB(0, 105, 175), Text = label,
        TextColor3 = Color3.new(1, 1, 1), TextSize = 11, Font = Enum.Font.GothamBold,
        BorderSizePixel = 0, LayoutOrder = Fn.NextOrder(page),
    }, page)
    Fn.Round(b, 9)
    Fn.Stroke(b, Color3.new(1, 1, 1), 1, 0.8)
    Fn.Track(b.MouseButton1Click:Connect(function() if Alive then Fn.SafeCb(cb) end end))
end

--============================================================
-- 19. TAB 1: NGẮM BẮN
--============================================================
local tAim = Fn.NewTab("🎯 Ngắm bắn")
Fn.AddSection(tAim, "TỰ ĐỘNG NGẮM")
Fn.AddToggle(tAim, "Bật tự động ngắm", "Aimbot")
Fn.AddCycle(tAim, "Chế độ kích hoạt", "AimMode", { "Luôn bật", "Giữ chuột phải", "Giữ chuột trái" })
Fn.AddCycle(tAim, "Kiểu ngắm", "AimMethod", { "Camera", "Chuột" }, function(v)
    if v == "Chuột" and not Fn.Has(mousemoverel) then
        Fn.SetStatus("Kiểu chuột cần mousemoverel -> tự dùng Camera")
    end
end)
Fn.AddCycle(tAim, "Bộ phận ngắm", "AimPart", { "Đầu", "Thân", "Gần tâm nhất" })
Fn.AddSlider(tAim, "Phạm vi vòng ngắm", "AimFOV", 20, 500, 5, Fn.UpdateRings, " px")
Fn.AddSlider(tAim, "Tốc độ & độ chặt ngắm", "AimStrength", 1, 100, 1, nil, "%")
Fn.AddSlider(tAim, "Khoảng cách tối đa", "AimMaxDist", 50, 2000, 50, nil, " m")
Fn.AddToggle(tAim, "Khóa chặt mục tiêu", "Sticky")
Fn.AddToggle(tAim, "Dự đoán đường chạy", "Prediction")
Fn.AddSlider(tAim, "Hệ số dự đoán", "PredMult", 0, 300, 10, nil, "%")

Fn.AddSection(tAim, "BỘ LỌC MỤC TIÊU")
Fn.AddToggle(tAim, "Bỏ qua đồng đội", "TeamCheck")
Fn.AddToggle(tAim, "Kiểm tra vật cản / tường", "VisibleCheck")
Fn.AddToggle(tAim, "Hiện vòng phạm vi ngắm", "ShowFOV", Fn.UpdateRings)

--============================================================
-- 20. TAB 2: CHIẾN ĐẤU & HẠ GỤC
--============================================================
local tCmb = Fn.NewTab("⚔️ Chiến đấu")
Fn.AddSection(tCmb, "NGẮM ẨN")
Fn.AddToggle(tCmb, "Bật ngắm ẩn", "Silent", function(v)
    if v then
        local ok = Fn.InstallHooks()
        Fn.SetStatus(ok and "Ngắm ẩn: Đã kích hoạt" or "Ngắm ẩn: Trình thực thi không hỗ trợ hook")
        if not ok and Setters.Silent then Setters.Silent(false) end
    else
        silentTarget = nil
        if not S.KillFlyActive then
            silentCurrentPos = nil
            Fn.UninstallHooks()
        end
        Fn.SetStatus("Ngắm ẩn: Đã tắt")
    end
end)
Fn.AddCycle(tCmb, "Bộ phận ngắm ẩn", "SilentPart", { "Đầu", "Thân", "Gần tâm nhất" })
Fn.AddSlider(tCmb, "Tốc độ phản hồi ngắm ẩn", "SilentSpeed", 5, 100, 1, nil, "%")
Fn.AddSlider(tCmb, "Phạm vi ngắm ẩn", "SilentFOV", 20, 600, 5, Fn.UpdateRings, " px")
Fn.AddSlider(tCmb, "Tỷ lệ trúng đạn", "HitChance", 1, 100, 1, nil, "%")
Fn.AddToggle(tCmb, "Hiện vòng ngắm ẩn", "ShowSilentFOV", Fn.UpdateRings)

Fn.AddSection(tCmb, "BAY BẮN & DỊCH CHUYỂN HẠ GỤC")
Fn.AddToggle(tCmb, "Hiện nút nổi Bay bắn (Kill Fly)", "KillFlyMenu", function(v)
    KillFlyBtn.Visible = v
    if not v and S.KillFlyActive then Fn.ToggleKillFlyActive(false) end
end)
Fn.AddSlider(tCmb, "Độ cao bay trên trời", "KillFlyHeight", 30, 300, 5, nil, " m")
Fn.AddSlider(tCmb, "Độ mượt bám mục tiêu", "KillFlySmooth", 5, 100, 5, nil, "%")
Fn.AddToggle(tCmb, "Hiện nút nổi Dịch chuyển giết (Tele Kill)", "TeleKillMenu", function(v)
    TeleKillBtn.Visible = v
    if not v and S.TeleKillActive then Fn.ToggleTeleKillActive(false) end
end)
Fn.AddSlider(tCmb, "Độ trễ nhịp chém Tele Kill", "TeleKillDelay", 30, 600, 10, nil, " ms")
Fn.AddSlider(tCmb, "Độ mượt bám sau lưng", "TeleKillSmooth", 5, 100, 5, nil, "%")
Fn.AddToggle(tCmb, "Tự cầm dao khi Dịch chuyển giết", "TeleKillKnife")

Fn.AddSection(tCmb, "TỰ BẮN & GIẢM GIẬT")
Fn.AddToggle(tCmb, "Tự bắn khi gần tâm", "AutoShoot")
Fn.AddSlider(tCmb, "Độ lệch cho phép bắn", "AutoRadius", 5, 120, 5, nil, " px")
Fn.AddSlider(tCmb, "Nhịp bắn (0 = giữ liên tục)", "FireInterval", 0, 300, 10, nil, " ms")
Fn.AddToggle(tCmb, "Tự bóp cò khi khớp tâm", "Trigger")
Fn.AddSlider(tCmb, "Độ trễ bóp cò", "TrigDelay", 0, 300, 10, nil, " ms")
Fn.AddToggle(tCmb, "Chống giật súng", "AntiRecoil")
Fn.AddSlider(tCmb, "Lực ghìm tâm", "RecoilPull", 1, 15, 1)

--============================================================
-- 21. TAB 3: HIỂN THỊ
--============================================================
local tVis = Fn.NewTab("👁️ Hiển thị")
Fn.AddSection(tVis, "NHÌN XUYÊN NGƯỜI CHƠI")
Fn.AddToggle(tVis, "Bật nhìn xuyên người chơi", "ESP")
Fn.AddToggle(tVis, "Khung bao nhân vật", "ESPBox")
Fn.AddToggle(tVis, "Tên người chơi", "ESPName")
Fn.AddToggle(tVis, "Thanh máu", "ESPHealth")
Fn.AddToggle(tVis, "Khoảng cách", "ESPDist")
Fn.AddToggle(tVis, "Tô sáng xuyên tường", "ESPChams")
Fn.AddToggle(tVis, "Đường kẻ chỉ hướng", "ESPTracer")
Fn.AddToggle(tVis, "Hiện cả đồng đội", "ESPTeam")
Fn.AddSlider(tVis, "Tầm nhìn tối đa", "ESPMaxDist", 100, 3000, 100, nil, " m")
Fn.AddColors(tVis, "Màu hiển thị", "ESPColor", ESP_COLORS)

Fn.AddSection(tVis, "BẢN ĐỒ QUÉT & CHỈ SỐ")
Fn.AddToggle(tVis, "Bật bản đồ quét (Radar)", "Radar", function(v)
    RadarFrame.Visible = v
    if not v then
        for _, d in ipairs(RadarDots) do d.Visible = false end
    end
end)
Fn.AddSlider(tVis, "Phạm vi quét bản đồ", "RadarRange", 50, 600, 10, nil, " m")
Fn.AddToggle(tVis, "Bảng chỉ số khung hình & trễ rời", "ShowHud", function(v)
    HudFrame.Visible = v
end)

Fn.AddSection(tVis, "TÂM NGẮM GIỮA MÀN HÌNH")
Fn.AddToggle(tVis, "Bật tâm ngắm ảo", "Crosshair", Fn.BuildCrosshair)
Fn.AddCycle(tVis, "Kiểu tâm ngắm", "CrossStyle", { "Chữ thập", "Chấm tròn", "Chữ T", "Chữ X", "Vòng tròn" }, Fn.BuildCrosshair)
Fn.AddSlider(tVis, "Khoảng hở tâm", "CrossGap", 0, 24, 1, Fn.BuildCrosshair)
Fn.AddSlider(tVis, "Kích thước tâm", "CrossSize", 3, 40, 1, Fn.BuildCrosshair)
Fn.AddSlider(tVis, "Độ dày nét", "CrossThick", 1, 6, 1, Fn.BuildCrosshair)
Fn.AddColors(tVis, "Màu tâm ngắm", "CrossColor", CROSS_COLORS, Fn.BuildCrosshair)

--============================================================
-- 22. TAB 4: DI CHUYỂN
--============================================================
local tMov = Fn.NewTab("⚡ Di chuyển")
Fn.AddSection(tMov, "TỐC ĐỘ & NHẢY")
Fn.AddToggle(tMov, "Tăng tốc chạy", "Speed")
Fn.AddCycle(tMov, "Kiểu tăng tốc", "SpeedMethod", { "Dịch chuyển ngắn", "Tốc độ chạy gốc" })
Fn.AddSlider(tMov, "Mức tốc độ", "SpeedVal", 16, 220, 2)
Fn.AddToggle(tMov, "Tăng lực nhảy", "JumpBoost")
Fn.AddSlider(tMov, "Độ cao nhảy", "JumpVal", 50, 250, 5)
Fn.AddToggle(tMov, "Nhảy vô hạn trên không", "InfJump")
Fn.AddToggle(tMov, "Nhảy liên tục (giữ phím nhảy)", "Bhop")

Fn.AddSection(tMov, "BAY & XUYÊN TƯỜNG")
Fn.AddToggle(tMov, "Bay tự do", "Fly", function(v)
    if v then Fn.EnsureFly() else Fn.StopFly() end
end)
Fn.AddSlider(tMov, "Tốc độ bay", "FlySpeed", 10, 250, 5)
Fn.AddToggle(tMov, "Đi xuyên tường", "NoClip", function(v)
    if not v and not S.TeleKillActive then Fn.RestoreNoClip() end
end)
Fn.AddToggle(tMov, "Xoay tròn nhân vật", "SpinBot", function(v)
    if hum and Fn.SafeParent(hum) then Fn.Pcall(function() hum.AutoRotate = not v end) end
end)
Fn.AddSlider(tMov, "Tốc độ xoay", "SpinSpeed", 1, 20, 1)

Fn.AddSection(tMov, "HITBOX & BÁM THEO")
Fn.AddToggle(tMov, "Mở rộng hitbox (dễ trúng hơn)", "HitboxExpand", function(v)
    if v then Fn.ApplyHitbox() else Fn.RestoreHitbox() end
end)
Fn.AddSlider(tMov, "Kích thước hitbox", "HitboxSize", 2, 24, 1, function()
    if S.HitboxExpand then Fn.ApplyHitbox() end
end, " st")
Fn.AddToggle(tMov, "Bám theo người chơi gần nhất", "FollowTarget")
Fn.AddSlider(tMov, "Khoảng cách bám", "FollowDist", 3, 30, 1, nil, " m")

Fn.AddSection(tMov, "DỊCH CHUYỂN NHANH")
Fn.AddButton(tMov, "Dịch chuyển tới kẻ địch gần nhất", function()
    if not hrp or not Fn.SafeParent(hrp) then Fn.Notify("Chưa có nhân vật", false); return end
    Fn.BuildSnapshot(true)
    local best, bd = nil, math.huge
    for _, e in ipairs(Snap.list) do
        if e.enemy and e.alive and e.root then
            local d = (e.root.Position - hrp.Position).Magnitude
            if d < bd then best, bd = e.root, d end
        end
    end
    if best then
        Fn.Pcall(function() hrp.CFrame = best.CFrame * CFrame.new(0, 0, 3) end)
        Fn.Notify("Đã dịch chuyển tới địch gần nhất", true)
    else
        Fn.Notify("Không tìm thấy mục tiêu", false)
    end
end, Color3.fromRGB(75, 35, 145))

Fn.AddButton(tMov, "Dịch chuyển tới vị trí con trỏ", function()
    if not hrp or not Fn.SafeParent(hrp) or not mouse then return end
    Fn.Pcall(function() hrp.CFrame = CFrame.new(mouse.Hit.Position + Vector3.new(0, 4, 0)) end)
end, Color3.fromRGB(60, 35, 115))

--============================================================
-- 23. TAB 5: TỐI ƯU & GIẢM LAG
--============================================================
local tOpt = Fn.NewTab("🚀 Tối ưu")
Fn.AddSection(tOpt, "GIẢM LAG SIÊU MẠNH")
Fn.AddToggle(tOpt, "Giảm lag tối đa (xóa hiệu ứng/phụ kiện/bóng)", "FixLag", function(v)
    Fn.ApplyFixLag(v)
end)
Fn.AddToggle(tOpt, "Làm sáng toàn bản đồ", "Fullbright", function(v)
    Fn.ApplyFullbright(v)
end)
Fn.AddButton(tOpt, "Dọn sạch hiệu ứng hạt & giải phóng RAM ngay", function()
    task.spawn(function()
        local ok, list = pcall(function() return workspace:GetDescendants() end)
        if not ok or not list then return end
        local stepBatch = isTouchDevice and 220 or 420
        for i = 1, #list do
            if not Alive then return end
            local o = list[i]
            Fn.Pcall(function()
                if o:IsA("ParticleEmitter") or o:IsA("Trail") or o:IsA("Beam")
                    or o:IsA("Smoke") or o:IsA("Fire") or o:IsA("Sparkles") then
                    o.Enabled = false
                end
            end)
            if i % stepBatch == 0 then task.wait() end
        end
        Fn.Pcall(function() collectgarbage("step", 200) end)
        Fn.Notify("Đã dọn hiệu ứng & giải phóng bộ nhớ", true)
    end)
end, Color3.fromRGB(0, 115, 90))

Fn.AddSection(tOpt, "MỞ KHÓA KHUNG HÌNH")
Fn.AddToggle(tOpt, "Bật giới hạn khung hình (FPS Cap)", "FPSUnlock", function()
    Fn.ApplyFPSCap(false)
end)
Fn.AddSlider(tOpt, "Giới hạn khung hình tối đa", "FPSCap", 30, 360, 10, function()
    if S.FPSUnlock then Fn.ApplyFPSCap(false) end
end, " FPS")
Fn.AddNote(tOpt, "Khi TẮT, script không ép trần FPS của trình thực thi. Khi BẬT, giới hạn tối đa phụ thuộc thiết bị và executor.", 28)

--============================================================
-- 24. TAB 6: HỆ THỐNG & AN TOÀN
--============================================================
local tMsc = Fn.NewTab("🛡️ Hệ thống")
Fn.AddSection(tMsc, "TIỆN ÍCH & CẤU HÌNH")
Fn.AddToggle(tMsc, "Chống treo máy bị ngắt kết nối", "AntiAFK")

local CFG_FILE = "cbv5_vip_vi_config.json"

Fn.AddButton(tMsc, "Lưu cấu hình hiện tại", function()
    if not Fn.Has(writefile) then Fn.Notify("Trình thực thi không hỗ trợ lưu file", false); return end
    local out = {}
    for k in pairs(Setters) do
        if not nosave[k] then out[k] = S[k] end
    end
    local ok = pcall(function()
        writefile(CFG_FILE, (HttpS and HttpS:JSONEncode(out)) or "{}")
    end)
    Fn.Notify(ok and "Đã lưu cấu hình thành công" or "Lưu cấu hình thất bại", ok)
end)

Fn.AddButton(tMsc, "Nạp cấu hình đã lưu", function()
    if not Fn.Has(readfile) then Fn.Notify("Trình thực thi không hỗ trợ đọc file", false); return end
    if Fn.Has(isfile) and not isfile(CFG_FILE) then Fn.Notify("Chưa có file cấu hình nào", false); return end
    local ok, data = pcall(function()
        return (HttpS and HttpS:JSONDecode(readfile(CFG_FILE))) or nil
    end)
    if ok and type(data) == "table" then
        for k, v in pairs(data) do
            if Setters[k] and not nosave[k] and type(v) == type(S[k]) then
                pcall(Setters[k], v)
            end
        end
        Fn.Notify("Đã nạp cấu hình", true)
    else
        Fn.Notify("Đọc cấu hình thất bại", false)
    end
end)

Fn.AddButton(tMsc, "Xóa cấu hình đã lưu", function()
    if not Fn.Has(delfile) then Fn.Notify("Trình thực thi không hỗ trợ xóa file", false); return end
    local ok = pcall(function() delfile(CFG_FILE) end)
    Fn.Notify(ok and "Đã xóa cấu hình" or "Xóa cấu hình thất bại", ok)
end, Color3.fromRGB(120, 55, 25))

Fn.AddSection(tMsc, "MÁY CHỦ")
Fn.AddButton(tMsc, "Vào lại máy chủ hiện tại", function()
    if not TeleportS then return end
    Fn.Pcall(function() TeleportS:Teleport(game.PlaceId, lp) end)
end, Color3.fromRGB(130, 80, 10))

Fn.AddButton(tMsc, "Chuyển sang máy chủ khác (Server Hop)", function()
    if not TeleportS then return end
    task.spawn(function()
        local ok = pcall(function()
            local httpGet = (syn and syn.request) or (Fn.Has(http_request) and http_request) or (Fn.Has(request) and request)
            local url = "https://games.roblox.com/v1/games/" .. tostring(game.PlaceId) .. "/servers/Public?limit=100"
            local body
            if httpGet then
                local res = httpGet({ Url = url, Method = "GET" })
                body = res and res.Body
            elseif Fn.Has(game.HttpGet) then
                body = game:HttpGet(url)
            end
            if not body then Fn.Notify("Không lấy được danh sách máy chủ", false); return end
            local data = HttpS and HttpS:JSONDecode(body)
            if not data or not data.data then Fn.Notify("Danh sách máy chủ trống", false); return end
            local list = {}
            for _, srv in ipairs(data.data) do
                if srv.id and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 0) then
                    list[#list + 1] = srv.id
                end
            end
            if #list == 0 then Fn.Notify("Không tìm thấy máy chủ trống", false); return end
            local pick = list[math.random(1, #list)]
            TeleportS:TeleportToPlaceInstance(game.PlaceId, pick, lp)
            Fn.Notify("Đang chuyển máy chủ...", true)
        end)
        if not ok then Fn.Notify("Chuyển máy chủ thất bại", false) end
    end)
end, Color3.fromRGB(90, 60, 20))

Fn.AddSection(tMsc, "BẢO VỆ & KHẨN CẤP")
Fn.AddButton(tMsc, "TẮT KHẨN CẤP — Gỡ sạch & khôi phục gốc", function()
    if Fn.Unload then Fn.Unload() end
end, Theme.Red)
Fn.AddNote(tMsc, "Mọi chức năng mặc định TẮT khi mở. Bấm Tắt khẩn cấp (hoặc Ctrl + Backspace) sẽ gỡ toàn bộ hook, vòng lặp và trả game về nguyên trạng.", 40)

--============================================================
-- 25. NÚT MỞ MENU NỔI + PHÍM TẮT
--============================================================
function Fn.ToggleMenu()
    Fn.ResetAllInputInteractions()
    Win.Visible = not Win.Visible
end

Fn.Track(CloseBtn.MouseButton1Click:Connect(function()
    if Alive then
        Fn.ResetAllInputInteractions()
        Win.Visible = false
    end
end))

local Float = Fn.New("TextButton", {
    Size = UDim2.fromOffset(46, 46), Position = UDim2.new(0, 14, 0.36, 0), BackgroundColor3 = Theme.Panel,
    Text = "VIP", TextColor3 = Theme.Accent, TextSize = 13, Font = Enum.Font.GothamBlack,
    BorderSizePixel = 0, AutoButtonColor = false, ZIndex = 60,
}, Gui)
Fn.Round(Float, 23)
local FloatStroke = Fn.Stroke(Float, Theme.Accent, 2)
local floatInner = Fn.New("Frame", {
    Size = UDim2.new(1, -6, 1, -6), Position = UDim2.fromOffset(3, 3),
    BackgroundTransparency = 1, BorderSizePixel = 0, ZIndex = 61,
}, Float)
Fn.Round(floatInner, 20)
Fn.Stroke(floatInner, Theme.Accent2, 1, 0.35)

local floatState = Fn.MakeDraggable(Float, Float)
Fn.Track(Float.MouseButton1Click:Connect(function()
    if Alive and floatState and not floatState.moved then Fn.ToggleMenu() end
end))

Fn.Track(UIS.InputBegan:Connect(function(i, gp)
    if gp or not Alive then return end
    local k = i.KeyCode
    if k == Enum.KeyCode.RightShift or k == Enum.KeyCode.Insert then
        Fn.ToggleMenu()
    elseif k == Enum.KeyCode.Backspace and (UIS:IsKeyDown(Enum.KeyCode.RightControl) or UIS:IsKeyDown(Enum.KeyCode.LeftControl)) then
        if Fn.Unload then Fn.Unload() end
    elseif k == Enum.KeyCode.F1 then
        if Setters.ESP then Setters.ESP(not S.ESP) end
    elseif k == Enum.KeyCode.F2 then
        if Setters.Aimbot then Setters.Aimbot(not S.Aimbot) end
    elseif k == Enum.KeyCode.F3 then
        if Setters.Silent then Setters.Silent(not S.Silent) end
    elseif k == Enum.KeyCode.F4 then
        if Setters.FixLag then Setters.FixLag(not S.FixLag) end
    end
end))

Fn.SelectTab("🎯 Ngắm bắn")
Fn.UpdateRings()
Fn.BuildCrosshair()

--============================================================
-- 26. NGẮM BẮN MƯỢT THEO THỜI GIAN THỰC
--============================================================
function Fn.AimActive()
    if S.AimMode == "Luôn bật" then return true end
    if not UIS then return false end
    if S.AimMode == "Giữ chuột phải" then return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) end
    return UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
end

local accX, accY, recoilAcc = 0, 0, 0
function Fn.ApplyAim(d, dt)
    local cam = Fn.GetCam()
    if not cam or not d or not d.part or not Fn.SafeParent(d.part) then return end
    local s = Fn.Clamp(S.AimStrength / 100, 0.03, 1)
    local alpha = (s >= 0.96) and 1 or (1 - (1 - s) ^ (dt * 60))
    if S.AimMethod == "Chuột" and Fn.Has(mousemoverel) then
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
            if mx ~= 0 or my ~= 0 then pcall(mousemoverel, mx, my) end
        end
    else
        local cf = cam.CFrame
        pcall(function()
            local goal = CFrame.lookAt(cf.Position, d.pos)
            cam.CFrame = (alpha >= 1) and goal or cf:Lerp(goal, alpha)
        end)
    end
end

--============================================================
-- 27. VÒNG LẶP RENDER (CAMERA / NGẮM / HUD)
--============================================================
local fpsCount, fpsLast = 0, os.clock()
local trigSeen, trigDelay = nil, 0
local espLast, radarLast, scaleLast = 0, 0, 0
local hueTick = 0
local killFlyLastShot = 0

function Fn.OnRender(dt)
    if not Alive then return end
    local now = os.clock()
    local cam = Fn.GetCam()

    -- Viền neon chuyển sắc (giãn nhịp trên máy cảm ứng để tiết kiệm GPU)
    local hueRate = isTouchDevice and 0.08 or 0.14
    hueTick = (hueTick + dt * hueRate) % 1
    Fn.Pcall(function()
        local neonCol = Color3.fromHSV(hueTick, 0.85, 1)
        WinStroke.Color = neonCol
        FloatStroke.Color = neonCol
        if WinGlowStroke then WinGlowStroke.Color = neonCol end
    end)

    fpsCount = fpsCount + 1
    if now - fpsLast >= 0.45 then
        local fps = math.floor(fpsCount / math.max(now - fpsLast, 0.001) + 0.5)
        fpsCount, fpsLast = 0, now
        Fn.Pcall(function()
            if Stats then pingMs = Stats.Network.ServerStatsItem["Data Ping"]:GetValue() end
        end)
        local pFloor = math.floor(pingMs or 0)
        local fpsCol = fps >= 50 and Theme.Green or (fps >= 30 and Theme.Amber or Theme.Red)
        Fn.Pcall(function()
            StatFPS.Text = "KHUNG: " .. fps
            StatFPS.TextColor3 = fpsCol
            StatPing.Text = "ĐỘ TRỄ: " .. pFloor .. "ms"

            local activeName = nil
            if S.KillFlyActive and killFlyLockedTarget then
                activeName = "Bay bắn: " .. killFlyLockedTarget.Name
            elseif S.TeleKillActive and teleKillLockedTarget then
                activeName = "Tele: " .. teleKillLockedTarget.Name
            elseif aimData and aimData.plr then
                activeName = "Mục tiêu: " .. aimData.plr.Name
            end
            StatTgt.Text = activeName or ""

            if HudFrame.Visible then
                HudFrame.Text = "KHUNG: " .. fps .. " | TRỄ: " .. pFloor .. "ms"
                HudFrame.TextColor3 = fpsCol
            end
        end)
        if now - scaleLast > 0.5 then
            scaleLast = now
            Fn.Pcall(Fn.FitScale)
        end
    end

    if not cam then return end

    local alive = hum ~= nil and hrp ~= nil and Fn.SafeParent(hrp) ~= nil and hum.Health > 0
    Fn.RefreshRayFilter()

    -- 1. Kill Fly: khóa điểm ngắm + nhịp bắn (phần CFrame nhân vật do Heartbeat lo)
    if alive and S.KillFlyActive then
        local tHead = killFlyLockedTarget and Fn.GetHead(killFlyLockedTarget.Character)
        if tHead then
            local predHeadPos = Fn.PredPos(killFlyLockedTarget, tHead, true) or tHead.Position
            silentCurrentPos = predHeadPos
            silentTarget = { plr = killFlyLockedTarget, part = tHead, char = killFlyLockedTarget.Character, pos = predHeadPos }
            pendingCamLookPos = predHeadPos

            local shotIv = math.max(S.FireInterval / 1000, 0.05)
            if now - killFlyLastShot >= shotIv then
                killFlyLastShot = now
                Fn.PulseAttack()
            end
        else
            silentCurrentPos, silentTarget = nil, nil
            pendingCamLookPos = nil
        end
    elseif not S.Silent then
        silentCurrentPos, silentTarget = nil, nil
    end

    -- 2. Tele Kill: nhìn theo mục tiêu (bám lưng do Heartbeat lo)
    if alive and S.TeleKillActive then
        local tHead = teleKillLockedTarget and Fn.GetHead(teleKillLockedTarget.Character)
        if tHead then
            pendingCamLookPos = tHead.Position
        else
            pendingCamLookPos = nil
        end
    end

    if (S.KillFlyActive or S.TeleKillActive) and alive and pendingCamLookPos then
        Fn.Pcall(function()
            cam.CFrame = CFrame.lookAt(cam.CFrame.Position, pendingCamLookPos)
        end)
    end

    -- 3. Aimbot thường
    aimData = nil
    if alive and (S.Aimbot or S.AutoShoot) and not S.KillFlyActive and not S.TeleKillActive then
        aimData = Fn.ComputeTarget(S.AimFOV, S.AimPart, S.Sticky, S.VisibleCheck)
    end
    lockPlr = aimData and aimData.plr or nil

    if S.Aimbot and aimData and Fn.AimActive() and not S.KillFlyActive and not S.TeleKillActive then
        Fn.ApplyAim(aimData, dt)
    end

    -- 4. Ngắm ẩn
    if alive and S.Silent and hooksOK and not S.KillFlyActive then
        silentTarget = Fn.ComputeTarget(S.SilentFOV, S.SilentPart, false, S.VisibleCheck)
        if silentTarget then
            local sp = Fn.Clamp(S.SilentSpeed / 100, 0.05, 1)
            local a = (sp >= 0.96) and 1 or (1 - (1 - sp) ^ (dt * 60))
            if not silentCurrentPos or a >= 1 then
                silentCurrentPos = silentTarget.pos
            else
                silentCurrentPos = silentCurrentPos:Lerp(silentTarget.pos, a)
            end
        else
            silentCurrentPos = nil
        end
    end

    -- 5. Chống giật súng
    if S.AntiRecoil and Fn.Has(mousemoverel) and (firing or (UIS and UIS:IsMouseButtonPressed(Enum.UserInputType.MouseButton1))) then
        recoilAcc = recoilAcc + S.RecoilPull * dt * 60
        local m = math.floor(recoilAcc)
        if m >= 1 then
            recoilAcc = recoilAcc - m
            pcall(mousemoverel, 0, m)
        end
    else
        recoilAcc = 0
    end

    -- 6. Cờ bắn tự động (không xung đột với Tele Kill)
    local want = false
    if alive then
        if S.KillFlyActive then
            want = (killFlyLockedTarget ~= nil)
        elseif not S.TeleKillActive then
            if S.AutoShoot and aimData and aimData.sdist <= S.AutoRadius then want = true end
            if S.Trigger then
                if Fn.CrosshairEnemy() then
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
    end
    wantFire = want
    Fn.UpdateFire(now)

    -- 7. ESP / Radar giãn nhịp riêng cho thiết bị cảm ứng
    local espStep = isTouchDevice and 0.045 or 0.028
    local radarStep = isTouchDevice and 0.11 or 0.08
    if now - espLast >= espStep then
        espLast = now
        Fn.Pcall(Fn.UpdateESP)
    end
    if now - radarLast >= radarStep then
        radarLast = now
        Fn.Pcall(Fn.UpdateRadar)
    end
end

--============================================================
-- 28. VÒNG LẶP VẬT LÝ (HEARTBEAT)
--============================================================
local lastFB = 0
local hitboxTick = 0

function Fn.OnHeartbeat(dt)
    if not Alive then return end
    local now = os.clock()
    local players = Fn.GetPlayersCached()

    -- Dọn khóa người chơi đã rời
    local activeSet = {}
    for _, p in ipairs(players) do activeSet[p] = true end
    for k in pairs(Vel) do
        if not activeSet[k] then Vel[k] = nil end
    end

    -- Vận tốc mục tiêu (dùng cho dự đoán + Kill Fly)
    if S.Prediction or S.KillFlyActive then
        Fn.BuildSnapshot(false)
        for _, e in ipairs(Snap.list) do
            local r = e.root
            if r then
                local v = Vel[e.plr]
                if v then
                    local dtv = now - v.t
                    if dtv > 0 then
                        local inst = (r.Position - v.pos) / dtv
                        if inst.Magnitude > 140 then inst = Vector3.zero end
                        inst = Vector3.new(inst.X, inst.Y * 0.5, inst.Z)
                        v.vel = v.vel:Lerp(inst, 0.35)
                    end
                    v.pos = r.Position
                    v.t = now
                else
                    Vel[e.plr] = { pos = r.Position, t = now, vel = Vector3.zero }
                end
            else
                Vel[e.plr] = nil
            end
        end
    elseif next(Vel) then
        Vel = {}
    end

    if S.Fullbright and now - lastFB > 0.5 then
        lastFB = now
        Fn.ApplyFullbright(true)
    end

    if not hum or not hrp or not Fn.SafeParent(hrp) or not Fn.SafeParent(hum) or hum.Health <= 0 then
        killFlyLockedTarget = nil
        teleKillLockedTarget = nil
        if hum and Fn.SafeParent(hum) and S.JumpBoost then
            -- chờ hồi sinh, không làm gì
        end
        return
    end

    -- Hitbox (áp lại theo nhịp, tránh quét mỗi khung hình)
    if S.HitboxExpand then
        hitboxTick = hitboxTick + dt
        if hitboxTick >= 0.25 then
            hitboxTick = 0
            Fn.ApplyHitbox()
        end
    elseif next(hbOrig) then
        Fn.RestoreHitbox()
    end

    -- Kill Fly chiếm quyền di chuyển
    if Fn.UpdateKillFlyPhysics(dt) then return end
    -- Tele Kill chiếm quyền di chuyển
    if Fn.UpdateTeleKillPhysics(dt, now) then return end

    killFlyLockedTarget = nil
    teleKillLockedTarget = nil
    pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
    pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil

    -- Bám theo người chơi gần nhất
    if S.FollowTarget then
        Fn.BuildSnapshot(false)
        local best, bd = nil, math.huge
        for _, e in ipairs(Snap.list) do
            if e.root and e.alive then
                local d = (e.root.Position - hrp.Position).Magnitude
                if d < bd then best, bd = e.root, d end
            end
        end
        if best then
            local goal = (best.CFrame * CFrame.new(0, 0, math.max(S.FollowDist, 3))).Position
            local cur = hrp.Position
            Fn.Pcall(function()
                hrp.AssemblyLinearVelocity = Vector3.zero
                hrp.CFrame = CFrame.lookAt(cur:Lerp(goal, Fn.Clamp(dt * 8, 0, 1)), best.Position)
            end)
        end
    end

    -- Tốc độ chạy
    if S.Speed and S.SpeedMethod == "Tốc độ chạy gốc" then
        if not wsApplied then origWalk = hum.WalkSpeed; wsApplied = true end
        Fn.Pcall(function() hum.WalkSpeed = S.SpeedVal end)
    elseif wsApplied then
        Fn.Pcall(function() hum.WalkSpeed = origWalk or 16 end)
        wsApplied = false
    end

    -- Lực nhảy
    if S.JumpBoost then
        if not jpApplied then
            origJumpMode = hum.UseJumpPower
            origJump = hum.UseJumpPower and hum.JumpPower or hum.JumpHeight
            jpApplied = true
        end
        Fn.Pcall(function()
            if hum.UseJumpPower then
                hum.JumpPower = S.JumpVal
            else
                hum.JumpHeight = S.JumpVal * 0.15
            end
        end)
    elseif jpApplied then
        Fn.Pcall(function()
            if hum.UseJumpPower then
                hum.JumpPower = origJump or 50
            else
                hum.JumpHeight = origJump or 7.2
            end
        end)
        jpApplied = false
    end

    -- Dịch chuyển ngắn tăng tốc
    if S.Speed and S.SpeedMethod == "Dịch chuyển ngắn" and not S.Fly then
        local md = hum.MoveDirection
        if md.Magnitude > 0.05 then
            Fn.Pcall(function()
                hrp.CFrame = hrp.CFrame + md.Unit * math.max(S.SpeedVal - 16, 0) * dt
            end)
        end
    end

    -- Nhảy liên tục
    if S.Bhop and UIS and UIS:IsKeyDown(Enum.KeyCode.Space) and hum.FloorMaterial ~= Enum.Material.Air then
        Fn.Pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end

    -- Xoay tròn nhân vật
    if S.SpinBot and not S.Fly then
        Fn.Pcall(function()
            hrp.CFrame = hrp.CFrame * CFrame.Angles(0, math.rad(S.SpinSpeed * 60) * dt, 0)
        end)
    end

    -- Bay tự do
    if S.Fly then
        Fn.EnsureFly()
        local bv = hrp:FindFirstChild(Fn.Tag("FlyV"))
        local bg = hrp:FindFirstChild(Fn.Tag("FlyG"))
        if bv and bg then
            Fn.Pcall(function()
                local cam = Fn.GetCam()
                if not cam then return end
                local cf = cam.CFrame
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
                if UIS and UIS:IsKeyDown(Enum.KeyCode.Space) then vel = vel + Vector3.new(0, S.FlySpeed, 0) end
                if UIS and UIS:IsKeyDown(Enum.KeyCode.LeftControl) then vel = vel - Vector3.new(0, S.FlySpeed, 0) end
                bv.Velocity = vel
            end)
        end
    end

    -- Xuyên tường
    if S.NoClip and char then
        Fn.ApplyNoClipStep()
    elseif ncActive and not S.TeleKillActive then
        Fn.RestoreNoClip()
    end
end

function Fn.OnJump()
    if Alive and S.InfJump and hum and Fn.SafeParent(hum) then
        Fn.Pcall(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
end
if UIS then Fn.Track(UIS.JumpRequest:Connect(Fn.OnJump)) end

Fn.Track(lp.Idled:Connect(function()
    if not (Alive and S.AntiAFK) or not VU then return end
    Fn.Pcall(function()
        VU:CaptureController()
        VU:ClickButton2(Vector2.new())
    end)
end))

local hardErr = 0
function Fn.Guard(fn)
    return function(dt)
        if not Alive then return end
        local ok = pcall(fn, dt)
        if not ok then
            hardErr = hardErr + 1
            if hardErr >= 30 and Alive then
                if Fn.Unload then Fn.Pcall(Fn.Unload) end
            end
        elseif hardErr > 0 then
            hardErr = hardErr - 1
        end
    end
end

local RENDER_NAME = Fn.Tag("aim")
if RS then
    Fn.Pcall(function()
        RS:BindToRenderStep(RENDER_NAME, Enum.RenderPriority.Camera.Value + 1, Fn.Guard(Fn.OnRender))
    end)
    Fn.Track(RS.Heartbeat:Connect(Fn.Guard(Fn.OnHeartbeat)))
end

--============================================================
-- 29. TẮT KHẨN CẤP & DỌN SẠCH TOÀN BỘ
--============================================================
Fn.Unload = function()
    if not Alive then return end
    Alive = false

    Fn.ResetAllInputInteractions()
    pcall(Fn.SetFire, false)
    Fn.RawRelease()
    fireGen = fireGen + 1

    if RS then Fn.Pcall(function() RS:UnbindFromRenderStep(RENDER_NAME) end) end
    Fn.UninstallHooks()

    for _, c in ipairs(Conns) do Fn.Pcall(function() c:Disconnect() end) end
    Conns = {}

    Fn.Pcall(Fn.StopFly)
    if hum and Fn.SafeParent(hum) then
        Fn.Pcall(function()
            hum.AutoRotate = true
            if wsApplied then hum.WalkSpeed = origWalk or 16 end
            if jpApplied then
                if hum.UseJumpPower then hum.JumpPower = origJump or 50 else hum.JumpHeight = origJump or 7.2 end
            end
            hum.PlatformStand = false
        end)
    end
    Fn.RestoreNoClip()
    Fn.RestoreHitbox()

    Fn.ApplyFPSCap(true)
    Fn.Pcall(Fn.ApplyFullbright, false)
    Fn.Pcall(Fn.ApplyFixLag, false)
    Fn.Pcall(Fn.RestoreLighting)
    Fn.Pcall(Fn.RestoreTerrain)

    if lagConn then Fn.Pcall(function() lagConn:Disconnect() end); lagConn = nil end
    lagToken = lagToken + 1
    lagGcRunning = false

    for _, pg in pairs(Pages) do Fn.Pcall(function() pg.ScrollingEnabled = true end) end
    Fn.Pcall(Fn.DestroyAllESP)
    Fn.Pcall(function() if Splash and Fn.SafeParent(Splash) then Splash:Destroy() end end)
    Fn.Pcall(function() Gui:Destroy() end)

    silentTarget, silentCurrentPos, aimData, lockPlr = nil, nil, nil, nil
    killFlyLockedTarget, teleKillLockedTarget = nil, nil
    pendingKillFlyPos, pendingKillFlyLookAt = nil, nil
    pendingTeleKillCFrame, pendingTeleKillLookAt = nil, nil
    pendingCamLookPos = nil
    Vel = {}
    PlayerList = {}
    if genv.CBV5_Unload == Fn.Unload then genv.CBV5_Unload = nil end
end
genv.CBV5_Unload = Fn.Unload

Fn.Notify("Cuk-Binzz V5.3 VIP (Tiếng Việt) đã sẵn sàng!", true)
