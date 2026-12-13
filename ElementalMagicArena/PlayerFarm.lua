--// Froggy Hub - ElementalMagicArena/PlayerFarm.lua (V42 - Stalker Mode)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.__BF_PLAYERFARM_CLEANUP then pcall(env.__BF_PLAYERFARM_CLEANUP) end

-- 🔥 NUEVA CONFIGURACIÓN: Distancia de seguimiento
local Config = { Enabled = false, FollowDistance = 12 }
env.BF_PLAYERFARM_CONFIG = Config

local FarmPanel = nil
local uiLoop = nil
local uiCleanerCon = nil
local bodyPos = nil
local currentTarget = nil
local kills = 0

-- Spoof de Skin (Noob Gris)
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

-- UI Cleaner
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

-- Buscar jugador más cercano
local function getClosestPlayer()
    local closestPlayer = nil
    local shortestDist = math.huge
    local myChar = LocalPlayer.Character
    if not myChar or not myChar:FindFirstChild("HumanoidRootPart") then return nil end
    local myPos = myChar.HumanoidRootPart.Position

    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            local root = p.Character:FindFirstChild("HumanoidRootPart")
            if hum and hum.Health > 0 and root then
                local dist = (root.Position - myPos).Magnitude
                if dist < shortestDist then
                    shortestDist = dist
                    closestPlayer = p
                end
            end
        end
    end
    return closestPlayer
end

-- Equipar arma automáticamente
local function equipWeaponWithWait()
    local char = LocalPlayer.Character
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return false end

    local currentTool = char:FindFirstChildOfClass("Tool")
    if currentTool and (currentTool:FindFirstChild("Handle") or currentTool:FindFirstChildWhichIsA("BasePart")) then 
        return true 
    end

    local backpack = LocalPlayer:FindFirstChild("Backpack")
    if not backpack then return false end

    for i = 1, 10 do
        local tool = char:FindFirstChildOfClass("Tool")
        if tool and (tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")) then 
            return true 
        end

        for _, item in ipairs(backpack:GetChildren()) do
            if item:IsA("Tool") and (item:FindFirstChild("Handle") or item:FindFirstChildWhichIsA("BasePart")) then
                pcall(function() hum:EquipTool(item) end)
                task.wait(0.1)
                break
            end
        end
        task.wait(0.4)
    end
    return false
end

-- Iniciar el Farm
local function startFarm()
    local char = LocalPlayer.Character
    local root = char and char:FindFirstChild("HumanoidRootPart")
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    if not root or not hum then return end

    -- Preparar personaje
    root.Anchored = false
    hum.PlatformStand = true

    -- Crear BodyPosition para el seguimiento
    local bp = Instance.new("BodyPosition")
    bp.Name = "FarmBP"
    bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bp.P = 50000
    bp.D = 2000
    bp.Position = root.Position -- Posición inicial
    bp.Parent = root
    bodyPos = bp

    -- Ocultar cuerpo
    for _, p in ipairs(char:GetDescendants()) do
        if p:IsA("BasePart") then p.LocalTransparencyModifier = 1 end
    end

    spoofSkin()

    -- Activar AttackAll
    if env.BF_ATTACKALL_CONFIG then 
        env.BF_ATTACKALL_CONFIG.Enabled = true 
    end

    -- UI Cleaner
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

    -- Bucle principal del Perseguidor (Stalker)
    task.spawn(function()
        while Config.Enabled and bodyPos and bodyPos.Parent do
            task.wait(0.1)
            
            -- Verificar si el objetivo actual sigue vivo
            if currentTarget then
                local tChar = currentTarget.Character
                local tHum = tChar and tChar:FindFirstChildOfClass("Humanoid")
                if not tChar or not tHum or tHum.Health <= 0 then
                    currentTarget = nil -- El objetivo murió, buscar otro
                    kills = kills + 1
                end
            end

            -- Si no hay objetivo, buscar al más cercano
            if not currentTarget then
                currentTarget = getClosestPlayer()
                if currentTarget then
                    -- Asegurar arma equipada
                    equipWeaponWithWait()
                end
            end

            -- Mover el BodyPosition hacia el objetivo (12 studs de distancia)
            if currentTarget and currentTarget.Character then
                local targetRoot = currentTarget.Character:FindFirstChild("HumanoidRootPart")
                if targetRoot then
                    -- Calcula la posición: 12 studs arriba del enemigo (para evitar que lo empuje)
                    local targetPos = targetRoot.Position + Vector3.new(0, Config.FollowDistance, 0)
                    
                    -- Suavizar el movimiento para que no sea un teleport brusco (evita rubberbanding)
                    local currentPos = bodyPos.Position
                    bodyPos.Position = currentPos:Lerp(targetPos, 0.2) 
                end
            end
        end
    end)

    -- Bucle de estadísticas de la UI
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

-- Detener el Farm
local function stopFarm()
    if env.BF_ATTACKALL_CONFIG then 
        env.BF_ATTACKALL_CONFIG.Enabled = false 
    end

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

-- Reiniciar si el jugador muere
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
            if env.BF_ATTACKALL_CONFIG and not env.BF_ATTACKALL_CONFIG.Enabled then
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
