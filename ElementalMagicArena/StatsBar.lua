local CoreGui = game:GetService("CoreGui")
local env = (getgenv and getgenv()) or _G
if env.BF_STATSBAR_CLEANUP then pcall(env.BF_STATSBAR_CLEANUP) end
local Config = { Diamonds = 0, Souls = 0, Snowflakes = 0 }
env.BF_STATSBAR_CONFIG = Config
local parent = (gethui and gethui()) or CoreGui
local gui = Instance.new("ScreenGui")
gui.Name = "DBH_StatsBar"
gui.ResetOnSpawn = false
gui.DisplayOrder = 9998
gui.IgnoreGuiInset = true
gui.Parent = parent
local f = Instance.new("Frame")
f.Size = UDim2.fromOffset(340, 34)
f.Position = UDim2.new(0.5, -170, 0, 4)
f.BackgroundColor3 = Color3.fromRGB(11, 19, 43)
f.BackgroundTransparency = 0.1
f.BorderSizePixel = 0
f.Active = true
f.Parent = gui
local c = Instance.new("UICorner")
c.CornerRadius = UDim.new(0, 10)
c.Parent = f
local s = Instance.new("UIStroke")
s.Color = Color3.fromRGB(24, 200, 255)
s.Thickness = 1.5
s.Parent = f
local l = Instance.new("UIListLayout")
l.FillDirection = Enum.FillDirection.Horizontal
l.HorizontalAlignment = Enum.HorizontalAlignment.Center
l.VerticalAlignment = Enum.VerticalAlignment.Center
l.Padding = UDim.new(0, 8)
l.Parent = f
local function mk(t, col)
    local x = Instance.new("TextLabel")
    x.BackgroundTransparency = 1
    x.Size = UDim2.fromOffset(100, 24)
    x.Font = Enum.Font.GothamBold
    x.TextSize = 13
    x.TextColor3 = col
    x.Text = t
    x.Parent = f
    return x
end
local dL = mk("Diamonds: 0", Color3.fromRGB(112, 216, 255))
local soL = mk("Souls: 0", Color3.fromRGB(255, 180, 100))
local snL = mk("Snowflakes: 0", Color3.fromRGB(200, 240, 255))
local function rf()
    dL.Text = "Diamonds: " .. Config.Diamonds
    soL.Text = "Souls: " .. Config.Souls
    snL.Text = "Snowflakes: " .. Config.Snowflakes
end
rf()
local dr, ds, sp
f.InputBegan:Connect(function(i)
    if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
        dr = true
        ds = i.Position
        sp = f.Position
        i.Changed:Connect(function() if i.UserInputState == Enum.UserInputState.End then dr = false end end)
    end
end)
f.InputChanged:Connect(function(i)
    if dr and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
        local d = i.Position - ds
        f.Position = UDim2.new(sp.X.Scale, sp.X.Offset + d.X, sp.Y.Scale, sp.Y.Offset + d.Y)
    end
end)
env.BF_STATSBAR_ADD = function(field, n)
    n = n or 1
    if Config[field] ~= nil then
        Config[field] = Config[field] + n
        rf()
    end
end
env.__BF_STATSBAR_CLEANUP = function()
    if gui then gui:Destroy() end
    env.BF_STATSBAR_CONFIG = nil
    env.BF_STATSBAR_ADD = nil
    env.__BF_STATSBAR_CLEANUP = nil
end
