local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.__BF_SURVIVALFARM_CLEANUP then pcall(env.__BF_SURVIVALFARM_CLEANUP) end
local Config = { Enabled = false, FollowDistance = 10, MaxTargetDistance = 3000, Lerp = 0.35, CheckInterval = 0.15 }
env.BF_SURVIVALFARM_CONFIG = Config
local bp = nil
local sa = nil
local sh = nil
local function getChar()
    local c = LP.Character
    if not c then return nil end
    local r = c:FindFirstChild("HumanoidRootPart")
    local h = c:FindFirstChildOfClass("Humanoid")
    if r and h and h.Health > 0 then return c, r, h end
end
local function isNpc(m)
    if not m or not m:IsA("Model") then return false end
    if Players:GetPlayerFromCharacter(m) then return false end
    local h = m:FindFirstChildOfClass("Humanoid")
    return h and h.Health > 0
end
local function getRootOf(m)
    return m:FindFirstChild("HumanoidRootPart") or m:FindFirstChild("Torso") or m:FindFirstChild("UpperTorso") or m:FindFirstChild("Head")
end
local function closestNpc()
    local _, myR, _ = getChar()
    if not myR then return nil, nil end
    local best, bestR, bestD = nil, nil, Config.MaxTargetDistance
    local mp = myR.Position
    local folders = {Workspace:FindFirstChild("Enemies"),Workspace:FindFirstChild("Mobs"),Workspace:FindFirstChild("NPCs"),Workspace:FindFirstChild("Monsters"),Workspace:FindFirstChild("Waves")}
    local function sc(f)
        if not f then return end
        for _, o in ipairs(f:GetChildren()) do
            if isNpc(o) then
                local r = getRootOf(o)
                if r then
                    local d = (r.Position - mp).Magnitude
                    if d < bestD then best, bestR, bestD = o, r, d end
                end
            end
        end
    end
    for _, f in ipairs(folders) do sc(f) end
    return best, bestR
end
local function hasW()
    local c = LP.Character
    if not c then return false end
    local t = c:FindFirstChildOfClass("Tool")
    return t and (t:FindFirstChild("Handle") or t:FindFirstChildWhichIsA("BasePart"))
end
local function equip()
    local c = LP.Character
    if not c then return false end
    local h = c:FindFirstChildOfClass("Humanoid")
    if not h then return false end
    if hasW() then return true end
    local b = LP:FindFirstChild("Backpack")
    if not b then return false end
    for _, it in ipairs(b:GetChildren()) do
        if it:IsA("Tool") and (it:FindFirstChild("Handle") or it:FindFirstChildWhichIsA("BasePart")) then
            pcall(function() h:EquipTool(it) end)
            task.wait(0.3)
            if not hasW() then pcall(function() it.Parent = c end) end
            task.wait(0.2)
            if hasW() then return true end
        end
    end
    return false
end
local function ensureBP(r)
    if bp and bp.Parent == r then return bp end
    if bp then bp:Destroy() end
    local b = Instance.new("BodyPosition")
    b.MaxForce = Vector3.new(math.huge, math.huge, math.huge)
    b.P = 50000
    b.D = 2000
    b.Position = r.Position
    b.Parent = r
    bp = b
    return b
end
local function stopMove()
    if bp then bp:Destroy() bp = nil end
    local _, _, h = getChar()
    if h then h.PlatformStand = false end
end
local function saveSwitch()
    if env.BF_ATTACKALL_CONFIG then
        sa = { Enabled = env.BF_ATTACKALL_CONFIG.Enabled, TargetMode = env.BF_ATTACKALL_CONFIG.TargetMode }
        env.BF_ATTACKALL_CONFIG.Enabled = true
        env.BF_ATTACKALL_CONFIG.TargetMode = "npcs"
    end
    if env.BF_HITBOX_CONFIG then
        sh = { Enabled = env.BF_HITBOX_CONFIG.Enabled, TargetMode = env.BF_HITBOX_CONFIG.TargetMode }
        env.BF_HITBOX_CONFIG.Enabled = true
        env.BF_HITBOX_CONFIG.TargetMode = "npcs"
    end
end
local function restoreMode()
    if env.BF_ATTACKALL_CONFIG and sa then
        env.BF_ATTACKALL_CONFIG.Enabled = sa.Enabled
        env.BF_ATTACKALL_CONFIG.TargetMode = sa.TargetMode
    end
    if env.BF_HITBOX_CONFIG and sh then
        env.BF_HITBOX_CONFIG.Enabled = sh.Enabled
        env.BF_HITBOX_CONFIG.TargetMode = sh.TargetMode
    end
    sa = nil
    sh = nil
end
task.spawn(function()
    local last = false
    while true do
        task.wait(Config.CheckInterval)
        if Config.Enabled and not last then
            last = true
            saveSwitch()
            equip()
        elseif not Config.Enabled and last then
            last = false
            restoreMode()
            stopMove()
        end
        if Config.Enabled then
            if env.BF_ATTACKALL_CONFIG then
                if not env.BF_ATTACKALL_CONFIG.Enabled then env.BF_ATTACKALL_CONFIG.Enabled = true end
                if env.BF_ATTACKALL_CONFIG.TargetMode ~= "npcs" then env.BF_ATTACKALL_CONFIG.TargetMode = "npcs" end
            end
            if env.BF_HITBOX_CONFIG then
                if not env.BF_HITBOX_CONFIG.Enabled then env.BF_HITBOX_CONFIG.Enabled = true end
                if env.BF_HITBOX_CONFIG.TargetMode ~= "npcs" then env.BF_HITBOX_CONFIG.TargetMode = "npcs" end
            end
            local _, r, h = getChar()
            if r and h then
                if not hasW() then equip() end
                local npc, npcR = closestNpc()
                if npc and npcR then
                    h.PlatformStand = true
                    local b = ensureBP(r)
                    b.Position = b.Position:Lerp(npcR.Position + Vector3.new(0, Config.FollowDistance, 0), Config.Lerp)
                else
                    if bp then bp.Position = r.Position end
                end
            end
        end
    end
end)
LP.CharacterAdded:Connect(function() bp = nil end)
LP.CharacterRemoving:Connect(function() stopMove() end)
env.__BF_SURVIVALFARM_CLEANUP = function()
    Config.Enabled = false
    restoreMode()
    stopMove()
    env.BF_SURVIVALFARM_CONFIG = nil
    env.__BF_SURVIVALFARM_CLEANUP = nil
end
