--// DeepBlueScripts - Pixel Arena / Head Expander
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.__BF_HEADEXP_CLEANUP then pcall(env.__BF_HEADEXP_CLEANUP) end

local Config = {
    Enabled = false,
    Size = 30
}
env.BF_HEADEXP_CONFIG = Config

local expanded = {}

local function getTargets()
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= LocalPlayer and p.Character then
            local hum = p.Character:FindFirstChildOfClass("Humanoid")
            if hum and hum.Health > 0 then table.insert(list, p.Character) end
        end
    end
    local bots = Workspace:FindFirstChild("BotCharacters")
    if bots then
        for _, m in ipairs(bots:GetChildren()) do
            if m:IsA("Model") then
                local hum = m:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then table.insert(list, m) end
            end
        end
    end
    return list
end

local function expand(model)
    if expanded[model] then return end
    local head = model:FindFirstChild("Head")
    if not head or not head:IsA("BasePart") then return end
    expanded[model] = {
        part = head,
        size = head.Size,
        massless = head.Massless,
        cancollide = head.CanCollide
    }
    pcall(function()
        head.Size = Vector3.new(Config.Size, Config.Size, Config.Size)
        head.Massless = true
        head.CanCollide = false
    end)
end

local function restore(model)
    local e = expanded[model]
    if not e then return end
    local p = e.part
    if p and p.Parent then
        pcall(function()
            p.Size = e.size
            p.Massless = e.massless
            p.CanCollide = e.cancollide
        end)
    end
    expanded[model] = nil
end

local function restoreAll()
    for model in pairs(expanded) do restore(model) end
end

local function update()
    if not Config.Enabled then
        restoreAll()
        return
    end

    -- Limpiar entries de personajes destruidos
    for model, e in pairs(expanded) do
        if not model or not model.Parent or not e.part or not e.part.Parent then
            expanded[model] = nil
        end
    end

    local targets = getTargets()
    local active = {}
    for _, model in ipairs(targets) do
        active[model] = true
        if not expanded[model] then expand(model) end
    end
    for model in pairs(expanded) do
        if not active[model] then restore(model) end
    end
end

task.spawn(function()
    while task.wait(0.3) do
        if Config.Enabled then pcall(update) end
    end
end)

env.__BF_HEADEXP_CLEANUP = function()
    Config.Enabled = false
    restoreAll()
    env.BF_HEADEXP_CONFIG = nil
    env.__BF_HEADEXP_CLEANUP = nil
end
