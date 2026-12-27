--// DeepBlueScripts - Kaiten Farmer (Diamonds & Souls) - Elemental Magic Arena
--// Módulo aparte. Requiere tener el elemento "energy".
--// Optimizado para Móvil (Delta, Fluxus, Xeno)

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local VirtualInputManager = game:GetService("VirtualInputManager")
local LocalPlayer = Players.LocalPlayer

-- ==========================================
-- UI (Deep Blue Hub)
-- ==========================================
local GITHUB_USER = "cristhiandalmauquintana-ctrl"
local GITHUB_REPO = "Whitefantasy"
local BRANCH = "main"
local ROOT = "https://raw.githubusercontent.com/"..GITHUB_USER.."/"..GITHUB_REPO.."/"..BRANCH.."/"

local UI_Library = loadstring(game:HttpGet(ROOT .. "design.lua?v=" .. os.time()))()

local Window = UI_Library.CreateWindow({
    Title = "KAITEN FARMER",
    Subtitle = "ELEMENTAL MAGIC ARENA",
    Theme = "crystal",
    Resizable = true,
    ToggleKey = Enum.KeyCode.RightShift
})

local TabDiamonds = Window:CreateTab("DIAMONDS/SOULS")
local TabDuels = Window:CreateTab("DUELS")

-- ==========================================
-- CONFIG
-- ==========================================
local Config = {
    FarmEnabled = false,
    UseNoclip = true,
    AttackDistance = 20,
    AttackInterval = 0.25,
    FollowDistance = 12,
    MaxTargetDistance = 2000,
    CollectRadius = 500,
    AutoSpinSouls = false,
    AutoRespawn = true,
    DuelFarmEnabled = false
}

-- ==========================================
-- ESTADO
-- ==========================================
local isStarting = false
local bodyPos = nil
local noclipCon = nil
local attackLoopRunning = false
local collectLoopRunning = false
local currentTarget = nil
local lastAttack = 0
local lastEquipCheck = 0
local lastCollect = 0
local kills = 0
local collected = 0
local spinLoopRunning = false

local originalData = {}

-- ==========================================
-- UTILIDADES
-- ==========================================
local function getChar()
    local char = LocalPlayer.Character
    if not char then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and hum and hum.Health > 0 then
        return char, root, hum
    end
    return nil
end

local function hasEnergyElement()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local function checkContainer(container)
        if not container then return false end
        for _, item in ipairs(container:GetDescendants()) do
            if item:IsA("Tool") then
                local name = string.lower(item.Name)
                if name:find("energy") or name:find("energia") then
                    return true
                end
            end
        end
        return false
    end
    return checkContainer(char) or checkContainer(backpack)
end

local function getEnergyTool()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local function find(container)
        if not container then return nil end
        for _, item in ipairs(container:GetDescendants()) do
            if item:IsA("Tool") then
                local name = string.lower(item.Name)
                if name:find("energy") or name:find("energia") then
                    return item
                end
            end
        end
    end
    return find(char) or find(backpack)
end

local function getHandle(tool)
    if not tool or not tool:IsA("Tool") then return nil end
    return tool:FindFirstChild("Handle") or tool:FindFirstChildWhichIsA("BasePart")
end

-- ==========================================
-- NOCLIP
-- ==========================================
local function enableNoclip()
    if noclipCon then return end
    noclipCon = RunService.Stepped:Connect(function()
        if not Config.UseNoclip or not Config.FarmEnabled then return end
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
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
            if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
                part.CanCollide = true
            end
        end
    end
end

-- ==========================================
-- BÚSQUEDA DE JUGADORES
-- ==========================================
local function getClosestPlayer()
    local _, myRoot, _ = getChar()
    if not myRoot then return nil, nil, nil end
    local closest, closestRoot, closestHum = nil, nil, nil
    local shortest = Config.MaxTargetDistance
    local myPos = myRoot.Position
    for _, plr in ipairs(Players:GetPlayers()) do
        if plr ~= LocalPlayer and plr.Character then
            local root = plr.Character:FindFirstChild("HumanoidRootPart")
            local hum = plr.Character:FindFirstChildOfClass("Humanoid")
            if root and hum and hum.Health > 0 then
                local dist = (root.Position - myPos).Magnitude
                if dist < shortest then
                    shortest = dist
                    closest = plr
                    closestRoot = root
                    closestHum = hum
                end
            end
        end
    end
    return closest, closestRoot, closestHum
end

-- ==========================================
-- ATTACKALL SIGILOSO
-- ==========================================
local function expandSword(tool)
    local handle = getHandle(tool)
    if not handle then return end
    if not originalData[handle] then
        originalData[handle] = {
            Size = handle.Size,
            Transparency = handle.Transparency,
            CanCollide = handle.CanCollide,
            Massless = handle.Massless,
            CanTouch = handle.CanTouch,
            CanQuery = handle.CanQuery
        }
    end
    handle.Size = Vector3.new(Config.AttackDistance, Config.AttackDistance, Config.AttackDistance)
    handle.Transparency = 1
    handle.CanCollide = false
    handle.Massless = true
    handle.CanTouch = true
    handle.CanQuery = false
end

local function restoreSword(tool)
    local handle = getHandle(tool)
    if not handle or not originalData[handle] then return end
    local data = originalData[handle]
    handle.Size = data.Size
    handle.Transparency = data.Transparency
    handle.CanCollide = data.CanCollide
    handle.Massless = data.Massless
    handle.CanTouch = data.CanTouch
    handle.CanQuery = data.CanQuery
    originalData[handle] = nil
end

local function restoreAllSwords()
    for handle, _ in pairs(originalData) do
        if handle and handle.Parent then
            local tool = handle:FindFirstAncestorOfClass("Tool")
            if tool then restoreSword(tool) end
        end
    end
    originalData = {}
end

-- ==========================================
-- LOOP DE ATAQUE
-- ==========================================
local function startAttackLoop()
    if attackLoopRunning then return end
    attackLoopRunning = true
    task.spawn(function()
        while attackLoopRunning and Config.FarmEnabled do
            task.wait(Config.AttackInterval)
            if not Config.FarmEnabled then break end
            local char, root, hum = getChar()
            if char and root then
                local tool = char:FindFirstChildOfClass("Tool")
                if tool then
                    expandSword(tool)
                    task.wait(Config.AttackInterval)
                    restoreSword(tool)
                end
            end
        end
        attackLoopRunning = false
        restoreAllSwords()
    end)
end

local function stopAttackLoop()
    attackLoopRunning = false
    restoreAllSwords()
end

-- ==========================================
-- RECOLECCIÓN DE DROPS
-- ==========================================
local DIAMOND_NAMES = { "diamond", "big diamond", "mini diamond", "gem" }
local SOUL_NAMES = { "soul", "alma" }

local function isDiamondObj(obj)
    if not obj or not obj.Parent then return false end
    if not (obj:IsA("BasePart") or obj:IsA("MeshPart")) then return false end
    if obj.Parent:FindFirstChildOfClass("Humanoid") then return false end
    local name = string.lower(obj.Name)
    if name:find("anticheat") or name:find("honeypot") or name:find("trap") then return false end
    for _, dName in ipairs(DIAMOND_NAMES) do
        if name:find(dName) then return true end
    end
    return false
end

local function isSoulPrompt(obj)
    if not obj or not obj:IsA("ProximityPrompt") then return false end
    if not obj.Enabled then return false end
    local name = string.lower(obj.Name .. " " .. tostring(obj.ObjectText) .. " " .. tostring(obj.ActionText))
    for _, sName in ipairs(SOUL_NAMES) do
        if name:find(sName) then return true end
    end
    if name:find("shop") or name:find("robux") or name:find("gacha") or name:find("spin") then
        return false
    end
    return false
end

local function collectDrops()
    local char, root, hum = getChar()
    if not root then return end
    local myPos = root.Position
    local radius = Config.CollectRadius

    local collectedThisTick = 0

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isDiamondObj(obj) then
            if (obj.Position - myPos).Magnitude <= radius then
                pcall(function()
                    firetouchinterest(root, obj, 0)
                    task.wait(0.01)
                    firetouchinterest(root, obj, 1)
                end)
                collectedThisTick = collectedThisTick + 1
            end
        end
    end

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isSoulPrompt(obj) then
            local parent = obj.Parent
            local pos = parent
            if parent:IsA("BasePart") then
                pos = parent.Position
            elseif parent:IsA("Model") and parent.PrimaryPart then
                pos = parent.PrimaryPart.Position
            else
                pos = nil
            end
            if pos and (pos - myPos).Magnitude <= radius then
                pcall(function() fireproximityprompt(obj) end)
                collectedThisTick = collectedThisTick + 1
            end
        end
    end

    if collectedThisTick > 0 then
        collected = collected + collectedThisTick
    end
end

local function startCollectLoop()
    if collectLoopRunning then return end
    collectLoopRunning = true
    task.spawn(function()
        while collectLoopRunning and Config.FarmEnabled do
            task.wait(0.25)
            if not Config.FarmEnabled then break end
            pcall(collectDrops)
        end
        collectLoopRunning = false
    end)
end

local function stopCollectLoop()
    collectLoopRunning = false
end

-- ==========================================
-- AUTO SPIN DE SOULS
-- ==========================================
local function tryAutoSpinSouls()
    local remote = nil
    for _, obj in ipairs(game:GetDescendants()) do
        if (obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction")) and obj.Name == "RequestSpin" then
            remote = obj
            break
        end
    end
    if remote then
        pcall(function()
            if remote:IsA("RemoteEvent") then
                remote:FireServer()
            else
                remote:InvokeServer()
            end
        end)
    end
end

local function startSpinLoop()
    if spinLoopRunning then return end
    spinLoopRunning = true
    task.spawn(function()
        while spinLoopRunning and Config.AutoSpinSouls do
            task.wait(3)
            if not Config.AutoSpinSouls then break end
            pcall(tryAutoSpinSouls)
        end
        spinLoopRunning = false
    end)
end

local function stopSpinLoop()
    spinLoopRunning = false
end

-- ==========================================
-- MOVIMIENTO
-- ==========================================
local function ensureBodyPos(root)
    if bodyPos and bodyPos.Parent == root then return bodyPos end
    if bodyPos then bodyPos:Destroy() end
    local bp = Instance.new("BodyPosition")
    bp.Name = "KaitenBP"
    bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bp.P = 50000
    bp.D = 2000
    bp.Position = root.Position
    bp.Parent = root
    bodyPos = bp
    return bp
end

local function stopMove()
    if bodyPos then bodyPos:Destroy() bodyPos = nil end
    local _, _, hum = getChar()
    if hum then hum.PlatformStand = false end
end

-- ==========================================
-- INICIO / FIN
-- ==========================================
local function startFarm()
    if isStarting then return end
    if not hasEnergyElement() then
        Window:Notify({Title = "Elemento faltante", Content = "Necesitas tener el elemento Energía para usar este farm.", Type = "error", Duration = 5})
        return
    end
    isStarting = true
    Config.FarmEnabled = true
    enableNoclip()
    startAttackLoop()
    startCollectLoop()
    if Config.AutoSpinSouls then startSpinLoop() end

    task.spawn(function()
        while Config.FarmEnabled do
            task.wait(0.15)
            local char, root, hum = getChar()
            if not char or not root or not hum then
                task.wait(0.5)
            else
                local currentTool = char:FindFirstChildOfClass("Tool")
                local energyTool = getEnergyTool()
                if not currentTool and energyTool then
                    hum:EquipTool(energyTool)
                end

                local target, targetRoot, targetHum = getClosestPlayer()
                if target and targetRoot and targetHum then
                    currentTarget = target
                    hum.PlatformStand = true
                    local bp = ensureBodyPos(root)
                    local desired = targetRoot.Position + Vector3.new(0, Config.FollowDistance, 0)
                    bp.Position = bp.Position:Lerp(desired, 0.2)
                else
                    currentTarget = nil
                    if bodyPos then bodyPos.Position = root.Position end
                end
            end
        end
    end)

    isStarting = false
end

local function stopFarm()
    Config.FarmEnabled = false
    stopAttackLoop()
    stopCollectLoop()
    stopSpinLoop()
    stopMove()
    disableNoclip()
    restoreAllSwords()
    isStarting = false
end

-- ==========================================
-- AUTO RESPAWN
-- ==========================================
LocalPlayer.CharacterAdded:Connect(function(char)
    bodyPos = nil
    originalData = {}
    if Config.FarmEnabled and Config.AutoRespawn then
        task.wait(3)
        if Config.FarmEnabled and hasEnergyElement() then
            enableNoclip()
        end
    end
end)

LocalPlayer.CharacterRemoving:Connect(function()
    stopMove()
    stopAttackLoop()
    restoreAllSwords()
end)

-- ==========================================
-- UI
-- ==========================================
TabDiamonds:AddSection("KAITEN - FARM DIAMANTES/SOULS")
TabDiamonds:AddInfo("Requiere tener el elemento Energía. Mata jugadores para soltar diamantes, los recoge y va por souls al instante. Auto-respawn incluido.", "info")

TabDiamonds:AddToggle("Activar Farm (Kaiten)", false, function(state)
    if state then
        startFarm()
    else
        stopFarm()
    end
end)

TabDiamonds:AddButton("VERIFICAR ELEMENTO ENERGÍA", function()
    if hasEnergyElement() then
        Window:Notify({Title = "Energía", Content = "Elemento Energía detectado.", Type = "success", Duration = 3})
    else
        Window:Notify({Title = "Energía", Content = "No se detectó el elemento Energía. Necesario para el farm.", Type = "error", Duration = 4})
    end
end)

TabDiamonds:AddSection("AJUSTES")
TabDiamonds:AddSlider("Distancia de ataque (studs)", 10, 50, 20, function(val) Config.AttackDistance = val end, 1)
TabDiamonds:AddSlider("Intervalo de ataque (s)", 0.1, 1.0, 0.25, function(val) Config.AttackInterval = val end, 0.05)
TabDiamonds:AddSlider("Distancia al enemigo", 5, 30, 12, function(val) Config.FollowDistance = val end, 1)
TabDiamonds:AddSlider("Distancia de recogida", 50, 1500, 500, function(val) Config.CollectRadius = val end, 50)
TabDiamonds:AddToggle("Noclip", true, function(state) Config.UseNoclip = state end)
TabDiamonds:AddToggle("Auto-respawn", true, function(state) Config.AutoRespawn = state end)
TabDiamonds:AddToggle("Auto Spin Souls", false, function(state)
    Config.AutoSpinSouls = state
    if state and Config.FarmEnabled then startSpinLoop() else stopSpinLoop() end
end)

TabDiamonds:AddSection("ESTADÍSTICAS")
TabDiamonds:AddLabel("Recolectado: 0", {Color = Color3.fromRGB(24, 200, 255)})

TabDuels:AddSection("DUELS VICTORY")
TabDuels:AddInfo("Próximamente en la siguiente iteración del módulo.", "info")

print("[DeepBlueScripts] Kaiten Farmer (Diamonds/Souls) cargado.")
