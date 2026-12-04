-- ╔══════════════════════════════════════════════════════════════════╗
-- ║  HUP HẢI BÉ  V4  •  Blox Fruits  •  VipBuff@2026 PRO MAX       ║
-- ║  REWRITE V4: i18n VI/EN · zero signal leaks · loop nil-guards   ║
-- ║  PVP live list · Sky restore · AntiAFK clean · Heartbeat guard  ║
-- ╚══════════════════════════════════════════════════════════════════╝

-- ══════════════════════════════════════════════════════════════════
--  SECTION 1 — SERVICES & LOCALS
-- ══════════════════════════════════════════════════════════════════
local Players          = game:GetService("Players")
local RunService       = game:GetService("RunService")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local Lighting         = game:GetService("Lighting")
local RStorage         = game:GetService("ReplicatedStorage")
local lp               = Players.LocalPlayer

-- destroy previous instance
pcall(function()
    lp.PlayerGui:FindFirstChild("HUP_HAI_BE"):Destroy()
end)

-- ══════════════════════════════════════════════════════════════════
--  SECTION 2 — i18n DICTIONARY  (centralised, applied on switch)
-- ══════════════════════════════════════════════════════════════════
local LANG = "VI"  -- default

local T = {
    -- ── Tab labels ──────────────────────────────────────────────
    tab_farm    = { VI="⚔ FARM",        EN="⚔ FARM"       },
    tab_raid    = { VI="⚡ RAID",        EN="⚡ RAID"       },
    tab_pvp     = { VI="👊 PVP",         EN="👊 PVP"        },
    tab_sett    = { VI="⚙ CÀI",         EN="⚙ SETT"       },
    -- ── Farm tab ────────────────────────────────────────────────
    sec_autofarm        = { VI="⚔  AUTO FARM LEVEL",             EN="⚔  AUTO FARM LEVEL"           },
    lbl_mob_name        = { VI="Tên quái (tiếng Anh):",          EN="Mob name (English):"           },
    ph_mob_name         = { VI="vd: Forest Pirate, Zombie...",   EN="e.g. Forest Pirate, Zombie..."  },
    sec_quick_mob       = { VI="⚡  QUÁI GỢI Ý",                 EN="⚡  QUICK MOB LIST"             },
    sec_toggle_farm     = { VI="",                               EN=""                              },
    tog_autofarm        = { VI="🗡  Bật Auto Farm + Tự Gạt",     EN="🗡  Auto Farm + Attack"        },
    sec_loot            = { VI="📦  NHẶT ĐỒ",                   EN="📦  LOOT"                      },
    tog_autochest       = { VI="📦  Auto Nhặt Rương & Item",     EN="📦  Auto Collect Chest & Item" },
    tog_autofruit       = { VI="🍈  Auto Nhặt Trái Ác Quỷ",     EN="🍈  Auto Collect Devil Fruit"  },
    -- ── Raid tab ────────────────────────────────────────────────
    sec_autoraid        = { VI="⚡  AUTO RAID",                  EN="⚡  AUTO RAID"                 },
    lbl_pick_sea        = { VI="Chọn biển raid:",                EN="Select raid sea:"              },
    btn_sea_c2          = { VI="🏝  Biển 2 — Second Sea",        EN="🏝  Sea 2 — Second Sea"        },
    btn_sea_c3          = { VI="🌋  Biển 3 — Third Sea",         EN="🌋  Sea 3 — Third Sea"         },
    btn_join_raid       = { VI="⚡  Đi Raid Ngay",              EN="⚡  Join Raid Now"              },
    tog_autoraid        = { VI="🔄  Auto Farm Raid (loop)",      EN="🔄  Auto Farm Raid (loop)"     },
    sec_raid_note       = { VI="ℹ  GHI CHÚ",                    EN="ℹ  NOTES"                     },
    lbl_raid_c2         = { VI="• C2: Raid Chip → Mysterious Scientist", EN="• C2: Raid Chip → Mysterious Scientist" },
    lbl_raid_c3         = { VI="• C3: Raid Chip V2 → Arowe (Floating Turtle)", EN="• C3: Raid Chip V2 → Arowe (Floating Turtle)" },
    lbl_raid_tip        = { VI="• Script tự tp + join + farm boss", EN="• Script auto tp + join + farm boss" },
    -- ── PVP tab ─────────────────────────────────────────────────
    sec_pvp             = { VI="👊  AUTO PVP / COMBO",           EN="👊  AUTO PVP / COMBO"          },
    lbl_pvp_target      = { VI="Tên player (trống = gần nhất):", EN="Player name (empty = nearest):" },
    ph_pvp_name         = { VI="Nhập tên player...",             EN="Enter player name..."          },
    tog_autopvp         = { VI="🎯  Auto Teleport + Tấn Công",   EN="🎯  Auto Teleport + Attack"    },
    tog_autocombo       = { VI="💥  Auto Combo M1 M1 M1 Z X C V",EN="💥  Auto Combo M1 M1 M1 Z X C V"},
    sec_pvp_list        = { VI="👥  DANH SÁCH SERVER",           EN="👥  SERVER PLAYER LIST"        },
    btn_refresh_list    = { VI="↻  Làm mới danh sách",          EN="↻  Refresh List"               },
    -- ── Settings tab ────────────────────────────────────────────
    sec_fixlag          = { VI="🚀  FIX LAG MÁY YẾU",           EN="🚀  FIX LAG (Weak Device)"     },
    tog_fixlag          = { VI="⚡  Fix Lag Cực Mạnh (tắt VFX/shadow)", EN="⚡  Max Lag Fix (disable VFX/shadow)" },
    lbl_sky_note        = { VI="Sky được ẩn tạm, bật lại thì restore", EN="Sky is hidden; restored when disabled" },
    lbl_desc_note       = { VI="DescendantAdded chỉ 1 kết nối, tắt ngắt đúng", EN="DescendantAdded: 1 conn, properly disconnected on off" },
    sec_char_util       = { VI="🛠  TIỆN ÍCH NHÂN VẬT",         EN="🛠  CHARACTER UTILITY"         },
    tog_noclip          = { VI="🌀  No Clip (xuyên tường)",      EN="🌀  No Clip (walk through walls)" },
    tog_speed           = { VI="💨  Speed Hack x2",              EN="💨  Speed Hack x2"             },
    tog_infjump         = { VI="🦘  Infinite Jump",              EN="🦘  Infinite Jump"             },
    tog_god             = { VI="❤️  God Mode (không chết)",      EN="❤️  God Mode (no death)"       },
    tog_antiafk         = { VI="💤  Anti AFK",                   EN="💤  Anti AFK"                  },
    sec_autostat        = { VI="📊  AUTO PHÂN STAT",             EN="📊  AUTO STAT ALLOCATION"      },
    lbl_stat_desc       = { VI="Dùng CommF_ thật — chọn loại stat:", EN="Uses real CommF_ — select stat type:" },
    tog_autostat        = { VI="⚔  Auto Add Stat (mỗi 2 giây)", EN="⚔  Auto Add Stat (every 2s)"  },
    sec_actions         = { VI="⚙  ACTIONS",                    EN="⚙  ACTIONS"                   },
    btn_rejoin          = { VI="🔄  Rejoin Server",              EN="🔄  Rejoin Server"             },
    btn_kill            = { VI="💀  Tự Kill Character",          EN="💀  Self-Kill Character"       },
    btn_rescan          = { VI="🔃  Rescan Remote CommF_",       EN="🔃  Rescan Remote CommF_"      },
    btn_destroy         = { VI="🧹  Destroy GUI",                EN="🧹  Destroy GUI"               },
    sec_language        = { VI="🌐  NGÔN NGỮ / LANGUAGE",       EN="🌐  NGÔN NGỮ / LANGUAGE"       },
    btn_lang_vi         = { VI="🇻🇳  Tiếng Việt",               EN="🇻🇳  Tiếng Việt"              },
    btn_lang_en         = { VI="🇬🇧  English",                  EN="🇬🇧  English"                 },
    -- ── Loading screen ──────────────────────────────────────────
    load_step1          = { VI="Kết nối Roblox...",              EN="Connecting to Roblox..."       },
    load_step2          = { VI="Tải dữ liệu nhân vật...",        EN="Loading character data..."     },
    load_step3          = { VI="Tìm remote CommF_ thật...",      EN="Locating real CommF_ remote..." },
    load_step4          = { VI="Khởi tạo i18n VI/EN...",         EN="Initialising i18n VI/EN..."    },
    load_step5          = { VI="Fix AntiAFK & connections...",   EN="Fix AntiAFK & connections..."  },
    load_step6          = { VI="Dọn rò rỉ DescendantAdded...",  EN="Cleaning DescendantAdded leak..." },
    load_step7          = { VI="Xây dựng giao diện Cyber V4...", EN="Building Cyber V4 interface..." },
    load_step8          = { VI="Hoàn tất — READY ✓",            EN="Complete — READY ✓"           },
}

-- translate helper: returns string for current LANG
local function tr(key)
    local entry = T[key]
    if not entry then return "[?"..key.."?]" end
    return entry[LANG] or entry["VI"] or ""
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 3 — STATE TABLE
-- ══════════════════════════════════════════════════════════════════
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
    SpeedVal    = 32,
    InfJump     = false,
    AntiAFK     = false,
    AutoStat    = false,
    StatType    = "Melee",
    God         = false,
}

-- Loop generation tokens: a loop runs only while Tasks[name] == its own gen id
local Tasks = {}
local function newGen(name)
    local g = (type(Tasks[name]) == "number" and Tasks[name] or 0) + 1
    Tasks[name] = g
    return g
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 4 — CHARACTER HELPERS
-- ══════════════════════════════════════════════════════════════════
local char, hrp, hum

local function initChar(c)
    c = c or lp.Character or lp.CharacterAdded:Wait()
    local r = c:WaitForChild("HumanoidRootPart", 10)
    local h = c:WaitForChild("Humanoid", 10)
    -- stale respawn: a newer character already took over
    if lp.Character ~= c then return end
    char, hrp, hum = c, r, h
end
initChar()

local connChar = lp.CharacterAdded:Connect(function(c)
    task.wait(0.4)
    initChar(c)
    -- re-apply walk speed if Speed was on before respawn
    if S.Speed and hum then hum.WalkSpeed = S.SpeedVal end
end)

-- ══════════════════════════════════════════════════════════════════
--  SECTION 5 — SAFE WRAPPER
-- ══════════════════════════════════════════════════════════════════
local function safe(fn, ...) return pcall(fn, ...) end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 6 — TELEPORT
-- ══════════════════════════════════════════════════════════════════
local function tp(pos)
    if not hrp then return end
    safe(function()
        hrp.CFrame = CFrame.new(pos + Vector3.new(0, 3.5, 0))
    end)
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 7 — VIRTUAL INPUT (VIM) + FALLBACK
-- ══════════════════════════════════════════════════════════════════
local VIM = nil
safe(function() VIM = game:GetService("VirtualInputManager") end)

local function clickM1()
    if VIM then
        safe(function()
            VIM:SendMouseButtonEvent(0, 0, 0, true,  game, 1)
            task.wait(0.05)
            VIM:SendMouseButtonEvent(0, 0, 0, false, game, 1)
        end)
    end
    -- fallback: activate equipped tool
    safe(function()
        local tool = char and char:FindFirstChildWhichIsA("Tool")
        if tool then tool:Activate() end
    end)
end

local function pressKey(key)
    if VIM then
        safe(function()
            VIM:SendKeyEvent(true,  key, false, game)
            task.wait(0.07)
            VIM:SendKeyEvent(false, key, false, game)
        end)
    else
        safe(function()
            local tool = char and char:FindFirstChildWhichIsA("Tool")
            if tool then tool:Activate() end
        end)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 8 — REMOTE FINDER
-- ══════════════════════════════════════════════════════════════════
local CommF_, CommE_

local function findRealRemotes()
    CommF_ = nil; CommE_ = nil
    local rem = RStorage:FindFirstChild("Remotes")
    if rem then
        CommF_ = rem:FindFirstChild("CommF_")
        CommE_ = rem:FindFirstChild("CommE_")
    end
    if not CommF_ then
        for _, v in ipairs(RStorage:GetDescendants()) do
            if v:IsA("RemoteFunction") and v.Name:find("Comm") then
                CommF_ = v; break
            end
        end
    end
    if not CommE_ then
        for _, v in ipairs(RStorage:GetDescendants()) do
            if v:IsA("RemoteEvent") and v.Name:find("Comm") then
                CommE_ = v; break
            end
        end
    end
end
findRealRemotes()

local function fireF(...)
    local f = CommF_
    if f then
        local args = table.pack(...)
        safe(function() return f:InvokeServer(table.unpack(args, 1, args.n)) end)
    end
end
local function fireE(...)
    local e = CommE_
    if e then
        local args = table.pack(...)
        safe(function() e:FireServer(table.unpack(args, 1, args.n)) end)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 9 — MOB FINDER
-- ══════════════════════════════════════════════════════════════════
local function inPlayerChar(obj)
    local m = obj
    while m and m ~= workspace do
        if Players:GetPlayerFromCharacter(m) then return true end
        m = m.Parent
    end
    return false
end

local MOB_FOLDERS = {
    "Enemies","SeaEnemies","RaidEnemies",
    "BossEnemies","StrongEnemies","NPCFolder",
    "MapEnemies","IslandEnemies"
}

-- Fallback full-workspace scan is throttled: after an empty scan it is skipped
-- for FALLBACK_COOLDOWN seconds. A mob found by the fallback is cached.
local FALLBACK_COOLDOWN = 2
local fbNextScan = 0
local fbCache, fbName = nil, ""

local function findMob(name)
    if not hrp then return nil end
    local best, bestD = nil, math.huge
    local nameLow = name:lower()
    local function tryMob(mob)
        if not mob.Name:lower():find(nameLow, 1, true) then return end
        if inPlayerChar(mob) then return end   -- never target player characters
        local mHrp = mob:FindFirstChild("HumanoidRootPart")
        local mHum = mob:FindFirstChildOfClass("Humanoid")
        if not (mHrp and mHum and mHum.Health > 0) then return end
        local d = (hrp.Position - mHrp.Position).Magnitude
        if d < bestD then bestD = d; best = mob end
    end
    -- mob name changed -> drop cache and allow an immediate scan
    if fbName ~= nameLow then fbName = nameLow; fbCache = nil; fbNextScan = 0 end
    for _, fn in ipairs(MOB_FOLDERS) do
        local folder = workspace:FindFirstChild(fn)
        if folder then
            for _, mob in ipairs(folder:GetChildren()) do tryMob(mob) end
        end
    end
    if not best and fbCache and fbCache.Parent then tryMob(fbCache) end
    if not best and os.clock() >= fbNextScan then
        for _, mob in ipairs(workspace:GetDescendants()) do
            if mob:IsA("Model") then tryMob(mob) end
        end
        if best then
            fbCache = best
        else
            fbCache = nil
            fbNextScan = os.clock() + FALLBACK_COOLDOWN
        end
    end
    return best
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 10 — ATTACK
-- ══════════════════════════════════════════════════════════════════
local function attack(target)
    if not target or not hrp then return end
    local mHrp = target:FindFirstChild("HumanoidRootPart")
    if not mHrp then return end
    safe(function() hrp.CFrame = CFrame.lookAt(hrp.Position, mHrp.Position) end)
    fireF("Attack",  target, mHrp.Position)
    fireF("DmgNPC",  target)
    fireF("NpcHit",  target, mHrp.Position)
    fireE("Attack",  target)
    clickM1()
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 11 — AUTO FARM LOOP
-- ══════════════════════════════════════════════════════════════════
local function farmLoop()
    local gen = newGen("farm")
    while Tasks.farm == gen and S.AutoFarm do
        safe(function()
            if not (char and hrp) then return end
            local mob = findMob(S.SelectedMob)
            if not mob then return end
            local mHrp = mob:FindFirstChild("HumanoidRootPart")
            local mHum = mob:FindFirstChildOfClass("Humanoid")
            if not (mHrp and mHum and mHum.Health > 0) then return end
            tp(mHrp.Position + Vector3.new(math.random(-2,2), 3, math.random(-2,2)))
            task.wait(0.1)
            attack(mob)
        end)
        task.wait(0.08)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 12 — FIX LAG
--  Sky is reparented to nil (hidden) and restored — not Destroyed.
--  One DescendantAdded connection, stored and disconnected on off.
-- ══════════════════════════════════════════════════════════════════
local lagBackup   = setmetatable({}, { __mode = "k" })
local lagDescConn = nil
local hiddenSky   = nil
local lightBackup = nil

local function fixLag(on)
    if on then
        if not lightBackup then
            lightBackup = {
                GlobalShadows = Lighting.GlobalShadows,
                FogEnd        = Lighting.FogEnd,
                Brightness    = Lighting.Brightness,
                fx            = {},
                atm           = nil,
            }
        end
        safe(function() settings().Rendering.QualityLevel = 1 end)
        Lighting.GlobalShadows = false
        Lighting.FogEnd        = 999999
        Lighting.Brightness    = 0.8
        safe(function()
            local atm = Lighting:FindFirstChildOfClass("Atmosphere")
            if atm then
                if not lightBackup.atm then
                    lightBackup.atm = { obj = atm, Density = atm.Density, Haze = atm.Haze, Glare = atm.Glare }
                end
                atm.Density = 0; atm.Haze = 0; atm.Glare = 0
            end
            for _, ef in ipairs(Lighting:GetChildren()) do
                if ef:IsA("BlurEffect") or ef:IsA("SunRaysEffect")
                or ef:IsA("BloomEffect") or ef:IsA("ColorCorrectionEffect")
                or ef:IsA("DepthOfFieldEffect") then
                    if lightBackup.fx[ef] == nil then lightBackup.fx[ef] = ef.Enabled end
                    ef.Enabled = false
                end
            end
            -- hide Sky without destroying it
            local sky = Lighting:FindFirstChildOfClass("Sky")
            if sky and not hiddenSky then
                hiddenSky = sky
                sky.Parent = nil
            end
        end)
        for _, obj in ipairs(workspace:GetDescendants()) do
            safe(function()
                if obj:IsA("ParticleEmitter") or obj:IsA("Trail")
                or obj:IsA("Beam") or obj:IsA("Smoke")
                or obj:IsA("Fire")  or obj:IsA("Sparkles") then
                    lagBackup[obj] = { Enabled = obj.Enabled }
                    obj.Enabled = false
                elseif obj:IsA("Decal") or obj:IsA("Texture") then
                    lagBackup[obj] = { Transparency = obj.Transparency }
                    obj.Transparency = 1
                elseif obj:IsA("BasePart") and not obj:IsA("Terrain") then
                    local b = lagBackup[obj] or {}
                    lagBackup[obj] = b
                    b.CastShadow = obj.CastShadow
                    obj.CastShadow = false
                    if not (char and obj:IsDescendantOf(char)) then
                        b.Material   = obj.Material
                        obj.Material = Enum.Material.SmoothPlastic
                    end
                elseif obj:IsA("PointLight") or obj:IsA("SurfaceLight") or obj:IsA("SpotLight") then
                    lagBackup[obj] = { Enabled = obj.Enabled }
                    obj.Enabled = false
                end
            end)
        end
        -- single connection, stored for clean disconnect
        if lagDescConn then lagDescConn:Disconnect() end
        lagDescConn = workspace.DescendantAdded:Connect(function(obj)
            if not S.FixLag then return end
            safe(function()
                if obj:IsA("ParticleEmitter") or obj:IsA("Trail")
                or obj:IsA("Fire") or obj:IsA("Sparkles") then
                    obj.Enabled = false
                end
            end)
        end)
    else
        -- restore rendering
        safe(function() settings().Rendering.QualityLevel = Enum.QualityLevel.Automatic end)
        if lagDescConn then lagDescConn:Disconnect(); lagDescConn = nil end
        if lightBackup then
            local lb = lightBackup
            safe(function()
                Lighting.GlobalShadows = lb.GlobalShadows
                Lighting.FogEnd        = lb.FogEnd
                Lighting.Brightness    = lb.Brightness
                if lb.atm and lb.atm.obj then
                    lb.atm.obj.Density = lb.atm.Density
                    lb.atm.obj.Haze    = lb.atm.Haze
                    lb.atm.obj.Glare   = lb.atm.Glare
                end
                for ef, en in pairs(lb.fx) do ef.Enabled = en end
            end)
            lightBackup = nil
        else
            Lighting.GlobalShadows = true
        end
        if hiddenSky then
            hiddenSky.Parent = Lighting
            hiddenSky = nil
        end
        for obj, props in pairs(lagBackup) do
            safe(function()
                for k, v in pairs(props) do obj[k] = v end
            end)
        end
        table.clear(lagBackup)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 13 — CHEST LOOP
-- ══════════════════════════════════════════════════════════════════
local CHEST_KW = { "chest","treasure","drop","loot","bag","crate","box" }
local function isChest(obj)
    local n = obj.Name:lower()
    for _, kw in ipairs(CHEST_KW) do if n:find(kw) then return true end end
    return false
end

local function chestLoop()
    local gen = newGen("chest")
    while Tasks.chest == gen and S.AutoChest do
        safe(function()
            if not (char and hrp) then return end
            for _, obj in ipairs(workspace:GetDescendants()) do
                if not (Tasks.chest == gen and S.AutoChest) then break end
                if obj:IsA("Model") and isChest(obj) and not inPlayerChar(obj) then
                    local part = obj:FindFirstChildOfClass("BasePart")
                    if part then
                        tp(part.Position); task.wait(0.25)
                        fireF("CollectItem", obj)
                        fireF("OpenChest",   obj)
                        fireE("Loot",        obj)
                    end
                end
            end
        end)
        task.wait(0.8)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 14 — FRUIT LOOP
-- ══════════════════════════════════════════════════════════════════
local FRUIT_KW = {
    "Fruit","Mera","Gura","Ito","Nika","Dough","Dragon","Leopard",
    "Rumble","Venom","Buddha","Phoenix","Magma","Ice","String",
    "Gravity","Quake","Dark","Light","Bomb","Spike","Smoke",
    "Flame","Barrier","Revive","Love","Door","Paw","Gas",
    "Yami","Kilo","Chop","Float","Ghost","Rubber","Blizzard",
    "Spin","Spring","Falcon","Sand","Control","Shadow","Mammoth"
}
local function isFruit(obj)
    if not (obj:IsA("Model") or obj:IsA("Tool") or obj:IsA("BasePart")) then return false end
    for _, kw in ipairs(FRUIT_KW) do
        if obj.Name:find(kw) then return true end
    end
    return false
end

local function fruitLoop()
    local gen = newGen("fruit")
    while Tasks.fruit == gen and S.AutoFruit do
        safe(function()
            if not (char and hrp) then return end
            local list, seen = {}, {}
            local folder = workspace:FindFirstChild("Fruits")
                        or workspace:FindFirstChild("DevilFruits")
                        or workspace:FindFirstChild("MapItems")
            if folder then
                for _, f in ipairs(folder:GetChildren()) do
                    if not seen[f] then seen[f] = true; table.insert(list, f) end
                end
            end
            for _, obj in ipairs(workspace:GetDescendants()) do
                if not seen[obj] and isFruit(obj) and not inPlayerChar(obj) then
                    seen[obj] = true
                    table.insert(list, obj)
                end
            end
            for _, fruit in ipairs(list) do
                if not (Tasks.fruit == gen and S.AutoFruit) then break end
                if fruit and fruit.Parent then
                    local part = fruit:FindFirstChild("Handle")
                             or fruit:FindFirstChildOfClass("BasePart")
                             or (fruit:IsA("BasePart") and fruit or nil)
                    if part then
                        tp(part.Position); task.wait(0.4)
                        fireF("EatFruit",     fruit)
                        fireF("CollectFruit", fruit)
                        fireE("GetFruit",     fruit)
                        safe(function()
                            hrp.CFrame = CFrame.new(part.Position + Vector3.new(0,1,0))
                        end)
                    end
                end
            end
        end)
        task.wait(1.5)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 15 — RAID
-- ══════════════════════════════════════════════════════════════════
local RAID_INFO = {
    C2 = { pos = Vector3.new(922, 36, 1340),     npc = "Mysterious Scientist" },
    C3 = { pos = Vector3.new(-6671, 299, -4817), npc = "Arowe"               },
}

local function joinRaid(sea)
    local info = RAID_INFO[sea]
    if not info then return end
    tp(info.pos); task.wait(1.5)
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj.Name == info.npc then
            local nHrp = obj:FindFirstChild("HumanoidRootPart")
                      or (obj:IsA("BasePart") and obj)
            if nHrp then tp(nHrp.Position); task.wait(0.5) end
        end
    end
    fireF("JoinRaid"); fireF("StartRaid")
    fireF("RequestRaid"); fireF("EnterRaid")
end

local function raidFarmLoop()
    local gen = newGen("raid")
    while Tasks.raid == gen and S.AutoRaid do
        safe(function()
            if not (char and hrp) then return end
            for _, fn in ipairs({"RaidEnemies","Enemies","MapEnemies"}) do
                local folder = workspace:FindFirstChild(fn)
                if folder then
                    for _, mob in ipairs(folder:GetChildren()) do
                        if not (Tasks.raid == gen and S.AutoRaid) then return end
                        local mHrp = mob:FindFirstChild("HumanoidRootPart")
                        local mHum = mob:FindFirstChildOfClass("Humanoid")
                        if mHrp and mHum and mHum.Health > 0 and not Players:GetPlayerFromCharacter(mob) then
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

-- ══════════════════════════════════════════════════════════════════
--  SECTION 16 — PVP / COMBO
-- ══════════════════════════════════════════════════════════════════
local COMBO = {
    { t="m1" }, { t="m1" }, { t="m1" },
    { t="key", k=Enum.KeyCode.Z },
    { t="key", k=Enum.KeyCode.X },
    { t="key", k=Enum.KeyCode.C },
    { t="key", k=Enum.KeyCode.V },
    { t="key", k=Enum.KeyCode.F },
}

local function doCombo(gen)
    for _, step in ipairs(COMBO) do
        -- early exit: PVP or Combo turned off (or PVP loop superseded) -> stop at once
        if not S.AutoPVP or not S.AutoCombo then break end
        if gen and Tasks.pvp ~= gen then break end
        if step.t == "m1" then clickM1()
        else pressKey(step.k) end
        task.wait(0.09)
    end
end

-- findPlayer: exact name match if given, nearest alive otherwise
local function findPlayer(name)
    if not hrp then return nil end
    local best, bestD = nil, math.huge
    local nameLow = (name or ""):lower()
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= lp and plr.Character then
            local pHrp = plr.Character:FindFirstChild("HumanoidRootPart")
            local pHum = plr.Character:FindFirstChildOfClass("Humanoid")
            if pHrp and pHum and pHum.Health > 0 then
                if nameLow == "" then
                    local d = (hrp.Position - pHrp.Position).Magnitude
                    if d < bestD then bestD = d; best = plr end
                elseif plr.Name:lower():find(nameLow, 1, true) then
                    return plr
                end
            end
        end
    end
    return best
end

local function pvpLoop()
    local gen = newGen("pvp")
    while Tasks.pvp == gen and S.AutoPVP do
        safe(function()
            if not (char and hrp) then return end
            local target = findPlayer(S.PVPTarget)
            if not (target and target.Character) then return end
            local tHrp = target.Character:FindFirstChild("HumanoidRootPart")
            local tHum = target.Character:FindFirstChildOfClass("Humanoid")
            if not (tHrp and tHum and tHum.Health > 0) then return end
            local behindPos = tHrp.Position + (tHrp.CFrame.LookVector * -2)
            tp(behindPos); task.wait(0.05)
            safe(function() hrp.CFrame = CFrame.lookAt(hrp.Position, tHrp.Position) end)
            task.wait(0.04)
            if S.AutoCombo then doCombo(gen) end
        end)
        task.wait(0.08)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 17 — PASSIVE CONNECTIONS (NoClip, InfJump, Speed, God)
--  All stored so they can be disconnected when GUI is destroyed.
-- ══════════════════════════════════════════════════════════════════
local connStep = RunService.Stepped:Connect(function()
    if S.NoClip and char then
        safe(function()
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then part.CanCollide = false end
            end
        end)
    end
end)

local connJump = UserInputService.JumpRequest:Connect(function()
    if S.InfJump and hum then
        safe(function() hum:ChangeState(Enum.HumanoidStateType.Jumping) end)
    end
end)

local connHB = RunService.Heartbeat:Connect(function()
    if not hum then return end
    if S.Speed then hum.WalkSpeed = S.SpeedVal
    else
        -- only reset if not currently forced by Speed toggle
        if hum.WalkSpeed == S.SpeedVal and not S.Speed then
            hum.WalkSpeed = 16
        end
    end
    if S.God then hum.Health = hum.MaxHealth end
end)

-- ══════════════════════════════════════════════════════════════════
--  SECTION 18 — ANTI AFK
--  afkConn stored; always disconnected before re-creating.
-- ══════════════════════════════════════════════════════════════════
local afkConn = nil
local function toggleAntiAFK(on)
    if afkConn then afkConn:Disconnect(); afkConn = nil end
    if on then
        afkConn = lp.Idled:Connect(function()
            safe(function()
                local vu  = game:GetService("VirtualUser")
                local cam = workspace.CurrentCamera
                local cf  = cam and cam.CFrame or CFrame.new()
                vu:Button2Down(Vector2.zero, cf)
                task.wait(1)
                vu:Button2Up(Vector2.zero, cf)
            end)
        end)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 19 — AUTO STAT LOOP
-- ══════════════════════════════════════════════════════════════════
local STAT_MAP = { Melee="Melee", Defense="Defense", Sword="Sword", Gun="Gun", Fruit="Fruit" }

local function autoStatLoop()
    local gen = newGen("stat")
    while Tasks.stat == gen and S.AutoStat do
        safe(function() fireF("AddStat", STAT_MAP[S.StatType] or "Melee") end)
        task.wait(2)
    end
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 20 — COLOUR PALETTE
-- ══════════════════════════════════════════════════════════════════
local C = {
    bg         = Color3.fromRGB(4,   4,  12),
    panel      = Color3.fromRGB(10,   8,  22),
    tabOff     = Color3.fromRGB(20,  14,  40),
    tabOn      = Color3.fromRGB(0,  180, 255),
    btnOff     = Color3.fromRGB(14,  10,  28),
    btnOn      = Color3.fromRGB(0,  160, 240),
    accent     = Color3.fromRGB(0,  200, 255),
    accent2    = Color3.fromRGB(180,  0, 255),
    textDim    = Color3.fromRGB(100, 130, 160),
    textBright = Color3.fromRGB(200, 230, 255),
    white      = Color3.fromRGB(255, 255, 255),
    red        = Color3.fromRGB(220,  40,  40),
    green      = Color3.fromRGB(0,   220,  80),
    pillOff    = Color3.fromRGB(30,  30,  55),
    pillOn     = Color3.fromRGB(0,  180, 255),
    hdr        = Color3.fromRGB(0,   20,  50),
}

-- ══════════════════════════════════════════════════════════════════
--  SECTION 21 — SCREENGUI
-- ══════════════════════════════════════════════════════════════════
local gui = Instance.new("ScreenGui")
gui.Name           = "HUP_HAI_BE"
gui.ResetOnSpawn   = false
gui.DisplayOrder   = 999
gui.IgnoreGuiInset = true
gui.Parent         = lp:WaitForChild("PlayerGui")

-- cleanup registered immediately so a destroy during loading never leaks
local connFPS, connDragF, connDragW
gui.Destroying:Connect(function()
    -- stop all loops
    for k in pairs(Tasks) do Tasks[k]=false end
    S.AutoFarm=false; S.AutoChest=false; S.AutoFruit=false
    S.AutoRaid=false; S.AutoPVP=false; S.AutoStat=false
    -- disconnect passive connections
    pcall(function() connStep:Disconnect() end)
    pcall(function() connJump:Disconnect() end)
    pcall(function() connHB:Disconnect()   end)
    pcall(function() connChar:Disconnect() end)
    if connFPS   then pcall(function() connFPS:Disconnect()   end) end
    if connDragF then pcall(function() connDragF:Disconnect() end) end
    if connDragW then pcall(function() connDragW:Disconnect() end) end
    -- restore fix-lag state + sky + watcher
    if S.FixLag then pcall(fixLag, false) end
    if lagDescConn then pcall(function() lagDescConn:Disconnect() end); lagDescConn=nil end
    if hiddenSky then pcall(function() hiddenSky.Parent=Lighting end); hiddenSky=nil end
    -- restore walk speed (Heartbeat no longer does it)
    if S.Speed and hum then pcall(function() hum.WalkSpeed = 16 end) end
    -- disconnect antiafk
    if afkConn then pcall(function() afkConn:Disconnect() end); afkConn=nil end
end)

-- ══════════════════════════════════════════════════════════════════
--  SECTION 22 — LOADING SCREEN
-- ══════════════════════════════════════════════════════════════════
local loadScrn = Instance.new("Frame", gui)
loadScrn.Size             = UDim2.new(1,0,1,0)
loadScrn.BackgroundColor3 = Color3.fromRGB(2,2,8)
loadScrn.BorderSizePixel  = 0
loadScrn.ZIndex           = 200

local scanLine = Instance.new("Frame", loadScrn)
scanLine.Size                   = UDim2.new(1,0,0,2)
scanLine.BackgroundColor3       = Color3.fromRGB(0,180,255)
scanLine.BackgroundTransparency = 0.7
scanLine.BorderSizePixel        = 0
scanLine.ZIndex                 = 201

local loadLogo = Instance.new("TextLabel", loadScrn)
loadLogo.Size                   = UDim2.new(0,360,0,60)
loadLogo.Position               = UDim2.new(0.5,-180,0.33,0)
loadLogo.BackgroundTransparency = 1
loadLogo.Text                   = "🌊  HUP HẢI BÉ"
loadLogo.TextColor3             = Color3.fromRGB(0,220,255)
loadLogo.Font                   = Enum.Font.GothamBold
loadLogo.TextSize               = 36
loadLogo.ZIndex                 = 202

local loadSub = Instance.new("TextLabel", loadScrn)
loadSub.Size                   = UDim2.new(0,360,0,22)
loadSub.Position               = UDim2.new(0.5,-180,0.33,64)
loadSub.BackgroundTransparency = 1
loadSub.Text                   = "VipBuff@2026  •  PRO MAX ULTRA  •  V4"
loadSub.TextColor3             = Color3.fromRGB(0,120,180)
loadSub.Font                   = Enum.Font.Gotham
loadSub.TextSize               = 12
loadSub.ZIndex                 = 202

local barTrack = Instance.new("Frame", loadScrn)
barTrack.Size             = UDim2.new(0,300,0,6)
barTrack.Position         = UDim2.new(0.5,-150,0.60,0)
barTrack.BackgroundColor3 = Color3.fromRGB(10,20,40)
barTrack.BorderSizePixel  = 0
barTrack.ZIndex           = 202
Instance.new("UICorner", barTrack).CornerRadius = UDim.new(1,0)

local barFill = Instance.new("Frame", barTrack)
barFill.Size             = UDim2.new(0,0,1,0)
barFill.BackgroundColor3 = Color3.fromRGB(0,200,255)
barFill.BorderSizePixel  = 0
barFill.ZIndex           = 203
Instance.new("UICorner", barFill).CornerRadius = UDim.new(1,0)
local barGrad = Instance.new("UIGradient", barFill)
barGrad.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0,150,255)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(180,0,255)),
}

local loadStatus = Instance.new("TextLabel", loadScrn)
loadStatus.Size                   = UDim2.new(0,300,0,20)
loadStatus.Position               = UDim2.new(0.5,-150,0.60,12)
loadStatus.BackgroundTransparency = 1
loadStatus.Text                   = tr("load_step1")
loadStatus.TextColor3             = Color3.fromRGB(0,180,255)
loadStatus.Font                   = Enum.Font.Gotham
loadStatus.TextSize               = 11
loadStatus.ZIndex                 = 202

local loadPct = Instance.new("TextLabel", loadScrn)
loadPct.Size                   = UDim2.new(0,300,0,20)
loadPct.Position               = UDim2.new(0.5,-150,0.60,-22)
loadPct.BackgroundTransparency = 1
loadPct.Text                   = "0%"
loadPct.TextColor3             = Color3.fromRGB(0,220,255)
loadPct.Font                   = Enum.Font.GothamBold
loadPct.TextSize               = 13
loadPct.ZIndex                 = 202

-- loading screen is alive only while both gui and loadScrn are still parented
local function loadAlive()
    return gui.Parent ~= nil and loadScrn.Parent ~= nil
end

task.spawn(function()
    while loadAlive() do
        TweenService:Create(scanLine, TweenInfo.new(1.8,Enum.EasingStyle.Linear), {
            Position = UDim2.new(0,0,1,0)
        }):Play()
        task.wait(1.8)
        if not loadAlive() then break end
        scanLine.Position = UDim2.new(0,0,0,0)
    end
end)

local loadSteps = {
    { key="load_step1", pct=0.12 },
    { key="load_step2", pct=0.26 },
    { key="load_step3", pct=0.42 },
    { key="load_step4", pct=0.55 },
    { key="load_step5", pct=0.68 },
    { key="load_step6", pct=0.80 },
    { key="load_step7", pct=0.92 },
    { key="load_step8", pct=1.00 },
}
for _, step in ipairs(loadSteps) do
    if not loadAlive() then return end
    TweenService:Create(barFill, TweenInfo.new(0.32,Enum.EasingStyle.Quad), {
        Size = UDim2.new(step.pct,0,1,0)
    }):Play()
    loadStatus.Text = tr(step.key)
    loadPct.Text    = math.floor(step.pct*100).."%"
    task.wait(0.35)
    if not loadAlive() then return end
end
task.wait(0.3)
if not loadAlive() then return end
TweenService:Create(loadScrn, TweenInfo.new(0.5), {BackgroundTransparency=1}):Play()
for _, v in ipairs(loadScrn:GetDescendants()) do
    safe(function()
        if v:IsA("TextLabel") then
            TweenService:Create(v,TweenInfo.new(0.4),{TextTransparency=1}):Play()
        end
        TweenService:Create(v,TweenInfo.new(0.4),{BackgroundTransparency=1}):Play()
    end)
end
task.wait(0.5)
if not loadAlive() then return end
loadScrn:Destroy()

-- ══════════════════════════════════════════════════════════════════
--  SECTION 23 — MAIN WINDOW
-- ══════════════════════════════════════════════════════════════════
local win = Instance.new("Frame", gui)
win.Size             = UDim2.new(0,324,0,460)
win.Position         = UDim2.new(0,10,0,50)
win.BackgroundColor3 = C.bg
win.BorderSizePixel  = 0
win.ClipsDescendants = true
Instance.new("UICorner", win).CornerRadius = UDim.new(0,14)

local winStroke = Instance.new("UIStroke", win)
winStroke.Color     = C.accent
winStroke.Thickness = 1.5
task.spawn(function()
    while win.Parent do
        TweenService:Create(winStroke,TweenInfo.new(1.2),{Color=C.accent2}):Play(); task.wait(1.2)
        if not win.Parent then break end
        TweenService:Create(winStroke,TweenInfo.new(1.2),{Color=C.accent}):Play();  task.wait(1.2)
    end
end)

local bgGrad = Instance.new("UIGradient", win)
bgGrad.Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(4,4,16)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(2,2,8)),
}
bgGrad.Rotation = 135

-- HEADER
local hdr = Instance.new("Frame", win)
hdr.Size             = UDim2.new(1,0,0,50)
hdr.BackgroundColor3 = C.hdr
hdr.BorderSizePixel  = 0
Instance.new("UICorner", hdr).CornerRadius = UDim.new(0,14)
local hdrFix = Instance.new("Frame", hdr)
hdrFix.Size=UDim2.new(1,0,0,14); hdrFix.Position=UDim2.new(0,0,1,-14)
hdrFix.BackgroundColor3=C.hdr; hdrFix.BorderSizePixel=0
Instance.new("UIGradient", hdr).Color = ColorSequence.new{
    ColorSequenceKeypoint.new(0, Color3.fromRGB(0,40,80)),
    ColorSequenceKeypoint.new(1, Color3.fromRGB(0,10,30)),
}

local hdrDot = Instance.new("Frame", hdr)
hdrDot.Size=UDim2.new(0,10,0,10); hdrDot.Position=UDim2.new(0,10,0.5,-5)
hdrDot.BackgroundColor3=C.accent; hdrDot.BorderSizePixel=0
Instance.new("UICorner",hdrDot).CornerRadius=UDim.new(1,0)
task.spawn(function()
    while hdrDot.Parent do
        TweenService:Create(hdrDot,TweenInfo.new(0.6),{BackgroundColor3=C.accent2}):Play(); task.wait(0.6)
        if not hdrDot.Parent then break end
        TweenService:Create(hdrDot,TweenInfo.new(0.6),{BackgroundColor3=C.accent}):Play();  task.wait(0.6)
    end
end)

local hdrTitle = Instance.new("TextLabel", hdr)
hdrTitle.Size=UDim2.new(1,-110,0,26); hdrTitle.Position=UDim2.new(0,26,0,6)
hdrTitle.BackgroundTransparency=1; hdrTitle.Text="🌊  HUP HẢI BÉ  •  V4"
hdrTitle.TextColor3=C.textBright; hdrTitle.Font=Enum.Font.GothamBold
hdrTitle.TextSize=13; hdrTitle.TextXAlignment=Enum.TextXAlignment.Left

local hdrSub = Instance.new("TextLabel", hdr)
hdrSub.Size=UDim2.new(1,-110,0,16); hdrSub.Position=UDim2.new(0,26,0,30)
hdrSub.BackgroundTransparency=1; hdrSub.Text="VipBuff@2026  PRO MAX ULTRA"
hdrSub.TextColor3=C.accent; hdrSub.Font=Enum.Font.Gotham
hdrSub.TextSize=10; hdrSub.TextXAlignment=Enum.TextXAlignment.Left

local fpsLbl = Instance.new("TextLabel", hdr)
fpsLbl.Size=UDim2.new(0,60,0,20); fpsLbl.Position=UDim2.new(1,-100,0.5,-10)
fpsLbl.BackgroundTransparency=1; fpsLbl.Text="FPS: --"
fpsLbl.TextColor3=C.green; fpsLbl.Font=Enum.Font.GothamBold; fpsLbl.TextSize=11

local closeBtn = Instance.new("TextButton", hdr)
closeBtn.Size=UDim2.new(0,30,0,30); closeBtn.Position=UDim2.new(1,-36,0.5,-15)
closeBtn.BackgroundColor3=C.red; closeBtn.Text="✕"
closeBtn.TextColor3=C.white; closeBtn.Font=Enum.Font.GothamBold
closeBtn.TextSize=13; closeBtn.BorderSizePixel=0
Instance.new("UICorner",closeBtn).CornerRadius=UDim.new(0,6)

-- FLOAT BUTTON (shown when window is hidden)
local floatBtn = Instance.new("TextButton", gui)
floatBtn.Size=UDim2.new(0,48,0,48); floatBtn.Position=UDim2.new(0,10,0,10)
floatBtn.BackgroundColor3=C.hdr; floatBtn.Text="🌊"; floatBtn.TextSize=22
floatBtn.TextColor3=C.white; floatBtn.Font=Enum.Font.GothamBold
floatBtn.BorderSizePixel=0; floatBtn.Visible=false
Instance.new("UICorner",floatBtn).CornerRadius=UDim.new(0.5,0)
local floatStroke=Instance.new("UIStroke",floatBtn)
floatStroke.Color=C.accent; floatStroke.Thickness=1.5

-- DRAG — float button
local fDrag,fDSt,fDPs=false,nil,nil
floatBtn.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.Touch or i.UserInputType==Enum.UserInputType.MouseButton1 then
        fDrag=true; fDSt=i.Position; fDPs=floatBtn.Position
        i.Changed:Connect(function()
            if i.UserInputState==Enum.UserInputState.End then fDrag=false end
        end)
    end
end)
connDragF = UserInputService.InputChanged:Connect(function(i)
    if fDrag and (i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch) then
        local d=i.Position-fDSt
        floatBtn.Position=UDim2.new(fDPs.X.Scale,fDPs.X.Offset+d.X,fDPs.Y.Scale,fDPs.Y.Offset+d.Y)
    end
end)

closeBtn.MouseButton1Click:Connect(function() win.Visible=false; floatBtn.Visible=true  end)
floatBtn.MouseButton1Click:Connect(function() win.Visible=true;  floatBtn.Visible=false end)

-- DRAG — main window
local wDrag,wDIn,wDSt,wDPs=false,nil,nil,nil
hdr.InputBegan:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
        wDrag=true; wDSt=i.Position; wDPs=win.Position
        i.Changed:Connect(function()
            if i.UserInputState==Enum.UserInputState.End then wDrag=false end
        end)
    end
end)
hdr.InputChanged:Connect(function(i)
    if i.UserInputType==Enum.UserInputType.MouseMovement or i.UserInputType==Enum.UserInputType.Touch then
        wDIn=i
    end
end)
connDragW = UserInputService.InputChanged:Connect(function(i)
    if i==wDIn and wDrag then
        local d=i.Position-wDSt
        win.Position=UDim2.new(wDPs.X.Scale,wDPs.X.Offset+d.X,wDPs.Y.Scale,wDPs.Y.Offset+d.Y)
    end
end)

-- ══════════════════════════════════════════════════════════════════
--  SECTION 24 — TAB BAR + SCROLL
-- ══════════════════════════════════════════════════════════════════
local tabBar = Instance.new("Frame", win)
tabBar.Size=UDim2.new(1,-14,0,32); tabBar.Position=UDim2.new(0,7,0,54)
tabBar.BackgroundTransparency=1
local tabLayout=Instance.new("UIListLayout",tabBar)
tabLayout.FillDirection=Enum.FillDirection.Horizontal; tabLayout.Padding=UDim.new(0,4)

local scroll = Instance.new("ScrollingFrame", win)
scroll.Size=UDim2.new(1,-8,1,-92); scroll.Position=UDim2.new(0,4,0,90)
scroll.BackgroundTransparency=1; scroll.ScrollBarThickness=3
scroll.ScrollBarImageColor3=C.accent; scroll.CanvasSize=UDim2.new(0,0,0,0)
scroll.AutomaticCanvasSize=Enum.AutomaticSize.Y; scroll.BorderSizePixel=0
local scrollLayout=Instance.new("UIListLayout",scroll); scrollLayout.Padding=UDim.new(0,6)
local scrollPad=Instance.new("UIPadding",scroll)
scrollPad.PaddingLeft=UDim.new(0,4); scrollPad.PaddingRight=UDim.new(0,4)

local pages, tabBtns = {}, {}

local function switchTab(name)
    for _, pg in pairs(pages) do pg.Visible=false end
    if pages[name] then pages[name].Visible=true end
    for n, btn in pairs(tabBtns) do
        TweenService:Create(btn,TweenInfo.new(0.15),{BackgroundColor3=C.tabOff,TextColor3=C.textDim}):Play()
    end
    if tabBtns[name] then
        TweenService:Create(tabBtns[name],TweenInfo.new(0.15),{BackgroundColor3=C.tabOn,TextColor3=C.white}):Play()
    end
end

local function mkTab(id, labelKey)
    local page=Instance.new("Frame",scroll)
    page.Name=id; page.Size=UDim2.new(1,0,0,0)
    page.AutomaticSize=Enum.AutomaticSize.Y
    page.BackgroundTransparency=1; page.Visible=false
    local pl=Instance.new("UIListLayout",page); pl.Padding=UDim.new(0,5)
    pages[id]=page

    local btn=Instance.new("TextButton",tabBar)
    btn.Size=UDim2.new(0.235,-3,1,0); btn.BackgroundColor3=C.tabOff
    btn.Text=tr(labelKey); btn.TextColor3=C.textDim
    btn.Font=Enum.Font.GothamBold; btn.TextSize=10; btn.BorderSizePixel=0
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,6)
    tabBtns[id]=btn
    btn.MouseButton1Click:Connect(function() switchTab(id) end)
    return page, btn
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 25 — WIDGET BUILDERS
-- ══════════════════════════════════════════════════════════════════
local function mkSec(parent, titleKey, order)
    local sec=Instance.new("Frame",parent)
    sec.Size=UDim2.new(1,0,0,0); sec.AutomaticSize=Enum.AutomaticSize.Y
    sec.BackgroundColor3=C.panel; sec.BorderSizePixel=0; sec.LayoutOrder=order
    Instance.new("UICorner",sec).CornerRadius=UDim.new(0,10)
    local sk=Instance.new("UIStroke",sec); sk.Color=Color3.fromRGB(0,50,80); sk.Thickness=1
    local sl=Instance.new("UIListLayout",sec); sl.Padding=UDim.new(0,4)
    local sp=Instance.new("UIPadding",sec)
    sp.PaddingLeft=UDim.new(0,8); sp.PaddingRight=UDim.new(0,8)
    sp.PaddingTop=UDim.new(0,6); sp.PaddingBottom=UDim.new(0,6)
    local titleStr = titleKey ~= "" and tr(titleKey) or ""
    if titleStr ~= "" then
        local lbl=Instance.new("TextLabel",sec)
        lbl.Size=UDim2.new(1,0,0,16); lbl.BackgroundTransparency=1
        lbl.Text=titleStr; lbl.TextColor3=C.accent
        lbl.Font=Enum.Font.GothamBold; lbl.TextSize=10
        lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.LayoutOrder=0
        -- store for i18n refresh
        lbl:SetAttribute("i18n", titleKey)
    end
    return sec
end

-- mkLbl: accepts raw string (for static labels) OR a key string prefixed "@"
-- For i18n labels use mkLblK below
local function mkLbl(parent, text, order)
    local lbl=Instance.new("TextLabel",parent)
    lbl.Size=UDim2.new(1,0,0,16); lbl.BackgroundTransparency=1
    lbl.Text=text; lbl.TextColor3=C.textDim
    lbl.Font=Enum.Font.Gotham; lbl.TextSize=10
    lbl.TextXAlignment=Enum.TextXAlignment.Left; lbl.LayoutOrder=order
    return lbl
end

local function mkLblK(parent, key, order)
    local lbl=mkLbl(parent, tr(key), order)
    lbl:SetAttribute("i18n", key)
    return lbl
end

local function mkInput(parent, placeholderKey, order, onChange)
    local bg=Instance.new("Frame",parent)
    bg.Size=UDim2.new(1,0,0,30); bg.BackgroundColor3=Color3.fromRGB(8,12,24)
    bg.BorderSizePixel=0; bg.LayoutOrder=order
    Instance.new("UICorner",bg).CornerRadius=UDim.new(0,6)
    Instance.new("UIStroke",bg).Color=C.accent
    local inp=Instance.new("TextBox",bg)
    inp.Size=UDim2.new(1,-14,1,0); inp.Position=UDim2.new(0,7,0,0)
    inp.BackgroundTransparency=1
    inp.PlaceholderText=tr(placeholderKey)
    inp.Text=""
    inp.TextColor3=C.textBright; inp.PlaceholderColor3=C.textDim
    inp.Font=Enum.Font.Gotham; inp.TextSize=11
    inp.TextXAlignment=Enum.TextXAlignment.Left; inp.ClearTextOnFocus=false
    inp:SetAttribute("i18n_ph", placeholderKey)
    if onChange then
        inp.FocusLost:Connect(function() onChange(inp.Text) end)
    end
    return bg, inp
end

-- mkToggle: labelKey is an i18n key, key is S-table key, cb callback
local function mkToggle(parent, labelKey, key, cb, order)
    local row=Instance.new("TextButton",parent)
    row.Size=UDim2.new(1,0,0,38); row.BackgroundColor3=C.btnOff
    row.Text=""; row.BorderSizePixel=0; row.LayoutOrder=order or 1
    Instance.new("UICorner",row).CornerRadius=UDim.new(0,8)
    local sk=Instance.new("UIStroke",row); sk.Color=Color3.fromRGB(0,40,70); sk.Thickness=1
    local lbl=Instance.new("TextLabel",row)
    lbl.Size=UDim2.new(1,-58,1,0); lbl.Position=UDim2.new(0,10,0,0)
    lbl.BackgroundTransparency=1; lbl.Text=tr(labelKey); lbl.TextColor3=C.textDim
    lbl.Font=Enum.Font.Gotham; lbl.TextSize=11; lbl.TextXAlignment=Enum.TextXAlignment.Left
    lbl:SetAttribute("i18n", labelKey)
    local pill=Instance.new("Frame",row)
    pill.Size=UDim2.new(0,38,0,20); pill.Position=UDim2.new(1,-46,0.5,-10)
    pill.BackgroundColor3=C.pillOff; pill.BorderSizePixel=0
    Instance.new("UICorner",pill).CornerRadius=UDim.new(0.5,0)
    local dot=Instance.new("Frame",pill)
    dot.Size=UDim2.new(0,16,0,16); dot.Position=UDim2.new(0,2,0.5,-8)
    dot.BackgroundColor3=C.textDim; dot.BorderSizePixel=0
    Instance.new("UICorner",dot).CornerRadius=UDim.new(0.5,0)
    local function refresh(state)
        if state then
            TweenService:Create(row,TweenInfo.new(0.15),{BackgroundColor3=C.btnOn}):Play()
            TweenService:Create(lbl,TweenInfo.new(0.15),{TextColor3=C.white}):Play()
            TweenService:Create(pill,TweenInfo.new(0.15),{BackgroundColor3=C.pillOn}):Play()
            TweenService:Create(dot,TweenInfo.new(0.15),{BackgroundColor3=C.white,Position=UDim2.new(1,-18,0.5,-8)}):Play()
            TweenService:Create(sk,TweenInfo.new(0.15),{Color=C.accent}):Play()
        else
            TweenService:Create(row,TweenInfo.new(0.15),{BackgroundColor3=C.btnOff}):Play()
            TweenService:Create(lbl,TweenInfo.new(0.15),{TextColor3=C.textDim}):Play()
            TweenService:Create(pill,TweenInfo.new(0.15),{BackgroundColor3=C.pillOff}):Play()
            TweenService:Create(dot,TweenInfo.new(0.15),{BackgroundColor3=C.textDim,Position=UDim2.new(0,2,0.5,-8)}):Play()
            TweenService:Create(sk,TweenInfo.new(0.15),{Color=Color3.fromRGB(0,40,70)}):Play()
        end
    end
    row.MouseButton1Click:Connect(function()
        if key then S[key]=not S[key] end
        local state = key and S[key] or false
        refresh(state)
        if cb then cb(state) end
    end)
    return row, refresh
end

local function mkBtn(parent, labelKey, order, col, cb)
    local btn=Instance.new("TextButton",parent)
    btn.Size=UDim2.new(1,0,0,32); btn.BackgroundColor3=col or Color3.fromRGB(0,60,100)
    btn.Text=tr(labelKey); btn.TextColor3=C.textBright
    btn.Font=Enum.Font.GothamBold; btn.TextSize=11
    btn.BorderSizePixel=0; btn.LayoutOrder=order
    Instance.new("UICorner",btn).CornerRadius=UDim.new(0,7)
    btn:SetAttribute("i18n", labelKey)
    btn.MouseButton1Click:Connect(function()
        TweenService:Create(btn,TweenInfo.new(0.1),{BackgroundColor3=C.accent}):Play()
        if cb then cb() end
        task.delay(0.3,function()
            TweenService:Create(btn,TweenInfo.new(0.2),{BackgroundColor3=col or Color3.fromRGB(0,60,100)}):Play()
        end)
    end)
    return btn
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 26 — BUILD TABS
-- ══════════════════════════════════════════════════════════════════
local farmPg, farmTabBtn = mkTab("Farm", "tab_farm")
local raidPg, raidTabBtn = mkTab("Raid", "tab_raid")
local pvpPg,  pvpTabBtn  = mkTab("PVP",  "tab_pvp")
local settPg, settTabBtn = mkTab("Sett", "tab_sett")

-- ── FARM TAB ──────────────────────────────────────────────────────
do
    local sec1 = mkSec(farmPg, "sec_autofarm", 1)
    mkLblK(sec1, "lbl_mob_name", 1)
    local _, mobInp = mkInput(sec1, "ph_mob_name", 2, function(v)
        v = v:match("^%s*(.-)%s*$")
        if v ~= "" then S.SelectedMob = v end
    end)
    mobInp.Text = S.SelectedMob

    local sec2 = mkSec(farmPg, "sec_quick_mob", 2)
    local quickMobs = {
        {name="Bandit",                  tag="[C1]"},
        {name="Monkey",                  tag="[C1]"},
        {name="Snow Trooper",            tag="[C1]"},
        {name="Dark Master",             tag="[C1]"},
        {name="Swan Pirate",             tag="[C2]"},
        {name="Zombie",                  tag="[C2]"},
        {name="Dragon Crew Warrior",     tag="[C2]"},
        {name="Marine Captain",          tag="[C2]"},
        {name="Forest Pirate",           tag="[C3]"},
        {name="Reborn Skeleton",         tag="[C3]"},
        {name="Soul Reaper",             tag="[C3]"},
        {name="Peanut Staff",            tag="[C3]"},
        {name="Toad",                    tag="[C3]"},
        {name="Longma",                  tag="[C3]"},
    }
    for i, m in ipairs(quickMobs) do
        local qb=Instance.new("TextButton",sec2)
        qb.Size=UDim2.new(1,0,0,26); qb.BackgroundColor3=Color3.fromRGB(10,18,36)
        qb.Text=m.tag.."  "..m.name; qb.TextColor3=C.textDim
        qb.Font=Enum.Font.Gotham; qb.TextSize=10
        qb.TextXAlignment=Enum.TextXAlignment.Left; qb.BorderSizePixel=0; qb.LayoutOrder=i
        Instance.new("UIPadding",qb).PaddingLeft=UDim.new(0,8)
        Instance.new("UICorner",qb).CornerRadius=UDim.new(0,6)
        qb.MouseButton1Click:Connect(function()
            S.SelectedMob=m.name; mobInp.Text=m.name
            TweenService:Create(qb,TweenInfo.new(0.1),{BackgroundColor3=C.tabOn,TextColor3=C.white}):Play()
            task.delay(0.6,function()
                TweenService:Create(qb,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(10,18,36),TextColor3=C.textDim}):Play()
            end)
        end)
    end

    local sec3 = mkSec(farmPg, "", 3)
    mkToggle(sec3, "tog_autofarm", "AutoFarm", function(state)
        if state then task.spawn(farmLoop) end
    end, 1)

    local sec4 = mkSec(farmPg, "sec_loot", 4)
    mkToggle(sec4, "tog_autochest", "AutoChest", function(state)
        if state then task.spawn(chestLoop) end
    end, 1)
    mkToggle(sec4, "tog_autofruit", "AutoFruit", function(state)
        if state then task.spawn(fruitLoop) end
    end, 2)
end

-- ── RAID TAB ──────────────────────────────────────────────────────
do
    local sec1 = mkSec(raidPg, "sec_autoraid", 1)
    mkLblK(sec1, "lbl_pick_sea", 1)
    local seaBtns = {}
    for i, sea in ipairs({"C2","C3"}) do
        local labelKey = sea=="C2" and "btn_sea_c2" or "btn_sea_c3"
        local sb=Instance.new("TextButton",sec1)
        sb.Size=UDim2.new(1,0,0,30)
        sb.BackgroundColor3 = sea==S.RaidSea and C.tabOn or C.tabOff
        sb.Text=tr(labelKey)
        sb.TextColor3=sea==S.RaidSea and C.white or C.textDim
        sb.Font=Enum.Font.Gotham; sb.TextSize=11; sb.BorderSizePixel=0; sb.LayoutOrder=i+1
        Instance.new("UICorner",sb).CornerRadius=UDim.new(0,6)
        sb:SetAttribute("i18n", labelKey)
        seaBtns[sea]=sb
        sb.MouseButton1Click:Connect(function()
            S.RaidSea=sea
            for k,b in pairs(seaBtns) do
                TweenService:Create(b,TweenInfo.new(0.15),{
                    BackgroundColor3=k==sea and C.tabOn or C.tabOff,
                    TextColor3=k==sea and C.white or C.textDim,
                }):Play()
            end
        end)
    end
    mkBtn(sec1, "btn_join_raid", 10, Color3.fromRGB(0,80,160), function() joinRaid(S.RaidSea) end)
    mkToggle(sec1, "tog_autoraid", "AutoRaid", function(state)
        if state then
            task.spawn(function()
                joinRaid(S.RaidSea)
                if S.AutoRaid then raidFarmLoop() end
            end)
        end
    end, 11)

    local sec2 = mkSec(raidPg, "sec_raid_note", 2)
    mkLblK(sec2, "lbl_raid_c2", 1)
    mkLblK(sec2, "lbl_raid_c3", 2)
    mkLblK(sec2, "lbl_raid_tip", 3)
end

-- ── PVP TAB ───────────────────────────────────────────────────────
do
    local sec1 = mkSec(pvpPg, "sec_pvp", 1)
    mkLblK(sec1, "lbl_pvp_target", 1)
    local _, pvpInp = mkInput(sec1, "ph_pvp_name", 2, function(v) S.PVPTarget=v:match("^%s*(.-)%s*$") end)
    mkToggle(sec1, "tog_autopvp", "AutoPVP", function(state)
        if state then task.spawn(pvpLoop) end
    end, 3)
    mkToggle(sec1, "tog_autocombo", "AutoCombo", nil, 4)

    local sec2 = mkSec(pvpPg, "sec_pvp_list", 2)

    -- Player list: cleared and rebuilt on refresh, preserving the refresh button
    local listFrame = Instance.new("Frame", sec2)
    listFrame.Size=UDim2.new(1,0,0,0); listFrame.AutomaticSize=Enum.AutomaticSize.Y
    listFrame.BackgroundTransparency=1; listFrame.LayoutOrder=1
    local listLayout=Instance.new("UIListLayout",listFrame); listLayout.Padding=UDim.new(0,3)

    local function refreshList()
        if not listFrame.Parent then return end
        listFrame:ClearAllChildren()
        Instance.new("UIListLayout",listFrame).Padding=UDim.new(0,3)
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= lp then
                local pb=Instance.new("TextButton",listFrame)
                pb.Size=UDim2.new(1,0,0,26); pb.BackgroundColor3=Color3.fromRGB(10,18,36)
                pb.Text="🎯  "..plr.Name; pb.TextColor3=C.textDim
                pb.Font=Enum.Font.Gotham; pb.TextSize=10
                pb.TextXAlignment=Enum.TextXAlignment.Left
                pb.BorderSizePixel=0
                Instance.new("UIPadding",pb).PaddingLeft=UDim.new(0,8)
                Instance.new("UICorner",pb).CornerRadius=UDim.new(0,5)
                pb.MouseButton1Click:Connect(function()
                    S.PVPTarget=plr.Name
                    pvpInp.Text=plr.Name
                    TweenService:Create(pb,TweenInfo.new(0.1),{BackgroundColor3=C.tabOn}):Play()
                    task.delay(0.6,function()
                        TweenService:Create(pb,TweenInfo.new(0.2),{BackgroundColor3=Color3.fromRGB(10,18,36)}):Play()
                    end)
                end)
            end
        end
    end
    refreshList()

    -- auto-refresh when players join/leave — connection stored for cleanup
    local plrAddConn = Players.PlayerAdded:Connect(function() refreshList() end)
    local plrRemConn = Players.PlayerRemoving:Connect(function()
        task.wait(0.1); refreshList()
    end)

    -- manual refresh button — placed after listFrame so it's always visible
    mkBtn(sec2, "btn_refresh_list", 999, Color3.fromRGB(0,50,90), refreshList)

    -- clean up PVP list auto-connections when GUI is destroyed
    gui.Destroying:Connect(function()
        pcall(function() plrAddConn:Disconnect() end)
        pcall(function() plrRemConn:Disconnect() end)
    end)
end

-- ── SETTINGS TAB ──────────────────────────────────────────────────
do
    local sec1 = mkSec(settPg, "sec_fixlag", 1)
    mkToggle(sec1, "tog_fixlag", "FixLag", function(state) fixLag(state) end, 1)
    mkLblK(sec1, "lbl_sky_note",  2)
    mkLblK(sec1, "lbl_desc_note", 3)

    local sec2 = mkSec(settPg, "sec_char_util", 2)
    mkToggle(sec2, "tog_noclip",  "NoClip",  nil, 1)
    mkToggle(sec2, "tog_speed",   "Speed",   function(state)
        if hum then hum.WalkSpeed = state and S.SpeedVal or 16 end
    end, 2)
    mkToggle(sec2, "tog_infjump", "InfJump", nil, 3)
    mkToggle(sec2, "tog_god",     "God",     nil, 4)
    mkToggle(sec2, "tog_antiafk", "AntiAFK", function(state) toggleAntiAFK(state) end, 5)

    local sec3 = mkSec(settPg, "sec_autostat", 3)
    mkLblK(sec3, "lbl_stat_desc", 1)
    local statTypes = {"Melee","Defense","Sword","Gun","Fruit"}
    local statBtns = {}
    for i, st in ipairs(statTypes) do
        local sb=Instance.new("TextButton",sec3)
        sb.Size=UDim2.new(1,0,0,26)
        sb.BackgroundColor3=st==S.StatType and C.tabOn or C.tabOff
        sb.Text=st; sb.TextColor3=st==S.StatType and C.white or C.textDim
        sb.Font=Enum.Font.GothamBold; sb.TextSize=10; sb.BorderSizePixel=0; sb.LayoutOrder=i+1
        Instance.new("UICorner",sb).CornerRadius=UDim.new(0,6)
        statBtns[st]=sb
        sb.MouseButton1Click:Connect(function()
            S.StatType=st
            for k, b in pairs(statBtns) do
                TweenService:Create(b,TweenInfo.new(0.15),{
                    BackgroundColor3=k==st and C.tabOn or C.tabOff,
                    TextColor3=k==st and C.white or C.textDim,
                }):Play()
            end
        end)
    end
    mkToggle(sec3, "tog_autostat", "AutoStat", function(state)
        if state then task.spawn(autoStatLoop) end
    end, 10)

    local sec4 = mkSec(settPg, "sec_actions", 4)
    mkBtn(sec4, "btn_rejoin", 1, Color3.fromRGB(0,50,90), function()
        safe(function() game:GetService("TeleportService"):Teleport(game.PlaceId,lp) end)
    end)
    mkBtn(sec4, "btn_kill", 2, Color3.fromRGB(80,0,0), function()
        if hum then hum.Health=0 end
    end)
    mkBtn(sec4, "btn_rescan", 3, Color3.fromRGB(0,60,30), function()
        findRealRemotes()
    end)
    mkBtn(sec4, "btn_destroy", 4, Color3.fromRGB(50,0,0), function()
        gui:Destroy()
    end)

    -- ── LANGUAGE SECTION ──────────────────────────────────────────
    local sec5 = mkSec(settPg, "sec_language", 5)

    local langRow = Instance.new("Frame", sec5)
    langRow.Size=UDim2.new(1,0,0,36); langRow.BackgroundTransparency=1
    langRow.LayoutOrder=1
    local langLayout=Instance.new("UIListLayout",langRow)
    langLayout.FillDirection=Enum.FillDirection.Horizontal; langLayout.Padding=UDim.new(0,8)

    -- i18n update: walk entire GUI and re-apply translated strings
    local function applyLang()
        -- tab buttons
        for id, btn in pairs(tabBtns) do
            local key = btn:GetAttribute("i18n")
            -- tab keys are stored directly on the tab buttons via mkTab
        end
        -- walk ALL gui descendants
        for _, obj in ipairs(gui:GetDescendants()) do
            local key = obj:GetAttribute("i18n")
            if key then
                if obj:IsA("TextLabel") or obj:IsA("TextButton") then
                    obj.Text = tr(key)
                end
            end
            local phKey = obj:GetAttribute("i18n_ph")
            if phKey and obj:IsA("TextBox") then
                obj.PlaceholderText = tr(phKey)
            end
        end
        -- tab buttons use their own keys stored at build time
        farmTabBtn:SetAttribute("i18n","tab_farm"); farmTabBtn.Text=tr("tab_farm")
        raidTabBtn:SetAttribute("i18n","tab_raid"); raidTabBtn.Text=tr("tab_raid")
        pvpTabBtn :SetAttribute("i18n","tab_pvp");  pvpTabBtn.Text =tr("tab_pvp")
        settTabBtn:SetAttribute("i18n","tab_sett"); settTabBtn.Text=tr("tab_sett")
    end

    local langBtns = {}
    local function mkLangBtn(key, langCode, ord)
        local lb=Instance.new("TextButton",langRow)
        lb.Size=UDim2.new(0.5,-4,0,32); lb.LayoutOrder=ord
        lb.BackgroundColor3=LANG==langCode and C.tabOn or C.tabOff
        lb.Text=tr(key); lb.TextColor3=LANG==langCode and C.white or C.textDim
        lb.Font=Enum.Font.GothamBold; lb.TextSize=11; lb.BorderSizePixel=0
        Instance.new("UICorner",lb).CornerRadius=UDim.new(0,6)
        langBtns[langCode]=lb
        lb.MouseButton1Click:Connect(function()
            LANG=langCode
            for lc,b in pairs(langBtns) do
                TweenService:Create(b,TweenInfo.new(0.15),{
                    BackgroundColor3=lc==langCode and C.tabOn or C.tabOff,
                    TextColor3=lc==langCode and C.white or C.textDim,
                }):Play()
            end
            applyLang()
        end)
        return lb
    end
    mkLangBtn("btn_lang_vi","VI",1)
    mkLangBtn("btn_lang_en","EN",2)
end

-- ══════════════════════════════════════════════════════════════════
--  SECTION 27 — FPS COUNTER
-- ══════════════════════════════════════════════════════════════════
local fCount=0; local fLast=os.clock()
connFPS = RunService.RenderStepped:Connect(function()
    fCount=fCount+1
    local now=os.clock()
    if now-fLast >= 0.5 then
        local fps=math.floor(fCount/(now-fLast))
        fpsLbl.Text="FPS: "..fps
        fpsLbl.TextColor3=fps>=50 and C.green or fps>=30 and Color3.fromRGB(255,200,0) or C.red
        fCount=0; fLast=now
    end
end)

-- ══════════════════════════════════════════════════════════════════
--  SECTION 28 — GLOBAL CLEANUP ON GUI DESTROY
-- ══════════════════════════════════════════════════════════════════

-- ══════════════════════════════════════════════════════════════════
--  SECTION 29 — INIT
-- ══════════════════════════════════════════════════════════════════
switchTab("Farm")

print("╔════════════════════════════════════════════════╗")
print("║  🌊 HUP HẢI BÉ V4  •  VipBuff@2026 PRO MAX   ║")
print("║  ✓ i18n VI/EN — dynamic full-UI translation    ║")
print("║  ✓ DescendantAdded: single conn + disconnect   ║")
print("║  ✓ AntiAFK / PlayerAdded/Removing: clean conn  ║")
print("║  ✓ All loops: nil-guard + double-spawn gate    ║")
print("║  ✓ Combo early-exit when AutoPVP toggled off   ║")
print("║  ✓ PVP list auto-refresh + refresh btn stable  ║")
print("║  ✓ Sky hide/restore (never Destroy)            ║")
print("║  ✓ GUI.Destroying: full passive conn cleanup   ║")
print("║  ✓ Heartbeat: safe WalkSpeed restore           ║")
print("╚════════════════════════════════════════════════╝")
