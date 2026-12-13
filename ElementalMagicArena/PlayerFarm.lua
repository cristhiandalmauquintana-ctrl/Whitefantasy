--// Froggy Hub - ElementalMagicArena/PlayerFarm.lua (V55 - Backpack Filter)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.__BF_PLAYERFARM_CLEANUP then pcall(env.__BF_PLAYERFARM_CLEANUP) end

local Config = { Enabled = false, FollowDistance = 12, MaxTargetDistance = 300, SelectedElement = "energy" }
env.BF_PLAYERFARM_CONFIG = Config

local FarmPanel = nil
local uiLoop = nil
local uiCleanerCon = nil
local bodyPos = nil
local currentTarget = nil
local kills = 0
local noclipCon = nil

-- Coordenadas de las placas
local ElementData = {
    ["energy"] = {Y=-14.51,X=816.06,Z=37.42}, ["luz"] = {Y=-14.51,X=815.31,Z=16.66},
    ["fuego"] = {Y=-14.15,X=816.63,Z=-120.46}, ["agua"] = {Y=-14.13,X=815.78,Z=-101.62},
    ["hielo"] = {Y=-14.15,X=816.05,Z=-41.79}, ["tierra"] = {Y=-14.15,X=817.53,Z=-81.78},
    ["aire"] = {Y=-14.15,X=814.21,Z=-61.69}, ["oscuridad"] = {Y=-14.51,X=815.89,Z=78.65},
    ["lava"] = {Y=-14.51,X=816.40,Z=-2.52}, ["veneno"] = {Y=-14.51,X=815.04,Z=118.56},
    ["hierro"] = {Y=-14.51,X=816.46,Z=138.25}, ["espiritu"] = {Y=-14.51,X=816.12,Z=177.92},
    ["destruccion"] = {Y=-14.51,X=817.31,Z=158.61}, ["cristal"] = {Y=-14.51,X=815.68,Z=219.55},
    ["sonido"] = {Y=-14.51,X=815.34,Z=97.98}, ["aurora"] = {Y=-14.51,X=814.31,Z=258.44},
    ["fenix"] = {Y=-14.51,X=816.67,Z=196.85}, ["caos"] = {Y=-14.51,X=815.28,Z=279.75},
    ["tecnología"] = {Y=-14.51,X=814.77,Z=359.18}, ["diamante"] = {Y=-14.51,X=815.12,Z=378.49},
    ["amor"] = {Y=-14.51,X=813.64,Z=398.44}, ["demon"] = {Y=-14.51,X=816.40,Z=459.56},
    ["ilusion"] = {Y=-14.51,X=815.66,Z=238.91}, ["campos de fuerza"] = {Y=-14.51,X=814.67,Z=338.15},
    ["relampago"] = {Y=-14.51,X=814.65,Z=-22.93}, ["telequinesis"] = {Y=-14.51,X=815.17,Z=297.48},
    ["life"] = {Y=-14.51,X=814.55,Z=517.56}, ["mirror"] = {Y=-14.27,X=815.46,Z=496.70},
    ["time"] = {Y=-14.51,X=815.46,Z=318.00}, ["sueño"] = {Y=-14.51,X=813.53,Z=477.92},
    ["creacion"] = {Y=-14.51,X=815.37,Z=438.49}, ["espacio"] = {Y=-14.51,X=816.91,Z=57.76},
    ["realidad"] = {Y=-14.51,X=813.58,Z=418.34}, ["dios de elementos"] = {Y=-14.51,X=752.07,Z=530.86},
}

-- 🔥 NUEVA FUNCIÓN: Revisa si el jugador tiene un arma en la mano O en la mochila
local function playerHasTool(p)
    local char = p.Character
    local backpack = p:FindFirstChild("Backpack")
    
    -- Revisar en la mano
    if char then
        local toolInHand = char:FindFirstChildOfClass("Tool")
        if toolInHand and (toolInHand:FindFirstChild("Handle") or toolInHand:FindFirstChildWhichIsA("BasePart")) then
            return true
        end
    end
    
    -- Revisar en la mochila (por si se la acaba de desequipar)
    if backpack then
        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") and (item:FindFirstChild("Handle") or item:FindFirstChildWhichIsA("BasePart")) then
                return true
            end
        end
    end
    
    return false
end

local function spoofSkin()
    local char = LocalPlayer.Character
    if not char then return end
    for _, part in ipairs(char:GetDescendants()) do
        if part:IsA("Decal") or part:IsA("Texture") or part:IsA("Shirt") or part:IsA("Pants") or part:IsA("Accessory") then
            part:Destroy()
        elseif part:IsA("BasePart") then
            part.Color = Color3.fromRGB(163, 162, 165)
            part.Material = Enum.Material.Plastic
        end
    end
end

local function onGuiAdded(obj)
    if not Config.Enabled or not obj then return end
    if obj:IsA("ScreenGui") or obj:IsA("Frame") then
        local name = string.lower(obj.Name)
        if not name:find("froggy") and not name:find("deepblue") then
            if name == "howtounlockgui" or name == "luckelementpopupgui" or name == "survivalsquadgui" then
                obj:Destroy()
            end
        end
    end
end

local function enableNoclip()
    if noclipCon then return end
    noclipCon = RunService.Stepped:Connect(function()
        if not Config.Enabled then return end
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and part.CanCollide then
                    part.CanCollide = false
                end
            end
        end
    end)
end

local function disableNoclip()
    if noclipCon then
        noclipCon:Disconnect()
        noclipCon = nil
    end
    local char = LocalPlayer.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                part.CanCollide = true
            end
        end
    end
end

-- 🔥 BÚSQUEDA CON FILTRO DE ARMA (Mano o Mochila)
local function getClosestPlayer()
    local closestPlayer = nil
    local shortestDist = Config.MaxTargetDistance
    local myChar = LocalPlayer.Character
    if not myChar or not myChar:FindFirstChild("HumanoidRootPart") then return nil end
    local myPos = myChar.HumanoidRootPart.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local root = p.Character:FindFirstChild("HumanoidRootPart")
            
            if hum and hum.Health > 0 and root then
                -- 🔥 Usamos la nueva función que revisa mano y mochila
                if playerHasTool(p) then
                    local dist = (root.Position - myPos).Magnitude
                    if dist < shortestDist then
                        shortestDist = dist
                        closestPlayer = p
                    end
                end
            end
        end
    end
    return closestPlayer
end

local function hasWeaponEquipped()
    local char = LocalPlayer.Character
    if not char then return false end
    local currentTool = char:FindFirstChildOfClass("Tool")
    if currentTool and (currentTool:FindFirstChild("Handle") or currentTool:FindFirstChildWhichIsA("BasePart")) then 
        return true 
    end
    return false
end

local function forceEquip()
    local char = LocalPlayer.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end

    if hasWeaponEquipped() then return true end

    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not backpack then return false end

    for _, item in ipairs(backpack:GetChildren()) do
        if item:IsA("Tool") and (item:FindFirstChild("Handle") or item:FindFirstChildWhichIsA("BasePart")) then
            pcall(function() hum:EquipTool(item) end)
            task.wait(0.5)
            
            if not hasWeaponEquipped() then
                pcall(function() item.Parent = char end)
                task.wait(0.5)
            end
            
            if hasWeaponEquipped() then
                return true
            end
        end
    end
    return false
end

local function startFarm()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end

    hum.PlatformStand = false
    hum.Sit = false
    root.Anchored = false
    
    local targetName = string.lower(Config.SelectedElement)
    local data = ElementData[targetName] or ElementData["energy"]
    local PLATE_POS = Vector3.new(data.X, data.Y + 10, data.Z) 
    
    char:PivotTo(CFrame.new(PLATE_POS))
    task.wait(1) 
    
    local tpsFolder = Workspace:FindFirstChild("TPS")
    if tpsFolder then
        local closestTele = nil
        local shortestDist = math.huge
        for _, obj in ipairs(tpsFolder:GetDescendants()) do
            if obj:IsA("BasePart") and string.lower(obj.Name) == "teleporter" then
                local dist = (obj.Position - Vector3.new(data.X, data.Y, data.Z)).Magnitude
                if dist < shortestDist then shortestDist = dist; closestTele = obj end
            end
        end
        
        if closestTele then
            pcall(function() 
                firetouchinterest(root, closestTele, 0) 
                task.wait(0.2) 
                firetouchinterest(root, closestTele, 1) 
            end)
        end
    end
    
    task.wait(4) 
    
    local equipped = false
    for i = 1, 5 do
        if forceEquip() then
            equipped = true
            break
        end
        task.wait(1)
    end

    if not equipped then
        warn("[Farm] No se pudo equipar el arma. Cancelando vuelo.")
        return
    end

    task.wait(5)

    if not Config.Enabled then return end

    hum.PlatformStand = true
    enableNoclip()

    local bp = Instance.new("BodyPosition")
    bp.Name = "FarmBP"
    bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bp.P = 50000
    bp.D = 2000
    bp.Position = root.Position
    bp.Parent = root
    bodyPos = bp

    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
    end

    spoofSkin()

    if env.BF_ATTACKALL_CONFIG then 
        env.BF_ATTACKALL_CONFIG.Enabled = true 
    end

    local pg = LocalPlayer:FindFirstChild("PlayerGui")
    if pg then
        if uiCleanerCon then uiCleanerCon:Disconnect() end
        uiCleanerCon = pg.DescendantAdded:Connect(function(obj)
            task.defer(function() onGuiAdded(obj) end)
        end)
    end

    if not FarmPanel and env.BF_UI_LIBRARY then
        FarmPanel = env.BF_UI_LIBRARY.CreateFarmPanel({
            OnStop = function() Config.Enabled = false end
        })
    end

    task.spawn(function()
        while Config.Enabled and bodyPos and bodyPos.Parent do
            task.wait(0.1)
            
            if not hasWeaponEquipped() then
                bodyPos.Position = root.Position
                hum.PlatformStand = false 
                forceEquip() 
                task.wait(1) 
                hum.PlatformStand = true 
            end

            -- Validar objetivo actual
            if currentTarget then
                local tChar = currentTarget.Character
                local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
                
                -- 🔥 Si murió o ya no tiene el arma en el inventario, soltarlo
                if not tChar or not tHum or tHum.Health <= 0 or not playerHasTool(currentTarget) then
                    currentTarget = nil
                    if tHum and tHum.Health <= 0 then
                        kills = kills + 1
                    end
                end
            end

            -- Buscar nuevo objetivo si no hay ninguno
            if not currentTarget then
                currentTarget = getClosestPlayer()
            end

            -- Mover
            if currentTarget and currentTarget.Character then
                local targetRoot = currentTarget.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    local targetPos = targetRoot.Position + Vector3.new(0, Config.FollowDistance, 0)
                    local currentPos = bodyPos.Position
                    bodyPos.Position = currentPos:Lerp(targetPos, 0.2) 
                end
            else
                bodyPos.Position = root.Position
            end
        end
    end)

    if uiLoop then task.cancel(uiLoop) end
    uiLoop = task.spawn(function()
        while Config.Enabled do
            task.wait(0.5)
            local h = LocalPlayer.Character and LocalPlayer.Character:FindFirstChildOfClass("Humanoid")
            if FarmPanel and h then
                local stats = LocalPlayer:FindFirstChild("leaderstats")
                local d = stats and (stats:FindFirstChild("Diamonds") or stats:FindFirstChild("Gems"))
                local s = stats and (stats:FindFirstChild("Souls") or stats:FindFirstChild("Soul"))
                local diamonds = d and d.Value or 0
                local souls = s and s.Value or 0
                FarmPanel:UpdateUI(h.Health, h.MaxHealth, kills, diamonds, souls, 60)
            end
        end
    end)
end

local function stopFarm()
    if env.BF_ATTACKALL_CONFIG then 
        env.BF_ATTACKALL_CONFIG.Enabled = false 
    end
    disableNoclip()

    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    
    if root then
        local bp = root:FindFirstChild("FarmBP"); if bp then bp:Destroy() end
        root.Anchored = false
        root.AssemblyLinearVelocity = Vector3.zero
    end
    if hum then hum.PlatformStand = false; hum.Sit = false end
    
    if FarmPanel then FarmPanel:Destroy(); FarmPanel = nil end
    if uiLoop then task.cancel(uiLoop); uiLoop = nil end
    if uiCleanerCon then uiCleanerCon:Disconnect(); uiCleanerCon = nil end
    
    currentTarget = nil
    bodyPos = nil
end

LocalPlayer.CharacterAdded:Connect(function()
    if Config.Enabled then
        if FarmPanel then FarmPanel:Destroy(); FarmPanel = nil end
        task.wait(3) 
        if Config.Enabled then startFarm() end
    end
end)

task.spawn(function()
    local lastState = false
    while task.wait(0.5) do
        if Config.Enabled then
            if not FarmPanel and LocalPlayer.Character then
                startFarm()
            end
            if env.BF_ATTACKALL_CONFIG and not env.BF_ATTACKALL_CONFIG.Enabled and bodyPos then
                env.BF_ATTACKALL_CONFIG.Enabled = true
            end
        elseif not Config.Enabled and lastState then
            stopFarm()
        end
        lastState = Config.Enabled
    end
end)

env.__BF_PLAYERFARM_CLEANUP = function()
    Config.Enabled = false
    stopFarm()
    env.BF_PLAYERFARM_CONFIG = nil
    env.__BF_PLAYERFARM_CLEANUP = nil
end
