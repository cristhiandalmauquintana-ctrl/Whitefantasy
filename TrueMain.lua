--// TrueMain.lua - DEEP BLUE HUB (V5.9.2 - Manual Save Config)
local GITHUB_USER = "cristhiandalmauquintana-ctrl"
local GITHUB_REPO = "Whitefantasy"
local BRANCH = "main"
local ROOT = "https://raw.githubusercontent.com/"..GITHUB_USER.."/"..GITHUB_REPO.."/"..BRANCH.."/"

local SCRIPT_VERSION = "5.9.2" -- 🔥 ACTUALIZADO

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local HttpService = game:GetService("HttpService")
local env = (getgenv and getgenv()) or _G

if env.BF_CURRENT_UI then
    pcall(function() env.BF_CURRENT_UI:Destroy() end)
    env.BF_CURRENT_UI = nil
end

-- ==========================================
-- AUTO-UPDATE SYSTEM (PULL)
-- ==========================================
task.spawn(function()
    while task.wait(300) do
        local ok, remoteVersion = pcall(function()
            return game:HttpGet(ROOT .. "Version.txt?v=" .. os.time())
        end)
        if ok and type(remoteVersion) == "string" then
            remoteVersion = remoteVersion:gsub("%s+", "")
            if remoteVersion ~= "" and remoteVersion ~= SCRIPT_VERSION then
                if env.BF_CURRENT_UI and env.BF_CURRENT_UI.Notify then
                    env.BF_CURRENT_UI:Notify({Title = "Update", Content = "Nueva versión "..remoteVersion.." encontrada. Reiniciando...", Type = "info", Duration = 5})
                    task.wait(5)
                end
                
                if env.BF_CURRENT_UI then pcall(function() env.BF_CURRENT_UI:Destroy() end) end
                if env.__BF_COMBAT_CLEANUP then pcall(env.__BF_COMBAT_CLEANUP) end
                if env.__BF_ESP_CLEANUP then pcall(env.__BF_ESP_CLEANUP) end
                if env.__BF_HITBOX_CLEANUP then pcall(env.__BF_HITBOX_CLEANUP) end
                if env.__BF_MOVE_CLEANUP then pcall(env.__BF_MOVE_CLEANUP) end
                if env.__BF_ATTACKALL_CLEANUP then pcall(env.__BF_ATTACKALL_CLEANUP) end
                if env.__BF_SILENTCOLLECT_CLEANUP then pcall(env.__BF_SILENTCOLLECT_CLEANUP) end
                if env.__BF_PLAYERFARM_CLEANUP then pcall(env.__BF_PLAYERFARM_CLEANUP) end
                if env.__BF_SERVERHOP_CLEANUP then pcall(env.__BF_SERVERHOP_CLEANUP) end
                if env.__BF_TOUCHTP_CLEANUP then pcall(env.__BF_TOUCHTP_CLEANUP) end
                if env.__BF_NOROBUX_CLEANUP then pcall(env.__BF_NOROBUX_CLEANUP) end
                if env.__BF_NOPOPUPS_CLEANUP then pcall(env.__BF_NOPOPUPS_CLEANUP) end
                if env.__BF_SCRAPER_CLEANUP then pcall(env.__BF_SCRAPER_CLEANUP) end
                
                task.wait(1)
                pcall(function()
                    local newCode = game:HttpGet(ROOT .. "TrueMain.lua?v=" .. os.time())
                    local func = loadstring(newCode)
                    if func then func() end
                end)
                break
            end
        end
    end
end)

-- ==========================================
-- CARGA DE CONFIGURACIÓN Y LENGUAJE
-- ==========================================
local SavedState = {}
if isfile and readfile then
    local ok, data = pcall(function() return readfile("DeepBlueConfig.json") end)
    if ok and data then
        local ok2, decoded = pcall(function() return HttpService:JSONDecode(data) end)
        if ok2 and decoded then SavedState = decoded end
    end
end

local function SaveConfig()
    if writefile then
        pcall(function()
            writefile("DeepBlueConfig.json", HttpService:JSONEncode(SavedState))
        end)
    end
end

local function DeleteConfig()
    if delfile then
        pcall(function() delfile("DeepBlueConfig.json") end)
    elseif writefile then
        pcall(function() writefile("DeepBlueConfig.json", "{}") end)
    end
    SavedState = {} -- Limpiar la tabla en memoria
end

local Translations = {
    ["es"] = { title = "DEEP BLUE HUB", subtitle = "CRYSTAL EDITION", tab_main = "PRINCIPAL", tab_combat = "COMBATE", tab_visual = "VISUAL", tab_movement = "MOVIMIENTO", tab_farm = "AUTO FARM", tab_config = "CONFIG", rejoin = "RECONECTAR", lang_sel = "IDIOMA", lang_desc = "Selecciona idioma.", auto_combat = "AUTO COMBAT", m1_delay = "RETRASO M1", hitbox = "HITBOX", hitbox_size = "TAMAÑO", attack_distance = "ATTACK DISTANCE X2", attack_all_warn = "Auto ataque sigiloso.", select_element = "ELEMENTO", esp = "ESP", boxes = "CAJAS", tracers = "TRACERS", health = "VIDA", speed = "SPEED", speed_val = "VELOCIDAD", jump = "JUMP", jump_val = "SALTO", farm_players = "FARM", farm_desc = "Elige elemento.", touch_tp = "TOUCH TP", tourney_desc = "PvP.", silent_collect = "SILENT COLLECT", no_robux = "NO ROBUX", no_robux_desc = "Bloquea tiendas.", no_popups = "NO POPUPS", no_popups_desc = "Bloquea ventanas.", dev_zone = "DEV ZONE", pass = "CLAVE", unlock = "DESBLOQUEAR", destroy_ui = "DESTRUIR UI", webhook_url = "URL WEBHOOK DISCORD", save_cfg = "GUARDAR CONFIG", del_cfg = "BORRAR CONFIG" },
    ["en"] = { title = "DEEP BLUE HUB", subtitle = "CRYSTAL EDITION", tab_main = "MAIN", tab_combat = "COMBAT", tab_visual = "VISUAL", tab_movement = "MOVEMENT", tab_farm = "AUTO FARM", tab_config = "CONFIG", rejoin = "REJOIN", lang_sel = "LANGUAGE", lang_desc = "Select language.", auto_combat = "AUTO COMBAT", m1_delay = "M1 DELAY", hitbox = "HITBOX", hitbox_size = "SIZE", attack_distance = "ATTACK DISTANCE X2", attack_all_warn = "Stealth auto attack.", select_element = "ELEMENT", esp = "ESP", boxes = "BOXES", tracers = "TRACERS", health = "HEALTH", speed = "SPEED", speed_val = "SPEED", jump = "JUMP", jump_val = "JUMP", farm_players = "FARM", farm_desc = "Select element.", touch_tp = "TOUCH TP", tourney_desc = "PvP.", silent_collect = "SILENT COLLECT", no_robux = "NO ROBUX", no_robux_desc = "Blocks shops.", no_popups = "NO POPUPS", no_popups_desc = "Blocks menus.", dev_zone = "DEV ZONE", pass = "PASS", unlock = "UNLOCK", destroy_ui = "DESTROY UI", webhook_url = "DISCORD WEBHOOK URL", save_cfg = "SAVE CONFIG", del_cfg = "DELETE CONFIG" }
}

local currentLang = "en"
if isfile and readfile then
    local ok, data = pcall(function() return readfile("DeepBlueLang.txt") end)
    if ok and data and Translations[data] then
        currentLang = data
    end
end

local function L(key) return Translations[currentLang][key] or Translations["en"][key] or key end

local SharedElements = { "energy", "luz", "fuego", "agua", "hielo", "tierra", "aire", "oscuridad", "lava", "veneno", "hierro", "espiritu", "destruccion", "cristal", "sonido", "aurora", "fenix", "caos", "tecnología", "diamante", "amor", "demon", "ilusion", "campos de fuerza", "relampago", "telequinesis", "life", "mirror", "time", "sueño", "creacion", "espacio", "realidad", "dios de elementos" }

print("[Deep Blue] Iniciando carga de UI...")
local UI_Library = loadstring(game:HttpGet(ROOT .. "design.lua?v=" .. os.time()))()
local Assets = loadstring(game:HttpGet(ROOT .. "assets.lua?v=" .. os.time()))()

env.BF_UI_LIBRARY = UI_Library

local savedTheme = SavedState.Theme or "crystal"
local Window = UI_Library.CreateWindow({ 
    Title = L("title"), 
    Subtitle = L("subtitle"), 
    Theme = savedTheme,
    Resizable = true
})
env.BF_CURRENT_UI = Window

if Assets and type(Assets.Extend) == "function" then
    Assets.Extend(Window)
end

if Window.WaitIntro then
    Window:WaitIntro()
end

-- 🔥 ANUNCIO EN EL CHAT (BRANDING)
task.spawn(function()
    task.wait(3) 
    local TextChatService = game:GetService("TextChatService")
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local mensaje = "DeepBlueScripts On Top"

    pcall(function()
        if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
            local canal = TextChatService:WaitForChild("TextChannels"):WaitForChild("RBXGeneral")
            canal:SendAsync(mensaje)
        else
            local eventos = ReplicatedStorage:WaitForChild("DefaultChatSystemChatEvents")
            eventos.SayMessageRequest:FireServer(mensaje, "All")
        end
    end)
end)

local TabMain = Window:CreateTab(L("tab_main"))
local TabCombat = Window:CreateTab(L("tab_combat"))
local TabVisual = Window:CreateTab(L("tab_visual"))
local TabMovement = Window:CreateTab(L("tab_movement"))
local TabFarm = Window:CreateTab(L("tab_farm"))
local TabConfig = Window:CreateTab(L("tab_config"))

local folder = "ElementalMagicArena/"

local function download(name, key)
    local url = ROOT .. folder .. name .. "?v=" .. os.time()
    local ok, res = pcall(game.HttpGet, game, url)
    if ok and type(res) == "string" and #res > 10 and res:sub(1,3) ~= "404" then
        local fnOk, fn = pcall(loadstring, res)
        if fnOk and type(fn) == "function" then pcall(fn) end
    else
        warn("❌ Fallo al descargar: " .. name)
    end
    task.wait(0.1)
    return env[key] or _G[key]
end

local CombC = download("AutoCombat.lua", "BF_COMBAT_CONFIG")
local EspC = download("EspElemental.lua", "BF_ESP_CONFIG")
local HitC = download("HitboxExpander.lua", "BF_HITBOX_CONFIG")
local MoveC = download("Movement.lua", "BF_MOVE_CONFIG")
local AttackAllC = download("AttackAll.lua", "BF_ATTACKALL_CONFIG")
local SilentCollectC = download("SilentCollect.lua", "BF_SILENTCOLLECT_CONFIG")
local FarmC = download("PlayerFarm.lua", "BF_PLAYERFARM_CONFIG")
local HopC = download("SmartServerHop.lua", "BF_SERVERHOP_CONFIG")
local TouchTPC = download("TouchTp.lua", "BF_TOUCHTP_CONFIG")
local NoRobuxC = download("NoRobux.lua", "BF_NOROBUX_CONFIG")
local NoPopUpsC = download("NoPopUps.lua", "BF_NOPOPUPS_CONFIG")
local ScraperC = download("GameScraper.lua", "BF_SCRAPER_CONFIG")

-- 🔥 FIX CRÍTICO: FORZAR DEFENSAS (OPSEC)
if NoRobuxC then NoRobuxC.Enabled = true end
if NoPopUpsC then NoPopUpsC.Enabled = true end
if ScraperC then ScraperC.Enabled = true end

local function restoreToggle(configObj, savedKey, uiElement, defaultState)
    if configObj and SavedState[savedKey] ~= nil then
        configObj.Enabled = SavedState[savedKey]
        if uiElement and uiElement.Set then uiElement:Set(SavedState[savedKey]) end
    else
        if configObj then configObj.Enabled = defaultState end
    end
end

-- ==========================================
-- CONEXIÓN UI
-- ==========================================

TabMain:AddButton(L("rejoin"), function()
    game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer)
end)

TabMain:AddSection(L("lang_sel"))
TabMain:AddDropdown(L("lang_sel"), {"en", "es"}, currentLang, function(val)
    if writefile then pcall(function() writefile("DeepBlueLang.txt", val) end) end
    Window:Notify({Title = "Language", Content = L("lang_desc"), Type = "info", Duration = 5})
end)

if CombC then
    local t = TabCombat:AddToggle(L("auto_combat"), false, function(state) 
        CombC.Enabled = state 
        SavedState.AutoCombat = state
        -- Ya no se guarda automáticamente
    end)
    restoreToggle(CombC, "AutoCombat", t, false)
    TabCombat:AddSlider(L("m1_delay"), 0.1, 1.0, CombC.M1Delay or 0.3, function(val) 
        CombC.M1Delay = val 
        SavedState.M1Delay = val
    end, 0.1)
end

local hitboxSlider = nil
local devZoneUnlocked = false

if HitC then
    local t = TabCombat:AddToggle(L("hitbox"), false, function(state) 
        HitC.Enabled = state 
        SavedState.Hitbox = state
    end)
    restoreToggle(HitC, "Hitbox", t, false)
    hitboxSlider = TabCombat:AddSlider(L("hitbox_size"), 35, 500, HitC.Size or 35, function(val) 
        HitC.Size = val 
        SavedState.HitboxSize = val
    end, 1)
    
    task.defer(function()
        pcall(function()
            if hitboxSlider.Instance then hitboxSlider.Instance.Visible = false end
            if hitboxSlider.Frame then hitboxSlider.Frame.Visible = false end
        end)
    end)
end

if AttackAllC then
    TabCombat:AddSection(L("attack_distance"))
    local t = TabCombat:AddToggle(L("attack_distance"), false, function(state) 
        AttackAllC.Enabled = state 
        SavedState.AttackAll = state
    end)
    restoreToggle(AttackAllC, "AttackAll", t, false)
    
    TabCombat:AddSlider(L("hitbox_size"), 10, 50, AttackAllC.Size or 20, function(val) 
        AttackAllC.Size = val
        SavedState.AttackAllSize = val
    end, 1)
    
    TabCombat:AddDropdown(L("select_element"), SharedElements, AttackAllC.SelectedElement or "energy", function(val) 
        AttackAllC.SelectedElement = val 
        SavedState.AttackAllElement = val
    end)
    TabCombat:AddInfo(L("attack_all_warn"))
end

if TouchTPC then
    TabCombat:AddSection("UTILIDADES MÓVILES")
    local t = TabCombat:AddToggle(L("touch_tp"), false, function(state)
        if TouchTPC.SetEnabled then TouchTPC.SetEnabled(state) end
        SavedState.TouchTP = state
    end)
    restoreToggle(TouchTPC, "TouchTP", t, false)
end

if EspC then
    local t1 = TabVisual:AddToggle(L("esp"), false, function(state) 
        EspC.Enabled = state 
        SavedState.ESP = state
    end)
    restoreToggle(EspC, "ESP", t1, false)
    TabVisual:AddToggle(L("boxes"), false, function(state) EspC.Boxes = state end)
    TabVisual:AddToggle(L("tracers"), false, function(state) EspC.Tracers = state end)
    TabVisual:AddToggle(L("health"), false, function(state) EspC.HealthBar = state end)
end

if MoveC then
    local t = TabMovement:AddToggle(L("speed"), false, function(state) 
        MoveC.SpeedEnabled = state 
        SavedState.Speed = state
    end)
    restoreToggle(MoveC, "Speed", t, false)
    TabMovement:AddSlider(L("speed_val"), 16, 200, MoveC.Speed or 60, function(val) 
        MoveC.Speed = val 
        SavedState.SpeedVal = val
    end, 1)
    
    local tj = TabMovement:AddToggle(L("jump"), false, function(state) 
        MoveC.JumpEnabled = state 
        SavedState.Jump = state
    end)
    restoreToggle(MoveC, "Jump", tj, false)
    TabMovement:AddSlider(L("jump_val"), 50, 300, MoveC.JumpPower or 100, function(val) 
        MoveC.JumpPower = val 
        SavedState.JumpVal = val
    end, 1)
end

if FarmC then
    TabFarm:AddSection("AUTO FARM")
    local t = TabFarm:AddToggle(L("farm_players"), false, function(state) 
        FarmC.Enabled = state 
        SavedState.Farm = state
    end)
    restoreToggle(FarmC, "Farm", t, false)
    
    TabFarm:AddDropdown(L("select_element"), SharedElements, FarmC.SelectedElement or "energy", function(val)
        FarmC.SelectedElement = val
        SavedState.FarmElement = val
    end)
    TabFarm:AddInfo(L("farm_desc"))
end

if SilentCollectC then
    TabConfig:AddSection("UTILIDADES")
    local t = TabConfig:AddToggle(L("silent_collect"), true, function(state) 
        SilentCollectC.Enabled = state 
        SavedState.SilentCollect = state
    end)
    restoreToggle(SilentCollectC, "SilentCollect", t, true)
end

if HopC then
    TabConfig:AddSection("SEGURIDAD DE SESIÓN")
    local t = TabConfig:AddToggle("AUTO SERVER HOP", false, function(state) 
        HopC.Enabled = state 
        SavedState.ServerHop = state
    end)
    restoreToggle(HopC, "ServerHop", t, false)
    TabConfig:AddSlider("TIEMPO (MIN)", 5, 60, (HopC.HopTime and HopC.HopTime / 60) or 20, function(val) 
        HopC.HopTime = val * 60 
        SavedState.HopTime = val
    end, 1)
end

if NoRobuxC then
    TabConfig:AddSection("SEGURIDAD EXTRA")
    local t = TabConfig:AddToggle(L("no_robux"), true, function(state) 
        NoRobuxC.Enabled = state 
        SavedState.NoRobux = state
    end)
end

if NoPopUpsC then
    local t = TabConfig:AddToggle(L("no_popups"), true, function(state) 
        NoPopUpsC.Enabled = state 
        SavedState.NoPopUps = state
    end)
end

-- 🔥 SECCIÓN DE CONFIGURACIÓN (Guardar/Borrar Manual)
TabConfig:AddSection("CONFIGURACIÓN")
TabConfig:AddButton(L("save_cfg"), function()
    SaveConfig()
    Window:Notify({Title = "Config", Content = "Configuración guardada correctamente.", Type = "success", Duration = 3})
end)

TabConfig:AddButton(L("del_cfg"), function()
    DeleteConfig()
    Window:Notify({Title = "Config", Content = "Configuración borrada. Reinicia el script para ver los cambios.", Type = "info", Duration = 5})
end)

TabConfig:AddSection("DATA SCRAPING")
local webhookBox = TabConfig:AddTextbox(L("webhook_url"), SavedState.WebhookURL or "", "https://discord.com/api/webhooks/...", function(txt)
    SavedState.WebhookURL = txt
    if ScraperC and ScraperC.WebhookURL then
        ScraperC.WebhookURL = txt
    end
end)

if ScraperC then
    local t = TabConfig:AddToggle("DISCORD SCRAPER", true, function(state)
        ScraperC.Enabled = state
        SavedState.Scraper = state
    end)
end

TabConfig:AddSection(L("dev_zone"))
local passBox = TabConfig:AddTextbox(L("pass"), "", "...", function() end)
local unlockBtn = TabConfig:AddButton(L("unlock"), function()
    if passBox:Get() == "froggy_testing_2026" then
        devZoneUnlocked = true
        pcall(function() if passBox.Instance then passBox.Instance.Visible = false end end)
        pcall(function() if passBox.Frame then passBox.Frame.Visible = false end end)
        pcall(function() if unlockBtn.Instance then unlockBtn.Instance.Visible = false end end)
        pcall(function() if unlockBtn.Frame then unlockBtn.Frame.Visible = false end end)
        
        pcall(function() if hitboxSlider.Instance then hitboxSlider.Instance.Visible = true end end)
        pcall(function() if hitboxSlider.Frame then hitboxSlider.Frame.Visible = true end end)
        
        Window:Notify({Title = "Dev Zone", Content = "Acceso concedido.", Type = "success", Duration = 4})
    else
        passBox:Set("")
        Window:Notify({Title = "Dev Zone", Content = "Clave incorrecta.", Type = "error", Duration = 3})
    end
end)

TabConfig:AddButton(L("destroy_ui"), function() Window:Destroy() end)
