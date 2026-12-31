local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LP = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
if env.__BF_AUTOSOULS_CLEANUP then pcall(env.__BF_AUTOSOULS_CLEANUP) end
local Config = { Enabled = true, Radius = 1500, Rate = 0.35 }
env.BF_AUTOSOULS_CONFIG = Config
local soulW = {"soul","alma"}
local giftW = {"gift","regalo","present","santa","snowglobe","reward","prize"}
local snowW = {"snowflake","copo"}
local diamW = {"diamond","diamante"}
local blkW = {"shop","robux","gacha","spin","buy","purchase","premium","anticheat","honeypot","trap"}
local MAX_PER_SEC = 15
local addCounts = { Diamonds = {}, Souls = {}, Snowflakes = {} }
local function addOnce(field)
    local now = os.clock()
    local l = addCounts[field]
    if not l then return end
    while #l > 0 and now - l[1] > 1.0 do
        table.remove(l, 1)
    end
    if #l >= MAX_PER_SEC then return end
    table.insert(l, now)
    local add = env.BF_STATSBAR_ADD
    if add then add(field, 1) end
end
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
local function dropKey(o)
    local curr = o
    for _ = 1, 3 do
        if curr:IsA("Model") then
            local n = string.lower(curr.Name)
            if hasAny(n, diamW) or hasAny(n, snowW) then return curr end
        end
        curr = curr.Parent
        if not curr or curr == Workspace then break end
    end
    return o
end
local pendingDrops = {}
local pendingPrompts = {}
local running = true
task.spawn(function()
    while running do
        task.wait(Config.Rate)
        if Config.Enabled then
            local c = LP.Character
            local r = c and c:FindFirstChild("HumanoidRootPart")
            if r then
                local mp = r.Position
                local presentDrops = {}
                local touchPart = {}
                local presentPrompts = {}
                for _, o in ipairs(Workspace:GetDescendants()) do
                    if isPrompt(o, "soul") then
                        local p = getPos(o)
                        if p and (p - mp).Magnitude <= Config.Radius then
                            presentPrompts[o] = true
                            if not pendingPrompts[o] then
                                pendingPrompts[o] = { kind = "soul", lastTry = 0 }
                            end
                        end
                    elseif isPrompt(o, "gift") then
                        local p = getPos(o)
                        if p and (p - mp).Magnitude <= Config.Radius then
                            presentPrompts[o] = true
                            if not pendingPrompts[o] then
                                pendingPrompts[o] = { kind = "gift", lastTry = 0 }
                            end
                        end
                    elseif isDrop(o, snowW) or isDrop(o, diamW) then
                        if (o.Position - mp).Magnitude <= Config.Radius then
                            local key = dropKey(o)
                            local kind = isDrop(o, snowW) and "snow" or "diamond"
                            presentDrops[key] = true
                            if not touchPart[key] then touchPart[key] = o end
                            if not pendingDrops[key] then
                                pendingDrops[key] = { kind = kind, lastTry = 0 }
                            end
                        end
                    end
                end
                for key, info in pairs(pendingDrops) do
                    if not key.Parent then
                        addOnce(info.kind == "snow" and "Snowflakes" or "Diamonds")
                        pendingDrops[key] = nil
                    elseif presentDrops[key] then
                        if os.clock() - info.lastTry > 0.5 then
                            info.lastTry = os.clock()
                            local tp = touchPart[key] or (key:IsA("BasePart") and key) or key:FindFirstChildWhichIsA("BasePart")
                            if tp then
                                pcall(function()
                                    firetouchinterest(r, tp, 0)
                                    task.wait(0.005)
                                    firetouchinterest(r, tp, 1)
                                end)
                            end
                        end
                    else
                        pendingDrops[key] = nil
                    end
                end
                for p, info in pairs(pendingPrompts) do
                    if not p.Parent or not p.Enabled then
                        addOnce(info.kind == "soul" and "Souls" or "Snowflakes")
                        pendingPrompts[p] = nil
                    elseif presentPrompts[p] then
                        if os.clock() - info.lastTry > 0.5 then
                            info.lastTry = os.clock()
                            pcall(function()
                                if p.MaxActivationDistance and p.MaxActivationDistance < 1000 then
                                    p.MaxActivationDistance = 1000
                                end
                                fireproximityprompt(p)
                            end)
                        end
                    else
                        pendingPrompts[p] = nil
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
