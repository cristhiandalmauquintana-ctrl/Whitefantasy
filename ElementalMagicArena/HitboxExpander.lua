local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.__BF_HITBOX_CLEANUP then pcall(env.__BF_HITBOX_CLEANUP) end
local Config = { Enabled = false, Size = 35, IgnoreFriends = true, TargetMode = "players", Version = "v5.2" }
env.BF_HITBOX_CONFIG = Config
local ex = {}
local conns = {}
local function isF(p)
    local ok, r = pcall(function() return LP:IsFriendsWith(p.UserId) end)
    return ok and r
end
local function exP(pt)
    if not pt or ex[pt] then return end
    ex[pt] = { Size = pt.Size, CanCollide = pt.CanCollide, Massless = pt.Massless }
    pcall(function()
        pt.Size = Vector3.new(Config.Size, Config.Size, Config.Size)
        pt.CanCollide = false
        pt.Massless = true
    end)
end
local function rP(pt)
    if not pt or not ex[pt] then return end
    local d = ex[pt]
    pcall(function()
        if pt and pt.Parent then pt.Size = d.Size; pt.CanCollide = d.CanCollide; pt.Massless = d.Massless end
    end)
    ex[pt] = nil
end
local function pC(c)
    if not c then return end
    for _, pt in ipairs(c:GetDescendants()) do if pt:IsA("BasePart") then exP(pt) end end
end
local function rC(c)
    if not c then return end
    for _, pt in ipairs(c:GetDescendants()) do if pt:IsA("BasePart") then rP(pt) end end
end
local function rAll()
    for pt, _ in pairs(ex) do rP(pt) end
end
local function pN(npc)
    if not npc or not npc:IsA("Model") then return end
    if Players:GetPlayerFromCharacter(npc) then return end
    local h = npc:FindFirstChildOfClass("Humanoid")
    if h and h.Health > 0 then pC(npc) else rC(npc) end
end
table.insert(conns, RunService.Heartbeat:Connect(function()
    for pt, _ in pairs(ex) do if not pt or not pt.Parent then rP(pt) end end
    if not Config.Enabled then
        if next(ex) ~= nil then rAll() end
        return
    end
    local m = Config.TargetMode
    local useP = (m == "players" or m == "both")
    local useN = (m == "npcs" or m == "both")
    if useP then
        for _, plr in ipairs(Players:GetPlayers()) do
            if plr ~= LP and plr.Character then
                local h = plr.Character:FindFirstChildOfClass("Humanoid")
                if h and h.Health > 0 then
                    if not (Config.IgnoreFriends and isF(plr)) then pC(plr.Character) else rC(plr.Character) end
                else
                    rC(plr.Character)
                end
            end
        end
    end
    if useN then
        local fs = {Workspace:FindFirstChild("Enemies"),Workspace:FindFirstChild("Mobs"),Workspace:FindFirstChild("NPCs"),Workspace:FindFirstChild("Monsters"),Workspace:FindFirstChild("Waves")}
        for _, f in ipairs(fs) do
            if f then for _, o in ipairs(f:GetChildren()) do pN(o) end end
        end
    end
end))
table.insert(conns, LP.CharacterRemoving:Connect(function() rAll() end))
env.__BF_HITBOX_CLEANUP = function()
    Config.Enabled = false
    rAll()
    for _, c in ipairs(conns) do c:Disconnect() end
    env.BF_HITBOX_CONFIG = nil
    env.__BF_HITBOX_CLEANUP = nil
end
