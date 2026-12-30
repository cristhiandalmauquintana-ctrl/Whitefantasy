--// DeepBlueScripts - Pixel Arena / Noclip (atravesar paredes)
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local env = (getgenv and getgenv()) or _G
if env.__BF_NOCLIP_CLEANUP then pcall(env.__BF_NOCLIP_CLEANUP) end

local Config = { Enabled = false }
env.BF_NOCLIP_CONFIG = Config

local con = nil
local lastState = false

local function enableNoclip()
    if con then return end
    con = RunService.Stepped:Connect(function()
        if not Config.Enabled then return end
        local char = LocalPlayer.Character
        if char then
            for _, part in ipairs(char:GetDescendants()) do
                if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
                    if part.CanCollide then part.CanCollide = false end
                end
            end
        end
    end)
end

local function disableNoclip()
    if con then con:Disconnect() con = nil end
    local char = LocalPlayer.Character
    if char then
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") and not part:FindFirstAncestorOfClass("Tool") then
                part.CanCollide = true
            end
        end
    end
end

task.spawn(function()
    while task.wait(0.1) do
        if Config.Enabled ~= lastState then
            if Config.Enabled then enableNoclip() else disableNoclip() end
            lastState = Config.Enabled
        end
    end
end)

env.__BF_NOCLIP_CLEANUP = function()
    Config.Enabled = false
    disableNoclip()
    env.BF_NOCLIP_CONFIG = nil
    env.__BF_NOCLIP_CLEANUP = nil
end
