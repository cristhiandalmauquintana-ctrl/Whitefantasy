-- Deep Blue Hub · loader con key system (usa assets.lua)
local BASE    = "https://church-itself-gardening-publicly.trycloudflare.com"
local DISCORD = "https://discord.gg/Pjer4kAtUB"
local REPO    = "https://raw.githubusercontent.com/cristhiandalmauquintana-ctrl/Whitefantasy/main/"
local MAIN_URL = REPO .. "TrueMain.lua"
local FILE    = "deepblue_key.txt"

local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local lp = Players.LocalPlayer

local MSG = {
    invalid = "Key inválida.",
    expired = "Key expirada. Genera otra en Discord.",
    bound   = "Esa key ya la usa otra cuenta.",
    rate    = "Demasiados intentos. Espera 1 minuto.",
}

local function fetch(path, key)
    local url = BASE .. path .. "?key=" .. HttpService:UrlEncode(key) .. "&uid=" .. lp.UserId
    local ok, res = pcall(function() return game:HttpGet(url) end)
    if ok then return res end
end

local function check(key)
    local res = fetch("/check", key)
    if not res then return true end -- servidor caído: no bloquear a nadie
    local ok, data = pcall(function() return HttpService:JSONDecode(res) end)
    if not ok or type(data) ~= "table" then return true end
    if data.valid then return true end
    return false, MSG[data.reason] or "Key inválida."
end

local function launch()
    local ok, err = pcall(function() loadstring(game:HttpGet(MAIN_URL))() end)
    if not ok then warn("[DeepBlue] error al cargar: " .. tostring(err)) end
end

local function saved()
    local ok, k = pcall(function() return isfile(FILE) and readfile(FILE) end)
    if ok and k and k ~= "" then return k end
end

local function save(k)
    pcall(function() writefile(FILE, k) end)
end

-- 1) key ya guardada o puesta por el usuario: entra directo
local pre = (getgenv and getgenv().script_key) or saved()
if pre then
    local ok = check(pre)
    if ok then
        save(pre)
        return launch()
    end
end

-- 2) cargar assets.lua para dibujar la ventana
local Assets
do
    local ok, mod = pcall(function() return loadstring(game:HttpGet(REPO .. "assets.lua"))() end)
    if ok and type(mod) == "table" then Assets = mod end
end
if not Assets then
    warn("[DeepBlue] no se pudo cargar la interfaz, entrando sin ventana")
    return launch()
end

local C = Assets.Colors
local GREEN = Color3.fromRGB(66, 224, 204)

-- 3) ventana
local parent = (gethui and gethui()) or game:GetService("CoreGui")
local gui = Instance.new("ScreenGui")
gui.Name = "DeepBlueKey"
gui.ResetOnSpawn = false
local okp = pcall(function() gui.Parent = parent end)
if not okp then gui.Parent = lp:WaitForChild("PlayerGui") end

local frame = Instance.new("Frame")
frame.Size = UDim2.fromOffset(380, 300)
frame.AnchorPoint = Vector2.new(0.5, 0.5)
frame.Position = UDim2.new(0.5, 0, 0.5, 0)
frame.BackgroundColor3 = C.Deep
frame.BorderSizePixel = 0
frame.Active = true
frame.Draggable = true
frame.Parent = gui

local fc = Instance.new("UICorner")
fc.CornerRadius = UDim.new(0, 16)
fc.Parent = frame
local fs = Instance.new("UIStroke")
fs.Color = C.Neon
fs.Thickness = 2
fs.Parent = frame

Assets.Anim.GlowStroke(fs, 1.8, 0.1, 0.6)
Assets.Anim.Ambient(frame, "bubbles", { Rate = 0.6 })

local body = Instance.new("Frame")
body.Size = UDim2.fromScale(1, 1)
body.BackgroundTransparency = 1
body.ZIndex = 2
body.Parent = frame

local pad = Instance.new("UIPadding")
pad.PaddingTop = UDim.new(0, 12)
pad.PaddingBottom = UDim.new(0, 12)
pad.PaddingLeft = UDim.new(0, 14)
pad.PaddingRight = UDim.new(0, 14)
pad.Parent = body

local list = Instance.new("UIListLayout")
list.Padding = UDim.new(0, 8)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.Parent = body

Assets.AddSection(body, "DEEP BLUE HUB", { Font = "Black", TextSize = 17 })
Assets.AddInfo(body, "Consigue tu key gratis en #get-key de nuestro Discord. Dura 12 horas.", "info")
local tb = Assets.AddTextBox(body, "Tu key", "DB-XXXX-XXXX-XXXX", nil, { MaxLength = 20, ClearButton = true })

local btns
local status = Assets.AddLabel(body, "", { Color = C.TextDim, TextSize = 13, Align = "Center" })
local function say(t, color)
    status:Set(t)
    status.Label.TextColor3 = color or C.TextDim
end

local busy = false
local function verifyKey()
    if busy then return end
    local key = string.gsub(tb:Get() or "", "%s", "")
    if key == "" then
        say("Pega tu key primero.", C.Red)
        return
    end
    busy = true
    btns[1]:SetText("Verificando...")
    say("")
    local ok, why = check(key)
    if ok then
        save(key)
        say("Key válida.", GREEN)
        Assets.Notify({ Title = "Key válida", Text = "Cargando Deep Blue Hub...", Type = "success", Duration = 3 })
        task.wait(0.6)
        gui:Destroy()
        launch()
    else
        say(why, C.Red)
        btns[1]:SetText("Verificar")
        Assets.Anim.Shake(frame, 6, 0.3)
        busy = false
    end
end

local function getKey()
    local ok = pcall(function() setclipboard(DISCORD) end)
    Assets.Notify({
        Title = "Discord",
        Text = ok and "Link copiado. Pégalo en tu navegador." or ("Entra a: " .. DISCORD),
        Type = "info",
        Duration = 4,
    })
end

btns = Assets.AddButtonRow(body, {
    { Text = "Verificar", Style = "pill", Callback = verifyKey },
    { Text = "Conseguir key", Style = "outline", Callback = getKey },
})
