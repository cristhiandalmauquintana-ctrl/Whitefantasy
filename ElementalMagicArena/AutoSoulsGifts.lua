local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.__BF_AUTOSOULS_CLEANUP then pcall(env.__BF_AUTOSOULS_CLEANUP) end
local Config = { Enabled = true, Radius = 1500, Rate = 0.35 }
env.BF_AUTOSOULS_CONFIG = Config
local soulW = {"soul","alma"}
local giftW = {"gift","regalo","present","santa","snowglobe","reward","prize"}
local snowW = {"snowflake","snow","copo","flake","nieve"}
local diamW = {"diamond","gem","diamante"}
local blkW = {"shop","robux","gacha","spin","buy","purchase","premium","anticheat","honeypot","trap"}
local function hasAny(t, l)
    for _, w in ipairs(l) do if t:find(w) then return true end end
    return false
end
local function getPos(o)
    local p = o.Parent
    if not p then return nil end
    if p:IsA("BasePart") then return p.Position end
    if p:IsA("Model") then
        local m = p.PrimaryPart or p:FindFirstChildWhichIsA("BasePart")
        return m and m.Position or nil
    end
    return nil
end
local function isPrompt(o, k)
    if not o or not o:IsA("ProximityPrompt") or not o.Enabled then return false end
    local t = string.lower(o.Name .. " " .. tostring(o.ObjectText) .. " " .. tostring(o.ActionText))
    if hasAny(t, blkW) then return false end
    if k == "soul" then return hasAny(t, soulW) end
    if k == "gift" then
        if hasAny(t, giftW) then return true end
        if o.HoldDuration and o.HoldDuration > 0 and not hasAny(t, soulW) then return true end
    end
    return false
end
local function isDrop(o, l)
    if not o or not o.Parent then return false end
    if not (o:IsA("BasePart") or o:IsA("MeshPart")) then return false end
    if o.Parent:FindFirstChildOfClass("Humanoid") then return false end
    local t = string.lower(o.Name)
    if hasAny(t, blkW) then return false end
    return hasAny(t, l)
end
local lt = {}
local CD = 2.5
local function tryC(obj, k)
    local now = os.clock()
    if lt[obj] and now - lt[obj] < CD then return end
    lt[obj] = now
    local add = env.BF_STATSBAR_ADD
    if k == "soul" or k == "gift" then
        pcall(function()
            if obj.MaxActivationDistance and obj.MaxActivationDistance < 1000 then
                obj.MaxActivationDistance = 1000
            end
            fireproximityprompt(obj)
        end)
        if k == "soul" and add then add("Souls", 1) end
    else
        local c = LP.Character
        local r = c and c:FindFirstChild("HumanoidRootPart")
        if r then
            pcall(function()
                firetouchinterest(r, obj, 0)
                task.wait(0.005)
                firetouchinterest(r, obj, 1)
            end)
            if add then add(k == "snow" and "Snowflakes" or "Diamonds", 1) end
        end
    end
end
local running = true
task.spawn(function()
    while running do
        task.wait(Config.Rate)
        if Config.Enabled then
            local c = LP.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            if r then
                local mp = r.Position
                if #lt > 200 then
                    local n = os.clock()
                    for k, v in pairs(lt) do
                        if n - v > 30 or not k.Parent then lt[k] = nil end
                    end
                end
                for _, o in ipairs(Workspace:GetDescendants()) do
                    if isPrompt(o, "soul") then
                        local p = getPos(o)
                        if p and (p - mp).Magnitude <= Config.Radius then tryC(o, "soul") end
                    elseif isPrompt(o, "gift") then
                        local p = getPos(o)
                        if p and (p - mp).Magnitude <= Config.Radius then tryC(o, "gift") end
                    elseif isDrop(o, snowW) then
                        if (o.Position - mp).Magnitude <= Config.Radius then tryC(o, "snow") end
                    elseif isDrop(o, diamW) then
                        if (o.Position - mp).Magnitude <= Config.Radius then tryC(o, "diamond") end
                    end
                end
            end
        end
    end
end)
env.__BF_AUTOSOULS_CLEANUP = function()
    running = false
    Config.Enabled = false
    env.BF_AUTOSOULS_CONFIG = nil
    env.__BF_AUTOSOULS_CLEANUP = nil
end
