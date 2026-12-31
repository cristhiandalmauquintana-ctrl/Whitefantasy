local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local PhysicsService = game:GetService("PhysicsService")
local MarketplaceService = game:GetService("MarketplaceService")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.__BF_ATTACKALL_CLEANUP then pcall(env.__BF_ATTACKALL_CLEANUP) end
local Config = { Enabled = false, Size = 20, TargetMode = "players" }
env.BF_ATTACKALL_CONFIG = Config
local SG = "FroggySword"
local PG = "FroggyPlayers"
local NG = "FroggyNpcs"
local orig = {}
local hp = {}
pcall(function()
    PhysicsService:RegisterCollisionGroup(SG)
    PhysicsService:RegisterCollisionGroup(PG)
    PhysicsService:RegisterCollisionGroup(NG)
    PhysicsService:CollisionGroupSetCollidable(SG, "Default", false)
    PhysicsService:CollisionGroupSetCollidable(SG, PG, true)
    PhysicsService:CollisionGroupSetCollidable(SG, NG, false)
end)
if hookfunction then
    pcall(function()
        hookfunction(MarketplaceService.PromptProductPurchase, function() return end)
        hookfunction(MarketplaceService.PromptGamePassPurchase, function() return end)
    end)
end
local function getH(t)
    if not t or not t:IsA("Tool") then return nil end
    return t:FindFirstChild("Handle") or t:FindFirstChildWhichIsA("BasePart")
end
local function applyG()
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LP and p.Character then
            for _, pt in ipairs(p.Character:GetDescendants()) do
                if pt:IsA("BasePart") then
                    pcall(function() PhysicsService:SetPartCollisionGroup(pt, PG) end)
                end
            end
        end
    end
    local fs = {Workspace:FindFirstChild("Enemies"),Workspace:FindFirstChild("Mobs"),Workspace:FindFirstChild("NPCs"),Workspace:FindFirstChild("Monsters"),Workspace:FindFirstChild("Waves")}
    local seen = {}
    for _, f in ipairs(fs) do
        if f and not seen[f] then
            seen[f] = true
            for _, o in ipairs(f:GetChildren()) do
                if o:IsA("Model") and not Players:GetPlayerFromCharacter(o) then
                    local h = o:FindFirstChildOfClass("Humanoid")
                    if h and h.Health > 0 then
                        for _, pt in ipairs(o:GetDescendants()) do
                            if pt:IsA("BasePart") then
                                pcall(function() PhysicsService:SetPartCollisionGroup(pt, NG) end)
                            end
                        end
                    end
                end
            end
        end
    end
end
local function applyM()
    local m = Config.TargetMode
    pcall(function()
        PhysicsService:CollisionGroupSetCollidable(SG, PG, m == "players" or m == "both")
        PhysicsService:CollisionGroupSetCollidable(SG, NG, m == "npcs" or m == "both")
    end)
end
local function expand(t)
    local h = getH(t)
    if not h then return end
    if not orig[h] then
        orig[h] = { Size = h.Size, Transparency = h.Transparency, CanCollide = h.CanCollide, Massless = h.Massless, CanTouch = h.CanTouch, CanQuery = h.CanQuery, CollisionGroup = h.CollisionGroup }
    end
    h.Size = Vector3.new(Config.Size, Config.Size, Config.Size)
    h.Transparency = 1
    h.CanCollide = false
    h.Massless = true
    h.CanTouch = true
    h.CanQuery = false
    pcall(function() PhysicsService:SetPartCollisionGroup(h, SG) end)
end
local function restore(t)
    local h = getH(t)
    if not h or not orig[h] then return end
    local d = orig[h]
    h.Size = d.Size
    h.Transparency = d.Transparency
    h.CanCollide = d.CanCollide
    h.Massless = d.Massless
    h.CanTouch = d.CanTouch
    h.CanQuery = d.CanQuery
    pcall(function() PhysicsService:SetPartCollisionGroup(h, d.CollisionGroup) end)
    orig[h] = nil
end
LP.CharacterAdded:Connect(function() orig = {} end)
task.spawn(function()
    while task.wait(0.1) do
        if Config.Enabled then
            local c = LP.Character
            local h = c and c:FindFirstChildOfClass("Humanoid")
            if h then
                if h.PlatformStand then h.PlatformStand = false end
                if h.WalkSpeed < 16 then h.WalkSpeed = 16 end
                if h.JumpPower < 50 then h.JumpPower = 50 end
                if h.Sit then h.Sit = false end
            end
        end
    end
end)
task.spawn(function()
    while task.wait(0.1) do
        if Config.Enabled then
            applyG()
            applyM()
            local c = LP.Character
            local t = c and c:FindFirstChildOfClass("Tool")
            if t then
                expand(t)
                task.wait(0.25)
                restore(t)
                task.wait(0.25)
            end
        end
    end
end)
task.spawn(function()
    while task.wait(1) do
        if Config.Enabled then
            for _, o in ipairs(Workspace:GetDescendants()) do
                if o:IsA("Model") or o:IsA("BasePart") then
                    local n = string.lower(o.Name)
                    if n:find("anticheat") or n:find("anti-cheat") or n:find("ac_npc") or n:find("honeypot") or n:find("trap") then
                        if o:IsA("BasePart") then
                            if not hp[o] then hp[o] = { CanTouch = o.CanTouch, CanQuery = o.CanQuery }; o.CanTouch = false; o.CanQuery = false end
                        else
                            for _, pt in ipairs(o:GetDescendants()) do
                                if pt:IsA("BasePart") and not hp[pt] then hp[pt] = { CanTouch = pt.CanTouch, CanQuery = pt.CanQuery }; pt.CanTouch = false; pt.CanQuery = false end
                            end
                        end
                    end
                end
            end
        end
    end
end)
env.__BF_ATTACKALL_CLEANUP = function()
    Config.Enabled = false
    local c = LP.Character
    local t = c and c:FindFirstChildOfClass("Tool")
    if t then restore(t) end
    for p, d in pairs(hp) do if p and p.Parent then p.CanTouch = d.CanTouch; p.CanQuery = d.CanQuery end end
    hp = {}
    env.BF_ATTACKALL_CONFIG = nil
    env.__BF_ATTACKALL_CLEANUP = nil
end
