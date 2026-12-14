--[[
    P_BountyHunter.lua
    Blox Fruits PvP / Bounty Hunting Hub
    Built for executor environments (loadstring + HttpGet + Drawing)

    Features:
    - Target selector (Nearest / Lowest HP / Highest Bounty / Manual)
    - Double-click player lock (mouse double click on player = aimlock target)
    - Camlock (smooth + prediction)
    - Aim assist FOV circle
    - Player ESP (name, health, distance, bounty/honor)
    - Auto Buso (Haki) + Auto Ken attempt
    - Safe mode (low HP escape / tween to sky)
    - Auto skill/combo key press macro
    - Kill Mode (aggressive combo burst on target)
    - One-key Full Combo / Pro Combo cycle (Melee -> Sword -> Fruit)
    - Auto combo on hit / on lock
    - Stick/Orbit to target
    - Auto Dodge / Escape movement
    - Fast attack / attack aura helpers
    - Movement: speed, jump, noclip, fly
    - Server hop / rejoin
    - Gacha Selected-Fruit Mode (Cousin gacha reroll until selected fruits, cooldown bypass attempts)
    - Team check + alive check
]]

-- =========================
-- SERVICES / GLOBALS
-- =========================
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local TeleportService = game:GetService("TeleportService")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local VirtualInputManager = game:GetService("VirtualInputManager")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Lighting = game:GetService("Lighting")
local Stats = game:GetService("Stats")
local VirtualUser = game:GetService("VirtualUser")

local LocalPlayer = Players.LocalPlayer
local Camera = Workspace.CurrentCamera

local function getChar(plr)
    plr = plr or LocalPlayer
    return plr and plr.Character
end

local function getHum(plr)
    local c = getChar(plr)
    return c and c:FindFirstChildOfClass("Humanoid")
end

local function getHRP(plr)
    local c = getChar(plr)
    return c and c:FindFirstChild("HumanoidRootPart")
end

local function isAlive(plr)
    local hum = getHum(plr)
    local hrp = getHRP(plr)
    return hum and hrp and hum.Health > 0
end

local function getBounty(plr)
    local ls = plr:FindFirstChild("leaderstats")
    if not ls then return 0 end
    local bounty = ls:FindFirstChild("Bounty/Honor") or ls:FindFirstChild("Bounty") or ls:FindFirstChild("Honor")
    if bounty and (bounty:IsA("NumberValue") or bounty:IsA("IntValue")) then
        return bounty.Value
    end
    return 0
end

local function worldPointToScreen(pos)
    local screenPos, onScreen = Camera:WorldToViewportPoint(pos)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen, screenPos.Z
end

local function safeCall(fn, ...)
    local ok, res = pcall(fn, ...)
    if ok then return res end
    return nil
end

-- =========================
-- CONFIG
-- =========================
getgenv().P_Bounty = getgenv().P_Bounty or {}
local CFG = getgenv().P_Bounty

local function setDefault(key, value)
    if CFG[key] == nil then CFG[key] = value end
end

setDefault("Enabled", true)
setDefault("TeamCheck", true)
setDefault("AliveCheck", true)
setDefault("TargetMode", "Nearest") -- Nearest, LowestHP, HighestBounty, Manual
setDefault("ManualTargetName", "")
setDefault("MaxDistance", 8000)

setDefault("DoubleClickLock", true)
setDefault("Camlock", false)
setDefault("CamlockKey", "Q")
setDefault("CamlockPart", "HumanoidRootPart")
setDefault("CamlockSmoothness", 0.08)
setDefault("Prediction", 0.135)
setDefault("AimFOV", 350)
setDefault("ShowFOV", true)

setDefault("ESP", true)
setDefault("ESPBoxes", false)
setDefault("ESPNames", true)
setDefault("ESPHealth", true)
setDefault("ESPDistance", true)
setDefault("ESPBounty", true)
setDefault("ESPMaxDistance", 8000)

setDefault("AutoBuso", true)
setDefault("AutoKen", false)
setDefault("AutoClick", false)
setDefault("AutoClickDelay", 0.05)

setDefault("SafeMode", true)
setDefault("SafeHealthPercent", 30)
setDefault("SafeHeight", 1200)
setDefault("SafeTweenSpeed", 120)

setDefault("SpeedEnabled", false)
setDefault("WalkSpeed", 160)
setDefault("JumpEnabled", false)
setDefault("JumpPower", 150)
setDefault("Noclip", false)
setDefault("Fly", false)
setDefault("FlySpeed", 200)

setDefault("AutoCombo", false)
setDefault("ComboDelay", 0.18)
setDefault("ComboKeys", {"Z", "X", "C", "V"})

-- Kill / Combo / Dodge
setDefault("KillMode", false)
setDefault("KillModeKey", "R")
setDefault("AutoFullCombo", false)
setDefault("AutoComboOnHit", true)
setDefault("AutoComboOnLock", true)
setDefault("FullComboKey", "T")
setDefault("FullComboKeys", {"Z", "X", "C", "V", "F"})
setDefault("MeleeComboKeys", {"Z", "X", "C"})
setDefault("SwordComboKeys", {"Z", "X"})
setDefault("FruitComboKeys", {"Z", "X", "C", "V", "F"})
setDefault("ProComboCycle", true)
setDefault("FullComboDelay", 0.10)
setDefault("AimLockOnCombo", true)
setDefault("AutoEquipWeapon", true)
setDefault("WeaponType", "Melee") -- Melee, Sword, Blox Fruit

setDefault("StickToTarget", false)
setDefault("StickMode", "Behind") -- Behind, Above, Under, Front, Orbit
setDefault("StickDistance", 5)
setDefault("StickHeight", 0)
setDefault("OrbitSpeed", 12)
setDefault("OrbitRadius", 7)

setDefault("AutoDodge", false)
setDefault("DodgeMode", "Orbit") -- Orbit, RandomBlink, Up
setDefault("DodgeDistance", 12)
setDefault("DodgeBlinkDelay", 0.12)

setDefault("AttackAura", true)
setDefault("AttackAuraRange", 60)
setDefault("FastAttack", true)
setDefault("NoAttackCooldown", true)

-- Gacha (Selected Fruits Only)
setDefault("GachaOnlyMythical", true)
setDefault("GachaAutoSpin", false)
setDefault("GachaBypassCooldown", true)
setDefault("GachaSpinDelay", 0.2)
setDefault("GachaMaxAttempts", 1000)
setDefault("GachaContinueAfterMythical", false)
setDefault("MythicalList", {"Kitsune", "Dragon", "Dragon-East", "Dragon-West"})

-- =========================
-- UI (Rayfield)
-- =========================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "P Bounty Hunter | Blox Fruits PvP",
    LoadingTitle = "P Bounty Hunter",
    LoadingSubtitle = "bounty hunting / pvp",
    ConfigurationSaving = {
        Enabled = false
    },
    Discord = {
        Enabled = false,
        Invite = "",
        RememberJoins = false
    },
    KeySystem = false
})

local MainTab = Window:CreateTab("Main", 4483362458)
local CombatTab = Window:CreateTab("Combat", 4483362458)
local VisualTab = Window:CreateTab("Visuals", 4483362458)
local MoveTab = Window:CreateTab("Movement", 4483362458)
local GachaTab = Window:CreateTab("Gacha", 4483362458)
local MiscTab = Window:CreateTab("Misc", 4483362458)

MainTab:CreateSection("Targeting")

MainTab:CreateToggle({
    Name = "Enable Script",
    CurrentValue = CFG.Enabled,
    Callback = function(v) CFG.Enabled = v end
})

MainTab:CreateToggle({
    Name = "Double Click Player = Aimlock Target",
    CurrentValue = CFG.DoubleClickLock,
    Callback = function(v) CFG.DoubleClickLock = v end
})

MainTab:CreateToggle({
    Name = "Team Check",
    CurrentValue = CFG.TeamCheck,
    Callback = function(v) CFG.TeamCheck = v end
})

MainTab:CreateDropdown({
    Name = "Target Mode",
    Options = {"Nearest", "LowestHP", "HighestBounty", "Manual"},
    CurrentOption = {CFG.TargetMode},
    MultipleOptions = false,
    Callback = function(opt)
        CFG.TargetMode = type(opt) == "table" and opt[1] or opt
    end
})

MainTab:CreateInput({
    Name = "Manual Target (username/display name)",
    CurrentValue = CFG.ManualTargetName,
    PlaceholderText = "player name...",
    RemoveTextAfterFocusLost = false,
    Callback = function(text)
        CFG.ManualTargetName = text or ""
    end
})

MainTab:CreateSlider({
    Name = "Max Target Distance",
    Range = {100, 15000},
    Increment = 100,
    Suffix = "studs",
    CurrentValue = CFG.MaxDistance,
    Callback = function(v) CFG.MaxDistance = v end
})

local TargetStatus = MainTab:CreateParagraph({
    Title = "Current Target",
    Content = "none"
})

CombatTab:CreateSection("Aim / Camlock")

CombatTab:CreateToggle({
    Name = "Camlock",
    CurrentValue = CFG.Camlock,
    Callback = function(v) CFG.Camlock = v end
})

CombatTab:CreateInput({
    Name = "Camlock Toggle Key (letter)",
    CurrentValue = CFG.CamlockKey,
    PlaceholderText = "Q",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        if type(text) == "string" and #text > 0 then
            CFG.CamlockKey = string.upper(string.sub(text, 1, 1))
        end
    end
})

CombatTab:CreateDropdown({
    Name = "Aim Part",
    Options = {"HumanoidRootPart", "Head", "UpperTorso"},
    CurrentOption = {CFG.CamlockPart},
    MultipleOptions = false,
    Callback = function(opt)
        CFG.CamlockPart = type(opt) == "table" and opt[1] or opt
    end
})

CombatTab:CreateSlider({
    Name = "Prediction",
    Range = {0, 0.35},
    Increment = 0.005,
    Suffix = "",
    CurrentValue = CFG.Prediction,
    Callback = function(v) CFG.Prediction = v end
})

CombatTab:CreateSlider({
    Name = "Smoothness",
    Range = {0, 1},
    Increment = 0.01,
    Suffix = "",
    CurrentValue = CFG.CamlockSmoothness,
    Callback = function(v) CFG.CamlockSmoothness = v end
})

CombatTab:CreateSlider({
    Name = "Aim FOV",
    Range = {50, 1000},
    Increment = 10,
    Suffix = "px",
    CurrentValue = CFG.AimFOV,
    Callback = function(v) CFG.AimFOV = v end
})

CombatTab:CreateToggle({
    Name = "Show FOV Circle",
    CurrentValue = CFG.ShowFOV,
    Callback = function(v) CFG.ShowFOV = v end
})

CombatTab:CreateSection("Auto Combo / Kill Mode")

CombatTab:CreateToggle({
    Name = "Kill Mode (continuous combo on locked target)",
    CurrentValue = CFG.KillMode,
    Callback = function(v) CFG.KillMode = v end
})

CombatTab:CreateInput({
    Name = "Kill Mode Toggle Key",
    CurrentValue = CFG.KillModeKey,
    PlaceholderText = "R",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        if type(text) == "string" and #text > 0 then
            CFG.KillModeKey = string.upper(string.sub(text, 1, 1))
        end
    end
})

CombatTab:CreateToggle({
    Name = "Auto Full Combo Loop",
    CurrentValue = CFG.AutoFullCombo,
    Callback = function(v) CFG.AutoFullCombo = v end
})

CombatTab:CreateToggle({
    Name = "Auto Combo On Hit (click karte hi combo start)",
    CurrentValue = CFG.AutoComboOnHit,
    Callback = function(v) CFG.AutoComboOnHit = v end
})

CombatTab:CreateToggle({
    Name = "Auto Combo On Lock (double-click lock pe combo start)",
    CurrentValue = CFG.AutoComboOnLock,
    Callback = function(v) CFG.AutoComboOnLock = v end
})

CombatTab:CreateToggle({
    Name = "Pro Combo Cycle (Melee -> Sword -> Fruit auto switch)",
    CurrentValue = CFG.ProComboCycle,
    Callback = function(v) CFG.ProComboCycle = v end
})

CombatTab:CreateInput({
    Name = "One-Tap Full Combo Key",
    CurrentValue = CFG.FullComboKey,
    PlaceholderText = "T",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        if type(text) == "string" and #text > 0 then
            CFG.FullComboKey = string.upper(string.sub(text, 1, 1))
        end
    end
})

CombatTab:CreateInput({
    Name = "Full Combo Keys (fallback / normal)",
    CurrentValue = table.concat(CFG.FullComboKeys, ","),
    PlaceholderText = "Z,X,C,V,F",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        local keys = {}
        for part in string.gmatch(tostring(text), "[^,]+") do
            part = string.gsub(part, "%s+", "")
            if #part > 0 then table.insert(keys, string.upper(string.sub(part, 1, 1))) end
        end
        if #keys > 0 then CFG.FullComboKeys = keys end
    end
})

CombatTab:CreateInput({
    Name = "Melee Combo Keys",
    CurrentValue = table.concat(CFG.MeleeComboKeys, ","),
    PlaceholderText = "Z,X,C",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        local keys = {}
        for part in string.gmatch(tostring(text), "[^,]+") do
            part = string.gsub(part, "%s+", "")
            if #part > 0 then table.insert(keys, string.upper(string.sub(part, 1, 1))) end
        end
        if #keys > 0 then CFG.MeleeComboKeys = keys end
    end
})

CombatTab:CreateInput({
    Name = "Sword Combo Keys",
    CurrentValue = table.concat(CFG.SwordComboKeys, ","),
    PlaceholderText = "Z,X",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        local keys = {}
        for part in string.gmatch(tostring(text), "[^,]+") do
            part = string.gsub(part, "%s+", "")
            if #part > 0 then table.insert(keys, string.upper(string.sub(part, 1, 1))) end
        end
        if #keys > 0 then CFG.SwordComboKeys = keys end
    end
})

CombatTab:CreateInput({
    Name = "Fruit Combo Keys",
    CurrentValue = table.concat(CFG.FruitComboKeys, ","),
    PlaceholderText = "Z,X,C,V,F",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        local keys = {}
        for part in string.gmatch(tostring(text), "[^,]+") do
            part = string.gsub(part, "%s+", "")
            if #part > 0 then table.insert(keys, string.upper(string.sub(part, 1, 1))) end
        end
        if #keys > 0 then CFG.FruitComboKeys = keys end
    end
})

CombatTab:CreateSlider({
    Name = "Full Combo Delay (per skill)",
    Range = {0.03, 1},
    Increment = 0.01,
    Suffix = "s",
    CurrentValue = CFG.FullComboDelay,
    Callback = function(v) CFG.FullComboDelay = v end
})

CombatTab:CreateToggle({
    Name = "Aim Lock During Combo",
    CurrentValue = CFG.AimLockOnCombo,
    Callback = function(v) CFG.AimLockOnCombo = v end
})

CombatTab:CreateToggle({
    Name = "Auto Equip Weapon",
    CurrentValue = CFG.AutoEquipWeapon,
    Callback = function(v) CFG.AutoEquipWeapon = v end
})

CombatTab:CreateDropdown({
    Name = "Weapon Type (for Auto Equip / non-pro mode)",
    Options = {"Melee", "Sword", "Blox Fruit"},
    CurrentOption = {CFG.WeaponType},
    MultipleOptions = false,
    Callback = function(opt)
        CFG.WeaponType = type(opt) == "table" and opt[1] or opt
    end
})

CombatTab:CreateSection("Attack / Aura")

CombatTab:CreateToggle({
    Name = "Auto Click (M1)",
    CurrentValue = CFG.AutoClick,
    Callback = function(v) CFG.AutoClick = v end
})

CombatTab:CreateSlider({
    Name = "Auto Click Delay",
    Range = {0.01, 0.3},
    Increment = 0.01,
    Suffix = "s",
    CurrentValue = CFG.AutoClickDelay,
    Callback = function(v) CFG.AutoClickDelay = v end
})

CombatTab:CreateToggle({
    Name = "Fast Attack (controller hook)",
    CurrentValue = CFG.FastAttack,
    Callback = function(v) CFG.FastAttack = v end
})

CombatTab:CreateToggle({
    Name = "No Attack Cooldown (best effort)",
    CurrentValue = CFG.NoAttackCooldown,
    Callback = function(v) CFG.NoAttackCooldown = v end
})

CombatTab:CreateToggle({
    Name = "Attack Aura (auto M1 near target)",
    CurrentValue = CFG.AttackAura,
    Callback = function(v) CFG.AttackAura = v end
})

CombatTab:CreateSlider({
    Name = "Attack Aura Range / Hitbox",
    Range = {10, 150},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = CFG.AttackAuraRange,
    Callback = function(v) CFG.AttackAuraRange = v end
})

CombatTab:CreateSection("Combat Helpers")

CombatTab:CreateToggle({
    Name = "Auto Buso (Haki)",
    CurrentValue = CFG.AutoBuso,
    Callback = function(v) CFG.AutoBuso = v end
})

CombatTab:CreateToggle({
    Name = "Auto Ken (Observation) attempt",
    CurrentValue = CFG.AutoKen,
    Callback = function(v) CFG.AutoKen = v end
})

CombatTab:CreateSection("Stick / Dodge / Escape")

CombatTab:CreateToggle({
    Name = "Stick To Target",
    CurrentValue = CFG.StickToTarget,
    Callback = function(v) CFG.StickToTarget = v end
})

CombatTab:CreateDropdown({
    Name = "Stick Mode",
    Options = {"Behind", "Front", "Above", "Under", "Orbit"},
    CurrentOption = {CFG.StickMode},
    MultipleOptions = false,
    Callback = function(opt)
        CFG.StickMode = type(opt) == "table" and opt[1] or opt
    end
})

CombatTab:CreateSlider({
    Name = "Stick Distance",
    Range = {0, 30},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = CFG.StickDistance,
    Callback = function(v) CFG.StickDistance = v end
})

CombatTab:CreateSlider({
    Name = "Stick Height",
    Range = {-20, 30},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = CFG.StickHeight,
    Callback = function(v) CFG.StickHeight = v end
})

CombatTab:CreateSlider({
    Name = "Orbit Speed",
    Range = {1, 40},
    Increment = 1,
    Suffix = "",
    CurrentValue = CFG.OrbitSpeed,
    Callback = function(v) CFG.OrbitSpeed = v end
})

CombatTab:CreateSlider({
    Name = "Orbit Radius",
    Range = {2, 30},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = CFG.OrbitRadius,
    Callback = function(v) CFG.OrbitRadius = v end
})

CombatTab:CreateToggle({
    Name = "Auto Dodge / Escape",
    CurrentValue = CFG.AutoDodge,
    Callback = function(v) CFG.AutoDodge = v end
})

CombatTab:CreateDropdown({
    Name = "Dodge Mode",
    Options = {"Orbit", "RandomBlink", "Up"},
    CurrentOption = {CFG.DodgeMode},
    MultipleOptions = false,
    Callback = function(opt)
        CFG.DodgeMode = type(opt) == "table" and opt[1] or opt
    end
})

CombatTab:CreateSlider({
    Name = "Dodge Distance",
    Range = {5, 60},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = CFG.DodgeDistance,
    Callback = function(v) CFG.DodgeDistance = v end
})

CombatTab:CreateSlider({
    Name = "Dodge Blink Delay (RandomBlink)",
    Range = {0.05, 1},
    Increment = 0.05,
    Suffix = "s",
    CurrentValue = CFG.DodgeBlinkDelay,
    Callback = function(v) CFG.DodgeBlinkDelay = v end
})

VisualTab:CreateSection("ESP")

VisualTab:CreateToggle({
    Name = "Enable ESP",
    CurrentValue = CFG.ESP,
    Callback = function(v) CFG.ESP = v end
})

VisualTab:CreateToggle({
    Name = "ESP Names",
    CurrentValue = CFG.ESPNames,
    Callback = function(v) CFG.ESPNames = v end
})

VisualTab:CreateToggle({
    Name = "ESP Health",
    CurrentValue = CFG.ESPHealth,
    Callback = function(v) CFG.ESPHealth = v end
})

VisualTab:CreateToggle({
    Name = "ESP Distance",
    CurrentValue = CFG.ESPDistance,
    Callback = function(v) CFG.ESPDistance = v end
})

VisualTab:CreateToggle({
    Name = "ESP Bounty/Honor",
    CurrentValue = CFG.ESPBounty,
    Callback = function(v) CFG.ESPBounty = v end
})

VisualTab:CreateSlider({
    Name = "ESP Max Distance",
    Range = {200, 15000},
    Increment = 100,
    Suffix = "studs",
    CurrentValue = CFG.ESPMaxDistance,
    Callback = function(v) CFG.ESPMaxDistance = v end
})

MoveTab:CreateSection("Movement")

MoveTab:CreateToggle({
    Name = "Speed Override",
    CurrentValue = CFG.SpeedEnabled,
    Callback = function(v) CFG.SpeedEnabled = v end
})

MoveTab:CreateSlider({
    Name = "WalkSpeed",
    Range = {16, 350},
    Increment = 1,
    Suffix = "",
    CurrentValue = CFG.WalkSpeed,
    Callback = function(v) CFG.WalkSpeed = v end
})

MoveTab:CreateToggle({
    Name = "Jump Override",
    CurrentValue = CFG.JumpEnabled,
    Callback = function(v) CFG.JumpEnabled = v end
})

MoveTab:CreateSlider({
    Name = "JumpPower",
    Range = {50, 400},
    Increment = 5,
    Suffix = "",
    CurrentValue = CFG.JumpPower,
    Callback = function(v) CFG.JumpPower = v end
})

MoveTab:CreateToggle({
    Name = "Noclip",
    CurrentValue = CFG.Noclip,
    Callback = function(v) CFG.Noclip = v end
})

MoveTab:CreateToggle({
    Name = "Fly (WASD)",
    CurrentValue = CFG.Fly,
    Callback = function(v) CFG.Fly = v end
})

MoveTab:CreateSlider({
    Name = "Fly Speed",
    Range = {50, 500},
    Increment = 10,
    Suffix = "",
    CurrentValue = CFG.FlySpeed,
    Callback = function(v) CFG.FlySpeed = v end
})

-- =========================
-- GACHA (SELECTED FRUITS ONLY)
-- =========================
local gachaRunning = false
local gachaLastResult = "none"
local gachaAttempts = 0
local GachaStatus = nil

local function normalizeFruitName(name)
    name = tostring(name or "")
    name = string.gsub(name, "%s*Fruit%s*$", "")
    name = string.gsub(name, "^%s+", "")
    name = string.gsub(name, "%s+$", "")
    return name
end

local function isWantedFruit(name)
    local n = string.lower(normalizeFruitName(name))
    if n == "" then return false end
    for _, wanted in ipairs(CFG.MythicalList or {}) do
        local w = string.lower(normalizeFruitName(wanted))
        if w ~= "" and n:find(w, 1, true) then
            return true
        end
    end
    return false
end

local function extractFruitName(result)
    if type(result) == "string" then
        return result
    end
    if type(result) == "table" then
        if type(result.Name) == "string" then return result.Name end
        if type(result[1]) == "string" then return result[1] end
        if type(result.Fruit) == "string" then return result.Fruit end
        if type(result.fruit) == "string" then return result.fruit end
        for _, v in pairs(result) do
            if type(v) == "string" and v ~= "" then
                return v
            end
        end
    end
    return nil
end

local function detectRecentFruit()
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local char = getChar(LocalPlayer)

    local function scan(container)
        if not container then return nil end
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") then
                local tip = string.lower(t.ToolTip or "")
                local name = tostring(t.Name or "")
                if tip:find("fruit", 1, true) or name:lower():find("fruit", 1, true) then
                    return name
                end
            end
        end
        return nil
    end

    return scan(backpack) or scan(char)
end

local function updateGachaStatus(extra)
    if not GachaStatus then return end
    local mode = "OFF"
    if CFG.GachaOnlyMythical then mode = "SELECTED FRUITS ONLY" end
    if CFG.GachaAutoSpin then mode = mode .. " + AUTO LOOP" end
    if CFG.GachaBypassCooldown then mode = mode .. " + BYPASS" end
    local running = gachaRunning and "RUNNING" or "IDLE"
    local line = string.format(
        "%s | Mode: %s\nLast: %s | Attempts: %s",
        running,
        mode,
        tostring(gachaLastResult),
        tostring(gachaAttempts)
    )
    if extra and extra ~= "" then
        line = line .. "\n" .. tostring(extra)
    end
    GachaStatus:Set({Title = "Gacha Status", Content = line})
end

local function tryBypassGachaCooldown()
    pcall(function()
        local plr = LocalPlayer

        for _, name in ipairs({"CousinCooldown", "GachaCooldown", "FruitGachaCooldown", "Cousin", "Gacha", "CousinDealerCooldown"}) do
            local v = plr:FindFirstChild(name, true)
            if v then
                if v:IsA("BoolValue") then
                    v.Value = false
                elseif v:IsA("NumberValue") or v:IsA("IntValue") then
                    v.Value = 0
                elseif v:IsA("StringValue") then
                    v.Value = ""
                end
            end
        end

        local data = plr:FindFirstChild("Data")
        if data then
            for _, v in ipairs(data:GetDescendants()) do
                if v:IsA("NumberValue") or v:IsA("IntValue") then
                    local n = string.lower(v.Name)
                    if n:find("cousin", 1, true) or n:find("gacha", 1, true) or n:find("dealer", 1, true) then
                        if n:find("cool", 1, true) or n:find("time", 1, true) or n:find("timer", 1, true) then
                            v.Value = 0
                        end
                    end
                end
            end
        end

        local playerGui = plr:FindFirstChild("PlayerGui")
        if playerGui then
            for _, gui in ipairs(playerGui:GetDescendants()) do
                if gui:IsA("TextLabel") or gui:IsA("TextButton") then
                    local t = string.lower(gui.Text or "")
                    if t:find("cooldown", 1, true) or t:find("next roll", 1, true) or t:find("next spin", 1, true) or t:find("come back", 1, true) then
                        if #t < 80 then
                            pcall(function() gui.Text = "Ready" end)
                            pcall(function() gui.Visible = false end)
                        end
                    end
                end
            end
        end
    end)
end

local function spinGachaOnce()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes then return nil, "Remotes folder not found" end
    local commF = remotes:FindFirstChild("CommF_")
    if not commF then return nil, "CommF_ not found" end

    if CFG.GachaBypassCooldown then
        tryBypassGachaCooldown()
    end

    local attempts = {
        function() return commF:InvokeServer("Cousin", "Buy") end,
        function() return commF:InvokeServer("Cousin", "Buy", true) end,
        function() return commF:InvokeServer("Cousin", "Buy", 1) end,
    }

    local lastErr = nil
    for _, fn in ipairs(attempts) do
        local ok, result = pcall(fn)
        if ok then
            local fruitName = extractFruitName(result)
            if fruitName and fruitName ~= "" then
                return fruitName, nil
            end
            if result == true then
                local found = detectRecentFruit()
                if found then return found, nil end
                return "Purchased(true)", nil
            end
            lastErr = "No fruit name in result (type: " .. typeof(result) .. ")"
        else
            lastErr = tostring(result)
        end
    end

    local found = detectRecentFruit()
    if found then return found, nil end

    return nil, lastErr or "Unknown gacha error"
end

local function stopGacha()
    gachaRunning = false
    updateGachaStatus("Stopped.")
end

local function startGachaLoop(forceOnce)
    if gachaRunning then
        Rayfield:Notify({
            Title = "Gacha",
            Content = "Already running.",
            Duration = 2
        })
        return
    end

    gachaRunning = true
    gachaAttempts = 0
    updateGachaStatus("Starting...")

    task.spawn(function()
        local maxAttempts = math.max(1, math.floor(tonumber(CFG.GachaMaxAttempts) or 1000))

        while gachaRunning and CFG.Enabled do
            gachaAttempts += 1
            local fruitName, err = spinGachaOnce()

            if fruitName then
                gachaLastResult = fruitName
                local wanted = isWantedFruit(fruitName)

                if wanted then
                    updateGachaStatus("TARGET FRUIT MILA: " .. tostring(fruitName))
                    Rayfield:Notify({
                        Title = "Target Fruit",
                        Content = "MILA: " .. tostring(fruitName) .. " (attempts: " .. gachaAttempts .. ")",
                        Duration = 7
                    })

                    if CFG.GachaAutoSpin and CFG.GachaContinueAfterMythical then
                        -- continue spinning for more
                    else
                        gachaRunning = false
                        break
                    end
                else
                    if CFG.GachaOnlyMythical then
                        updateGachaStatus("Got: " .. tostring(fruitName) .. " (target nahi, reroll...)")
                    else
                        updateGachaStatus("Got: " .. tostring(fruitName))
                        Rayfield:Notify({
                            Title = "Gacha Roll",
                            Content = "Got: " .. tostring(fruitName),
                            Duration = 2
                        })
                        if not CFG.GachaAutoSpin then
                            gachaRunning = false
                            break
                        end
                    end
                end
            else
                local errText = tostring(err)
                gachaLastResult = "Error: " .. errText
                updateGachaStatus("Error: " .. errText .. " | retrying...")
                if not CFG.GachaBypassCooldown then
                    gachaRunning = false
                    break
                end
            end

            if (not CFG.GachaOnlyMythical) and (not CFG.GachaAutoSpin) then
                gachaRunning = false
                break
            end

            if gachaAttempts >= maxAttempts then
                updateGachaStatus("Max attempts reached (" .. maxAttempts .. "). Stopped.")
                Rayfield:Notify({
                    Title = "Gacha",
                    Content = "Max attempts reached (" .. maxAttempts .. "). Stopped.",
                    Duration = 4
                })
                gachaRunning = false
                break
            end

            local delay = tonumber(CFG.GachaSpinDelay) or 0.2
            if CFG.GachaBypassCooldown then
                delay = math.clamp(delay, 0, 10)
                if delay == 0 then
                    task.wait() -- yield once, no timer wait
                else
                    task.wait(delay)
                end
            else
                task.wait(math.clamp(delay, 0.2, 10))
            end
        end

        if not gachaRunning then
            updateGachaStatus()
        end
    end)
end

GachaTab:CreateSection("Selected Fruit Gacha (Cousin)")

GachaStatus = GachaTab:CreateParagraph({
    Title = "Gacha Status",
    Content = "IDLE | Mode: OFF\nLast: none | Attempts: 0"
})

GachaTab:CreateToggle({
    Name = "Only Selected Fruits Mode (target fruit tak auto-reroll)",
    CurrentValue = CFG.GachaOnlyMythical,
    Callback = function(v)
        CFG.GachaOnlyMythical = v
        updateGachaStatus()
    end
})

GachaTab:CreateToggle({
    Name = "Auto Spin Loop",
    CurrentValue = CFG.GachaAutoSpin,
    Callback = function(v)
        CFG.GachaAutoSpin = v
        updateGachaStatus()
        if v then
            startGachaLoop(false)
        else
            if not CFG.GachaOnlyMythical then
                stopGacha()
            end
        end
    end
})

GachaTab:CreateToggle({
    Name = "Continue After Target Fruit (loop mein next target bhi dhundhta rahe)",
    CurrentValue = CFG.GachaContinueAfterMythical,
    Callback = function(v)
        CFG.GachaContinueAfterMythical = v
        updateGachaStatus()
    end
})

GachaTab:CreateToggle({
    Name = "Bypass Cooldown (direct remote + no wait + timer cleanup)",
    CurrentValue = CFG.GachaBypassCooldown,
    Callback = function(v)
        CFG.GachaBypassCooldown = v
        updateGachaStatus()
    end
})

GachaTab:CreateSlider({
    Name = "Spin Delay",
    Range = {0, 10},
    Increment = 0.05,
    Suffix = "s",
    CurrentValue = CFG.GachaSpinDelay,
    Callback = function(v) CFG.GachaSpinDelay = v end
})

GachaTab:CreateSlider({
    Name = "Max Attempts (safety)",
    Range = {10, 5000},
    Increment = 10,
    Suffix = "",
    CurrentValue = CFG.GachaMaxAttempts,
    Callback = function(v) CFG.GachaMaxAttempts = v end
})

GachaTab:CreateInput({
    Name = "Target Fruit List (comma separated)",
    CurrentValue = table.concat(CFG.MythicalList, ","),
    PlaceholderText = "Kitsune,Dragon,Dragon-East,Dragon-West",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        local list = {}
        for part in string.gmatch(tostring(text), "[^,]+") do
            part = string.gsub(part, "^%s+", "")
            part = string.gsub(part, "%s+$", "")
            if #part > 0 then
                table.insert(list, part)
            end
        end
        if #list > 0 then
            CFG.MythicalList = list
            updateGachaStatus("Target fruit list updated.")
        end
    end
})

GachaTab:CreateButton({
    Name = "Spin Gacha Now (Cousin)",
    Callback = function()
        startGachaLoop(true)
    end
})

GachaTab:CreateButton({
    Name = "Stop Gacha",
    Callback = function()
        stopGacha()
        Rayfield:Notify({
            Title = "Gacha",
            Content = "Stopped.",
            Duration = 2
        })
    end
})

GachaTab:CreateParagraph({
    Title = "Note",
    Content = "Default target: Kitsune + Dragon (East/West names match). Bypass ON = direct CommF_ Cousin Buy remote, cooldown UI cleanup, no timer wait. Agar server-side cooldown hard enforce ho to remote reject karega; script retry karegi aur status mein error dikhega."
})

task.spawn(function()
    while task.wait(0.5) do
        if CFG.Enabled and CFG.GachaBypassCooldown then
            tryBypassGachaCooldown()
        end
    end
end)

-- =========================
-- MISC
-- =========================
MiscTab:CreateSection("Safety / Utility")

MiscTab:CreateToggle({
    Name = "Safe Mode (low HP escape)",
    CurrentValue = CFG.SafeMode,
    Callback = function(v) CFG.SafeMode = v end
})

MiscTab:CreateSlider({
    Name = "Safe HP %",
    Range = {5, 80},
    Increment = 1,
    Suffix = "%",
    CurrentValue = CFG.SafeHealthPercent,
    Callback = function(v) CFG.SafeHealthPercent = v end
})

MiscTab:CreateSlider({
    Name = "Safe Height",
    Range = {200, 5000},
    Increment = 100,
    Suffix = "studs",
    CurrentValue = CFG.SafeHeight,
    Callback = function(v) CFG.SafeHeight = v end
})

MiscTab:CreateButton({
    Name = "Server Hop (same place)",
    Callback = function()
        local placeId = game.PlaceId
        local servers = {}
        local ok, result = pcall(function()
            return HttpService:JSONDecode(game:HttpGet(
                "https://games.roblox.com/v1/games/" .. tostring(placeId) .. "/servers/Public?sortOrder=Asc&limit=100"
            ))
        end)
        if ok and result and result.data then
            for _, srv in ipairs(result.data) do
                if srv.playing < srv.maxPlayers and srv.id ~= game.JobId then
                    table.insert(servers, srv.id)
                end
            end
        end
        if #servers > 0 then
            local pick = servers[math.random(1, #servers)]
            TeleportService:TeleportToPlaceInstance(placeId, pick, LocalPlayer)
        else
            Rayfield:Notify({
                Title = "Server Hop",
                Content = "No available server found right now.",
                Duration = 4
            })
        end
    end
})

MiscTab:CreateButton({
    Name = "Rejoin Server",
    Callback = function()
        TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, LocalPlayer)
    end
})

MiscTab:CreateButton({
    Name = "Destroy UI",
    Callback = function()
        CFG.Enabled = false
        CFG.Camlock = false
        CFG.ESP = false
        CFG.AutoClick = false
        CFG.AutoCombo = false
        CFG.KillMode = false
        CFG.AutoFullCombo = false
        CFG.StickToTarget = false
        CFG.AutoDodge = false
        CFG.Fly = false
        CFG.Noclip = false
        CFG.GachaAutoSpin = false
        stopGacha()
        for _, obj in pairs(getgenv()._P_ESPObjects or {}) do
            if obj and obj.Remove then pcall(function() obj:Remove() end) end
        end
        getgenv()._P_ESPObjects = {}
        Rayfield:Destroy()
    end
})

-- =========================
-- TARGETING
-- =========================
local CurrentTarget = nil

local function isValidTarget(plr)
    if not plr or plr == LocalPlayer then return false end
    if CFG.TeamCheck and LocalPlayer.Team and plr.Team and plr.Team == LocalPlayer.Team then
        return false
    end
    if CFG.AliveCheck and not isAlive(plr) then
        return false
    end
    local myHRP = getHRP(LocalPlayer)
    local hrp = getHRP(plr)
    if not myHRP or not hrp then return false end
    local dist = (myHRP.Position - hrp.Position).Magnitude
    if dist > (tonumber(CFG.MaxDistance) or 8000) then return false end
    return true, dist
end

local function getManualTarget()
    local needle = string.lower(tostring(CFG.ManualTargetName or ""))
    if needle == "" then return nil end
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer then
            local nameMatch = string.lower(plr.Name):find(needle, 1, true)
            local displayMatch = string.lower(plr.DisplayName):find(needle, 1, true)
            if nameMatch or displayMatch then
                local ok = isValidTarget(plr)
                if ok then return plr end
            end
        end
    end
    return nil
end

local function getTarget()
    if not CFG.Enabled then return nil end

    if CFG.TargetMode == "Manual" then
        local manual = getManualTarget()
        if manual then return manual end
    end

    local myHRP = getHRP(LocalPlayer)
    if not myHRP then return nil end

    local best = nil
    local bestScore = math.huge

    for _, plr in ipairs(Players:GetPlayers()) do
        local valid, dist = isValidTarget(plr)
        if valid then
            if CFG.TargetMode == "Nearest" then
                if dist < bestScore then
                    bestScore = dist
                    best = plr
                end
            elseif CFG.TargetMode == "LowestHP" then
                local hum = getHum(plr)
                local hp = hum and hum.Health or math.huge
                if hp < bestScore then
                    bestScore = hp
                    best = plr
                end
            elseif CFG.TargetMode == "HighestBounty" then
                local b = getBounty(plr)
                local score = -b
                if score < bestScore then
                    bestScore = score
                    best = plr
                end
            else
                if dist < bestScore then
                    bestScore = dist
                    best = plr
                end
            end
        end
    end

    return best
end

-- =========================
-- FOV CIRCLE
-- =========================
local FOVCircle = nil
if Drawing and Drawing.new then
    FOVCircle = Drawing.new("Circle")
    FOVCircle.Thickness = 2
    FOVCircle.NumSides = 64
    FOVCircle.Radius = CFG.AimFOV
    FOVCircle.Filled = false
    FOVCircle.Transparency = 1
    FOVCircle.Visible = false
    FOVCircle.Color = Color3.fromRGB(255, 80, 80)
end

-- =========================
-- ESP
-- =========================
getgenv()._P_ESPObjects = getgenv()._P_ESPObjects or {}

local function newDrawing(className)
    if Drawing and Drawing.new then
        local ok, obj = pcall(function() return Drawing.new(className) end)
        if ok then return obj end
    end
    return nil
end

local function ensureESP(plr)
    if not getgenv()._P_ESPObjects[plr] then
        local text = newDrawing("Text")
        if text then
            text.Size = 14
            text.Center = true
            text.Outline = true
            text.Color = Color3.fromRGB(255, 255, 255)
            text.Visible = false
        end

        local box = newDrawing("Square")
        if box then
            box.Thickness = 1
            box.Filled = false
            box.Transparency = 1
            box.Color = Color3.fromRGB(255, 80, 80)
            box.Visible = false
        end

        getgenv()._P_ESPObjects[plr] = { Text = text, Box = box }
    end
    return getgenv()._P_ESPObjects[plr]
end

local function hideESP(plr)
    local obj = getgenv()._P_ESPObjects[plr]
    if not obj then return end
    if obj.Text then obj.Text.Visible = false end
    if obj.Box then obj.Box.Visible = false end
end

local function removeESPForPlayer(plr)
    local obj = getgenv()._P_ESPObjects[plr]
    if not obj then return end
    if obj.Text then pcall(function() obj.Text:Remove() end) end
    if obj.Box then pcall(function() obj.Box:Remove() end) end
    getgenv()._P_ESPObjects[plr] = nil
end

Players.PlayerRemoving:Connect(removeESPForPlayer)

-- =========================
-- CAMLOCK / AIM
-- =========================
local function getAimPart(char)
    if not char then return nil end
    local part = char:FindFirstChild(CFG.CamlockPart)
    if not part then
        part = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head")
    end
    return part
end

local function getPredictedPosition(plr)
    local char = getChar(plr)
    local part = getAimPart(char)
    if not part then return nil end

    local pos = part.Position
    local vel = part.AssemblyLinearVelocity or part.Velocity or Vector3.zero
    local pred = tonumber(CFG.Prediction) or 0
    return pos + (vel * pred)
end

local function isInFOV(screenPos)
    if not FOVCircle then return true end
    local mousePos = UserInputService:GetMouseLocation()
    local delta = (Vector2.new(screenPos.X, screenPos.Y) - mousePos)
    return delta.Magnitude <= (CFG.AimFOV or 180)
end

-- =========================
-- SAFE MODE
-- =========================
local safeModeActive = false
local lastSafeTween = nil

local function cancelSafeTween()
    if lastSafeTween then
        pcall(function() lastSafeTween:Cancel() end)
        lastSafeTween = nil
    end
end

local function escapeToSky()
    local hrp = getHRP(LocalPlayer)
    if not hrp then return end

    cancelSafeTween()
    local targetPos = hrp.Position + Vector3.new(0, tonumber(CFG.SafeHeight) or 1200, 0)
    local distance = (targetPos - hrp.Position).Magnitude
    local speed = math.max(tonumber(CFG.SafeTweenSpeed) or 120, 20)
    local duration = distance / speed

    local info = TweenInfo.new(duration, Enum.EasingStyle.Linear)
    local ok, tween = pcall(function()
        return TweenService:Create(hrp, info, {CFrame = CFrame.new(targetPos)})
    end)
    if ok and tween then
        lastSafeTween = tween
        tween:Play()
    else
        hrp.CFrame = CFrame.new(targetPos)
    end
end

-- =========================
-- AUTO BUSO / KEN
-- =========================
local lastBusoTry = 0
local lastKenTry = 0

local function tryAutoBuso()
    if not CFG.AutoBuso then return end
    if tick() - lastBusoTry < 5 then return end
    lastBusoTry = tick()

    local char = getChar(LocalPlayer)
    if not char then return end
    if char:FindFirstChild("HasBuso") then return end

    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes and remotes:FindFirstChild("CommF_") then
        pcall(function()
            remotes.CommF_:InvokeServer("Buso")
        end)
    end
end

local function tryAutoKen()
    if not CFG.AutoKen then return end
    if tick() - lastKenTry < 10 then return end
    lastKenTry = tick()

    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes and remotes:FindFirstChild("CommE") then
        pcall(function()
            remotes.CommE:FireServer("Ken", true)
        end)
    end
end

-- =========================
-- INPUT HELPERS
-- =========================
local function pressKey(key)
    key = string.upper(tostring(key or ""))
    if key == "" then return end

    local keyCode = Enum.KeyCode[key]
    if not keyCode then return end

    if type(keypress) == "function" and type(keyrelease) == "function" then
        pcall(function()
            keypress(keyCode)
            task.wait(0.03)
            keyrelease(keyCode)
        end)
        return
    end

    pcall(function()
        VirtualInputManager:SendKeyEvent(true, keyCode, false, game)
        task.wait(0.03)
        VirtualInputManager:SendKeyEvent(false, keyCode, false, game)
    end)
end

local function mouseClick()
    if type(mouse1click) == "function" then
        pcall(mouse1click)
        return
    end
    if type(mouse1press) == "function" and type(mouse1release) == "function" then
        pcall(function()
            mouse1press()
            task.wait(0.02)
            mouse1release()
        end)
        return
    end
    pcall(function()
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, true, game, 0)
        task.wait(0.02)
        VirtualInputManager:SendMouseButtonEvent(0, 0, 0, false, game, 0)
    end)
end

-- =========================
-- WEAPON / COMBAT HELPERS
-- =========================
local function equipWeaponType(wantedType)
    local char = getChar(LocalPlayer)
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char or not backpack then return end

    local wanted = wantedType or CFG.WeaponType or "Melee"

    local function isWanted(t)
        if not t or not t:IsA("Tool") then return false end
        local name = string.lower(t.Name or "")
        local tip = string.lower(t.ToolTip or "")

        if wanted == "Melee" then
            return tip == "melee"
                or tip:find("melee", 1, true)
                or name:find("combat", 1, true)
                or name:find("black leg", 1, true)
                or name:find("electro", 1, true)
                or name:find("fishman", 1, true)
                or name:find("dragon claw", 1, true)
                or name:find("superhuman", 1, true)
                or name:find("death step", 1, true)
                or name:find("sharkman", 1, true)
                or name:find("electric claw", 1, true)
                or name:find("dragon talon", 1, true)
                or name:find("godhuman", 1, true)
                or name:find("sanguine", 1, true)
        elseif wanted == "Sword" then
            return tip == "sword" or tip:find("sword", 1, true)
        elseif wanted == "Blox Fruit" then
            return tip == "blox fruit" or tip:find("blox fruit", 1, true) or (tip:find("fruit", 1, true) and not tip:find("gun", 1, true))
        end
        return false
    end

    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped and isWanted(equipped) then return end

    for _, t in ipairs(backpack:GetChildren()) do
        if isWanted(t) then
            pcall(function()
                local hum = getHum(LocalPlayer)
                if hum then hum:EquipTool(t) end
            end)
            return
        end
    end
end

local function tryFastAttack()
    if not (CFG.FastAttack or CFG.NoAttackCooldown or CFG.AttackAura or CFG.KillMode) then return end

    pcall(function()
        local ps = LocalPlayer:FindFirstChild("PlayerScripts")
        if not ps then return end
        local cf = ps:FindFirstChild("CombatFramework")
        if not cf then return end
        local CombatFramework = require(cf)
        local controller = CombatFramework and CombatFramework.activeController
        if not controller then return end

        if CFG.FastAttack or CFG.NoAttackCooldown or CFG.KillMode then
            pcall(function() controller.timeToNextAttack = 0 end)
            pcall(function() controller.timeToNextAttack = -(math.huge) end)
            pcall(function() controller.hitboxMagnitude = math.max(tonumber(CFG.AttackAuraRange) or 60, 60) end)
            pcall(function() controller.active = false end)
            pcall(function() controller.increment = 4 end)
            pcall(function() controller.blocking = false end)
            pcall(function() controller.timeToNextBlock = 0 end)
            pcall(function() controller.focusStart = 0 end)
        end
    end)
end

-- =========================
-- COMBO SYSTEM
-- =========================
local comboRunning = false

local function runProCombo(target)
    if comboRunning then return end
    comboRunning = true

    task.spawn(function()
        local t = target or CurrentTarget or getTarget()
        if not t or not isAlive(t) then
            comboRunning = false
            return
        end

        local function doKeys(keys)
            for _, key in ipairs(keys or {}) do
                if not CFG.Enabled then return end
                local live = CurrentTarget or t
                if not isAlive(live) then return end
                if CFG.AimLockOnCombo then CurrentTarget = live end
                pressKey(key)
                mouseClick()
                task.wait(math.clamp(tonumber(CFG.FullComboDelay) or 0.10, 0.03, 1))
            end
        end

        if CFG.ProComboCycle then
            equipWeaponType("Melee")
            task.wait(0.08)
            doKeys(CFG.MeleeComboKeys)

            equipWeaponType("Sword")
            task.wait(0.08)
            doKeys(CFG.SwordComboKeys)

            equipWeaponType("Blox Fruit")
            task.wait(0.08)
            doKeys(CFG.FruitComboKeys)

            equipWeaponType("Melee")
            task.wait(0.05)
            doKeys(CFG.MeleeComboKeys)
        else
            if CFG.AutoEquipWeapon then
                equipWeaponType(CFG.WeaponType)
                task.wait(0.05)
            end
            doKeys(CFG.FullComboKeys)
        end

        comboRunning = false
    end)
end

-- =========================
-- STICK / DODGE
-- =========================
local lastDodgeBlink = 0

local function getStickCFrame(targetHRP)
    local mode = CFG.StickMode or "Behind"
    local dist = tonumber(CFG.StickDistance) or 5
    local h = tonumber(CFG.StickHeight) or 0

    if mode == "Behind" then
        return targetHRP.CFrame * CFrame.new(0, h, dist)
    elseif mode == "Front" then
        return targetHRP.CFrame * CFrame.new(0, h, -dist)
    elseif mode == "Above" then
        return targetHRP.CFrame * CFrame.new(0, math.max(dist, 3), 0)
    elseif mode == "Under" then
        return targetHRP.CFrame * CFrame.new(0, -math.max(dist, 3), 0)
    elseif mode == "Orbit" then
        local angle = tick() * (tonumber(CFG.OrbitSpeed) or 12)
        local r = tonumber(CFG.OrbitRadius) or 7
        local offset = Vector3.new(math.cos(angle) * r, h, math.sin(angle) * r)
        return CFrame.new(targetHRP.Position + offset, targetHRP.Position)
    end

    return targetHRP.CFrame * CFrame.new(0, h, dist)
end

local function getDodgeCFrame(targetHRP)
    local mode = CFG.DodgeMode or "Orbit"
    local d = tonumber(CFG.DodgeDistance) or 12

    if mode == "Orbit" then
        local angle = tick() * 14
        local y = math.sin(tick() * 8) * math.min(d, 10)
        local offset = Vector3.new(math.cos(angle) * d, y, math.sin(angle) * d)
        return CFrame.new(targetHRP.Position + offset, targetHRP.Position)
    elseif mode == "RandomBlink" then
        local offsets = {
            Vector3.new(d, 0, 0),
            Vector3.new(-d, 0, 0),
            Vector3.new(0, 0, d),
            Vector3.new(0, 0, -d),
            Vector3.new(d, 4, d),
            Vector3.new(-d, 4, -d),
            Vector3.new(d, 6, -d),
            Vector3.new(-d, 6, d),
            Vector3.new(0, d, 0),
        }
        local pick = offsets[math.random(1, #offsets)]
        return CFrame.new(targetHRP.Position + pick, targetHRP.Position)
    elseif mode == "Up" then
        return CFrame.new(targetHRP.Position + Vector3.new(0, d, 0), targetHRP.Position)
    end

    return targetHRP.CFrame
end

-- =========================
-- DOUBLE CLICK TARGET LOCK
-- =========================
local lastClickTime = 0
local lastClickTarget = nil

local function getPlayerFromMouse()
    local mouse = LocalPlayer:GetMouse()
    if not mouse then return nil end
    local target = mouse.Target
    if not target then return nil end
    local model = target:FindFirstAncestorOfClass("Model")
    if not model then return nil end
    return Players:GetPlayerFromCharacter(model)
end

-- =========================
-- COMBAT LOOPS
-- =========================
task.spawn(function()
    while task.wait(0.03) do
        local delay = tonumber(CFG.AutoClickDelay) or 0.05
        if CFG.Enabled and (CFG.AutoClick or CFG.AttackAura or CFG.KillMode) then
            local hum = getHum(LocalPlayer)
            local shouldClick = CFG.AutoClick

            if CFG.AttackAura and CurrentTarget then
                local myHRP = getHRP(LocalPlayer)
                local tHRP = getHRP(CurrentTarget)
                if myHRP and tHRP then
                    local dist = (myHRP.Position - tHRP.Position).Magnitude
                    if dist <= (tonumber(CFG.AttackAuraRange) or 60) then
                        shouldClick = true
                    end
                end
            end

            if CFG.KillMode and CurrentTarget then
                shouldClick = true
            end

            if shouldClick and hum and hum.Health > 0 then
                mouseClick()
            end
            task.wait(math.max(delay, 0.01))
        else
            task.wait(0.1)
        end
    end
end)

task.spawn(function()
    while task.wait(0.1) do
        if CFG.Enabled and CFG.AutoCombo and CurrentTarget and isAlive(CurrentTarget) then
            for _, key in ipairs(CFG.ComboKeys or {}) do
                if not (CFG.Enabled and CFG.AutoCombo and CurrentTarget) then break end
                pressKey(key)
                task.wait(math.clamp(tonumber(CFG.ComboDelay) or 0.18, 0.05, 2))
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.15) do
        if CFG.Enabled and (CFG.KillMode or CFG.AutoFullCombo) and CurrentTarget and isAlive(CurrentTarget) then
            runProCombo(CurrentTarget)
            task.wait(0.2)
        end
    end
end)

task.spawn(function()
    while task.wait(0.25) do
        if CFG.Enabled and (CFG.FastAttack or CFG.NoAttackCooldown or CFG.AttackAura or CFG.KillMode) then
            tryFastAttack()
        end
    end
end)

-- =========================
-- MOVEMENT / FLY / NOCLIP
-- =========================
local flyConn = nil
local flyBV = nil
local flyBG = nil

local function stopFly()
    if flyConn then flyConn:Disconnect() flyConn = nil end
    if flyBV then pcall(function() flyBV:Destroy() end) flyBV = nil end
    if flyBG then pcall(function() flyBG:Destroy() end) flyBG = nil end
end

local function startFly()
    stopFly()
    local hrp = getHRP(LocalPlayer)
    if not hrp then return end

    flyBV = Instance.new("BodyVelocity")
    flyBV.MaxForce = Vector3.new(1e9, 1e9, 1e9)
    flyBV.Velocity = Vector3.zero
    flyBV.Parent = hrp

    flyBG = Instance.new("BodyGyro")
    flyBG.MaxTorque = Vector3.new(1e9, 1e9, 1e9)
    flyBG.P = 9e4
    flyBG.CFrame = hrp.CFrame
    flyBG.Parent = hrp

    flyConn = RunService.RenderStepped:Connect(function()
        local charHRP = getHRP(LocalPlayer)
        if not (CFG.Fly and charHRP and flyBV and flyBG) then
            return
        end

        local cam = Workspace.CurrentCamera
        local move = Vector3.zero
        local speed = tonumber(CFG.FlySpeed) or 200

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move += cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move -= cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move -= cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move += cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move += Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move -= Vector3.new(0, 1, 0) end

        if move.Magnitude > 0 then
            move = move.Unit * speed
        end

        flyBV.Velocity = move
        flyBG.CFrame = cam.CFrame
    end)
end

RunService.Stepped:Connect(function()
    if CFG.Noclip then
        local char = getChar(LocalPlayer)
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") then
                    part.CanCollide = false
                end
            end
        end
    end
end)

task.spawn(function()
    while task.wait(0.2) do
        if CFG.Enabled then
            local hum = getHum(LocalPlayer)
            if hum then
                if CFG.SpeedEnabled then
                    hum.WalkSpeed = tonumber(CFG.WalkSpeed) or 16
                end
                if CFG.JumpEnabled then
                    hum.UseJumpPower = true
                    hum.JumpPower = tonumber(CFG.JumpPower) or 50
                end
            end
        end

        if CFG.Fly then
            if not flyConn then
                startFly()
            end
        else
            if flyConn then
                stopFly()
            end
        end
    end
end)

-- =========================
-- INPUT / MAIN RENDER LOOP
-- =========================
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end

    if input.UserInputType == Enum.UserInputType.MouseButton1 then
        local now = tick()
        local clickedPlr = getPlayerFromMouse()

        if CFG.DoubleClickLock and clickedPlr and clickedPlr ~= LocalPlayer then
            if (now - lastClickTime) <= 0.35 and lastClickTarget == clickedPlr then
                CFG.TargetMode = "Manual"
                CFG.ManualTargetName = clickedPlr.Name
                CurrentTarget = clickedPlr
                CFG.Camlock = true
                Rayfield:Notify({
                    Title = "Target Locked",
                    Content = clickedPlr.DisplayName .. " (@" .. clickedPlr.Name .. ")",
                    Duration = 3
                })

                if CFG.AutoComboOnLock then
                    task.spawn(function()
                        task.wait(0.05)
                        runProCombo(clickedPlr)
                    end)
                end
            end
            lastClickTarget = clickedPlr
        else
            lastClickTarget = nil
        end

        lastClickTime = now

        if CFG.AutoComboOnHit and CurrentTarget and isAlive(CurrentTarget) then
            task.spawn(function()
                task.wait(0.03)
                runProCombo(CurrentTarget)
            end)
        end
    end

    if input.UserInputType == Enum.UserInputType.Keyboard then
        local keyName = input.KeyCode.Name
        if keyName == string.upper(tostring(CFG.CamlockKey or "Q")) then
            CFG.Camlock = not CFG.Camlock
            Rayfield:Notify({
                Title = "Camlock",
                Content = CFG.Camlock and "ON" or "OFF",
                Duration = 2
            })
        elseif keyName == string.upper(tostring(CFG.KillModeKey or "R")) then
            CFG.KillMode = not CFG.KillMode
            Rayfield:Notify({
                Title = "Kill Mode",
                Content = CFG.KillMode and "ON" or "OFF",
                Duration = 2
            })
        elseif keyName == string.upper(tostring(CFG.FullComboKey or "T")) then
            runProCombo(CurrentTarget or getTarget())
            Rayfield:Notify({
                Title = "Full Combo",
                Content = "Combo burst fired",
                Duration = 1.5
            })
        end
    end
end)

RunService.RenderStepped:Connect(function()
    local cam = Workspace.CurrentCamera
    Camera = cam

    if FOVCircle then
        FOVCircle.Visible = CFG.ShowFOV and CFG.Camlock and CFG.Enabled
        FOVCircle.Radius = tonumber(CFG.AimFOV) or 350
        FOVCircle.Position = UserInputService:GetMouseLocation()
    end

    if not CFG.Enabled then
        CurrentTarget = nil
        TargetStatus:Set({Title = "Current Target", Content = "script disabled"})
        for plr, _ in pairs(getgenv()._P_ESPObjects) do
            hideESP(plr)
        end
        return
    end

    CurrentTarget = getTarget()

    -- Target status
    if CurrentTarget and isAlive(CurrentTarget) then
        local hrp = getHRP(CurrentTarget)
        local myHRP = getHRP(LocalPlayer)
        local dist = (myHRP and hrp) and math.floor((myHRP.Position - hrp.Position).Magnitude) or 0
        local hum = getHum(CurrentTarget)
        local hp = hum and math.floor(hum.Health) or 0
        local maxHp = hum and math.floor(hum.MaxHealth) or 0
        local bounty = getBounty(CurrentTarget)
        TargetStatus:Set({
            Title = "Current Target",
            Content = string.format(
                "%s (@%s)\nHP: %s/%s | Dist: %s | Bounty: %s",
                CurrentTarget.DisplayName,
                CurrentTarget.Name,
                hp, maxHp, dist, bounty
            )
        })
    else
        TargetStatus:Set({Title = "Current Target", Content = "none"})
    end

    -- Safe mode
    local myHum = getHum(LocalPlayer)
    local myHRP = getHRP(LocalPlayer)
    if CFG.SafeMode and myHum and myHum.MaxHealth > 0 then
        local hpPercent = (myHum.Health / myHum.MaxHealth) * 100
        if hpPercent <= (tonumber(CFG.SafeHealthPercent) or 30) then
            if not safeModeActive then
                safeModeActive = true
                escapeToSky()
                Rayfield:Notify({
                    Title = "Safe Mode",
                    Content = "Low HP detected, escaping upward.",
                    Duration = 2
                })
            end
        else
            safeModeActive = false
        end
    else
        safeModeActive = false
    end

    tryAutoBuso()
    tryAutoKen()

    -- Camlock
    if CFG.Camlock and CurrentTarget then
        local predicted = getPredictedPosition(CurrentTarget)
        if predicted then
            local screenPos, onScreen = worldPointToScreen(predicted)
            local allow = onScreen and isInFOV(screenPos)

            if (not allow) and CFG.TargetMode == "Manual" then
                allow = true
            end
            if (CFG.AimFOV or 350) >= 990 then
                allow = true
            end
            if CFG.KillMode then
                allow = true
            end

            if allow then
                local camPos = cam.CFrame.Position
                local goal = CFrame.lookAt(camPos, predicted)
                local smooth = math.clamp(tonumber(CFG.CamlockSmoothness) or 0.08, 0, 1)
                if smooth <= 0 then
                    cam.CFrame = goal
                else
                    cam.CFrame = cam.CFrame:Lerp(goal, 1 - smooth)
                end
            end
        end
    end

    -- Stick / Dodge movement
    if myHRP and CurrentTarget and isAlive(CurrentTarget) and not safeModeActive and not CFG.Fly then
        local targetHRP = getHRP(CurrentTarget)
        if targetHRP then
            if CFG.AutoDodge then
                local mode = CFG.DodgeMode or "Orbit"
                if mode == "RandomBlink" then
                    if tick() - lastDodgeBlink >= (tonumber(CFG.DodgeBlinkDelay) or 0.12) then
                        lastDodgeBlink = tick()
                        pcall(function()
                            myHRP.CFrame = getDodgeCFrame(targetHRP)
                        end)
                    end
                else
                    pcall(function()
                        myHRP.CFrame = getDodgeCFrame(targetHRP)
                    end)
                end
            elseif CFG.StickToTarget or CFG.KillMode then
                pcall(function()
                    myHRP.CFrame = getStickCFrame(targetHRP)
                end)
            end
        end
    end

    -- ESP
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr == LocalPlayer then
            removeESPForPlayer(plr)
        else
            local espObj = ensureESP(plr)
            local show = false

            if CFG.ESP and espObj and espObj.Text then
                local hrp = getHRP(plr)
                local hum = getHum(plr)
                local myHRP2 = getHRP(LocalPlayer)

                if hrp and hum and hum.Health > 0 and myHRP2 then
                    local dist = (myHRP2.Position - hrp.Position).Magnitude
                    local sameTeam = CFG.TeamCheck and LocalPlayer.Team and plr.Team and (LocalPlayer.Team == plr.Team)

                    if dist <= (tonumber(CFG.ESPMaxDistance) or 8000) and not sameTeam then
                        local pos, onScreen = worldPointToScreen(hrp.Position + Vector3.new(0, 2.5, 0))
                        if onScreen then
                            local parts = {}

                            if CFG.ESPNames then
                                table.insert(parts, plr.DisplayName .. " (@" .. plr.Name .. ")")
                            end
                            if CFG.ESPHealth then
                                table.insert(parts, "HP: " .. math.floor(hum.Health) .. "/" .. math.floor(hum.MaxHealth))
                            end
                            if CFG.ESPDistance then
                                table.insert(parts, "Dist: " .. math.floor(dist))
                            end
                            if CFG.ESPBounty then
                                table.insert(parts, "Bounty: " .. tostring(getBounty(plr)))
                            end

                            espObj.Text.Text = table.concat(parts, " | ")
                            espObj.Text.Position = pos
                            espObj.Text.Visible = (#parts > 0)

                            if CurrentTarget == plr then
                                espObj.Text.Color = Color3.fromRGB(255, 230, 80)
                            else
                                espObj.Text.Color = Color3.fromRGB(255, 255, 255)
                            end

                            show = true
                        end
                    end
                end
            end

            if not show then
                hideESP(plr)
            end
        end
    end
end)

-- =========================
-- CLEANUP ON CHARACTER RESPAWN
-- =========================
LocalPlayer.CharacterAdded:Connect(function(char)
    task.wait(1)
    cancelSafeTween()
    safeModeActive = false

    local hum = char:WaitForChild("Humanoid", 10)
    if hum then
        if CFG.SpeedEnabled then hum.WalkSpeed = tonumber(CFG.WalkSpeed) or 16 end
        if CFG.JumpEnabled then
            hum.UseJumpPower = true
            hum.JumpPower = tonumber(CFG.JumpPower) or 50
        end
    end

    if CFG.Fly then
        task.wait(0.5)
        startFly()
    end
end)

Rayfield:Notify({
    Title = "P Bounty Hunter",
    Content = "Loaded. PvP + Selected Fruit Gacha ready.",
    Duration = 6
})

print("[P_BountyHunter] Loaded.")
