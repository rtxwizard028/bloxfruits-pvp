--[[
    P_BountyHunter.lua  (High School DxD Hub)
    Blox Fruits PvP / Bounty / Gacha / Auto Utility Hub
    Built for executor environments (loadstring + HttpGet + Drawing)

    Highlights:
    - Wizard/Akeno-themed Rayfield UI (Amethyst), mobile friendly, big Akeno image panel
    - Double-click target lock + hard camlock
    - Kill Mode / Pro Combo Cycle (Melee -> Sword -> Fruit)
    - Auto combo on hit / on lock
    - Stick / Orbit / Dodge escape
    - Instant teleport (no tween flight)
    - Mirage Island finder + instant TP
    - Full moon detector + server hop
    - Kitsune Island / Azure Ember helpers
    - Selected-fruit gacha reroll (Kitsune/Dragon default)
    - Fruit dealer sniper (Kitsune/Dragon)
    - Server hop utilities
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
local VirtualUser = game:GetService("VirtualUser")
local GuiService = game:GetService("GuiService")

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
    local cam = Workspace.CurrentCamera
    local screenPos, onScreen = cam:WorldToViewportPoint(pos)
    return Vector2.new(screenPos.X, screenPos.Y), onScreen, screenPos.Z
end

local function safePcall(fn, ...)
    return pcall(fn, ...)
end

-- =========================
-- CONFIG
-- =========================
getgenv().P_Bounty = getgenv().P_Bounty or {}
local CFG = getgenv().P_Bounty

local function setDefault(key, value)
    if CFG[key] == nil then CFG[key] = value end
end

-- Core
setDefault("Enabled", true)
setDefault("TeamCheck", true)
setDefault("AliveCheck", true)
setDefault("TargetMode", "Nearest") -- Nearest, LowestHP, HighestBounty, Manual
setDefault("ManualTargetName", "")
setDefault("MaxDistance", 15000)

-- Aim
setDefault("DoubleClickLock", true)
setDefault("Camlock", false)
setDefault("CamlockKey", "Q")
setDefault("CamlockPart", "HumanoidRootPart")
setDefault("CamlockSmoothness", 0.05)
setDefault("Prediction", 0.135)
setDefault("AimFOV", 500)
setDefault("ShowFOV", true)
setDefault("HardLock", true) -- ignores FOV when locked target exists

-- ESP
setDefault("ESP", false)
setDefault("ESPNames", true)
setDefault("ESPHealth", true)
setDefault("ESPDistance", true)
setDefault("ESPBounty", true)
setDefault("ESPMaxDistance", 15000)

-- Combat
setDefault("AutoBuso", false)
setDefault("AutoKen", false)
setDefault("AutoClick", false)
setDefault("AutoClickDelay", 0.08)

setDefault("KillMode", false)
setDefault("KillModeKey", "R")
setDefault("AutoFullCombo", false)
setDefault("AutoComboOnHit", false)
setDefault("AutoComboOnLock", false)
setDefault("FullComboKey", "T")
setDefault("FullComboKeys", {"Z", "X", "C", "V", "F"})
setDefault("MeleeComboKeys", {"Z", "X", "C"})
setDefault("SwordComboKeys", {"Z", "X"})
setDefault("FruitComboKeys", {"Z", "X", "C", "V", "F"})
setDefault("ProComboCycle", true)
setDefault("FullComboDelay", 0.08)
setDefault("AimLockOnCombo", true)
setDefault("AutoEquipWeapon", true)
setDefault("WeaponType", "Melee")
setDefault("AttackAura", false)
setDefault("AttackAuraRange", 80)
setDefault("FastAttack", false)
setDefault("NoAttackCooldown", false)

-- Movement / stick / dodge
setDefault("StickToTarget", false)
setDefault("StickMode", "Behind") -- Behind, Above, Under, Front, Orbit
setDefault("StickDistance", 4)
setDefault("StickHeight", 0)
setDefault("OrbitSpeed", 14)
setDefault("OrbitRadius", 7)

setDefault("AutoDodge", false)
setDefault("DodgeMode", "Orbit") -- Orbit, RandomBlink, Up
setDefault("DodgeDistance", 12)
setDefault("DodgeBlinkDelay", 0.10)

setDefault("SafeMode", false)
setDefault("SafeHealthPercent", 30)
setDefault("SafeHeight", 1500)
setDefault("SafeTweenSpeed", 160)

setDefault("SpeedEnabled", false)
setDefault("WalkSpeed", 180)
setDefault("JumpEnabled", false)
setDefault("JumpPower", 180)
setDefault("Noclip", false)
setDefault("Fly", false)
setDefault("FlySpeed", 220)

-- Gacha / Fruits
setDefault("GachaOnlyMythical", true)
setDefault("GachaAutoSpin", false)
setDefault("GachaBypassCooldown", true)
setDefault("GachaSpinDelay", 0.15)
setDefault("GachaMaxAttempts", 5000)
setDefault("GachaContinueAfterMythical", false)
setDefault("MythicalList", {"Kitsune", "Dragon", "Dragon-East", "Dragon-West"})

setDefault("AutoBuyFruitSniper", false)
setDefault("FruitSniperList", {"Kitsune-Kitsune", "Dragon-Dragon"})
setDefault("AutoStoreFruit", false)
setDefault("AutoStoreFruits", false)

-- Auto utilities
setDefault("AutoFindMirage", false)
setDefault("AutoTeleportMirage", false)
setDefault("AutoCollectGear", false)
setDefault("AutoFullMoonHop", false)
setDefault("AutoKitsuneIslandTP", false)
setDefault("AutoCollectAzureEmber", false)
setDefault("AutoFindPrehistoric", false)
setDefault("AutoTeleportPrehistoric", false)
setDefault("AutoPrehistoricPressure", false)
setDefault("AutoKillLavaGolem", false)
setDefault("AutoFindKitsuneIsland", false)
setDefault("AutoFindFrozenDimension", false)
setDefault("AutoFarmChests", false)
setDefault("AntiAFK", false)
setDefault("AutoRejoinOnKick", false)
setDefault("KillAuraAll", false)
setDefault("KillAuraRange", 60)
setDefault("TargetAdminsToo", true)
setDefault("NoCooldownHook", true)
setDefault("AutoHaki", false)
setDefault("AutoTeleportToTarget", false)

-- Restore hunt state after server hop
pcall(function()
    local hunt = getgenv()._WizardHunt
    if type(hunt) == "table" then
        for k, v in pairs(hunt) do
            if v == true and CFG[k] ~= nil then
                CFG[k] = true
            end
        end
        getgenv()._WizardHunt = nil
    end
end)

-- =========================
-- UI
-- =========================
local Rayfield = loadstring(game:HttpGet("https://sirius.menu/rayfield"))()

local Window = Rayfield:CreateWindow({
    Name = "High School DxD Hub | Blox Fruits",
    LoadingTitle = "High School DxD Hub",
    LoadingSubtitle = "Blox Fruits | Clean Auto | Lag Free",
    ConfigurationSaving = { Enabled = false },
    Discord = { Enabled = false, Invite = "", RememberJoins = false },
    KeySystem = false,
    Theme = "Amethyst"
})

function notify(title, content, duration)
    pcall(function()
        Rayfield:Notify({
            Title = tostring(title),
            Content = tostring(content),
            Duration = duration or 3
        })
    end)
end


-- Akeno image panel (big, no transparency)
task.spawn(function()
    pcall(function()
        local coreGui = (gethui and gethui()) or game:GetService("CoreGui")
        local existing = coreGui:FindFirstChild("WizardAkenoImage")
        if existing then existing:Destroy() end

        local sg = Instance.new("ScreenGui")
        sg.Name = "WizardAkenoImage"
        sg.ResetOnSpawn = false
        sg.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        sg.IgnoreGuiInset = true
        sg.Parent = coreGui

        local frame = Instance.new("Frame")
        frame.Name = "AkenoFrame"
        frame.AnchorPoint = Vector2.new(0, 0.5)
        frame.Position = UDim2.new(0, 8, 0.60, 0)
        frame.Size = UDim2.new(0, 95, 0, 135)
        frame.BackgroundColor3 = Color3.fromRGB(20, 10, 30)
        frame.BackgroundTransparency = 0
        frame.BorderSizePixel = 0
        frame.ZIndex = 10
        frame.Active = true
        frame.Parent = sg

        local corner = Instance.new("UICorner")
        corner.CornerRadius = UDim.new(0, 14)
        corner.Parent = frame

        local stroke = Instance.new("UIStroke")
        stroke.Color = Color3.fromRGB(190, 90, 255)
        stroke.Thickness = 2.5
        stroke.Parent = frame

        local grad = Instance.new("UIGradient")
        grad.Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(70, 20, 110)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(20, 10, 30))
        })
        grad.Rotation = 90
        grad.Parent = frame

        local title = Instance.new("TextLabel")
        title.BackgroundTransparency = 1
        title.Position = UDim2.new(0, 0, 0, 6)
        title.Size = UDim2.new(1, 0, 0, 16)
        title.Font = Enum.Font.GothamBlack
        title.Text = "DXD HUB"
        title.TextColor3 = Color3.fromRGB(225, 170, 255)
        title.TextSize = 10
        title.ZIndex = 12
        title.Parent = frame

        local subtitle = Instance.new("TextLabel")
        subtitle.BackgroundTransparency = 1
        subtitle.Position = UDim2.new(0, 0, 0, 16)
        subtitle.Size = UDim2.new(1, 0, 0, 10)
        subtitle.Font = Enum.Font.GothamBold
        subtitle.Text = "Akeno"
        subtitle.TextColor3 = Color3.fromRGB(255, 120, 200)
        subtitle.TextSize = 8
        subtitle.ZIndex = 12
        subtitle.Parent = frame

        local img = Instance.new("ImageLabel")
        img.Name = "AkenoImage"
        img.AnchorPoint = Vector2.new(0.5, 0)
        img.Position = UDim2.new(0.5, 0, 0, 28)
        img.Size = UDim2.new(1, -10, 1, -46)
        img.BackgroundColor3 = Color3.fromRGB(15, 8, 24)
        img.BackgroundTransparency = 0
        img.BorderSizePixel = 0
        img.ImageTransparency = 0
        img.ScaleType = Enum.ScaleType.Crop
        img.ZIndex = 12
        img.Parent = frame

        local imgCorner = Instance.new("UICorner")
        imgCorner.CornerRadius = UDim.new(0, 10)
        imgCorner.Parent = img

        local imgStroke = Instance.new("UIStroke")
        imgStroke.Color = Color3.fromRGB(255, 120, 200)
        imgStroke.Thickness = 1.5
        imgStroke.Parent = img

        local footer = Instance.new("TextLabel")
        footer.BackgroundTransparency = 1
        footer.Position = UDim2.new(0, 0, 1, -16)
        footer.Size = UDim2.new(1, 0, 0, 14)
        footer.Font = Enum.Font.GothamBold
        footer.Text = "DXD"
        footer.TextColor3 = Color3.fromRGB(210, 150, 255)
        footer.TextSize = 8
        footer.ZIndex = 12
        footer.Parent = frame

        -- Draggable
        pcall(function()
            local UIS = game:GetService("UserInputService")
            local dragging, dragInput, dragStart, startPos
            frame.InputBegan:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
                    dragging = true
                    dragStart = input.Position
                    startPos = frame.Position
                    input.Changed:Connect(function()
                        if input.UserInputState == Enum.UserInputState.End then dragging = false end
                    end)
                end
            end)
            frame.InputChanged:Connect(function(input)
                if input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch then
                    dragInput = input
                end
            end)
            UIS.InputChanged:Connect(function(input)
                if input == dragInput and dragging then
                    local delta = input.Position - dragStart
                    frame.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
                end
            end)
        end)

        local okAsset = false
        local imageUrls = {
            "https://cdn.myanimelist.net/images/characters/15/280709.jpg",
            "https://w.wallhaven.cc/full/2k/wallhaven-2kzq5m.jpg",
            "https://w.wallhaven.cc/full/w8/wallhaven-w8dmep.jpg",
            "https://i.imgur.com/3ZQ3Z6N.jpeg"
        }
        if writefile and getcustomasset and (game and game.HttpGet) then
            for i, url in ipairs(imageUrls) do
                local ok, data = pcall(function()
                    return game:HttpGet(url)
                end)
                if ok and type(data) == "string" and #data > 1000 then
                    local fname = "wizard_akeno_" .. tostring(i) .. ".jpg"
                    pcall(function() writefile(fname, data) end)
                    local ok2, asset = pcall(function() return getcustomasset(fname) end)
                    if ok2 and type(asset) == "string" and asset ~= "" then
                        img.Image = asset
                        okAsset = true
                        break
                    end
                end
            end
        end

        if not okAsset then
            img.Image = ""
            local fallback = Instance.new("TextLabel")
            fallback.BackgroundTransparency = 1
            fallback.Size = UDim2.new(1, -20, 1, -20)
            fallback.Position = UDim2.new(0, 10, 0, 10)
            fallback.Font = Enum.Font.GothamBold
            fallback.TextWrapped = true
            fallback.Text = "AKENO\nHIMEJIMA\n\nWIZARD HUB"
            fallback.TextColor3 = Color3.fromRGB(235, 170, 255)
            fallback.TextSize = 30
            fallback.ZIndex = 13
            fallback.Parent = img
        end
    end)
end)

local MainTab = Window:CreateTab("Main", 4483362458)
local CombatTab = Window:CreateTab("Combat", 4483362458)
local MasteryTab = Window:CreateTab("Mastery", 4483362458)
local TeleportTab = Window:CreateTab("Teleport", 4483362458)
local MirageTab = Window:CreateTab("Mirage/Kitsune", 4483362458)
local GachaTab = Window:CreateTab("Gacha/Fruits", 4483362458)
local VisualTab = Window:CreateTab("Visuals", 4483362458)
local GuideTab = Window:CreateTab("Guide", 4483362458)
local MiscTab = Window:CreateTab("Misc", 4483362458)


-- =========================
-- TARGET / UTILS
-- =========================
local CurrentTarget = nil
local comboRunning = false
local lastDodgeBlink = 0
local lastClickTime = 0
local lastClickTarget = nil

local function normalizeName(name)
    name = tostring(name or "")
    name = string.gsub(name, "^%s+", "")
    name = string.gsub(name, "%s+$", "")
    return name
end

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
    if dist > (tonumber(CFG.MaxDistance) or 15000) then return false end
    return true, dist
end

local function getManualTarget()
    local needle = string.lower(normalizeName(CFG.ManualTargetName))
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

local function getPlayerFromMouse()
    local mouse = LocalPlayer:GetMouse()
    if not mouse then return nil end
    local target = mouse.Target
    if not target then return nil end
    local model = target:FindFirstAncestorOfClass("Model")
    if not model then return nil end
    return Players:GetPlayerFromCharacter(model)
end

local function instantTP(cf)
    local hrp = getHRP()
    if not hrp then return false end
    local ok = pcall(function()
        hrp.CFrame = cf
    end)
    return ok
end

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
            return tip == "melee" or tip:find("melee", 1, true)
                or name:find("combat", 1, true)
                or name:find("godhuman", 1, true)
                or name:find("superhuman", 1, true)
                or name:find("electric claw", 1, true)
                or name:find("dragon talon", 1, true)
                or name:find("death step", 1, true)
                or name:find("sharkman", 1, true)
                or name:find("sanguine", 1, true)
                or name:find("black leg", 1, true)
                or name:find("electro", 1, true)
                or name:find("fishman", 1, true)
        elseif wanted == "Sword" then
            return tip == "sword" or tip:find("sword", 1, true)
        elseif wanted == "Blox Fruit" then
            return tip == "blox fruit" or tip:find("blox fruit", 1, true) or (tip:find("fruit", 1, true) and not tip:find("gun", 1, true))
        elseif wanted == "Gun" then
            return tip == "gun" or tip:find("gun", 1, true)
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
        local ps = LocalPlayer:FindFirstChildOfClass("PlayerScripts") or LocalPlayer:FindFirstChild("PlayerScripts")
        if not ps then return end
        local cf = ps:FindFirstChild("CombatFramework")
        if not cf then return end
        local CombatFramework = require(cf)
        local controller = CombatFramework and CombatFramework.activeController
        if not controller then return end

        pcall(function() controller.timeToNextAttack = 0 end)
        pcall(function() controller.timeToNextAttack = -(math.huge) end)
        pcall(function() controller.hitboxMagnitude = math.max(tonumber(CFG.AttackAuraRange) or 80, 60) end)
        pcall(function() controller.active = false end)
        pcall(function() controller.increment = 4 end)
        pcall(function() controller.blocking = false end)
        pcall(function() controller.timeToNextBlock = 0 end)
        pcall(function() controller.focusStart = 0 end)
        pcall(function()
            if controller.humanoid then
                controller.humanoid.AutoRotate = false
            end
        end)
    end)
end

-- =========================
-- COMBO SYSTEM
-- =========================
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
                task.wait(math.clamp(tonumber(CFG.FullComboDelay) or 0.08, 0.02, 1))
            end
        end

        if CFG.ProComboCycle then
            equipWeaponType("Melee")
            task.wait(0.06)
            doKeys(CFG.MeleeComboKeys)

            equipWeaponType("Sword")
            task.wait(0.06)
            doKeys(CFG.SwordComboKeys)

            equipWeaponType("Blox Fruit")
            task.wait(0.06)
            doKeys(CFG.FruitComboKeys)

            equipWeaponType("Melee")
            task.wait(0.04)
            doKeys(CFG.MeleeComboKeys)
        else
            if CFG.AutoEquipWeapon then
                equipWeaponType(CFG.WeaponType)
                task.wait(0.04)
            end
            doKeys(CFG.FullComboKeys)
        end

        comboRunning = false
    end)
end

-- =========================
-- STICK / DODGE
-- =========================
local function getStickCFrame(targetHRP)
    local mode = CFG.StickMode or "Behind"
    local dist = tonumber(CFG.StickDistance) or 4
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
        local angle = tick() * (tonumber(CFG.OrbitSpeed) or 14)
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
        local angle = tick() * 16
        local y = math.sin(tick() * 9) * math.min(d, 10)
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
            Vector3.new(0, -2, d),
        }
        local pick = offsets[math.random(1, #offsets)]
        return CFrame.new(targetHRP.Position + pick, targetHRP.Position)
    elseif mode == "Up" then
        return CFrame.new(targetHRP.Position + Vector3.new(0, d, 0), targetHRP.Position)
    end

    return targetHRP.CFrame
end

-- =========================
-- MIRAGE / KITSUNE / FULL MOON / TELEPORT HELPERS
-- =========================
local function instantTeleportTo(cf)
    local hrp = getHRP()
    if not hrp then return false end
    pcall(function()
        hrp.Velocity = Vector3.zero
        hrp.AssemblyLinearVelocity = Vector3.zero
        hrp.CFrame = cf
    end)
    return true
end

local function findIslandByName(pattern)
    for _, v in ipairs(Workspace:GetChildren()) do
        local n = string.lower(v.Name or "")
        if n:find(string.lower(pattern), 1, true) then
            return v
        end
    end
    for _, v in ipairs(Workspace:GetDescendants()) do
        if v:IsA("Model") then
            local n = string.lower(v.Name or "")
            if n:find(string.lower(pattern), 1, true) then
                return v
            end
        end
    end
    return nil
end

local function getModelCFrame(model)
    if not model then return nil end
    if model:IsA("BasePart") then return model.CFrame end
    if model:IsA("Model") then
        if model.PrimaryPart then return model.PrimaryPart.CFrame end
        local part = model:FindFirstChildWhichIsA("BasePart", true)
        if part then return part.CFrame end
    end
    return nil
end

local function tpToMirage()
    local mirage = Workspace:FindFirstChild("MirageIsland") or findIslandByName("MirageIsland") or findIslandByName("Mirage Island")
    local cf = getModelCFrame(mirage)
    if cf then
        instantTeleportTo(cf + Vector3.new(0, 80, 0))
        return true
    end
    return false
end

local function tpToKitsuneIsland()
    local kitsune = Workspace:FindFirstChild("KitsuneIsland") or findIslandByName("KitsuneIsland") or findIslandByName("Kitsune Island")
    local cf = getModelCFrame(kitsune)
    if cf then
        instantTeleportTo(cf + Vector3.new(0, 80, 0))
        return true
    end
    return false
end

local function tpToKitsuneShrine()
    local shrine = Workspace:FindFirstChild("KitsuneShrine") or findIslandByName("KitsuneShrine") or findIslandByName("Shrine")
    local cf = getModelCFrame(shrine)
    if cf then
        instantTeleportTo(cf + Vector3.new(0, 10, 0))
        return true
    end
    return false
end

local function findPrehistoricIsland()
    return Workspace:FindFirstChild("PrehistoricIsland")
        or Workspace:FindFirstChild("Prehistoric Island")
        or Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("PrehistoricIsland")
        or findIslandByName("PrehistoricIsland")
        or findIslandByName("Prehistoric Island")
        or findIslandByName("Prehistoric")
end

local function tpToPrehistoricIsland()
    local ph = findPrehistoricIsland()
    local cf = getModelCFrame(ph)
    if cf then
        instantTeleportTo(cf + Vector3.new(0, 80, 0))
        return true
    end
    return false
end

local function findFrozenDimension()
    return Workspace:FindFirstChild("FrozenDimension")
        or Workspace:FindFirstChild("Frozen Dimension")
        or Workspace:FindFirstChild("DimensionalMicrochip")
        or Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("FrozenDimension")
        or findIslandByName("FrozenDimension")
        or findIslandByName("Frozen Dimension")
        or findIslandByName("Frozen")
end

local function tpToFrozenDimension()
    local fd = findFrozenDimension()
    local cf = getModelCFrame(fd)
    if cf then
        instantTeleportTo(cf + Vector3.new(0, 80, 0))
        return true
    end
    -- fallback: sometimes portal/boat position exists
    local portal = findIslandByName("Frozen") or findIslandByName("Dimensional")
    local cf2 = getModelCFrame(portal)
    if cf2 then
        instantTeleportTo(cf2 + Vector3.new(0, 60, 0))
        return true
    end
    return false
end

local function findMirageIsland()
    return Workspace:FindFirstChild("MirageIsland")
        or Workspace:FindFirstChild("Mirage Island")
        or Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("MirageIsland")
        or findIslandByName("MirageIsland")
        or findIslandByName("Mirage Island")
        or findIslandByName("Mirage")
end

local function findKitsuneIslandObj()
    return Workspace:FindFirstChild("KitsuneIsland")
        or Workspace:FindFirstChild("Kitsune Island")
        or Workspace:FindFirstChild("Map") and Workspace.Map:FindFirstChild("KitsuneIsland")
        or findIslandByName("KitsuneIsland")
        or findIslandByName("Kitsune Island")
        or findIslandByName("Kitsune")
end

local function tpToMirageGear()
    return collectMirageGear()
end

local function findEnemyByName(namePart)
    local needle = string.lower(tostring(namePart or ""))
    local enemies = Workspace:FindFirstChild("Enemies")
    if enemies then
        for _, mob in ipairs(enemies:GetChildren()) do
            local n = string.lower(mob.Name or "")
            if n:find(needle, 1, true) then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local hrp = mob:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    return mob, hum, hrp
                end
            end
        end
    end
    -- fallback: search workspace
    for _, mob in ipairs(Workspace:GetDescendants()) do
        if mob:IsA("Model") then
            local n = string.lower(mob.Name or "")
            if n:find(needle, 1, true) then
                local hum = mob:FindFirstChildOfClass("Humanoid")
                local hrp = mob:FindFirstChild("HumanoidRootPart")
                if hum and hrp and hum.Health > 0 then
                    return mob, hum, hrp
                end
            end
        end
    end
    return nil
end

local function bringMobsTo(mobHRP, namePart)
    pcall(function()
        local enemies = Workspace:FindFirstChild("Enemies")
        if not enemies then return end
        local needle = string.lower(tostring(namePart or ""))
        for _, mob in ipairs(enemies:GetChildren()) do
            if string.lower(mob.Name or ""):find(needle, 1, true) then
                local hrp = mob:FindFirstChild("HumanoidRootPart")
                local hum = mob:FindFirstChildOfClass("Humanoid")
                if hrp and hum and hum.Health > 0 then
                    hrp.CFrame = mobHRP.CFrame
                    hrp.CanCollide = false
                    pcall(function() hum.WalkSpeed = 0 end)
                    pcall(function() hum.JumpPower = 0 end)
                end
            end
        end
    end)
end

local function findFullMoon()
    local ok, phase = pcall(function()
        return Lighting:GetMoonPhase()
    end)
    if ok and phase then
        local s = tostring(phase)
        if s:find("Full", 1, true) then
            return true, s
        end
        return false, s
    end

    -- fallback: check moon texture/name hints
    local sky = Lighting:FindFirstChildOfClass("Sky")
    if sky then
        local moonId = tostring(sky.MoonTextureId or "")
        -- can't reliably map id to phase, but return unknown
        return false, "Unknown (MoonTextureId: " .. moonId .. ")"
    end
    return false, "Unknown"
end

local function collectAzureEmbers()
    local hrp = getHRP()
    if not hrp then return 0 end
    local count = 0
    for _, v in ipairs(Workspace:GetDescendants()) do
        local n = string.lower(v.Name or "")
        if n:find("azureember", 1, true) or n:find("azure ember", 1, true) or n == "embertemplate" then
            local part = nil
            if v:IsA("BasePart") then part = v end
            if not part and v:IsA("Model") then part = v:FindFirstChildWhichIsA("BasePart", true) end
            if part then
                pcall(function()
                    hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
                end)
                count = count + 1
                task.wait(0.15)
            end
        end
    end
    return count
end

local function collectMirageGear()
    local hrp = getHRP()
    if not hrp then return false end
    for _, v in ipairs(Workspace:GetDescendants()) do
        local n = string.lower(v.Name or "")
        if n == "gear" or n:find("blue gear", 1, true) then
            local part = nil
            if v:IsA("BasePart") then part = v end
            if not part and v:IsA("Model") then part = v:FindFirstChildWhichIsA("BasePart", true) end
            if part then
                pcall(function()
                    hrp.CFrame = part.CFrame + Vector3.new(0, 3, 0)
                end)
                return true
            end
        end
    end
    return false
end

local function serverHop()
    local placeId = game.PlaceId
    local servers = {}
    local cursor = ""
    local url = "https://games.roblox.com/v1/games/" .. tostring(placeId) .. "/servers/Public?sortOrder=Asc&limit=100"
    local ok, result = pcall(function()
        local body = nil
        local req = (syn and syn.request) or (http and http.request) or http_request or request
        if req then
            local res = req({Url = url, Method = "GET"})
            body = res and (res.Body or res.body)
        end
        if not body then
            body = game:HttpGet(url)
        end
        return HttpService:JSONDecode(body)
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
        local okTp = pcall(function()
            TeleportService:TeleportToPlaceInstance(placeId, pick, LocalPlayer)
        end)
        if not okTp then
            pcall(function() TeleportService:Teleport(placeId, LocalPlayer) end)
        end
        return true
    end
    -- fallback: plain teleport
    pcall(function() TeleportService:Teleport(placeId, LocalPlayer) end)
    return false
end

local function queueSelf()
    local q = queue_on_teleport or queueonteleport or (syn and syn.queue_on_teleport) or (fluxus and fluxus.queue_on_teleport)
    if q then
        local hunt = {
            AutoFindMirage = CFG.AutoFindMirage and true or false,
            AutoFindPrehistoric = CFG.AutoFindPrehistoric and true or false,
            AutoFindFrozenDimension = CFG.AutoFindFrozenDimension and true or false,
            AutoFindKitsuneIsland = CFG.AutoFindKitsuneIsland and true or false,
            AutoFullMoonHop = CFG.AutoFullMoonHop and true or false,
            AutoTeleportMirage = CFG.AutoTeleportMirage and true or false,
            AutoTeleportPrehistoric = CFG.AutoTeleportPrehistoric and true or false,
            AutoPrehistoricPressure = CFG.AutoPrehistoricPressure and true or false,
            AutoKillLavaGolem = CFG.AutoKillLavaGolem and true or false,
        }
        local huntJson = HttpService:JSONEncode(hunt)
        local loader = "getgenv()._WizardHunt=" .. huntJson .. "; " ..
            [[loadstring(game:HttpGet("https://raw.githubusercontent.com/rtxwizard028/bloxfruits-pvp/refs/heads/main/P_BountyHunter.lua"))()]]
        pcall(function() q(loader) end)
        return true
    end
    return false
end

-- =========================
-- GACHA / FRUIT SNIPER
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
    if CFG.GachaOnlyMythical then mode = "TARGET ONLY" end
    if CFG.GachaAutoSpin then mode = mode .. " + AUTO" end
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
    pcall(function()
        GachaStatus:Set({Title = "Gacha Status", Content = line})
    end)
end

local function tryBypassGachaCooldown()
    pcall(function()
        local plr = LocalPlayer

        for _, name in ipairs({"CousinCooldown", "GachaCooldown", "FruitGachaCooldown", "Cousin", "Gacha", "CousinDealerCooldown", "BloxFruitGacha", "CousinTimer", "GachaTimer", "RollCooldown", "BuyCooldown"}) do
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

        for _, containerName in ipairs({"Data", "PlayerData", "Stats", "leaderstats"}) do
            local container = plr:FindFirstChild(containerName)
            if container then
                for _, v in ipairs(container:GetDescendants()) do
                    if v:IsA("NumberValue") or v:IsA("IntValue") then
                        local n = string.lower(v.Name)
                        if (n:find("cousin", 1, true) or n:find("gacha", 1, true) or n:find("dealer", 1, true) or n:find("roll", 1, true) or n:find("spin", 1, true))
                            and (n:find("cool", 1, true) or n:find("time", 1, true) or n:find("timer", 1, true) or n:find("last", 1, true) or n:find("tick", 1, true)) then
                            v.Value = 0
                        end
                    elseif v:IsA("BoolValue") then
                        local n = string.lower(v.Name)
                        if (n:find("cousin", 1, true) or n:find("gacha", 1, true) or n:find("roll", 1, true)) and n:find("cool", 1, true) then
                            v.Value = false
                        end
                    end
                end
            end
        end

        -- also scan ReplicatedStorage/common GUI containers for local cooldown text/values
        for _, root in ipairs({plr:FindFirstChild("PlayerGui"), plr:FindFirstChild("PlayerScripts"), ReplicatedStorage}) do
            if root then
                for _, gui in ipairs(root:GetDescendants()) do
                    if gui:IsA("TextLabel") or gui:IsA("TextButton") then
                        local t = string.lower(gui.Text or "")
                        if t:find("cooldown", 1, true) or t:find("next roll", 1, true) or t:find("next spin", 1, true) or t:find("come back", 1, true) or t:find("hours", 1, true) or t:find("minutes", 1, true) then
                            if #t < 160 then
                                pcall(function() gui.Text = "Ready" end)
                                pcall(function() gui.Visible = false end)
                            end
                        end
                    elseif gui:IsA("NumberValue") or gui:IsA("IntValue") then
                        local n = string.lower(gui.Name)
                        if (n:find("cool", 1, true) or n:find("timer", 1, true)) and (n:find("cousin", 1, true) or n:find("gacha", 1, true) or n:find("roll", 1, true)) then
                            gui.Value = 0
                        end
                    end
                end
            end
        end
    end)
end

-- Best-effort namecall hook to strip cooldown responses (executor dependent)
task.spawn(function()
    pcall(function()
        if not CFG.NoCooldownHook then return end
        if not hookmetamethod or not getnamecallmethod then return end

        local oldNamecall
        oldNamecall = hookmetamethod(game, "__namecall", function(self, ...)
            local method = getnamecallmethod()
            local args = {...}

            if CFG.Enabled and CFG.GachaBypassCooldown and (method == "InvokeServer" or method == "FireServer") then
                local selfName = tostring(self)
                local isCousinRemote = (selfName == "CommF_" or selfName == "CommF") and typeof(args[1]) == "string" and string.lower(tostring(args[1])):find("cousin", 1, true)

                if isCousinRemote then
                    local ok, result = pcall(function()
                        return oldNamecall(self, table.unpack(args))
                    end)

                    if ok then
                        -- If server returns cooldown-like string, spoof as ready/continue
                        if type(result) == "string" then
                            local r = string.lower(result)
                            if r:find("cooldown", 1, true) or r:find("wait", 1, true) or r:find("hour", 1, true) or r:find("minute", 1, true) or r:find("come back", 1, true) or r:find("time left", 1, true) then
                                pcall(function() tryBypassGachaCooldown() end)
                                local ok2, result2 = pcall(function()
                                    return oldNamecall(self, table.unpack(args))
                                end)
                                if ok2 and result2 ~= nil then
                                    return result2
                                end
                                return result
                            end
                        end
                        return result
                    end
                    error(tostring(result))
                end
            end

            return oldNamecall(self, ...)
        end)
    end)
end)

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
        function() return commF:InvokeServer("Cousin", "BuyFruit") end,
        function() return commF:InvokeServer("Cousin", "Buy", "Random") end,
        function() return commF:InvokeServer("Cousin", "Buy", false) end,
        function() return commF:InvokeServer("Cousin", "Roll") end,
        function() return commF:InvokeServer("Cousin", "Buy", game.Players.LocalPlayer) end,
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
        notify("Gacha", "Already running.", 2)
        return
    end

    gachaRunning = true
    gachaAttempts = 0
    updateGachaStatus("Starting...")

    task.spawn(function()
        local maxAttempts = math.max(1, math.floor(tonumber(CFG.GachaMaxAttempts) or 5000))

        while gachaRunning and CFG.Enabled do
            gachaAttempts = gachaAttempts + 1
            local fruitName, err = spinGachaOnce()

            if fruitName then
                gachaLastResult = fruitName
                local wanted = isWantedFruit(fruitName)

                if wanted then
                    updateGachaStatus("TARGET FRUIT MILA: " .. tostring(fruitName))
                    notify("Target Fruit", "MILA: " .. tostring(fruitName) .. " (attempts: " .. gachaAttempts .. ")", 7)

                    if CFG.GachaAutoSpin and CFG.GachaContinueAfterMythical then
                        -- keep spinning
                    else
                        gachaRunning = false
                        break
                    end
                else
                    if CFG.GachaOnlyMythical then
                        updateGachaStatus("Got: " .. tostring(fruitName) .. " (target nahi, reroll...)")
                    else
                        updateGachaStatus("Got: " .. tostring(fruitName))
                        notify("Gacha Roll", "Got: " .. tostring(fruitName), 2)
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
                notify("Gacha", "Max attempts reached (" .. maxAttempts .. ")", 4)
                gachaRunning = false
                break
            end

            local delay = tonumber(CFG.GachaSpinDelay) or 0.15
            if CFG.GachaBypassCooldown then
                delay = math.clamp(delay, 0, 10)
                if delay == 0 then
                    task.wait()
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

-- Fruit dealer sniper (stock buy) for specific fruits
local fruitSniperRunning = false

local function getFruitStock()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes or not remotes:FindFirstChild("CommF_") then return nil end
    local ok, result = pcall(function()
        return remotes.CommF_:InvokeServer("GetFruits")
    end)
    if ok then return result end
    local ok2, result2 = pcall(function()
        return remotes.CommF_:InvokeServer("GetFruits", true)
    end)
    if ok2 then return result2 end
    return nil
end

local function tryBuyFruit(fruitName)
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if not remotes or not remotes:FindFirstChild("CommF_") then return false end
    local commF = remotes.CommF_
    local attempts = {
        function() return commF:InvokeServer("PurchaseRawFruit", fruitName, false) end,
        function() return commF:InvokeServer("PurchaseRawFruit", fruitName, true) end,
    }
    for _, fn in ipairs(attempts) do
        local ok, res = pcall(fn)
        if ok and res == true then
            return true
        end
    end
    return false
end

local function runFruitSniperOnce()
    local stock = getFruitStock()
    if type(stock) ~= "table" then return false, "Could not read fruit stock" end

    local wanted = CFG.FruitSniperList or {}
    local wantedLower = {}
    for _, w in ipairs(wanted) do
        wantedLower[string.lower(normalizeFruitName(w))] = true
        wantedLower[string.lower(tostring(w))] = true
    end

    for _, item in ipairs(stock) do
        local name = nil
        if type(item) == "table" then
            name = item.Name or item[1]
        elseif type(item) == "string" then
            name = item
        end
        if name then
            local nl = string.lower(normalizeFruitName(name))
            local nl2 = string.lower(tostring(name))
            local match = wantedLower[nl] or wantedLower[nl2]
            if not match then
                -- partial match
                for w, _ in pairs(wantedLower) do
                    if nl:find(w, 1, true) or w:find(nl, 1, true) then
                        match = true
                        break
                    end
                end
            end
            if match then
                local bought = tryBuyFruit(name)
                if bought then
                    notify("Fruit Sniper", "Bought: " .. tostring(name), 6)
                    if CFG.AutoStoreFruit then
                        pcall(function()
                            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                            if remotes and remotes:FindFirstChild("CommF_") then
                                remotes.CommF_:InvokeServer("StoreFruit", name, LocalPlayer.Backpack:FindFirstChild(name))
                            end
                        end)
                    end
                    return true, name
                end
            end
        end
    end

    return false, "No wanted fruit in stock"
end

local function startFruitSniperLoop()
    if fruitSniperRunning then
        notify("Fruit Sniper", "Already running.", 2)
        return
    end
    fruitSniperRunning = true
    task.spawn(function()
        while fruitSniperRunning and CFG.Enabled and CFG.AutoBuyFruitSniper do
            local ok, msg = runFruitSniperOnce()
            if ok then
                -- keep running to catch more
            end
            task.wait(5)
        end
        fruitSniperRunning = false
    end)
end

-- =========================
-- UI CONTROLS
-- =========================
MainTab:CreateSection("Wizard Hub / Target")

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
    Name = "Hard Lock (locked target par FOV ignore)",
    CurrentValue = CFG.HardLock,
    Callback = function(v) CFG.HardLock = v end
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
    Range = {100, 30000},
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
    Name = "Camlock Toggle Key",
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
    Name = "Smoothness (0 = hard snap)",
    Range = {0, 1},
    Increment = 0.01,
    Suffix = "",
    CurrentValue = CFG.CamlockSmoothness,
    Callback = function(v) CFG.CamlockSmoothness = v end
})

CombatTab:CreateSlider({
    Name = "Aim FOV",
    Range = {50, 1500},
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

CombatTab:CreateSection("Kill / Combo")

CombatTab:CreateToggle({
    Name = "Kill Mode (continuous pressure on locked target)",
    CurrentValue = CFG.KillMode,
    Callback = function(v) CFG.KillMode = v end
})

CombatTab:CreateInput({
    Name = "Kill Mode Key",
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
    Name = "Auto Combo On Hit (click pe combo)",
    CurrentValue = CFG.AutoComboOnHit,
    Callback = function(v) CFG.AutoComboOnHit = v end
})

CombatTab:CreateToggle({
    Name = "Auto Combo On Lock (double-click lock pe combo)",
    CurrentValue = CFG.AutoComboOnLock,
    Callback = function(v) CFG.AutoComboOnLock = v end
})

CombatTab:CreateButton({
    Name = "COMBO START (One Tap Burst)",
    Callback = function()
        runProCombo(CurrentTarget or getTarget())
        notify("Combo", "Combo burst start.", 2)
    end
})

CombatTab:CreateButton({
    Name = "COMBO STOP (Auto Combo Off)",
    Callback = function()
        CFG.AutoFullCombo = false
        CFG.AutoComboOnHit = false
        CFG.AutoComboOnLock = false
        CFG.KillMode = false
        notify("Combo", "Auto combo OFF.", 2)
    end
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
    Name = "Fruit Combo Keys (Portal/all fruits)",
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
    Name = "Combo Delay (per skill)",
    Range = {0.02, 1},
    Increment = 0.01,
    Suffix = "s",
    CurrentValue = CFG.FullComboDelay,
    Callback = function(v) CFG.FullComboDelay = v end
})

CombatTab:CreateToggle({
    Name = "Auto Equip Weapon",
    CurrentValue = CFG.AutoEquipWeapon,
    Callback = function(v) CFG.AutoEquipWeapon = v end
})

CombatTab:CreateDropdown({
    Name = "Fallback Weapon Type",
    Options = {"Melee", "Sword", "Blox Fruit", "Gun"},
    CurrentOption = {CFG.WeaponType},
    MultipleOptions = false,
    Callback = function(opt)
        CFG.WeaponType = type(opt) == "table" and opt[1] or opt
    end
})

CombatTab:CreateSection("Attack / Stick / Dodge")

CombatTab:CreateToggle({
    Name = "Fast Attack (best effort)",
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
    Range = {10, 200},
    Increment = 1,
    Suffix = "studs",
    CurrentValue = CFG.AttackAuraRange,
    Callback = function(v) CFG.AttackAuraRange = v end
})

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
    Name = "Stick To Target (no-escape pressure)",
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
    Name = "Dodge Blink Delay",
    Range = {0.05, 1},
    Increment = 0.05,
    Suffix = "s",
    CurrentValue = CFG.DodgeBlinkDelay,
    Callback = function(v) CFG.DodgeBlinkDelay = v end
})

CombatTab:CreateSection("Kill Aura / Admin / Everyone")

CombatTab:CreateToggle({
    Name = "Kill Aura ALL (nearest players, dangerous)",
    CurrentValue = CFG.KillAuraAll,
    Callback = function(v) CFG.KillAuraAll = v end
})

CombatTab:CreateSlider({
    Name = "Kill Aura Range",
    Range = {10, 300},
    Increment = 5,
    Suffix = "studs",
    CurrentValue = CFG.KillAuraRange,
    Callback = function(v) CFG.KillAuraRange = v end
})

CombatTab:CreateToggle({
    Name = "Target/Admins Too (ignore safe targeting limits)",
    CurrentValue = CFG.TargetAdminsToo,
    Callback = function(v) CFG.TargetAdminsToo = v end
})

CombatTab:CreateToggle({
    Name = "Auto Teleport To Target (instant CFrame stick, inescapable)",
    CurrentValue = CFG.AutoTeleportToTarget,
    Callback = function(v) CFG.AutoTeleportToTarget = v end
})

-- =========================
-- MASTERY TAB
-- =========================
MasteryTab:CreateSection("Auto Mastery (Gun / Sword / Melee / Fruit)")

local masteryRunning = false
local masteryToolName = ""
local masteryMode = "Nearest Mob"
local masteryMobName = ""

local function getAllTools()
    local out = {}
    local seen = {}
    local function add(container)
        if not container then return end
        for _, t in ipairs(container:GetChildren()) do
            if t:IsA("Tool") and not seen[t.Name] then
                seen[t.Name] = true
                table.insert(out, t.Name)
            end
        end
    end
    add(LocalPlayer:FindFirstChild("Backpack"))
    add(getChar(LocalPlayer))
    table.sort(out)
    return out
end

local function equipToolByName(name)
    local char = getChar(LocalPlayer)
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not char or not name or name == "" then return false end
    local equipped = char:FindFirstChildOfClass("Tool")
    if equipped and equipped.Name == name then return true end
    local tool = (backpack and backpack:FindFirstChild(name)) or char:FindFirstChild(name)
    if tool and tool:IsA("Tool") then
        pcall(function()
            local hum = getHum(LocalPlayer)
            if hum then hum:EquipTool(tool) end
        end)
        return true
    end
    return false
end

local MasteryStatus = MasteryTab:CreateParagraph({Title = "Mastery Status", Content = "OFF"})

local MasteryToolDropdown = MasteryTab:CreateDropdown({
    Name = "Select Tool (Gun/Sword/Melee/Fruit)",
    Options = getAllTools(),
    CurrentOption = {},
    MultipleOptions = false,
    Callback = function(opt)
        masteryToolName = type(opt) == "table" and opt[1] or opt or ""
    end
})

MasteryTab:CreateButton({
    Name = "Refresh Tool List",
    Callback = function()
        local tools = getAllTools()
        pcall(function() MasteryToolDropdown:Refresh(tools) end)
        notify("Mastery", "Tool list refreshed (" .. tostring(#tools) .. ")", 2)
    end
})

MasteryTab:CreateInput({
    Name = "Mob Name (blank = nearest)",
    CurrentValue = "",
    PlaceholderText = "e.g. Bandit / Lava Golem / NPC",
    RemoveTextAfterFocusLost = false,
    Callback = function(text)
        masteryMobName = tostring(text or "")
    end
})

MasteryTab:CreateToggle({
    Name = "Auto Mastery Farm (ON/OFF)",
    CurrentValue = false,
    Callback = function(v)
        masteryRunning = v
        if v then
            notify("Mastery", "Auto Mastery ON. Tool select karke target mob ke paas jao.", 4)
        else
            notify("Mastery", "Auto Mastery OFF.", 2)
        end
    end
})

MasteryTab:CreateButton({
    Name = "Stop Mastery",
    Callback = function()
        masteryRunning = false
        notify("Mastery", "Mastery stopped.", 2)
    end
})

MasteryTab:CreateParagraph({
    Title = "Mastery Note",
    Content = "Tool select karo (Skull Guitar, Dragon Storm, sword, melee, fruit etc.). Phir Auto Mastery ON karo. Script nearest/selected mob ke paas TP karke attack karega. Sab manual ON/OFF."
})

task.spawn(function()
    while task.wait(0.25) do
        if CFG.Enabled and masteryRunning then
            pcall(function()
                local myHRP = getHRP()
                if not myHRP then return end

                if masteryToolName and masteryToolName ~= "" then
                    equipToolByName(masteryToolName)
                end

                local needle = string.lower(string.gsub(masteryMobName or "", "^%s*(.-)%s*$", "%1"))
                local targetMobHRP = nil
                local targetMobName = nil

                local enemies = Workspace:FindFirstChild("Enemies")
                local function scan(container)
                    if not container then return end
                    for _, mob in ipairs(container:GetChildren()) do
                        if not (CFG.Enabled and masteryRunning) then return end
                        if mob:IsA("Model") then
                            local hum = mob:FindFirstChildOfClass("Humanoid")
                            local hrp = mob:FindFirstChild("HumanoidRootPart")
                            if hum and hrp and hum.Health > 0 then
                                local n = string.lower(mob.Name or "")
                                local okName = (needle == "") or n:find(needle, 1, true)
                                if okName then
                                    local d = (myHRP.Position - hrp.Position).Magnitude
                                    if not targetMobHRP or d < (myHRP.Position - targetMobHRP.Position).Magnitude then
                                        targetMobHRP = hrp
                                        targetMobName = mob.Name
                                    end
                                end
                            end
                        end
                    end
                end

                scan(enemies)
                if not targetMobHRP then
                    -- fallback: scan workspace models named like mobs
                    for _, mob in ipairs(Workspace:GetDescendants()) do
                        if not (CFG.Enabled and masteryRunning) then break end
                        if mob:IsA("Model") and mob:FindFirstChildOfClass("Humanoid") and mob:FindFirstChild("HumanoidRootPart") then
                            local n = string.lower(mob.Name or "")
                            if needle ~= "" and n:find(needle, 1, true) then
                                local hum = mob:FindFirstChildOfClass("Humanoid")
                                local hrp = mob:FindFirstChild("HumanoidRootPart")
                                if hum and hrp and hum.Health > 0 then
                                    targetMobHRP = hrp
                                    targetMobName = mob.Name
                                    break
                                end
                            end
                        end
                    end
                end

                if targetMobHRP then
                    pcall(function()
                        myHRP.CFrame = targetMobHRP.CFrame * CFrame.new(0, 0, 6)
                    end)
                    mouseClick()
                    pcall(function() MasteryStatus:Set({Title = "Mastery Status", Content = "Farming: " .. tostring(targetMobName) .. " | Tool: " .. tostring(masteryToolName)}) end)
                else
                    pcall(function() MasteryStatus:Set({Title = "Mastery Status", Content = "No mob found. Mob name/area check karo."}) end)
                end
            end)
        else
            task.wait(0.25)
        end
    end
end)

-- =========================
-- TELEPORT TAB
-- =========================
TeleportTab:CreateSection("Instant Teleport (no tween)")

TeleportTab:CreateButton({
    Name = "Teleport to Mirage Island (instant)",
    Callback = function()
        if tpToMirage() then
            notify("Teleport", "Mirage Island par teleport ho gaya.", 3)
        else
            notify("Teleport", "Is server me Mirage nahi mili. Mirage tab me 'Hop Until Mirage' dabao.", 5)
        end
    end
})

TeleportTab:CreateButton({
    Name = "Teleport to Prehistoric Island / PH (instant)",
    Callback = function()
        if tpToPrehistoricIsland() then
            notify("Teleport", "PH par teleport ho gaya.", 3)
        else
            CFG.AutoFindPrehistoric = true
            CFG.AutoTeleportPrehistoric = true
            queueSelf()
            notify("Teleport", "PH is server me nahi mila. Auto hop hunt start...", 5)
            task.delay(1, function() serverHop() end)
        end
    end
})

TeleportTab:CreateButton({
    Name = "Teleport to Frozen Dimension (instant / hunt)",
    Callback = function()
        if tpToFrozenDimension() then
            notify("Teleport", "Frozen Dimension par teleport ho gaya.", 3)
        else
            CFG.AutoFindFrozenDimension = true
            queueSelf()
            notify("Teleport", "Frozen Dimension is server me nahi mila. Auto hop hunt start...", 5)
            task.delay(1, function() serverHop() end)
        end
    end
})

TeleportTab:CreateButton({
    Name = "Teleport to Kitsune Island (instant)",
    Callback = function()
        if tpToKitsuneIsland() then
            notify("Teleport", "Kitsune Island par teleport ho gaya.", 3)
        else
            notify("Teleport", "Kitsune Island nahi mili. Mirage/Kitsune tab me hunt use karo.", 4)
        end
    end
})

TeleportTab:CreateButton({
    Name = "Teleport to Kitsune Shrine (instant)",
    Callback = function()
        if tpToKitsuneShrine() then
            notify("Teleport", "Kitsune Shrine par teleport ho gaya.", 3)
        else
            notify("Teleport", "Shrine nahi mila.", 3)
        end
    end
})

TeleportTab:CreateButton({
    Name = "Teleport to Highest Point (mirage/area)",
    Callback = function()
        local hrp = getHRP()
        if not hrp then return end
        local highest = nil
        local highestY = -math.huge
        for _, v in ipairs(Workspace:GetDescendants()) do
            if v:IsA("BasePart") and v.Size.Magnitude > 5 then
                if v.Position.Y > highestY and v.Position.Y < 5000 then
                    highestY = v.Position.Y
                    highest = v
                end
            end
        end
        if highest then
            instantTeleportTo(highest.CFrame + Vector3.new(0, 10, 0))
            notify("Teleport", "Highest point par teleport.", 3)
        end
    end
})

TeleportTab:CreateSection("Players")

TeleportTab:CreateButton({
    Name = "Teleport to Current Target (instant)",
    Callback = function()
        local t = CurrentTarget or getTarget()
        if t and isAlive(t) then
            local hrp = getHRP(t)
            if hrp then
                instantTeleportTo(hrp.CFrame * CFrame.new(0, 0, 4))
                notify("Teleport", "Target ke paas teleport.", 2)
            end
        else
            notify("Teleport", "Koi target nahi.", 2)
        end
    end
})

TeleportTab:CreateSection("Quick Islands (common names)")

local islandNames = {"Mansion", "Cafe", "Middle Town", "Great Tree", "Temple of Time", "Hydra Island", "Tiki Outpost", "Haunted Castle", "Port Town", "Sea of Treats", "Prehistoric Island", "Mirage Island", "Kitsune Island", "Frozen Dimension", "Turtle", "Mammoth"}
for _, name in ipairs(islandNames) do
    TeleportTab:CreateButton({
        Name = "Teleport: " .. name,
        Callback = function()
            local island = findIslandByName(name)
            local cf = getModelCFrame(island)
            if cf then
                instantTeleportTo(cf + Vector3.new(0, 60, 0))
                notify("Teleport", name .. " par teleport.", 2)
            else
                notify("Teleport", name .. " nahi mila.", 2)
            end
        end
    })
end

-- =========================
-- MIRAGE / KITSUNE TAB
-- =========================
MirageTab:CreateSection("Mirage / Full Moon / Kitsune")

MirageTab:CreateButton({
    Name = "Check Full Moon Status",
    Callback = function()
        local full, info = findFullMoon()
        notify("Full Moon", (full and "FULL MOON: YES" or "FULL MOON: NO") .. " | " .. tostring(info), 5)
    end
})

MirageTab:CreateToggle({
    Name = "Auto Find Mirage (server hop until mirage found)",
    CurrentValue = CFG.AutoFindMirage,
    Callback = function(v)
        CFG.AutoFindMirage = v
        if v then
            notify("Mirage", "Auto Find Mirage ON. Agar mirage nahi mili to hop karega.", 4)
        end
    end
})

MirageTab:CreateToggle({
    Name = "Auto Teleport to Mirage (when found)",
    CurrentValue = CFG.AutoTeleportMirage,
    Callback = function(v) CFG.AutoTeleportMirage = v end
})

MirageTab:CreateToggle({
    Name = "Auto Collect Gear (best effort)",
    CurrentValue = CFG.AutoCollectGear,
    Callback = function(v) CFG.AutoCollectGear = v end
})

MirageTab:CreateToggle({
    Name = "Auto Full Moon Hop (server hop until full moon)",
    CurrentValue = CFG.AutoFullMoonHop,
    Callback = function(v)
        CFG.AutoFullMoonHop = v
        if v then
            notify("Full Moon", "Auto Full Moon Hop ON.", 4)
        end
    end
})

MirageTab:CreateToggle({
    Name = "Auto Teleport to Kitsune Island (when found)",
    CurrentValue = CFG.AutoKitsuneIslandTP,
    Callback = function(v) CFG.AutoKitsuneIslandTP = v end
})

MirageTab:CreateToggle({
    Name = "Auto Collect Azure Embers (best effort)",
    CurrentValue = CFG.AutoCollectAzureEmber,
    Callback = function(v) CFG.AutoCollectAzureEmber = v end
})

MirageTab:CreateButton({
    Name = "Collect Azure Embers Now",
    Callback = function()
        local n = collectAzureEmbers()
        notify("Azure Embers", "Collected/found attempts: " .. tostring(n), 4)
    end
})

MirageTab:CreateButton({
    Name = "Collect Mirage Gear Now",
    Callback = function()
        local ok = collectMirageGear()
        notify("Mirage Gear", ok and "Gear teleport attempt done." or "Gear nahi mila.", 3)
    end
})

MirageTab:CreateSection("Prehistoric Island (PH) / Frozen / Kitsune")

MirageTab:CreateToggle({
    Name = "Auto Find Prehistoric Island PH (server hop)",
    CurrentValue = CFG.AutoFindPrehistoric,
    Callback = function(v)
        CFG.AutoFindPrehistoric = v
        if v then notify("PH", "Auto Find Prehistoric Island ON.", 4) end
    end
})

MirageTab:CreateToggle({
    Name = "Auto Teleport to PH (when found)",
    CurrentValue = CFG.AutoTeleportPrehistoric,
    Callback = function(v) CFG.AutoTeleportPrehistoric = v end
})

MirageTab:CreateToggle({
    Name = "Auto Prehistoric Pressure Control (best effort)",
    CurrentValue = CFG.AutoPrehistoricPressure,
    Callback = function(v) CFG.AutoPrehistoricPressure = v end
})

MirageTab:CreateToggle({
    Name = "Auto Kill Lava Golem (PH)",
    CurrentValue = CFG.AutoKillLavaGolem,
    Callback = function(v) CFG.AutoKillLavaGolem = v end
})

MirageTab:CreateButton({
    Name = "Start Auto PH Mode (TP + Pressure + Lava Golem)",
    Callback = function()
        CFG.AutoTeleportPrehistoric = true
        CFG.AutoPrehistoricPressure = true
        CFG.AutoKillLavaGolem = true
        local ok = tpToPrehistoricIsland()
        notify("PH", ok and "Auto PH mode ON + TP done." or "Auto PH mode ON (PH island abhi nahi mili).", 4)
    end
})

MirageTab:CreateButton({
    Name = "Stop Auto PH Mode",
    Callback = function()
        CFG.AutoFindPrehistoric = false
        CFG.AutoTeleportPrehistoric = false
        CFG.AutoPrehistoricPressure = false
        CFG.AutoKillLavaGolem = false
        notify("PH", "Auto PH mode OFF.", 3)
    end
})

MirageTab:CreateButton({
    Name = "Teleport to Prehistoric Island (instant)",
    Callback = function()
        if tpToPrehistoricIsland() then
            notify("PH", "Prehistoric Island par teleport.", 3)
        else
            notify("PH", "Is server me PH nahi mila. 'Hop Until PH' use karo.", 5)
        end
    end
})

MirageTab:CreateButton({
    Name = "Server Hop Until PH (auto find + TP)",
    Callback = function()
        CFG.AutoFindPrehistoric = true
        CFG.AutoTeleportPrehistoric = true
        queueSelf()
        local ph = findPrehistoricIsland()
        if ph then
            tpToPrehistoricIsland()
            CFG.AutoFindPrehistoric = false
            notify("PH", "PH mil gaya, TP done.", 4)
        else
            notify("PH", "PH hunt start... server hop chalega jab tak nahi milta.", 5)
            task.delay(1, function() serverHop() end)
        end
    end
})

MirageTab:CreateToggle({
    Name = "Auto Find Frozen Dimension (server hop)",
    CurrentValue = CFG.AutoFindFrozenDimension,
    Callback = function(v)
        CFG.AutoFindFrozenDimension = v
        if v then notify("Frozen", "Auto Find Frozen Dimension ON.", 4) end
    end
})

MirageTab:CreateButton({
    Name = "Teleport to Frozen Dimension (instant)",
    Callback = function()
        if tpToFrozenDimension() then
            notify("Frozen", "Frozen Dimension par teleport.", 3)
        else
            notify("Frozen", "Is server me Frozen Dimension nahi mila. 'Hop Until Frozen Dimension' use karo.", 5)
        end
    end
})

MirageTab:CreateButton({
    Name = "Server Hop Until Frozen Dimension (auto find + TP)",
    Callback = function()
        CFG.AutoFindFrozenDimension = true
        queueSelf()
        local fd = findFrozenDimension()
        if fd then
            tpToFrozenDimension()
            CFG.AutoFindFrozenDimension = false
            notify("Frozen", "Frozen Dimension mil gaya, TP done.", 4)
        else
            notify("Frozen", "Frozen Dimension hunt start... server hop chalega jab tak nahi milta.", 5)
            task.delay(1, function() serverHop() end)
        end
    end
})

MirageTab:CreateToggle({
    Name = "Auto Find Kitsune Island (server hop)",
    CurrentValue = CFG.AutoFindKitsuneIsland,
    Callback = function(v)
        CFG.AutoFindKitsuneIsland = v
        if v then notify("Kitsune", "Auto Find Kitsune Island ON.", 4) end
    end
})

MirageTab:CreateButton({
    Name = "Server Hop Until Mirage (auto find + TP)",
    Callback = function()
        CFG.AutoFindMirage = true
        queueSelf()
        local mirage = findMirageIsland()
        if mirage then
            tpToMirage()
            CFG.AutoFindMirage = false
            notify("Mirage", "Mirage mil gaya, TP done.", 4)
        else
            notify("Mirage", "Mirage hunt start... server hop chalega jab tak nahi milta.", 5)
            task.delay(1, function() serverHop() end)
        end
    end
})

MirageTab:CreateButton({
    Name = "Server Hop Until Full Moon",
    Callback = function()
        CFG.AutoFullMoonHop = true
        queueSelf()
        local full = findFullMoon()
        if full then
            CFG.AutoFullMoonHop = false
            notify("Full Moon", "Ye server full moon hai.", 4)
        else
            notify("Full Moon", "Full moon hunt start... server hop chalega.", 5)
            task.delay(1, function() serverHop() end)
        end
    end
})

MirageTab:CreateButton({
    Name = "Server Hop (normal)",
    Callback = function()
        queueSelf()
        serverHop()
    end
})

MirageTab:CreateParagraph({
    Title = "Auto Hunt Note",
    Content = "PH / Mirage / Frozen / Kitsune / Full Moon auto-find = server check + hop loop. Milte hi instant CFrame TP. queue_on_teleport enabled so script reloads after hop."
})

-- =========================
-- GACHA / FRUITS TAB
-- =========================
GachaTab:CreateSection("Selected Fruit Gacha (Kitsune / Dragon)")

GachaStatus = GachaTab:CreateParagraph({
    Title = "Gacha Status",
    Content = "IDLE | Mode: OFF\nLast: none | Attempts: 0"
})

GachaTab:CreateToggle({
    Name = "Only Selected Fruits Mode (Kitsune/Dragon tak reroll)",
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
        end
    end
})

GachaTab:CreateToggle({
    Name = "Bypass Cooldown (direct remote + no wait + cleanup)",
    CurrentValue = CFG.GachaBypassCooldown,
    Callback = function(v)
        CFG.GachaBypassCooldown = v
        updateGachaStatus()
    end
})

GachaTab:CreateToggle({
    Name = "No Cooldown Hook (hookmetamethod best effort)",
    CurrentValue = CFG.NoCooldownHook,
    Callback = function(v)
        CFG.NoCooldownHook = v
        updateGachaStatus("Hook toggle changed (restart script if needed).")
    end
})

GachaTab:CreateToggle({
    Name = "Continue After Target Fruit (loop)",
    CurrentValue = CFG.GachaContinueAfterMythical,
    Callback = function(v)
        CFG.GachaContinueAfterMythical = v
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
    Name = "Max Attempts",
    Range = {10, 10000},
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
            updateGachaStatus("Target list updated.")
        end
    end
})

GachaTab:CreateButton({
    Name = "Spin Gacha Now",
    Callback = function()
        startGachaLoop(true)
    end
})

GachaTab:CreateButton({
    Name = "Stop Gacha",
    Callback = function()
        stopGacha()
        notify("Gacha", "Stopped.", 2)
    end
})

GachaTab:CreateSection("Fruit Dealer Sniper (Stock Buy)")

GachaTab:CreateToggle({
    Name = "Auto Buy Fruit Sniper (Dealer stock)",
    CurrentValue = CFG.AutoBuyFruitSniper,
    Callback = function(v)
        CFG.AutoBuyFruitSniper = v
        if v then startFruitSniperLoop() end
    end
})

GachaTab:CreateToggle({
    Name = "Auto Store Fruit after buy",
    CurrentValue = CFG.AutoStoreFruit,
    Callback = function(v) CFG.AutoStoreFruit = v end
})

GachaTab:CreateInput({
    Name = "Sniper Fruit List (comma separated)",
    CurrentValue = table.concat(CFG.FruitSniperList, ","),
    PlaceholderText = "Kitsune-Kitsune,Dragon-Dragon",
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
            CFG.FruitSniperList = list
        end
    end
})

GachaTab:CreateButton({
    Name = "Check Fruit Stock Now",
    Callback = function()
        local stock = getFruitStock()
        if type(stock) == "table" then
            local names = {}
            for _, item in ipairs(stock) do
                if type(item) == "table" then
                    table.insert(names, tostring(item.Name or item[1] or "?"))
                elseif type(item) == "string" then
                    table.insert(names, item)
                end
            end
            notify("Fruit Stock", table.concat(names, ", "), 8)
        else
            notify("Fruit Stock", "Stock read nahi hua.", 4)
        end
    end
})

GachaTab:CreateButton({
    Name = "Run Fruit Sniper Once",
    Callback = function()
        local ok, msg = runFruitSniperOnce()
        notify("Fruit Sniper", ok and ("Bought: " .. tostring(msg)) or tostring(msg), 5)
    end
})

GachaTab:CreateParagraph({
    Title = "Gacha Note",
    Content = "Default target: Kitsune + Dragon. Script direct Cousin remote call karti hai, cooldown UI cleanup karti hai, aur delay 0 tak allow hai. Agar Blox Fruits server 2-hour cooldown server-side enforce kare to remote reject karega (status mein error dikhega). Dealer Sniper stock se Kitsune/Dragon buy karne ke liye alag real path hai."
})

-- =========================
-- VISUALS
-- =========================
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
    Range = {200, 30000},
    Increment = 100,
    Suffix = "studs",
    CurrentValue = CFG.ESPMaxDistance,
    Callback = function(v) CFG.ESPMaxDistance = v end
})

VisualTab:CreateButton({
    Name = "Toggle Akeno Panel (Show/Hide)",
    Callback = function()
        pcall(function()
            local coreGui = (gethui and gethui()) or game:GetService("CoreGui")
            local wm = coreGui:FindFirstChild("WizardAkenoImage")
            if wm then wm.Enabled = not wm.Enabled end
        end)
    end
})

-- =========================
-- GUIDE
-- =========================
GuideTab:CreateSection("PvP Tabahi Setup (Step by Step)")

GuideTab:CreateParagraph({
    Title = "Step 1 - Target Lock",
    Content = "1) Main tab me Target Mode set karo (Nearest/Manual). 2) Dushman player pe DOUBLE-CLICK karo = lock target. 3) Manual name bhi daal sakte ho."
})

GuideTab:CreateParagraph({
    Title = "Step 2 - PvP ON (manual)",
    Content = "Combat tab me ye ON karo: Camlock, Hard Lock, Kill Mode (ya R key), Auto Teleport To Target (inescapable stick), Stick To Target, Attack Aura, Auto Click. Combo chahiye to Auto Full Combo / Auto Combo On Hit / Auto Combo On Lock ON karo."
})

GuideTab:CreateParagraph({
    Title = "Step 3 - Combo Settings",
    Content = "Pro Combo Cycle ON rakho (Melee -> Sword -> Fruit -> Melee). Fruit combo keys default Z,X,C,V,F (Portal/all fruits). Zarurat ho to apne fruit/sword keys UI me badal do. T key se one-tap combo burst."
})

GuideTab:CreateParagraph({
    Title = "Step 4 - Safe / Strong",
    Content = "Low HP me Safe Mode ON kar sakte ho. Speed/Fly/Noclip sirf zarurat pe. Team Check situation ke hisaab se. Sab manual ON/OFF hai."
})

GuideTab:CreateButton({
    Name = "PvP ON (Tabahi Preset)",
    Callback = function()
        CFG.Enabled = true
        CFG.Camlock = true
        CFG.HardLock = true
        CFG.KillMode = true
        CFG.AutoTeleportToTarget = true
        CFG.StickToTarget = true
        CFG.StickMode = "Behind"
        CFG.AttackAura = true
        CFG.AutoClick = true
        CFG.AutoFullCombo = true
        CFG.AutoComboOnLock = true
        CFG.AutoComboOnHit = false
        CFG.ProComboCycle = true
        CFG.AimLockOnCombo = true
        CFG.FastAttack = true
        CFG.NoAttackCooldown = true
        CFG.DoubleClickLock = true
        notify("PvP", "Tabahi preset ON. Ab target double-click karo.", 5)
    end
})

GuideTab:CreateButton({
    Name = "PvP OFF (Safe Stop)",
    Callback = function()
        CFG.Camlock = false
        CFG.KillMode = false
        CFG.AutoTeleportToTarget = false
        CFG.StickToTarget = false
        CFG.AttackAura = false
        CFG.AutoClick = false
        CFG.AutoFullCombo = false
        CFG.AutoComboOnLock = false
        CFG.AutoComboOnHit = false
        CFG.AutoDodge = false
        notify("PvP", "PvP preset OFF.", 3)
    end
})

GuideTab:CreateSection("Full Script Guide (Simple)")

GuideTab:CreateParagraph({
    Title = "PH / Frozen / Mirage / Kitsune",
    Content = "Mirage/Kitsune tab use karo. Agar island us server me nahi hai to 'Server Hop Until ...' button dabao. Script server hop karegi, script reload hogi (queue_on_teleport), aur island milte hi TP karegi. PH mode me Pressure Control + Lava Golem toggles alag se ON kar sakte ho."
})

GuideTab:CreateParagraph({
    Title = "Gacha (Kitsune/Dragon)",
    Content = "Gacha tab: target list Kitsune,Dragon,Dragon-East,Dragon-West set hai. 'Spin Gacha Now' ya 'Auto Spin Loop' manually ON karo. Cooldown bypass best effort hai; server-side limit ho to status me error dikhega. Dealer Sniper stock me exact fruit aane par buy karta hai."
})

GuideTab:CreateParagraph({
    Title = "Mastery",
    Content = "Mastery tab me tool select karo (Skull Guitar, Dragon Storm, gun, sword, melee, fruit). Mob name blank chhodo = nearest mob. Auto Mastery ON karo, Stop se OFF."
})

GuideTab:CreateParagraph({
    Title = "Lag / Mobile",
    Content = "Default sab OFF hai isliye lag kam. Sirf wahi ON karo jo chahiye. Akeno panel chhota hai, Visuals tab se hide/show kar sakte ho."
})

-- =========================
-- MISC
-- =========================
MiscTab:CreateSection("Safety / Movement / Utility")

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

MiscTab:CreateToggle({
    Name = "Auto Buso (Haki)",
    CurrentValue = CFG.AutoBuso,
    Callback = function(v) CFG.AutoBuso = v end
})

MiscTab:CreateToggle({
    Name = "Auto Ken (Observation) attempt",
    CurrentValue = CFG.AutoKen,
    Callback = function(v) CFG.AutoKen = v end
})

MiscTab:CreateToggle({
    Name = "Anti-AFK",
    CurrentValue = CFG.AntiAFK,
    Callback = function(v) CFG.AntiAFK = v end
})

MiscTab:CreateToggle({
    Name = "Auto Rejoin On Kick/Disconnect (best effort)",
    CurrentValue = CFG.AutoRejoinOnKick,
    Callback = function(v) CFG.AutoRejoinOnKick = v end
})

MiscTab:CreateToggle({
    Name = "Auto Farm Chests (instant TP loop)",
    CurrentValue = CFG.AutoFarmChests,
    Callback = function(v) CFG.AutoFarmChests = v end
})

MiscTab:CreateToggle({
    Name = "Auto Store Fruits (inventory helper)",
    CurrentValue = CFG.AutoStoreFruits,
    Callback = function(v) CFG.AutoStoreFruits = v end
})

MiscTab:CreateToggle({
    Name = "Speed Override",
    CurrentValue = CFG.SpeedEnabled,
    Callback = function(v) CFG.SpeedEnabled = v end
})

MiscTab:CreateSlider({
    Name = "WalkSpeed",
    Range = {16, 400},
    Increment = 1,
    Suffix = "",
    CurrentValue = CFG.WalkSpeed,
    Callback = function(v) CFG.WalkSpeed = v end
})

MiscTab:CreateToggle({
    Name = "Noclip",
    CurrentValue = CFG.Noclip,
    Callback = function(v) CFG.Noclip = v end
})

MiscTab:CreateToggle({
    Name = "Fly (WASD)",
    CurrentValue = CFG.Fly,
    Callback = function(v) CFG.Fly = v end
})

MiscTab:CreateSlider({
    Name = "Fly Speed",
    Range = {50, 600},
    Increment = 10,
    Suffix = "",
    CurrentValue = CFG.FlySpeed,
    Callback = function(v) CFG.FlySpeed = v end
})

MiscTab:CreateButton({
    Name = "Server Hop",
    Callback = function()
        queueSelf()
        local ok = serverHop()
        if not ok then
            notify("Server Hop", "No server found.", 3)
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
    Name = "Enable PVP (best effort)",
    Callback = function()
        pcall(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            if remotes and remotes:FindFirstChild("CommF_") then
                remotes.CommF_:InvokeServer("EnablePvp")
            end
        end)
        notify("PVP", "PVP enable attempt sent.", 2)
    end
})

MiscTab:CreateButton({
    Name = "Redeem Codes (common, best effort)",
    Callback = function()
        task.spawn(function()
            local remotes = ReplicatedStorage:FindFirstChild("Remotes")
            local commF = remotes and remotes:FindFirstChild("CommF_")
            if not commF then return end
            local codes = {"SUB2GAMERROBOT_EXP1","SUB2GAMERROBOT_RESET1","Sub2UncleKizaru","SUB2OFFICIALNOOBIE","Fudd10","BigNews","Fudd10_V2","Chandler","Bluxxy","JCWK","StarcodeHEO","MagicBUS","Sub2Fer999","Enyu_is_Pro","Starcodeheo","THEGREATACE","SUB2GAMERROBOT_EXP1","Sub2NoobMaster123","KittGaming","Axiore","TantaiGaming","StrawHatMaine","Sub2CaptainMaui","EARN_FRUITS","FIGHT4FRUIT","NOEXPLORE","NOOB2ADMIN","CODESLIDE","ADMINHACKED","ADMINDARES","fruitconcepts","krazydares","TRIPLEABUSE","SEATROLLING","24NOADMIN","REWARDFUN","NEWTROLL","KITT_RESET","Sub2Fer999","Enyu_is_Pro","JCWK","kittgaming"}
            local n = 0
            for _, code in ipairs(codes) do
                local ok = pcall(function() commF:InvokeServer("RedeemCode", code) end)
                if ok then n = n + 1 end
                task.wait(0.2)
            end
            notify("Codes", "Redeem attempts: " .. tostring(n), 4)
        end)
    end
})

MiscTab:CreateButton({
    Name = "Destroy UI",
    Callback = function()
        CFG.Enabled = false
        CFG.Camlock = false
        CFG.ESP = false
        CFG.AutoClick = false
        CFG.KillMode = false
        CFG.AutoFullCombo = false
        CFG.StickToTarget = false
        CFG.AutoDodge = false
        CFG.Fly = false
        CFG.Noclip = false
        CFG.GachaAutoSpin = false
        CFG.AutoBuyFruitSniper = false
        CFG.AutoFindMirage = false
        CFG.AutoFullMoonHop = false
        CFG.AutoFindPrehistoric = false
        CFG.AutoFindFrozenDimension = false
        CFG.AutoFindKitsuneIsland = false
        CFG.AutoFarmChests = false
        CFG.KillAuraAll = false
        CFG.AutoTeleportToTarget = false
        stopGacha()
        for _, obj in pairs(getgenv()._P_ESPObjects or {}) do
            if obj and obj.Remove then pcall(function() obj:Remove() end) end
        end
        getgenv()._P_ESPObjects = {}
        pcall(function()
            local coreGui = (gethui and gethui()) or game:GetService("CoreGui")
            local wm = coreGui:FindFirstChild("WizardAkenoImage")
            if wm then wm:Destroy() end
        end)
        pcall(function() Rayfield:Destroy() end)
    end
})

-- =========================
-- FOV / ESP
-- =========================
local FOVCircle = nil
if Drawing and Drawing.new then
    local ok, circle = pcall(function() return Drawing.new("Circle") end)
    if ok and circle then
        FOVCircle = circle
        FOVCircle.Thickness = 2
        FOVCircle.NumSides = 64
        FOVCircle.Radius = CFG.AimFOV
        FOVCircle.Filled = false
        FOVCircle.Transparency = 1
        FOVCircle.Visible = false
        FOVCircle.Color = Color3.fromRGB(170, 90, 255) -- Akeno purple
    end
end

getgenv()._P_ESPObjects = getgenv()._P_ESPObjects or {}

local function ensureESP(plr)
    if not getgenv()._P_ESPObjects[plr] then
        local text = nil
        if Drawing and Drawing.new then
            local ok, obj = pcall(function() return Drawing.new("Text") end)
            if ok then text = obj end
        end
        if text then
            text.Size = 14
            text.Center = true
            text.Outline = true
            text.Color = Color3.fromRGB(255, 255, 255)
            text.Visible = false
        end
        getgenv()._P_ESPObjects[plr] = { Text = text }
    end
    return getgenv()._P_ESPObjects[plr]
end

local function hideESP(plr)
    local obj = getgenv()._P_ESPObjects[plr]
    if not obj then return end
    if obj.Text then obj.Text.Visible = false end
end

local function removeESPForPlayer(plr)
    local obj = getgenv()._P_ESPObjects[plr]
    if not obj then return end
    if obj.Text then pcall(function() obj.Text:Remove() end) end
    getgenv()._P_ESPObjects[plr] = nil
end

Players.PlayerRemoving:Connect(removeESPForPlayer)

local function isInFOV(screenPos)
    if not FOVCircle then return true end
    local mousePos = UserInputService:GetMouseLocation()
    local delta = (Vector2.new(screenPos.X, screenPos.Y) - mousePos)
    return delta.Magnitude <= (CFG.AimFOV or 500)
end

-- =========================
-- SAFE MODE / FLY / NOCLIP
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
    local targetPos = hrp.Position + Vector3.new(0, tonumber(CFG.SafeHeight) or 1500, 0)
    local distance = (targetPos - hrp.Position).Magnitude
    local speed = math.max(tonumber(CFG.SafeTweenSpeed) or 160, 20)
    local duration = distance / speed
    local ok, tween = pcall(function()
        return TweenService:Create(hrp, TweenInfo.new(duration, Enum.EasingStyle.Linear), {CFrame = CFrame.new(targetPos)})
    end)
    if ok and tween then
        lastSafeTween = tween
        tween:Play()
    else
        hrp.CFrame = CFrame.new(targetPos)
    end
end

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
        local speed = tonumber(CFG.FlySpeed) or 220

        if UserInputService:IsKeyDown(Enum.KeyCode.W) then move = move + cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.S) then move = move - cam.CFrame.LookVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.A) then move = move - cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.D) then move = move + cam.CFrame.RightVector end
        if UserInputService:IsKeyDown(Enum.KeyCode.Space) then move = move + Vector3.new(0, 1, 0) end
        if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then move = move - Vector3.new(0, 1, 0) end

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
            if not flyConn then startFly() end
        else
            if flyConn then stopFly() end
        end
    end
end)

-- =========================
-- AUTO BUSO/KEN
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
        pcall(function() remotes.CommF_:InvokeServer("Buso") end)
    end
end

local function tryAutoKen()
    if not CFG.AutoKen then return end
    if tick() - lastKenTry < 10 then return end
    lastKenTry = tick()
    local remotes = ReplicatedStorage:FindFirstChild("Remotes")
    if remotes and remotes:FindFirstChild("CommE") then
        pcall(function() remotes.CommE:FireServer("Ken", true) end)
    end
end

-- =========================
-- COMBAT LOOPS
-- =========================
task.spawn(function()
    while task.wait(0.03) do
        local delay = tonumber(CFG.AutoClickDelay) or 0.03
        if CFG.Enabled and (CFG.AutoClick or CFG.AttackAura or CFG.KillMode) then
            local hum = getHum(LocalPlayer)
            local shouldClick = CFG.AutoClick

            if CFG.AttackAura and CurrentTarget then
                local myHRP = getHRP(LocalPlayer)
                local tHRP = getHRP(CurrentTarget)
                if myHRP and tHRP then
                    local dist = (myHRP.Position - tHRP.Position).Magnitude
                    if dist <= (tonumber(CFG.AttackAuraRange) or 80) then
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
    while task.wait(0.15) do
        if CFG.Enabled and (CFG.KillMode or CFG.AutoFullCombo) and CurrentTarget and isAlive(CurrentTarget) then
            runProCombo(CurrentTarget)
            task.wait(0.15)
        end
    end
end)

task.spawn(function()
    while task.wait(0.2) do
        if CFG.Enabled and (CFG.FastAttack or CFG.NoAttackCooldown or CFG.AttackAura or CFG.KillMode) then
            tryFastAttack()
        end
    end
end)

task.spawn(function()
    while task.wait(1) do
        if CFG.Enabled and CFG.GachaBypassCooldown and gachaRunning then
            tryBypassGachaCooldown()
        end
    end
end)

-- =========================
-- AUTO MIRAGE / FULL MOON LOOPS
-- =========================
task.spawn(function()
    while task.wait(2) do
        if CFG.Enabled and CFG.AutoFullMoonHop then
            local full = findFullMoon()
            if not full then
                notify("Full Moon", "Full moon nahi hai, server hop...", 2)
                queueSelf()
                task.wait(1)
                serverHop()
                task.wait(10)
            else
                notify("Full Moon", "Full moon server mil gaya!", 5)
                CFG.AutoFullMoonHop = false
            end
        end
    end
end)

local _lastHopNotify = 0
local function hopNotify(title, msg)
    if tick() - _lastHopNotify > 8 then
        _lastHopNotify = tick()
        notify(title, msg, 3)
    end
end

task.spawn(function()
    while task.wait(2) do
        if CFG.Enabled and CFG.AutoFindMirage then
            local mirage = findMirageIsland()
            if mirage then
                notify("Mirage", "Mirage Island mil gayi! Teleporting...", 5)
                task.wait(0.3)
                tpToMirage()
                CFG.AutoFindMirage = false
            else
                hopNotify("Mirage", "Mirage nahi mili, server hop...")
                queueSelf()
                task.wait(1)
                serverHop()
                task.wait(12)
            end
        end
    end
end)

task.spawn(function()
    while task.wait(2) do
        if CFG.Enabled and CFG.AutoFindPrehistoric then
            local ph = findPrehistoricIsland()
            if ph then
                notify("PH", "Prehistoric Island mil gaya! Teleporting...", 5)
                task.wait(0.3)
                tpToPrehistoricIsland()
                CFG.AutoFindPrehistoric = false
                if CFG.AutoKillLavaGolem or CFG.AutoPrehistoricPressure then
                    notify("PH", "PH mode active: Lava Golem / Pressure control ON.", 4)
                end
            else
                hopNotify("PH", "PH nahi mila, server hop ho raha hai...")
                queueSelf()
                task.wait(1)
                serverHop()
                task.wait(12)
            end
        end
    end
end)

task.spawn(function()
    while task.wait(2) do
        if CFG.Enabled and CFG.AutoFindFrozenDimension then
            local fd = findFrozenDimension()
            if fd then
                notify("Frozen", "Frozen Dimension mil gaya! Teleporting...", 5)
                task.wait(0.3)
                tpToFrozenDimension()
                CFG.AutoFindFrozenDimension = false
            else
                hopNotify("Frozen", "Frozen Dimension nahi mila, server hop...")
                queueSelf()
                task.wait(1)
                serverHop()
                task.wait(12)
            end
        end
    end
end)

-- Auto Prehistoric Island: pressure control + Lava Golem kill
task.spawn(function()
    while task.wait(0.25) do
        if CFG.Enabled and (CFG.AutoPrehistoricPressure or CFG.AutoKillLavaGolem) then
            pcall(function()
                local myHRP = getHRP()
                if not myHRP then return end

                -- Auto kill Lava Golem
                if CFG.AutoKillLavaGolem then
                    local mob, hum, hrp = findEnemyByName("Lava Golem")
                    if not mob then mob, hum, hrp = findEnemyByName("LavaGolem") end
                    if mob and hum and hrp and hum.Health > 0 then
                        equipWeaponType(CFG.WeaponType or "Melee")
                        pcall(function() myHRP.CFrame = hrp.CFrame * CFrame.new(0, 0, 6) end)
                        mouseClick()
                        bringMobsTo(hrp, "Lava")
                        if CFG.AutoFullCombo or CFG.KillMode then
                            runProCombo(nil)
                        end
                    end
                end

                -- Pressure control (best effort): touch/interact pressure plates / relics
                if CFG.AutoPrehistoricPressure then
                    local ph = findPrehistoricIsland()
                    local root = ph or Workspace
                    local did = false
                    for _, v in ipairs(root:GetDescendants()) do
                        if not (CFG.Enabled and CFG.AutoPrehistoricPressure) then break end
                        local n = string.lower(v.Name or "")
                        if n:find("pressure", 1, true) or n:find("plate", 1, true) or n:find("totem", 1, true) or n:find("volcano", 1, true) then
                            local part = nil
                            if v:IsA("BasePart") then part = v end
                            if not part and v:IsA("Model") then part = v:FindFirstChildWhichIsA("BasePart", true) end
                            if part then
                                pcall(function() myHRP.CFrame = part.CFrame + Vector3.new(0, 3, 0) end)
                                task.wait(0.25)
                                did = true
                            end
                        end
                        if did then break end
                    end
                end
            end)
        else
            task.wait(0.5)
        end
    end
end)

task.spawn(function()
    while task.wait(3) do
        if CFG.Enabled and CFG.AutoKitsuneIslandTP then
            local kitsune = Workspace:FindFirstChild("KitsuneIsland") or findIslandByName("KitsuneIsland")
            if kitsune then
                tpToKitsuneIsland()
                notify("Kitsune", "Kitsune Island TP done.", 3)
                CFG.AutoKitsuneIslandTP = false
            end
        end
    end
end)

task.spawn(function()
    while task.wait(2) do
        if CFG.Enabled and CFG.AutoFindKitsuneIsland then
            local kitsune = findKitsuneIslandObj()
            if kitsune then
                notify("Kitsune", "Kitsune Island mil gaya! Teleporting...", 5)
                task.wait(0.3)
                tpToKitsuneIsland()
                CFG.AutoFindKitsuneIsland = false
            else
                hopNotify("Kitsune", "Kitsune Island nahi mila, server hop...")
                queueSelf()
                task.wait(1)
                serverHop()
                task.wait(12)
            end
        end
    end
end)

task.spawn(function()
    while task.wait(1) do
        if CFG.Enabled and CFG.AutoCollectAzureEmber then
            collectAzureEmbers()
        end
    end
end)

task.spawn(function()
    while task.wait(2) do
        if CFG.Enabled and CFG.AutoCollectGear then
            collectMirageGear()
        end
    end
end)

-- =========================
-- ANTI-AFK / AUTO REJOIN / CHEST FARM
-- =========================
task.spawn(function()
    pcall(function()
        LocalPlayer.Idled:Connect(function()
            if CFG.AntiAFK then
                VirtualUser:Button2Down(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
                task.wait(0.1)
                VirtualUser:Button2Up(Vector2.new(0,0), Workspace.CurrentCamera.CFrame)
            end
        end)
    end)
end)

task.spawn(function()
    pcall(function()
        if not CFG.AutoRejoinOnKick then return end
        local gui = game:GetService("CoreGui"):FindFirstChild("RobloxPromptGui")
        if gui then
            gui.DescendantAdded:Connect(function()
                if CFG.AutoRejoinOnKick then
                    task.wait(1)
                    queueSelf()
                    TeleportService:Teleport(game.PlaceId, LocalPlayer)
                end
            end)
        end
    end)
end)

task.spawn(function()
    while task.wait(1.5) do
        if CFG.Enabled and CFG.AutoFarmChests then
            pcall(function()
                local hrp = getHRP()
                if not hrp then return end
                for _, v in ipairs(Workspace:GetDescendants()) do
                    if not (CFG.Enabled and CFG.AutoFarmChests) then break end
                    local n = string.lower(v.Name or "")
                    if n:find("chest", 1, true) and v:IsA("BasePart") then
                        if v:FindFirstChild("TouchInterest") or v.Parent:FindFirstChild("TouchInterest") then
                            hrp.CFrame = v.CFrame + Vector3.new(0, 3, 0)
                            task.wait(0.2)
                        end
                    end
                end
            end)
        end
    end
end)

-- Kill Aura All (dangerous): attacks any nearby player, even admins
task.spawn(function()
    while task.wait(0.15) do
        if CFG.Enabled and CFG.KillAuraAll then
            pcall(function()
                local myHRP = getHRP()
                if not myHRP then return end
                for _, plr in ipairs(Players:GetPlayers()) do
                    if not (CFG.Enabled and CFG.KillAuraAll) then break end
                    if plr ~= LocalPlayer and isAlive(plr) then
                        local hrp = getHRP(plr)
                        local hum = getHum(plr)
                        if hrp and hum and hum.Health > 0 then
                            local dist = (myHRP.Position - hrp.Position).Magnitude
                            if dist <= (tonumber(CFG.KillAuraRange) or 60) then
                                CurrentTarget = plr
                                pcall(function() myHRP.CFrame = hrp.CFrame * CFrame.new(0, 0, 3) end)
                                mouseClick()
                                if CFG.AutoFullCombo or CFG.KillMode then
                                    pcall(function() runProCombo(plr) end)
                                end
                            end
                        end
                    end
                end
            end)
        else
            task.wait(0.35)
        end
    end
end)

-- Auto store fruits
task.spawn(function()
    while task.wait(2) do
        if CFG.Enabled and CFG.AutoStoreFruits then
            pcall(function()
                local remotes = ReplicatedStorage:FindFirstChild("Remotes")
                local commF = remotes and remotes:FindFirstChild("CommF_")
                if not commF then return end
                local backpack = LocalPlayer:FindFirstChild("Backpack")
                if not backpack then return end
                for _, tool in ipairs(backpack:GetChildren()) do
                    if tool:IsA("Tool") then
                        local tip = string.lower(tool.ToolTip or "")
                        local n = string.lower(tool.Name or "")
                        if tip:find("blox fruit", 1, true) or n:find("fruit", 1, true) then
                            pcall(function()
                                commF:InvokeServer("StoreFruit", tool:GetAttribute("OriginalName") or tool.Name, tool)
                            end)
                        end
                    end
                end
            end)
        end
    end
end)

-- =========================
-- INPUT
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
                notify("Target Locked", clickedPlr.DisplayName .. " (@" .. clickedPlr.Name .. ")", 3)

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
            notify("Camlock", CFG.Camlock and "ON" or "OFF", 2)
        elseif keyName == string.upper(tostring(CFG.KillModeKey or "R")) then
            CFG.KillMode = not CFG.KillMode
            notify("Kill Mode", CFG.KillMode and "ON" or "OFF", 2)
        elseif keyName == string.upper(tostring(CFG.FullComboKey or "T")) then
            runProCombo(CurrentTarget or getTarget())
            notify("Full Combo", "Combo burst fired", 1.5)
        end
    end
end)

-- =========================
-- MAIN RENDER LOOP (throttled for low lag)
-- =========================
local _lastTargetScan = 0
local _lastStatusUpdate = 0
local _lastESPUpdate = 0

RunService.RenderStepped:Connect(function()
    local cam = Workspace.CurrentCamera
    Camera = cam
    local now = tick()

    if FOVCircle then
        FOVCircle.Visible = CFG.ShowFOV and CFG.Camlock and CFG.Enabled
        FOVCircle.Radius = tonumber(CFG.AimFOV) or 500
        FOVCircle.Position = UserInputService:GetMouseLocation()
        FOVCircle.Color = Color3.fromRGB(170, 90, 255)
    end

    if not CFG.Enabled then
        CurrentTarget = nil
        if now - _lastStatusUpdate > 0.5 then
            _lastStatusUpdate = now
            pcall(function() TargetStatus:Set({Title = "Current Target", Content = "script disabled"}) end)
        end
        if now - _lastESPUpdate > 0.5 then
            _lastESPUpdate = now
            for plr, _ in pairs(getgenv()._P_ESPObjects) do
                hideESP(plr)
            end
        end
        return
    end

    -- Throttled target scan (10x/sec)
    if now - _lastTargetScan > 0.10 then
        _lastTargetScan = now
        local newTarget = getTarget()
        if newTarget then
            CurrentTarget = newTarget
        elseif not (CFG.TargetMode == "Manual" and CurrentTarget and isAlive(CurrentTarget)) then
            CurrentTarget = nil
        end
    end

    -- Target status (4x/sec)
    if now - _lastStatusUpdate > 0.25 then
        _lastStatusUpdate = now
        if CurrentTarget and isAlive(CurrentTarget) then
            local hrp = getHRP(CurrentTarget)
            local myHRP = getHRP(LocalPlayer)
            local dist = (myHRP and hrp) and math.floor((myHRP.Position - hrp.Position).Magnitude) or 0
            local hum = getHum(CurrentTarget)
            local hp = hum and math.floor(hum.Health) or 0
            local maxHp = hum and math.floor(hum.MaxHealth) or 0
            local bounty = getBounty(CurrentTarget)
            pcall(function()
                TargetStatus:Set({
                    Title = "Current Target",
                    Content = string.format(
                        "%s (@%s)\nHP: %s/%s | Dist: %s | Bounty: %s",
                        CurrentTarget.DisplayName,
                        CurrentTarget.Name,
                        hp, maxHp, dist, bounty
                    )
                })
            end)
        else
            pcall(function() TargetStatus:Set({Title = "Current Target", Content = "none"}) end)
        end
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
                notify("Safe Mode", "Low HP detected, escaping upward.", 2)
            end
        else
            safeModeActive = false
        end
    else
        safeModeActive = false
    end

    tryAutoBuso()
    tryAutoKen()

    -- Camlock (every frame when active for smoothness)
    if CFG.Camlock and CurrentTarget then
        local predicted = getPredictedPosition(CurrentTarget)
        if predicted then
            local screenPos, onScreen = worldPointToScreen(predicted)
            local allow = onScreen and isInFOV(screenPos)

            if CFG.HardLock and (CFG.TargetMode == "Manual" or CFG.KillMode) then
                allow = true
            end
            if (CFG.AimFOV or 500) >= 1400 then
                allow = true
            end
            if CFG.KillMode then
                allow = true
            end

            if allow then
                local camPos = cam.CFrame.Position
                local goal = CFrame.lookAt(camPos, predicted)
                local smooth = math.clamp(tonumber(CFG.CamlockSmoothness) or 0.05, 0, 1)
                if smooth <= 0 then
                    cam.CFrame = goal
                else
                    cam.CFrame = cam.CFrame:Lerp(goal, 1 - smooth)
                end
            end
        end
    end

    -- Stick / Dodge movement (instant CFrame, no tween)
    if myHRP and CurrentTarget and isAlive(CurrentTarget) and not safeModeActive and not CFG.Fly then
        local targetHRP = getHRP(CurrentTarget)
        if targetHRP then
            if CFG.AutoTeleportToTarget then
                pcall(function()
                    myHRP.CFrame = targetHRP.CFrame * CFrame.new(0, 0, 2)
                end)
            elseif CFG.AutoDodge then
                local mode = CFG.DodgeMode or "Orbit"
                if mode == "RandomBlink" then
                    if tick() - lastDodgeBlink >= (tonumber(CFG.DodgeBlinkDelay) or 0.10) then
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

    -- ESP (throttled 6x/sec to reduce lag)
    if now - _lastESPUpdate > 0.16 then
        _lastESPUpdate = now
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

                        if dist <= (tonumber(CFG.ESPMaxDistance) or 15000) and not sameTeam then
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
                                    espObj.Text.Color = Color3.fromRGB(255, 100, 220)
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
    end
end)

-- =========================
-- RESPAWN CLEANUP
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

notify("High School DxD Hub", "Loaded. Sab manual hai - jo chahiye wahi ON karo. Q=camlock, R=kill mode, T=combo.", 7)
print("[High School DxD Hub] Loaded.")
