--// DeepBlueScripts - Pixel Arena / ESP (Highlight AlwaysOnTop = atraviesa paredes)
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local CoreGui = game:GetService("CoreGui")
local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.__BF_ESP_CLEANUP then pcall(env.__BF_ESP_CLEANUP) end

local Config = {
    Enabled = false,
    Players = true,
    Bots = true,
    PlayerColor = Color3.fromRGB(255, 60, 60),
    BotColor = Color3.fromRGB(255, 180, 50)
}
env.BF_ESP_CONFIG = Config

local highlights = {}
local folder = nil

local function ensureFolder()
    if folder and folder.Parent then return folder end
    folder = Instance.new("Folder")
    folder.Name = "DeepBlue_ESP"
    folder.Parent = (gethui and gethui()) or CoreGui
    return folder
end

local function getTargets()
    local list = {}
    if Config.Players then
        for _, p in ipairs(Players:GetPlayers()) do
            if p ~= LocalPlayer and p.Character then
                local hum = p.Character:FindFirstChildOfClass("Humanoid")
                if hum and hum.Health > 0 then table.insert(list, p.Character) end
            end
        end
    end
    if Config.Bots then
        local bots = Workspace:FindFirstChild("BotCharacters")
        if bots then
            for _, m in ipairs(bots:GetChildren()) do
                if m:IsA("Model") then
                    local hum = m:FindFirstChildOfClass("Humanoid")
                    if hum and hum.Health > 0 then table.insert(list, m) end
                end
            end
        end
    end
    return list
end

local function update()
    if not Config.Enabled then
        for _, hl in pairs(highlights) do hl:Destroy() end
        highlights = {}
        return
    end

    local f = ensureFolder()
    local targets = getTargets()
    local active = {}

    for _, model in ipairs(targets) do
        active[model] = true
        local color = (Players:GetPlayerFromCharacter(model) and Config.PlayerColor) or Config.BotColor
        local hl = highlights[model]
        if not hl then
            hl = Instance.new("Highlight")
            hl.FillTransparency = 1
            hl.OutlineTransparency = 0
            hl.OutlineColor = color
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = model
            hl.Parent = f
            highlights[model] = hl
        else
            hl.OutlineColor = color
        end
    end

    for model, hl in pairs(highlights) do
        if not active[model] then
            hl:Destroy()
            highlights[model] = nil
        end
    end
end

task.spawn(function()
    while task.wait(0.3) do
        if Config.Enabled then pcall(update) end
    end
end)

env.__BF_ESP_CLEANUP = function()
    Config.Enabled = false
    for _, hl in pairs(highlights) do hl:Destroy() end
    highlights = {}
    if folder and folder.Parent then folder:Destroy() end
    env.BF_ESP_CONFIG = nil
    env.__BF_ESP_CLEANUP = nil
end
