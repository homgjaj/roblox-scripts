-- ╔══════════════════════════════════════════════════════════════╗
-- ║          HUP HẢI BÉ  •  Blox Fruits Script                  ║
-- ║          Executor  : Arceus X (Android)                      ║
-- ║          Version   : VipBuff@2026 Pro Max Ultra              ║
-- ║          Game      : Blox Fruits | Roblox Lua 5.1            ║
-- ╚══════════════════════════════════════════════════════════════╝

-- ═════════════════════  SERVICES  ══════════════════════════════
local Players         = game:GetService("Players")
local RunService      = game:GetService("RunService")
local TweenService    = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting        = game:GetService("Lighting")
local VIM             = game:GetService("VirtualInputManager")

local lp = Players.LocalPlayer
local char, hrp, hum

local function initChar()
    char = lp.Character or lp.CharacterAdded:Wait()
    hrp  = char:WaitForChild("HumanoidRootPart")
    hum  = char:WaitForChild("Humanoid")
end
initChar()
lp.CharacterAdded:Connect(initChar)

-- ═════════════════════  STATE  ═════════════════════════════════
local S = {
    AutoFarm    = false,
    SelectedMob = "Forest Pirate",
    FixLag      = false,
    AutoRaid    = false,
    RaidSea     = "C2",
    AutoChest   = false,
    AutoFruit   = false,
    AutoPVP     = false,
    PVPTarget   = "",
    AutoCombo   = false,
    NoClip      = false,
    Speed       = false,
    InfJump     = false,
    AntiAFK     = false,
    AutoStat    = false,
}

-- ═════════════════════  UTILS  ═════════════════════════════════
local function safe(fn, ...)
    return pcall(fn, ...)
end

local function tp(pos)
    if hrp then
        hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0))
    end
end

local function pressKey(key)
    safe(function()
        VIM:SendKeyEvent(true,  key, false, game)
        task.wait(0.07)
        VIM:SendKeyEvent(false, key, false, game)
    end)
end

local function clickM1()
    safe(function()
        VIM:SendMouseButtonEvent(0, 0, 0, true,  game, 1)
        task.wait(0.05)
        VIM:SendMouseButtonEvent(0, 0, 0, false, game, 1)
    end)
end

local function getRemotes()
    return game.ReplicatedStorage:FindFirstChild("Remotes")
end

local function fire(name, ...)
    local r = getRemotes()
    if r then
        local ev = r:FindFirstChild(name)
        if ev then safe(function() ev:FireServer(...) end) end
    end
end

-- ═════════════════════  MOB FINDER  ════════════════════════════
local MOB_FOLDERS = {
    "Enemies", "SeaEnemies", "RaidEnemies",
    "BossEnemies", "StrongEnemies", "NPCFolder"
}

local function findMob(name)
    local best, bestD = nil, math.huge
    for _, fn in ipairs(MOB_FOLDERS) do
        local folder = workspace:FindFirstChild(fn)
        if folder then
            for _, mob in ipairs(folder:GetChildren()) do
                if mob.Name:lower():find(name:lower()) then
                    local mHrp = mob:FindFirstChild("HumanoidRootPart")
                    local mHum = mob:FindFirstChildOfClass("Humanoid")
                    if mHrp and mHum and mHum.Health > 0 then
                        local d = (hrp.Position - mHrp.Position).Magnitude
                        if d < bestD then bestD = d; best = mob end
                    end
                end
            end
        end
    end
    return best
end

-- ═════════════════════  ATTACK  ════════════════════════════════
local function attack(target)
    if not target then return end
    local mHrp = target:FindFirstChild("HumanoidRootPart")
    if not mHrp then return end
    -- Face target
    safe(function()
        hrp.CFrame = CFrame.lookAt(hrp.Position, mHrp.Position)
    end)
    -- Fire known damage remotes
    fire("DmgNPC",   target)
    fire("Combat",   target)
    fire("Attack",   target)
    fire("HitNPC",   target)
    -- Skill keys: Z X C V
    for _, k in ipairs({
        Enum.KeyCode.Z,
        Enum.KeyCode.X,
        Enum.KeyCode.C,
        Enum.KeyCode.V,
    }) do
        pressKey(k)
        task.wait(0.05)
    end
    -- M1 swing
    clickM1()
end

-- ═════════════════════  AUTO FARM LOOP  ════════════════════════
local function farmLoop()
    while S.AutoFarm do
        safe(function()
            if not char or not hrp then return end
            local mob = findMob(S.SelectedMob)
            if mob then
                local mHrp = mob:FindFirstChild("HumanoidRootPart")
                if mHrp then
                    tp(mHrp.Position + Vector3.new(math.random(-2,2), 3, math.random(-2,2)))
                    task.wait(0.08)
                    attack(mob)
                end
            end
        end)
        task.wait(0.07)
    end
end

-- ═════════════════════  LAG FIX  ═══════════════════════════════
local lagBackup = {}

local function fixLag(on)
    if on then
        -- Graphics
        safe(function() settings().Rendering.QualityLevel = 1 end)
        Lighting.GlobalShadows    = false
        Lighting.FogEnd           = 999999
        Lighting.Brightness       = 1
        -- Atmosphere / sky
        safe(function()
            local atm = Lighting:FindFirstChildOfClass("Atmosphere")
            if atm then atm.Density = 0; atm.Haze = 0 end
            local sky = Lighting:FindFirstChildOfClass("Sky")
            if sky then sky:Destroy() end
        end)
        -- Disable VFX and reduce mesh
        for _, obj in ipairs(workspace:GetDescendants()) do
            safe(function()
                if obj:IsA("ParticleEmitter") or obj:IsA("Trail")
                or obj:IsA("Beam") or obj:IsA("Smoke")
                or obj:IsA("Fire") or obj:IsA("Sparkles") then
                    lagBackup[obj] = { Enabled = obj.Enabled }
                    obj.Enabled = false
                end
                if obj:IsA("Decal") or obj:IsA("Texture") then
                    lagBackup[obj] = { Transparency = obj.Transparency }
                    obj.Transparency = 1
                end
                if obj:IsA("BasePart") then
                    obj.CastShadow = false
                    if obj.Name ~= "HumanoidRootPart"
                    and not obj:IsDescendantOf(char or Instance.new("Part")) then
                        lagBackup[obj] = lagBackup[obj] or {}
                        lagBackup[obj].Material = obj.Material
                        obj.Material = Enum.Material.SmoothPlastic
                    end
                end
            end)
        end
        -- Auto-disable new VFX
        workspace.DescendantAdded:Connect(function(obj)
            safe(function()
                if S.FixLag and (obj:IsA("ParticleEmitter") or obj:IsA("Trail")
                or obj:IsA("Beam") or obj:IsA("Fire") or obj:IsA("Sparkles")) then
                    obj.Enabled = false
                end
            end)
        end)
    else
        safe(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
        Lighting.GlobalShadows = true
        for obj, props in pairs(lagBackup) do
            safe(function()
                for k, v in pairs(props) do obj[k] = v end
            end)
        end
        lagBackup = {}
    end
end

-- ═════════════════════  CHEST / ITEM  ══════════════════════════
local CHEST_KW = { "chest", "treasure", "drop", "loot", "bag", "crate", "box" }

local function isChest(obj)
    local n = obj.Name:lower()
    for _, kw in ipairs(CHEST_KW) do
        if n:find(kw) then return true end
    end
    return false
end

local function chestLoop()
    while S.AutoChest do
        safe(function()
            for _, obj in ipairs(workspace:GetDescendants()) do
                if obj:IsA("Model") and isChest(obj) then
                    local part = obj:FindFirstChildOfClass("BasePart")
                    if part then
                        tp(part.Position)
                        task.wait(0.25)
                        fire("CollectItem", obj)
                        fire("OpenChest",   obj)
                        fire("Loot",        obj)
                    end
                elseif obj:IsA("BasePart") and isChest(obj) then
                    tp(obj.Position)
                    task.wait(0.2)
                    fire("CollectItem", obj)
                end
            end
        end)
        task.wait(0.6)
    end
end

-- ═════════════════════  FRUIT SNIPER  ══════════════════════════
local FRUIT_KW = {
    "Fruit","Mera","Gura","Ito","Nika","Dough","Dragon","Leopard",
    "Rumble","Venom","Buddha","Phoenix","Magma","Ice","String",
    "Gravity","Quake","Dark","Light","Bomb","Spike","Smoke",
    "Flame","Barrier","Revive","Love","Door","Paw","Gas",
    "Yami","Kilo","Chop","Float","Ghost","Rubber"
}

local function isFruit(obj)
    if not (obj:IsA("Model") or obj:IsA("Tool")) then return false end
    for _, kw in ipairs(FRUIT_KW) do
        if obj.Name:find(kw) then return true end
    end
    return false
end

local function scanFruits()
    local list = {}
    local folder = workspace:FindFirstChild("Fruits")
                or workspace:FindFirstChild("DevilFruits")
    if folder then
        for _, f in ipairs(folder:GetChildren()) do
            table.insert(list, f)
        end
    end
    for _, obj in ipairs(workspace:GetDescendants()) do
        if isFruit(obj) and not table.find(list, obj) then
            table.insert(list, obj)
        end
    end
    return list
end

local function fruitLoop()
    while S.AutoFruit do
        safe(function()
            for _, fruit in ipairs(scanFruits()) do
                if fruit and fruit.Parent then
                    local part = fruit:FindFirstChild("Handle")
                             or fruit:FindFirstChildOfClass("BasePart")
                    if part then
                        tp(part.Position)
                        task.wait(0.35)
                        fire("EatFruit",     fruit)
                        fire("CollectFruit", fruit)
                        fire("Fruit",        fruit)
                        -- touch collect fallback
                        safe(function()
                            hrp.CFrame = CFrame.new(part.Position + Vector3.new(0,1,0))
                        end)
                    end
                end
            end
        end)
        task.wait(1.2)
    end
end

-- ═════════════════════  AUTO RAID  ═════════════════════════════
-- C2 raid NPC: Mysterious Scientist (Fountain City area)
-- C3 raid NPC: Arowe (Floating Turtle area)
local RAID_INFO = {
    C2 = { pos = Vector3.new(922, 36, 1340),   npc = "Mysterious Scientist" },
    C3 = { pos = Vector3.new(-6671, 299, -4817), npc = "Arowe" },
}

local function joinRaid(sea)
    local info = RAID_INFO[sea]
    if not info then return end
    tp(info.pos)
    task.wait(1.5)
    -- Try to find and touch the NPC
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == info.npc then
            local nHrp = obj:FindFirstChild("HumanoidRootPart")
                      or (obj:IsA("BasePart") and obj)
            if nHrp then
                tp(nHrp.Position)
                task.wait(0.5)
            end
        end
    end
    -- Fire join remotes (names vary by update)
    fire("JoinRaid")
    fire("StartRaid")
    fire("RequestRaid")
    fire("EnterRaid")
end

local function raidFarmLoop()
    while S.AutoRaid do
        safe(function()
            if not char or not hrp then return end
            for _, fn in ipairs({"RaidEnemies","Enemies"}) do
                local folder = workspace:FindFirstChild(fn)
                if folder then
                    for _, mob in ipairs(folder:GetChildren()) do
                        local mHrp = mob:FindFirstChild("HumanoidRootPart")
                        local mHum = mob:FindFirstChildOfClass("Humanoid")
                        if mHrp and mHum and mHum.Health > 0 then
                            tp(mHrp.Position + Vector3.new(0, 3, 0))
                            task.wait(0.08)
                            attack(mob)
                        end
                    end
                end
            end
        end)
        task.wait(0.08)
    end
end

-- ═════════════════════  PVP  ═══════════════════════════════════
-- Combo: M1 M1 M1 → Z → X → C → V
local COMBO_STEPS = {
    { t="m1" }, { t="m1" }, { t="m1" },
    { t="key", k=Enum.KeyCode.Z },
    { t="key", k=Enum.KeyCode.X },
    { t="key", k=Enum.KeyCode.C },
    { t="key", k=Enum.KeyCode.V },
    { t="key", k=Enum.KeyCode.F }, -- some fruits map to F
}

local function doCombo()
    for _, step in ipairs(COMBO_STEPS) do
        if step.t == "m1" then
            clickM1()
        else
            pressKey(step.k)
        end
        task.wait(0.08)
    end
end

local function findPlayer(name)
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp then
            if name == "" or plr.Name:lower():find(name:lower()) then
                if plr.Character then
                    local pHrp = plr.Character:FindFirstChild("HumanoidRootPart")
                    local pHum = plr.Character:FindFirstChildOfClass("Humanoid")
                    if pHrp and pHum and pHum.Health > 0 then
                        return plr
                    end
                end
            end
        end
    end
    return nil
end

local function pvpLoop()
    while S.AutoPVP do
        safe(function()
            local target = findPlayer(S.PVPTarget)
            if target and target.Character then
                local tHrp = target.Character:FindFirstChild("HumanoidRootPart")
                local tHum = target.Character:FindFirstChildOfClass("Humanoid")
                if tHrp and tHum and tHum.Health > 0 then
                    -- Teleport behind target
                    local behindPos = tHrp.Position + (tHrp.CFrame.LookVector * -2)
                    tp(behindPos)
                    task.wait(0.05)
                    -- Face target
                    safe(function()
                        hrp.CFrame = CFrame.lookAt(hrp.Position, tHrp.Position)
                    end)
                    task.wait(0.04)
                    if S.AutoCombo then doCombo() end
                end
            end
        end)
        task.wait(0.07)
    end
end

-- ═════════════════════  MISC LOOPS  ════════════════════════════
-- No Clip
RunService.Stepped:Connect(function()
    if S.NoClip and char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                safe(function() part.CanCollide = false end)
            end
        end
    end
end)

-- Infinite Jump
UserInputService.JumpRequest:Connect(function()
    if S.InfJump and hum then
        safe(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
end)

-- Anti AFK
local afkConn
local function toggleAntiAFK(on)
    if on then
        afkConn = RunService.Heartbeat:Connect(function()
            safe(function()
                VIM:SendKeyEvent(true,  Enum.KeyCode.ButtonA, false, game)
                VIM:SendKeyEvent(false, Enum.KeyCode.ButtonA, false, game)
            end)
        end)
    else
        if afkConn then afkConn:Disconnect(); afkConn = nil end
    end
end

-- Auto Stat
local function autoStatLoop()
    while S.AutoStat do
        fire("AddStat", "Melee")
        fire("AddStat", "Strength")
        fire("AddStat", "Defense")
        task.wait(2)
    end
end

-- ═════════════════════  COLORS / THEME  ════════════════════════
local C = {
    bg         = Color3.fromRGB(8,  6,  14),
    panel      = Color3.fromRGB(18, 14, 30),
    tabOff     = Color3.fromRGB(28, 20, 50),
    tabOn      = Color3.fromRGB(80, 25, 165),
    btnOff     = Color3.fromRGB(30, 24, 52),
    btnOn      = Color3.fromRGB(85, 20, 170),
    accent     = Color3.fromRGB(175, 95,  255),
    textDim    = Color3.fromRGB(135, 115, 170),
    textBright = Color3.fromRGB(228, 200, 255),
    white      = Color3.fromRGB(255, 255, 255),
    red        = Color3.fromRGB(215, 55,  55),
    green      = Color3.fromRGB(55,  210, 95),
    pillOff    = Color3.fromRGB(50,  44,  70),
    pillOn     = Color3.fromRGB(100, 35,  200),
}

-- ═════════════════════  GUI ROOT  ══════════════════════════════
local oldG = lp.PlayerGui:FindFirstChild("HUP_HAI_BE")
if oldG then oldG:Destroy() end

local gui = Instance.new("ScreenGui")
gui.Name           = "HUP_HAI_BE"
gui.ResetOnSpawn   = false
gui.DisplayOrder   = 999
gui.IgnoreGuiInset = true
gui.Parent         = lp:WaitForChild("PlayerGui")

-- Main window
local win = Instance.new("Frame", gui)
win.Size                = UDim2.new(0, 318, 0, 440)
win.Position            = UDim2.new(0, 10, 0, 55)
win.BackgroundColor3    = C.bg
win.BorderSizePixel     = 0
win.ClipsDescendants    = true
Instance.new("UICorner", win).CornerRadius = UDim.new(0, 12)
local winStroke = Instance.new("UIStroke", win)
winStroke.Color     = Color3.fromRGB(100, 35, 200)
winStroke.Thickness = 1.5

-- Header bar
local hdr = Instance.new("Frame", win)
hdr.Size             = UDim2.new(1, 0, 0, 44)
hdr.BackgroundColor3 = Color3.fromRGB(38, 8, 85)
hdr.BorderSizePixel  = 0
Instance.new("UICorner", hdr).CornerRadius = UDim.new(0, 12)
-- cover bottom-left corner gap
local hdrFix = Instance.new("Frame", hdr)
hdrFix.Size             = UDim2.new(1, 0, 0, 12)
hdrFix.Position         = UDim2.new(0, 0, 1, -12)
hdrFix.BackgroundColor3 = Color3.fromRGB(38, 8, 85)
hdrFix.BorderSizePixel  = 0

local hdrTitle = Instance.new("TextLabel", hdr)
hdrTitle.Size               = UDim2.new(1, -50, 1, 0)
hdrTitle.Position           = UDim2.new(0, 12, 0, 0)
hdrTitle.BackgroundTransparency = 1
hdrTitle.Text               = "🌊  HUP HẢI BÉ  •  VipBuff@2026"
hdrTitle.TextColor3         = C.textBright
hdrTitle.Font               = Enum.Font.GothamBold
hdrTitle.TextSize           = 12
hdrTitle.TextXAlignment     = Enum.TextXAlignment.Left

local closeBtn = Instance.new("TextButton", hdr)
closeBtn.Size             = UDim2.new(0, 34, 0, 26)
closeBtn.Position         = UDim2.new(1, -40, 0.5, -13)
closeBtn.BackgroundColor3 = C.red
closeBtn.Text             = "✕"
closeBtn.TextColor3       = C.white
closeBtn.Font             = Enum.Font.GothamBold
closeBtn.TextSize         = 12
closeBtn.BorderSizePixel  = 0
Instance.new("UICorner", closeBtn).CornerRadius = UDim.new(0, 6)

-- Floating restore button
local floatBtn = Instance.new("TextButton", gui)
floatBtn.Size             = UDim2.new(0, 46, 0, 46)
floatBtn.Position         = UDim2.new(0, 10, 0, 10)
floatBtn.BackgroundColor3 = Color3.fromRGB(38, 8, 85)
floatBtn.Text             = "🌊"
floatBtn.TextSize         = 20
floatBtn.BorderSizePixel  = 0
floatBtn.Visible          = false
Instance.new("UICorner", floatBtn).CornerRadius = UDim.new(0.5, 0)
local floatStroke = Instance.new("UIStroke", floatBtn)
floatStroke.Color     = Color3.fromRGB(100, 35, 200)
floatStroke.Thickness = 1.5

closeBtn.MouseButton1Click:Connect(function()
    win.Visible     = false
    floatBtn.Visible = true
end)
floatBtn.MouseButton1Click:Connect(function()
    win.Visible     = true
    floatBtn.Visible = false
end)

-- Drag
local dragging, dStart, dBase = false, nil, nil
hdr.InputBegan:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then
        dragging = true; dStart = inp.Position; dBase = win.Position
    end
end)
hdr.InputChanged:Connect(function(inp)
    if dragging and (inp.UserInputType == Enum.UserInputType.MouseMovement
                  or inp.UserInputType == Enum.UserInputType.Touch) then
        local d = inp.Position - dStart
        win.Position = UDim2.new(dBase.X.Scale, dBase.X.Offset + d.X,
                                  dBase.Y.Scale, dBase.Y.Offset + d.Y)
    end
end)
hdr.InputEnded:Connect(function(inp)
    if inp.UserInputType == Enum.UserInputType.MouseButton1
    or inp.UserInputType == Enum.UserInputType.Touch then dragging = false end
end)

-- ═════════════════════  TAB BAR  ═══════════════════════════════
local tabBar = Instance.new("Frame", win)
tabBar.Size             = UDim2.new(1, -14, 0, 32)
tabBar.Position         = UDim2.new(0, 7, 0, 48)
tabBar.BackgroundTransparency = 1
local tabLayout = Instance.new("UIListLayout", tabBar)
tabLayout.FillDirection = Enum.FillDirection.Horizontal
tabLayout.Padding       = UDim.new(0, 4)

-- Content scroll
local scroll = Instance.new("ScrollingFrame", win)
scroll.Size                  = UDim2.new(1, -8, 1, -88)
scroll.Position              = UDim2.new(0, 4, 0, 84)
scroll.BackgroundTransparency = 1
scroll.ScrollBarThickness    = 3
scroll.ScrollBarImageColor3  = Color3.fromRGB(100, 35, 200)
scroll.CanvasSize            = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize   = Enum.AutomaticSize.Y
scroll.BorderSizePixel       = 0
local scrollLayout = Instance.new("UIListLayout", scroll)
scrollLayout.Padding   = UDim.new(0, 6)
local scrollPad = Instance.new("UIPadding", scroll)
scrollPad.PaddingLeft  = UDim.new(0, 4)
scrollPad.PaddingRight = UDim.new(0, 4)

-- Tab pages
local pages     = {}
local tabBtns   = {}
local activeTab = nil

local function switchTab(name)
    for n, pg in pairs(pages) do pg.Visible = false end
    if pages[name] then pages[name].Visible = true end
    activeTab = name
    for n, btn in pairs(tabBtns) do
        btn.BackgroundColor3 = C.tabOff
        btn.TextColor3       = C.textDim
    end
    if tabBtns[name] then
        tabBtns[name].BackgroundColor3 = C.tabOn
        tabBtns[name].TextColor3       = C.white
    end
end

local function mkTab(id, label)
    local page = Instance.new("Frame", scroll)
    page.Name             = id
    page.Size             = UDim2.new(1, 0, 0, 0)
    page.AutomaticSize    = Enum.AutomaticSize.Y
    page.BackgroundTransparency = 1
    page.Visible          = false
    local pl = Instance.new("UIListLayout", page)
    pl.Padding = UDim.new(0, 5)
    pages[id] = page

    local btn = Instance.new("TextButton", tabBar)
    btn.Size             = UDim2.new(0.235, -3, 1, 0)
    btn.BackgroundColor3 = C.tabOff
    btn.Text             = label
    btn.TextColor3       = C.textDim
    btn.Font             = Enum.Font.GothamBold
    btn.TextSize         = 10
    btn.BorderSizePixel  = 0
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    tabBtns[id] = btn
    btn.MouseButton1Click:Connect(function() switchTab(id) end)
    return page
end

local farmPg = mkTab("Farm",  "⚔ FARM")
local raidPg = mkTab("Raid",  "⚡ RAID")
local pvpPg  = mkTab("PVP",   "👊 PVP")
local settPg = mkTab("Sett",  "⚙ CÀI")

-- ═════════════════════  WIDGET BUILDERS  ═══════════════════════
local function mkSection(parent, title, order)
    local sec = Instance.new("Frame", parent)
    sec.Size             = UDim2.new(1, 0, 0, 0)
    sec.AutomaticSize    = Enum.AutomaticSize.Y
    sec.BackgroundColor3 = C.panel
    sec.BorderSizePixel  = 0
    sec.LayoutOrder      = order
    Instance.new("UICorner", sec).CornerRadius = UDim.new(0, 8)
    local sl = Instance.new("UIListLayout", sec)
    sl.Padding = UDim.new(0, 4)
    local sp = Instance.new("UIPadding", sec)
    sp.PaddingLeft   = UDim.new(0, 8)
    sp.PaddingRight  = UDim.new(0, 8)
    sp.PaddingTop    = UDim.new(0, 6)
    sp.PaddingBottom = UDim.new(0, 6)
    if title ~= "" then
        local lbl = Instance.new("TextLabel", sec)
        lbl.Size               = UDim2.new(1, 0, 0, 16)
        lbl.BackgroundTransparency = 1
        lbl.Text               = title
        lbl.TextColor3         = C.accent
        lbl.Font               = Enum.Font.GothamBold
        lbl.TextSize           = 10
        lbl.TextXAlignment     = Enum.TextXAlignment.Left
        lbl.LayoutOrder        = 0
    end
    return sec
end

local function mkLbl(parent, text, order)
    local lbl = Instance.new("TextLabel", parent)
    lbl.Size               = UDim2.new(1, 0, 0, 18)
    lbl.BackgroundTransparency = 1
    lbl.Text               = text
    lbl.TextColor3         = C.textDim
    lbl.Font               = Enum.Font.Gotham
    lbl.TextSize           = 10
    lbl.TextXAlignment     = Enum.TextXAlignment.Left
    lbl.LayoutOrder        = order
    return lbl
end

local function mkInput(parent, placeholder, order, onChange)
    local bg = Instance.new("Frame", parent)
    bg.Size             = UDim2.new(1, 0, 0, 30)
    bg.BackgroundColor3 = Color3.fromRGB(20, 15, 36)
    bg.BorderSizePixel  = 0
    bg.LayoutOrder      = order
    Instance.new("UICorner", bg).CornerRadius = UDim.new(0, 6)
    local inp = Instance.new("TextBox", bg)
    inp.Size               = UDim2.new(1, -14, 1, 0)
    inp.Position           = UDim2.new(0, 7, 0, 0)
    inp.BackgroundTransparency = 1
    inp.PlaceholderText    = placeholder
    inp.Text               = ""
    inp.TextColor3         = C.textBright
    inp.PlaceholderColor3  = C.textDim
    inp.Font               = Enum.Font.Gotham
    inp.TextSize           = 11
    inp.TextXAlignment     = Enum.TextXAlignment.Left
    inp.ClearTextOnFocus   = false
    if onChange then
        inp.FocusLost:Connect(function() onChange(inp.Text) end)
    end
    return bg, inp
end

local function mkToggle(parent, label, key, cb, order)
    local row = Instance.new("TextButton", parent)
    row.Size             = UDim2.new(1, 0, 0, 36)
    row.BackgroundColor3 = C.btnOff
    row.Text             = ""
    row.BorderSizePixel  = 0
    row.LayoutOrder      = order or 1
    Instance.new("UICorner", row).CornerRadius = UDim.new(0, 7)

    local lbl = Instance.new("TextLabel", row)
    lbl.Size               = UDim2.new(1, -54, 1, 0)
    lbl.Position           = UDim2.new(0, 10, 0, 0)
    lbl.BackgroundTransparency = 1
    lbl.Text               = label
    lbl.TextColor3         = C.textDim
    lbl.Font               = Enum.Font.Gotham
    lbl.TextSize           = 11
    lbl.TextXAlignment     = Enum.TextXAlignment.Left

    local pill = Instance.new("Frame", row)
    pill.Size             = UDim2.new(0, 36, 0, 18)
    pill.Position         = UDim2.new(1, -44, 0.5, -9)
    pill.BackgroundColor3 = C.pillOff
    pill.BorderSizePixel  = 0
    Instance.new("UICorner", pill).CornerRadius = UDim.new(0.5, 0)

    local dot = Instance.new("Frame", pill)
    dot.Size             = UDim2.new(0, 14, 0, 14)
    dot.Position         = UDim2.new(0, 2, 0.5, -7)
    dot.BackgroundColor3 = C.textDim
    dot.BorderSizePixel  = 0
    Instance.new("UICorner", dot).CornerRadius = UDim.new(0.5, 0)

    local function refresh(state)
        if state then
            row.BackgroundColor3  = C.btnOn
            lbl.TextColor3        = C.textBright
            pill.BackgroundColor3 = C.pillOn
            dot.BackgroundColor3  = C.white
            dot.Position          = UDim2.new(1, -16, 0.5, -7)
        else
            row.BackgroundColor3  = C.btnOff
            lbl.TextColor3        = C.textDim
            pill.BackgroundColor3 = C.pillOff
            dot.BackgroundColor3  = C.textDim
            dot.Position          = UDim2.new(0, 2, 0.5, -7)
        end
    end

    row.MouseButton1Click:Connect(function()
        local state
        if key then
            S[key] = not S[key]
            state  = S[key]
        else
            state  = true  -- cb manages its own state
        end
        refresh(S[key] ~= nil and S[key] or false)
        if cb then cb(state) end
    end)
    return row, refresh
end

local function mkBtn(parent, text, order, cb)
    local btn = Instance.new("TextButton", parent)
    btn.Size             = UDim2.new(1, 0, 0, 30)
    btn.BackgroundColor3 = Color3.fromRGB(55, 15, 110)
    btn.Text             = text
    btn.TextColor3       = C.textBright
    btn.Font             = Enum.Font.GothamBold
    btn.TextSize         = 11
    btn.BorderSizePixel  = 0
    btn.LayoutOrder      = order
    Instance.new("UICorner", btn).CornerRadius = UDim.new(0, 6)
    btn.MouseButton1Click:Connect(function()
        btn.BackgroundColor3 = Color3.fromRGB(80, 25, 155)
        if cb then cb() end
        task.delay(0.3, function() btn.BackgroundColor3 = Color3.fromRGB(55, 15, 110) end)
    end)
    return btn
end

-- ═════════════════════  FARM TAB CONTENT  ══════════════════════
do
    local sec1 = mkSection(farmPg, "⚔  AUTO FARM LEVEL", 1)
    mkLbl(sec1, "Gõ tên quái (tên tiếng Anh trong game):", 1)
    local _, mobInp = mkInput(sec1, "vd: Forest Pirate, Zombie...", 2, function(v)
        S.SelectedMob = v
    end)
    mobInp.Text = S.SelectedMob

    local sec2 = mkSection(farmPg, "⚡  QUÁI GỢI Ý THEO BIỂN", 2)
    local quickMobs = {
        { name="Bandit",             tag="[C1]" },
        { name="Monkey",             tag="[C1]" },
        { name="Snow Trooper",       tag="[C1]" },
        { name="Dark Master",        tag="[C1]" },
        { name="Swan Pirate",        tag="[C2]" },
        { name="Zombie",             tag="[C2]" },
        { name="Dragon Crew Warrior",tag="[C2]" },
        { name="Marine Captain",     tag="[C2]" },
        { name="Forest Pirate",      tag="[C3]" },
        { name="Reborn Skeleton",    tag="[C3]" },
        { name="Soul Reaper",        tag="[C3]" },
        { name="Peanut Staff",       tag="[C3]" },
        { name="Toad",               tag="[C3]" },
        { name="Longma",             tag="[C3]" },
    }
    for i, m in ipairs(quickMobs) do
        local qb = Instance.new("TextButton", sec2)
        qb.Size             = UDim2.new(1, 0, 0, 26)
        qb.BackgroundColor3 = Color3.fromRGB(26, 18, 46)
        qb.Text             = m.tag .. "  " .. m.name
        qb.TextColor3       = C.textDim
        qb.Font             = Enum.Font.Gotham
        qb.TextSize         = 10
        qb.TextXAlignment   = Enum.TextXAlignment.Left
        qb.BorderSizePixel  = 0
        qb.LayoutOrder      = i
        local qPad = Instance.new("UIPadding", qb)
        qPad.PaddingLeft = UDim.new(0, 8)
        Instance.new("UICorner", qb).CornerRadius = UDim.new(0, 5)
        qb.MouseButton1Click:Connect(function()
            S.SelectedMob    = m.name
            mobInp.Text      = m.name
            qb.BackgroundColor3 = Color3.fromRGB(55, 18, 100)
            qb.TextColor3       = C.textBright
            task.delay(0.6, function()
                qb.BackgroundColor3 = Color3.fromRGB(26, 18, 46)
                qb.TextColor3       = C.textDim
            end)
        end)
    end

    local sec3 = mkSection(farmPg, "", 3)
    mkToggle(sec3, "🗡  Bật Auto Farm + Tự Gạt", "AutoFarm", function(state)
        if state then task.spawn(farmLoop) end
    end, 1)

    local sec4 = mkSection(farmPg, "📦  NHẶT ĐỒ", 4)
    mkToggle(sec4, "📦  Auto Nhặt Rương & Item", "AutoChest", function(state)
        if state then task.spawn(chestLoop) end
    end, 1)
    mkToggle(sec4, "🍈  Auto Nhặt Trái Ác Quỷ", "AutoFruit", function(state)
        if state then task.spawn(fruitLoop) end
    end, 2)
end

-- ═════════════════════  RAID TAB CONTENT  ══════════════════════
do
    local sec1 = mkSection(raidPg, "⚡  AUTO RAID", 1)
    mkLbl(sec1, "Chọn biển raid:", 1)

    local seaBtns = {}
    for i, sea in ipairs({"C2","C3"}) do
        local sb = Instance.new("TextButton", sec1)
        sb.Size             = UDim2.new(1, 0, 0, 30)
        sb.BackgroundColor3 = sea == S.RaidSea and C.tabOn or C.tabOff
        sb.Text             = sea == "C2"
                              and "🏝  Biển 2 — Second Sea"
                              or  "🌋  Biển 3 — Third Sea"
        sb.TextColor3       = sea == S.RaidSea and C.white or C.textDim
        sb.Font             = Enum.Font.Gotham
        sb.TextSize         = 11
        sb.BorderSizePixel  = 0
        sb.LayoutOrder      = i + 1
        Instance.new("UICorner", sb).CornerRadius = UDim.new(0, 6)
        seaBtns[sea] = sb
        sb.MouseButton1Click:Connect(function()
            S.RaidSea = sea
            for k, b in pairs(seaBtns) do
                b.BackgroundColor3 = k == sea and C.tabOn or C.tabOff
                b.TextColor3       = k == sea and C.white or C.textDim
            end
        end)
    end

    mkBtn(sec1, "⚡  Đi Raid Ngay", 10, function()
        joinRaid(S.RaidSea)
    end)

    mkToggle(sec1, "🔄  Auto Farm Raid (loop)", "AutoRaid", function(state)
        if state then
            joinRaid(S.RaidSea)
            task.spawn(raidFarmLoop)
        end
    end, 11)

    local sec2 = mkSection(raidPg, "ℹ  GHI CHÚ RAID", 2)
    mkLbl(sec2, "• C2: cần Raid Chip, đến Mysterious Scientist", 1)
    mkLbl(sec2, "• C3: cần Raid Chip V2, đến Arowe ở Floating Turtle", 2)
    mkLbl(sec2, "• Script tự tp đến NPC + join + farm boss", 3)
end

-- ═════════════════════  PVP TAB CONTENT  ═══════════════════════
do
    local sec1 = mkSection(pvpPg, "👊  AUTO PVP / COMBO", 1)
    mkLbl(sec1, "Tên player target (để trống = gần nhất):", 1)
    mkInput(sec1, "Nhập tên player...", 2, function(v)
        S.PVPTarget = v
    end)

    mkToggle(sec1, "🎯  Auto Teleport + Tấn Công", "AutoPVP", function(state)
        if state then task.spawn(pvpLoop) end
    end, 3)
    mkToggle(sec1, "💥  Auto Combo (M1 M1 M1 Z X C V)", "AutoCombo", nil, 4)

    local sec2 = mkSection(pvpPg, "👥  DANH SÁCH SERVER", 2)

    local function refreshList()
        for _, c in ipairs(sec2:GetChildren()) do
            if c:IsA("TextButton") then c:Destroy() end
        end
        local idx = 10
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp then
                local pb = Instance.new("TextButton", sec2)
                pb.Size             = UDim2.new(1, 0, 0, 26)
                pb.BackgroundColor3 = Color3.fromRGB(26, 18, 46)
                pb.Text             = "🎯  " .. plr.Name
                pb.TextColor3       = C.textDim
                pb.Font             = Enum.Font.Gotham
                pb.TextSize         = 10
                pb.TextXAlignment   = Enum.TextXAlignment.Left
                pb.BorderSizePixel  = 0
                pb.LayoutOrder      = idx
                local pp = Instance.new("UIPadding", pb)
                pp.PaddingLeft = UDim.new(0, 8)
                Instance.new("UICorner", pb).CornerRadius = UDim.new(0, 5)
                pb.MouseButton1Click:Connect(function()
                    S.PVPTarget = plr.Name
                    pb.BackgroundColor3 = Color3.fromRGB(55, 18, 100)
                    pb.TextColor3       = C.textBright
                    task.delay(0.6, function()
                        pb.BackgroundColor3 = Color3.fromRGB(26, 18, 46)
                        pb.TextColor3       = C.textDim
                    end)
                end)
                idx = idx + 1
            end
        end
    end
    refreshList()
    mkBtn(sec2, "↻  Làm mới danh sách", 999, refreshList)
end

-- ═════════════════════  SETTINGS TAB CONTENT  ══════════════════
do
    local sec1 = mkSection(settPg, "🚀  FIX LAG MÁY YẾU", 1)
    mkToggle(sec1, "⚡  Fix Lag Cực Mạnh (tắt VFX/shadow)", "FixLag", function(state)
        fixLag(state)
    end, 1)
    mkLbl(sec1, "Tắt particle, shadow, texture → FPS tăng mạnh", 2)
    mkLbl(sec1, "Dành cho máy yếu / kết nối chậm", 3)

    local sec2 = mkSection(settPg, "🛠  TIỆN ÍCH NHÂN VẬT", 2)
    mkToggle(sec2, "🌀  No Clip (xuyên tường / sàn)", "NoClip", nil, 1)
    mkToggle(sec2, "💨  Tăng tốc độ x2 (Speed Hack)", "Speed", function(state)
        if hum then hum.WalkSpeed = state and 32 or 16 end
    end, 2)
    mkToggle(sec2, "🦘  Nhảy vô hạn (Infinite Jump)", "InfJump", nil, 3)
    mkToggle(sec2, "💤  Anti AFK (không bị kick)", "AntiAFK", function(state)
        toggleAntiAFK(state)
    end, 4)

    local sec3 = mkSection(settPg, "📊  AUTO PHÂN STAT", 3)
    mkLbl(sec3, "Tự add stat Melee + Defense mỗi 2 giây", 1)
    mkToggle(sec3, "⚔  Auto Add Stat", "AutoStat", function(state)
        if state then task.spawn(autoStatLoop) end
    end, 2)

    local sec4 = mkSection(settPg, "⚙  ACTIONS", 4)
    mkBtn(sec4, "🔄  Rejoin Server", 1, function()
        safe(function()
            game:GetService("TeleportService"):Teleport(game.PlaceId, lp)
        end)
    end)
    mkBtn(sec4, "💀  Tự Kill Character", 2, function()
        if hum then hum.Health = 0 end
    end)
    mkBtn(sec4, "🧹  Destroy GUI (tắt hẳn)", 3, function()
        gui:Destroy()
    end)
end

-- ═════════════════════  ACTIVATE DEFAULT TAB  ══════════════════
switchTab("Farm")

-- ═════════════════════  BOOT LOG  ══════════════════════════════
print("╔══════════════════════════════════════╗")
print("║   🌊  HUP HẢI BÉ  •  VipBuff@2026   ║")
print("║   Script loaded ✓  —  mở menu để dùng║")
print("╚══════════════════════════════════════╝")
