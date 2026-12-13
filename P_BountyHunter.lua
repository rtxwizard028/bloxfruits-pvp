--[[
    P_BountyHunter.lua
    Blox Fruits PvP / Bounty Hunting Hub
    Built for executor environments (loadstring + HttpGet + Drawing)

    Features:
    - Target selector (Nearest / Lowest HP / Highest Bounty / Manual)
    - Camlock (smooth + prediction)
    - Aim assist FOV circle
    - Player ESP (name, health, distance, bounty/honor)
    - Auto Buso (Haki) + Auto Ken attempt
    - Safe mode (low HP escape / tween to sky)
    - Auto skill/combo key press macro
    - Fast click / basic auto-attack trigger
    - Movement: speed, jump, noclip, fly
    - Server hop / rejoin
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

local function getLevel(plr)
    local d = plr:FindFirstChild("Data")
    if d and d:FindFirstChild("Level") then
        return tonumber(d.Level.Value) or 0
    end
    local ls = plr:FindFirstChild("leaderstats")
    if ls and ls:FindFirstChild("Level") then
        return tonumber(ls.Level.Value) or 0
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
setDefault("MaxDistance", 5000)

setDefault("Camlock", false)
setDefault("CamlockKey", "Q")
setDefault("CamlockPart", "HumanoidRootPart")
setDefault("CamlockSmoothness", 0.18) -- lower = snappier, higher = smoother
setDefault("Prediction", 0.125)
setDefault("AimFOV", 180)
setDefault("ShowFOV", true)

setDefault("ESP", true)
setDefault("ESPBoxes", false)
setDefault("ESPNames", true)
setDefault("ESPHealth", true)
setDefault("ESPDistance", true)
setDefault("ESPBounty", true)
setDefault("ESPMaxDistance", 6000)

setDefault("AutoBuso", false)
setDefault("AutoKen", false)
setDefault("AutoClick", false)
setDefault("AutoClickDelay", 0.08)

setDefault("SafeMode", true)
setDefault("SafeHealthPercent", 30)
setDefault("SafeHeight", 1200)
setDefault("SafeTweenSpeed", 120) -- studs/sec
setDefault("ReturnAfterSafe", false)

setDefault("SpeedEnabled", false)
setDefault("WalkSpeed", 120)
setDefault("JumpEnabled", false)
setDefault("JumpPower", 150)
setDefault("Noclip", false)
setDefault("Fly", false)
setDefault("FlySpeed", 180)

setDefault("AutoCombo", false)
setDefault("ComboDelay", 0.35)
setDefault("ComboKeys", {"Z", "X", "C", "V"})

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
local MiscTab = Window:CreateTab("Misc", 4483362458)

MainTab:CreateSection("Targeting")

MainTab:CreateToggle({
    Name = "Enable Script",
    CurrentValue = CFG.Enabled,
    Callback = function(v) CFG.Enabled = v end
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
    Range = {100, 10000},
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
    Range = {50, 800},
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
    Name = "Auto Combo (keypress macro)",
    CurrentValue = CFG.AutoCombo,
    Callback = function(v) CFG.AutoCombo = v end
})

CombatTab:CreateSlider({
    Name = "Combo Delay",
    Range = {0.05, 2},
    Increment = 0.05,
    Suffix = "s",
    CurrentValue = CFG.ComboDelay,
    Callback = function(v) CFG.ComboDelay = v end
})

CombatTab:CreateInput({
    Name = "Combo Keys (comma separated, e.g. Z,X,C,V)",
    CurrentValue = table.concat(CFG.ComboKeys, ","),
    PlaceholderText = "Z,X,C,V",
    RemoveTextAfterFocusLost = true,
    Callback = function(text)
        local keys = {}
        for part in string.gmatch(tostring(text), "[^,]+") do
            part = string.gsub(part, "%s+", "")
            if #part > 0 then
                table.insert(keys, string.upper(string.sub(part, 1, 1)))
            end
        end
        if #keys > 0 then
            CFG.ComboKeys = keys
        end
    end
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
        CFG.Fly = false
        CFG.Noclip = false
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
    if dist > CFG.MaxDistance then return false end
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
                local score = -b -- higher bounty => lower score
                if score < bestScore then
                    bestScore = score
                    best = plr
                end
            else
                -- fallback nearest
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

local function clearESP()
    for _, obj in pairs(getgenv()._P_ESPObjects) do
        if obj and obj.Remove then
            pcall(function() obj:Remove() end)
        end
    end
    table.clear(getgenv()._P_ESPObjects)
end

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
        -- fallback hard move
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
    -- already has buso visual in many versions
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
        -- Ken activation varies by update; this is a best-effort attempt.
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

    -- Executor keypress support (Synapse/KRNL/Fluxus style)
    if type(keypress) == "function" and type(keyrelease) == "function" then
        pcall(function()
            keypress(keyCode)
            task.wait(0.03)
            keyrelease(keyCode)
        end)
        return
    end

    -- Fallback: VirtualInputManager (works in some environments)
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
-- COMBAT LOOPS
-- =========================
task.spawn(function()
    while task.wait(0.05) do
        local delay = tonumber(CFG.AutoClickDelay) or 0.08
        if CFG.Enabled and CFG.AutoClick then
            local hum = getHum(LocalPlayer)
            if hum and hum.Health > 0 then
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
        if CFG.Enabled and CFG.AutoCombo and CurrentTarget then
            for _, key in ipairs(CFG.ComboKeys or {}) do
                if not (CFG.Enabled and CFG.AutoCombo and CurrentTarget) then break end
                pressKey(key)
                task.wait(math.clamp(tonumber(CFG.ComboDelay) or 0.35, 0.05, 2))
            end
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
        local speed = tonumber(CFG.FlySpeed) or 180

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
-- MAIN RENDER LOOP
-- =========================
UserInputService.InputBegan:Connect(function(input, gpe)
    if gpe then return end
    if input.UserInputType == Enum.UserInputType.Keyboard then
        local keyName = input.KeyCode.Name
        if keyName == string.upper(tostring(CFG.CamlockKey or "Q")) then
            CFG.Camlock = not CFG.Camlock
            Rayfield:Notify({
                Title = "Camlock",
                Content = CFG.Camlock and "ON" or "OFF",
                Duration = 2
            })
        end
    end
end)

RunService.RenderStepped:Connect(function()
    local cam = Workspace.CurrentCamera
    Camera = cam

    -- FOV circle
    if FOVCircle then
        FOVCircle.Visible = CFG.ShowFOV and CFG.Camlock and CFG.Enabled
        FOVCircle.Radius = tonumber(CFG.AimFOV) or 180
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
            if safeModeActive then
                safeModeActive = false
                -- Optional: return logic could be added here
            end
        end
    else
        safeModeActive = false
    end

    -- Auto buso/ken
    tryAutoBuso()
    tryAutoKen()

    -- Camlock
    if CFG.Camlock and CurrentTarget then
        local predicted = getPredictedPosition(CurrentTarget)
        if predicted then
            local screenPos, onScreen = worldPointToScreen(predicted)
            local allow = onScreen and isInFOV(screenPos)

            -- if not on screen / out of fov, still allow lock when target is manually selected
            if (not allow) and CFG.TargetMode == "Manual" then
                allow = true
            end
            -- also allow if FOV is huge
            if (CFG.AimFOV or 180) >= 790 then
                allow = onScreen
            end

            if allow then
                local camPos = cam.CFrame.Position
                local goal = CFrame.lookAt(camPos, predicted)
                local smooth = math.clamp(tonumber(CFG.CamlockSmoothness) or 0.18, 0, 1)
                if smooth <= 0 then
                    cam.CFrame = goal
                else
                    cam.CFrame = cam.CFrame:Lerp(goal, 1 - smooth)
                end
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
                local myHRP = getHRP(LocalPlayer)

                if hrp and hum and hum.Health > 0 and myHRP then
                    local dist = (myHRP.Position - hrp.Position).Magnitude
                    local sameTeam = CFG.TeamCheck and LocalPlayer.Team and plr.Team and (LocalPlayer.Team == plr.Team)

                    if dist <= (tonumber(CFG.ESPMaxDistance) or 6000) and not sameTeam then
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

                            -- color: target = yellow, normal = white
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
    Content = "Loaded. Set target mode, toggle camlock (Q), tune prediction/smoothness.",
    Duration = 6
})

print("[P_BountyHunter] Loaded.")
