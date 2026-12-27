--// DeepBlueScripts - Kaiten Farmer (Diamonds & Souls) - Fast Automation
--// Elemental Magic Arena | Carga AttackAll + HitboxExpander del repo

print("[Kaiten] 1. Iniciando...")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G

local GITHUB_USER = "cristhiandalmauquintana-ctrl"
local GITHUB_REPO = "Whitefantasy"
local BRANCH = "main"
local ROOT = "https://raw.githubusercontent.com/"..GITHUB_USER.."/"..GITHUB_REPO.."/"..BRANCH.."/"

print("[Kaiten] 2. Descargando design.lua...")
local UI_Library = loadstring(game:HttpGet(ROOT .. "design.lua?v=" .. os.time()))()
print("[Kaiten] 3. UI Library cargada.")

local Window = UI_Library.CreateWindow({
    Title = "KAITEN FARMER",
    Subtitle = "ELEMENTAL MAGIC ARENA",
    Theme = "crystal",
    Resizable = true,
    Intro = false,
    ToggleKey = Enum.KeyCode.RightShift
})

if Window.WaitIntro then Window:WaitIntro() end
print("[Kaiten] 4. Ventana creada.")

local TabDiamonds = Window:CreateTab("DIAMONDS/SOULS")
local TabDuels = Window:CreateTab("DUELS")

print("[Kaiten] 5. Descargando módulos del Hub...")
local folder = "ElementalMagicArena/"
local function downloadModule(name, key)
    local url = ROOT .. folder .. name .. "?v=" .. os.time()
    local ok, res = pcall(game.HttpGet, game, url)
    if ok and type(res) == "string" and #res > 10 and res:sub(1,3) ~= "404" then
        local fn = loadstring(res)
        if fn then pcall(fn) end
    end
    task.wait(0.1)
    return env[key] or _G[key]
end

local AttackAllC = downloadModule("AttackAll.lua", "BF_ATTACKALL_CONFIG")
local HitboxExpanderC = downloadModule("HitboxExpander.lua", "BF_HITBOX_CONFIG")
print("[Kaiten] 6. Módulos: AttackAll="..tostring(AttackAllC ~= nil).." Hitbox="..tostring(HitboxExpanderC ~= nil))

local Config = {
    FarmEnabled = false,
    SelectedElement = "energy",
    AttackDistance = 20,
    AttackInterval = 0.15,
    HitboxSize = 35,
    FollowDistance = 10,
    MaxTargetDistance = 2000,
    CollectRadius = 1500,
    SoulRadius = 3000,
    AutoSpinSouls = false,
    AutoRespawn = true,
    UseNoclip = true,
    UseHitboxExpander = true,
    LerpEnemy = 0.5,
    LerpSoul = 0.6
}

local ElementData = {
    ["energy"] = {Y=-14.51,X=816.06,Z=37.42},
    ["luz"] = {Y=-14.51,X=815.31,Z=16.66},
    ["fuego"] = {Y=-14.15,X=816.63,Z=-120.46},
    ["agua"] = {Y=-14.13,X=815.78,Z=-101.62},
    ["hielo"] = {Y=-14.15,X=816.05,Z=-41.79},
    ["tierra"] = {Y=-14.15,X=817.53,Z=-81.78},
    ["aire"] = {Y=-14.15,X=814.21,Z=-61.69},
    ["oscuridad"] = {Y=-14.51,X=815.89,Z=78.65},
    ["lava"] = {Y=-14.51,X=816.40,Z=-2.52},
    ["veneno"] = {Y=-14.51,X=815.04,Z=118.56},
    ["hierro"] = {Y=-14.51,X=816.46,Z=138.25},
    ["espiritu"] = {Y=-14.51,X=816.12,Z=177.92},
}

local bodyPos = nil
local noclipCon = nil
local currentTarget = nil
local collected = 0
local spinLoopRunning = false
local isSetupRunning = false

local function getChar()
    local char = LocalPlayer.Character
    if not char then return nil end
    local root = char:FindFirstChild("HumanoidRootPart")
    local hum = char:FindFirstChildOfClass("Humanoid")
    if root and hum and hum.Health > 0 then return char, root, hum end
end

local function hasEnergyElement()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local function check(container)
        if not container then return false end
        for _, item in ipairs(container:GetDescendants()) do
            if item:IsA("Tool") then
                local name = string.lower(item.Name)
                if name:find("energy") or name:find("energia") then return true end
            end
        end
        return false
    end
    return check(char) or check(backpack)
end

local function getEnergyTool()
    local char = LocalPlayer.Character
    local backpack = LocalPlayer:FindFirstChild("Backpack")
    local function find(container)
        if not container then return nil end
        for _, item in ipairs(container:GetDescendants()) do
            if item:IsA("Tool") then
                local name = string.lower(item.Name)
                if name:find("energy") or name:find("energia") then return item end
            end
        end
    end
    return find(char) or find(backpack)
end

local function equipEnergy()
    local char, root, hum = getChar()
    if not char or not hum then return false end
    local tool = getEnergyTool()
    if not tool then return false end
    if char:FindFirstChildOfClass("Tool") == tool then return true end
    pcall(function() hum:EquipTool(tool) end)
    task.wait(0.15)
    return char:FindFirstChildOfClass("Tool") == tool
end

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
    if noclipCon then noclipCon:Disconnect() noclipCon = nil end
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
-- SETUP RÁPIDO
-- ==========================================
local function setupPhase()
    if isSetupRunning then return false end
    isSetupRunning = true
    print("[Kaitun] Setup rápido: iniciando")

    local char, root, hum = getChar()
    if not char or not root or not hum then isSetupRunning = false return false end

    if hasEnergyElement() then
        print("[Kaitun] Elemento ya en inventario, equipando...")
        local ok = equipEnergy()
        isSetupRunning = false
        return ok
    end

    print("[Kaitun] TP a placa de energía...")
    hum.PlatformStand = false
    hum.Sit = false
    root.Anchored = false

    local data = ElementData[Config.SelectedElement] or ElementData["energy"]
    local PLATE_POS = Vector3.new(data.X, data.Y + 10, data.Z)

    char:PivotTo(CFrame.new(PLATE_POS))
    task.wait(0.5)

    print("[Kaitun] Activando teleporter...")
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
                task.wait(0.1)
                firetouchinterest(root, closestTele, 1)
            end)
        end
    end

    print("[Kaitun] Esperando animación (3.5s)...")
    task.wait(3.5)

    print("[Kaitun] Esperando elemento energía...")
    local equipped = false
    for i = 1, 20 do
        if not Config.FarmEnabled then isSetupRunning = false return false end
        if hasEnergyElement() then
            equipped = equipEnergy()
            if equipped then
                print("[Kaitun] ¡Elemento equipado en iteración "..i.."!")
                break
            end
        end
        task.wait(0.3)
    end

    if equipped then task.wait(1.5) end
    isSetupRunning = false
    return equipped
end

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
                local hasTool = false
                if plr.Character:FindFirstChildOfClass("Tool") then
                    hasTool = true
                elseif plr:FindFirstChild("Backpack") then
                    for _, item in ipairs(plr.Backpack:GetChildren()) do
                        if item:IsA("Tool") then hasTool = true break end
                    end
                end
                if hasTool then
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
    end
    return closest, closestRoot, closestHum
end

local DIAMOND_NAMES = {"diamond", "big diamond", "mini diamond", "gem"}
local SOUL_NAMES = {"soul", "alma"}

local function isDiamondObj(obj)
    if not obj or not obj.Parent then return false end
    if not (obj:IsA("BasePart") or obj:IsA("MeshPart")) then return false end
    if obj.Parent:FindFirstChildOfClass("Humanoid") then return false end
    local name = string.lower(obj.Name)
    if name:find("anticheat") or name:find("honeypot") or name:find("trap") then return false end
    for _, dName in ipairs(DIAMOND_NAMES) do
        if name:find(dName) then return true end
    end
end

local function isSoulPrompt(obj)
    if not obj or not obj:IsA("ProximityPrompt") then return false end
    if not obj.Enabled then return false end
    local name = string.lower(obj.Name .. " " .. tostring(obj.ObjectText) .. " " .. tostring(obj.ActionText))
    for _, sName in ipairs(SOUL_NAMES) do
        if name:find(sName) then return true end
    end
end

local function findSoulPrompt()
    local _, root, _ = getChar()
    if not root then return nil, nil end
    local myPos = root.Position
    local closest, closestPos = nil, nil
    local shortest = Config.SoulRadius

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isSoulPrompt(obj) then
            local parent = obj.Parent
            local pos
            if parent:IsA("BasePart") then pos = parent.Position
            elseif parent:IsA("Model") and parent.PrimaryPart then pos = parent.PrimaryPart.Position
            end
            if pos then
                local dist = (pos - myPos).Magnitude
                if dist < shortest then
                    shortest = dist
                    closest = obj
                    closestPos = pos
                end
            end
        end
    end
    return closest, closestPos
end

local function collectDrops()
    local _, root, _ = getChar()
    if not root then return end
    local myPos = root.Position
    local radius = Config.CollectRadius
    local collectedThisTick = 0

    for _, obj in ipairs(Workspace:GetDescendants()) do
        if isDiamondObj(obj) then
            if (obj.Position - myPos).Magnitude <= radius then
                pcall(function()
                    firetouchinterest(root, obj, 0)
                    task.wait(0.005)
                    firetouchinterest(root, obj, 1)
                end)
                collectedThisTick = collectedThisTick + 1
            end
        end
    end

    if collectedThisTick > 0 then collected = collected + collectedThisTick end
end

local function ensureBodyPos(root)
    if bodyPos and bodyPos.Parent == root then return bodyPos end
    if bodyPos then bodyPos:Destroy() end
    local bp = Instance.new("BodyPosition")
    bp.Name = "KaitenBP"
    bp.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    bp.P = 100000
    bp.D = 3000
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

local function tryAutoSpinSouls()
    for _, obj in ipairs(game:GetDescendants()) do
        if (obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction")) and obj.Name == "RequestSpin" then
            pcall(function()
                if obj:IsA("RemoteEvent") then obj:FireServer()
                else obj:InvokeServer() end
            end)
            return
        end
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

local function stopSpinLoop() spinLoopRunning = false end

local function startFarm()
    if Config.FarmEnabled then return end
    Config.FarmEnabled = true
    print("[Kaitun] Farm activado")

    if AttackAllC then
        AttackAllC.Size = Config.AttackDistance
        AttackAllC.Enabled = true
    end
    if HitboxExpanderC and Config.UseHitboxExpander then
        HitboxExpanderC.Size = Config.HitboxSize
        HitboxExpanderC.Enabled = true
    end

    enableNoclip()
    if Config.AutoSpinSouls then startSpinLoop() end

    task.spawn(function()
        local ok = setupPhase()
        if not ok then
            Window:Notify({Title = "Setup falló", Content = "No se pudo obtener el elemento energía.", Type = "error", Duration = 6})
            Config.FarmEnabled = false
            return
        end

        print("[Kaitun] Setup completado, iniciando farm loop rápido...")

        local collectCounter = 0

        while Config.FarmEnabled do
            task.wait(0.05)
            local char, root, hum = getChar()
            if not char or not root or not hum then
                task.wait(0.3)
            else
                if not char:FindFirstChildOfClass("Tool") then equipEnergy() end

                local soulPrompt, soulPos = findSoulPrompt()
                if soulPrompt and soulPos then
                    hum.PlatformStand = true
                    local bp = ensureBodyPos(root)
                    bp.Position = bp.Position:Lerp(soulPos + Vector3.new(0, 3, 0), Config.LerpSoul)
                    if (soulPos - root.Position).Magnitude < 12 then
                        pcall(function() fireproximityprompt(soulPrompt) end)
                    end
                else
                    local target, targetRoot, targetHum = getClosestPlayer()
                    if target and targetRoot and targetHum then
                        currentTarget = target
                        hum.PlatformStand = true
                        local bp = ensureBodyPos(root)
                        local desired = targetRoot.Position + Vector3.new(0, Config.FollowDistance, 0)
                        bp.Position = bp.Position:Lerp(desired, Config.LerpEnemy)
                    else
                        currentTarget = nil
                        if bodyPos then bodyPos.Position = root.Position end
                    end
                end

                -- Recolectar cada 6 iteraciones (~0.3s) para no laggear
                collectCounter = collectCounter + 1
                if collectCounter >= 6 then
                    collectCounter = 0
                    pcall(collectDrops)
                end
            end
        end
    end)
end

local function stopFarm()
    Config.FarmEnabled = false
    if AttackAllC then AttackAllC.Enabled = false end
    if HitboxExpanderC then HitboxExpanderC.Enabled = false end
    stopSpinLoop()
    stopMove()
    disableNoclip()
end

LocalPlayer.CharacterAdded:Connect(function(char)
    bodyPos = nil
    if Config.FarmEnabled and Config.AutoRespawn then
        task.wait(1.5)
        if Config.FarmEnabled then
            print("[Kaitun] Respawn detectado, re-haciendo setup...")
            task.spawn(function()
                local ok = setupPhase()
                if not ok then
                    Window:Notify({Title = "Respawn Setup falló", Content = "No se pudo re-obtener el elemento.", Type = "warning", Duration = 4})
                end
            end)
        end
    end
end)

LocalPlayer.CharacterRemoving:Connect(function() stopMove() end)

TabDiamonds:AddSection("KAITEN - FARM DIAMANTES/SOULS")
TabDiamonds:AddInfo("Automatización completa overnight. Requiere elemento Energía. Usa AttackAll + HitboxExpander del Hub. Si mueres, re-hace setup.", "info")

TabDiamonds:AddToggle("Activar Kaitun", false, function(state)
    if state then startFarm() else stopFarm() end
end)

TabDiamonds:AddButton("VERIFICAR ELEMENTO ENERGÍA", function()
    if hasEnergyElement() then
        Window:Notify({Title = "Energía", Content = "Elemento detectado.", Type = "success", Duration = 3})
    else
        Window:Notify({Title = "Energía", Content = "No tienes el elemento Energía.", Type = "error", Duration = 4})
    end
end)

TabDiamonds:AddButton("SETUP MANUAL (TP a placa)", function()
    task.spawn(function()
        local ok = setupPhase()
        Window:Notify({Title = "Setup", Content = ok and "Éxito" or "Falló", Type = ok and "success" or "error", Duration = 3})
    end)
end)

TabDiamonds:AddSection("AJUSTES DE VELOCIDAD")
TabDiamonds:AddSlider("Distancia AttackAll", 10, 50, 20, function(val)
    Config.AttackDistance = val
    if AttackAllC then AttackAllC.Size = val end
end, 1)
TabDiamonds:AddSlider("Intervalo de ataque (s)", 0.05, 0.5, 0.15, function(val) Config.AttackInterval = val end, 0.05)
TabDiamonds:AddSlider("Hitbox Size", 10, 100, 35, function(val)
    Config.HitboxSize = val
    if HitboxExpanderC then HitboxExpanderC.Size = val end
end, 1)
TabDiamonds:AddSlider("Distancia al enemigo", 5, 30, 10, function(val) Config.FollowDistance = val end, 1)
TabDiamonds:AddSlider("Velocidad hacia enemigo (Lerp)", 0.1, 1.0, 0.5, function(val) Config.LerpEnemy = val end, 0.05)
TabDiamonds:AddSlider("Velocidad hacia soul (Lerp)", 0.1, 1.0, 0.6, function(val) Config.LerpSoul = val end, 0.05)
TabDiamonds:AddSlider("Radio de recolección", 100, 3000, 1500, function(val) Config.CollectRadius = val end, 100)
TabDiamonds:AddSlider("Radio de búsqueda souls", 100, 5000, 3000, function(val) Config.SoulRadius = val end, 100)
TabDiamonds:AddToggle("Noclip", true, function(state) Config.UseNoclip = state end)
TabDiamonds:AddToggle("Auto-respawn", true, function(state) Config.AutoRespawn = state end)
TabDiamonds:AddToggle("Hitbox Expander", true, function(state)
    Config.UseHitboxExpander = state
    if HitboxExpanderC then HitboxExpanderC.Enabled = state and Config.FarmEnabled end
end)
TabDiamonds:AddToggle("Auto Spin Souls", false, function(state)
    Config.AutoSpinSouls = state
    if state and Config.FarmEnabled then startSpinLoop() else stopSpinLoop() end
end)

TabDiamonds:AddSection("ESTADÍSTICAS")
local statsLabel
pcall(function()
    statsLabel = TabDiamonds:AddLabel("Recolectado: 0")
end)

task.spawn(function()
    while task.wait(1) do
        if statsLabel and statsLabel.Set then
            pcall(function() statsLabel:Set("Recolectado: " .. collected) end)
        end
    end
end)

TabDuels:AddSection("DUELS VICTORY")
TabDuels:AddInfo("Próximamente en la siguiente iteración.", "info")

print("[DeepBlueScripts] Kaiten Farmer (Diamonds/Souls) - Fast Mode cargado.")
