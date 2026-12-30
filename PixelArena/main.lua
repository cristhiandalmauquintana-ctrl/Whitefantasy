--// DeepBlueScripts - Pixel Arena Main (Hub)
--// PlaceId: 111631524090539

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local GITHUB_USER = "cristhiandalmauquintana-ctrl"
local GITHUB_REPO = "Whitefantasy"
local BRANCH = "main"
local ROOT = "https://raw.githubusercontent.com/"..GITHUB_USER.."/"..GITHUB_REPO.."/"..BRANCH.."/"

local FOLDER = "PixelArena/"

print("[PA-MAIN] Cargando Pixel Arena Hub...")

local UI_Library = loadstring(game:HttpGet(ROOT .. "design.lua?v=" .. os.time()))()
local Window = UI_Library.CreateWindow({
    Title = "PIXEL ARENA",
    Subtitle = "DEEP BLUE HUB",
    Theme = "crystal",
    Resizable = true,
    Intro = false,
    ToggleKey = Enum.KeyCode.RightShift
})
if Window.WaitIntro then Window:WaitIntro() end

local function download(name, key)
    local url = ROOT .. FOLDER .. name .. "?v=" .. os.time()
    local ok, res = pcall(game.HttpGet, game, url)
    if ok and type(res) == "string" and #res > 10 and res:sub(1,3) ~= "404" then
        local fn = loadstring(res)
        if fn then pcall(fn) end
    else
        warn("[PA-MAIN] Falló descarga: " .. name)
    end
    task.wait(0.1)
    return (getgenv and getgenv() or _G)[key]
end

local NoclipC = download("noclip.lua", "BF_NOCLIP_CONFIG")
local EspC = download("esp.lua", "BF_ESP_CONFIG")
local HeadExpC = download("headExpander.lua", "BF_HEADEXP_CONFIG")

local TabMove = Window:CreateTab("MOVE")
local TabESP = Window:CreateTab("ESP")
local TabExp = Window:CreateTab("EXPANDER")

-- NOCLIP
TabMove:AddSection("NOCLIP (ATRAVESAR PAREDES)")
TabMove:AddToggle("Activar Noclip", false, function(s)
    if NoclipC then NoclipC.Enabled = s end
end)

-- ESP
TabESP:AddSection("ESP (ATRAVIESA PAREDES)")
TabESP:AddToggle("Activar ESP", false, function(s)
    if EspC then EspC.Enabled = s end
end)
TabESP:AddToggle("Jugadores", true, function(s)
    if EspC then EspC.Players = s end
end)
TabESP:AddToggle("Bots", true, function(s)
    if EspC then EspC.Bots = s end
end)

-- HEAD EXPANDER
TabExp:AddSection("HEAD EXPANDER")
TabExp:AddInfo("Expande solo la cabeza de los enemigos.", "info")
TabExp:AddToggle("Activar Expander (Head)", false, function(s)
    if HeadExpC then HeadExpC.Enabled = s end
end)
TabExp:AddSlider("Tamaño (studs)", 5, 100, 30, function(v)
    if HeadExpC then HeadExpC.Size = v end
end, 1)

print("[PA-MAIN] Cargado.")
