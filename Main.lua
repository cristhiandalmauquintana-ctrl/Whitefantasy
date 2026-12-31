local GITHUB_USER = "cristhiandalmauquintana-ctrl"
local GITHUB_REPO = "Whitefantasy"
local BRANCH = "main"
local ROOT = "https://raw.githubusercontent.com/"..GITHUB_USER.."/"..GITHUB_REPO.."/"..BRANCH.."/"
local SCRIPT_VERSION = "6.0"
local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer
local HttpService = game:GetService("HttpService")
local env = (getgenv and getgenv()) or _G
if env.BF_CURRENT_UI then pcall(function() env.BF_CURRENT_UI:Destroy() end); env.BF_CURRENT_UI = nil end
task.spawn(function()
    while task.wait(300) do
        local ok, rv = pcall(function() return game:HttpGet(ROOT .. "Version.txt?v=" .. os.time()) end)
        if ok and type(rv) == "string" then
            rv = rv:gsub("%s+", "")
            if rv ~= "" and rv ~= SCRIPT_VERSION then
                if env.BF_CURRENT_UI and env.BF_CURRENT_UI.Notify then
                    env.BF_CURRENT_UI:Notify({Title = "Update", Content = "Nueva versión "..rv..", reiniciando...", Type = "info", Duration = 5})
                    task.wait(5)
                end
                if env.BF_CURRENT_UI then pcall(function() env.BF_CURRENT_UI:Destroy() end) end
                for k, v in pairs(env) do
                    if type(k) == "string" and k:find("^__BF_") and k:find("CLEANUP$") and type(v) == "function" then pcall(v) end
                end
                task.wait(1)
                pcall(function()
                    local nc = game:HttpGet(ROOT .. "TrueMain.lua?v=" .. os.time())
                    local f = loadstring(nc)
                    if f then f() end
                end)
                break
            end
        end
    end
end)
local SavedState = {}
if isfile and readfile then
    local ok, d = pcall(function() return readfile("DeepBlueConfig.json") end)
    if ok and d then
        local ok2, dec = pcall(function() return HttpService:JSONDecode(d) end)
        if ok2 and dec then SavedState = dec end
    end
end
local function SaveConfig()
    if writefile then pcall(function() writefile("DeepBlueConfig.json", HttpService:JSONEncode(SavedState)) end) end
end
local function DeleteConfig()
    if delfile then pcall(function() delfile("DeepBlueConfig.json") end)
    elseif writefile then pcall(function() writefile("DeepBlueConfig.json", "{}") end) end
    SavedState = {}
end
local currentLang = "en"
if isfile and readfile then
    local ok, d = pcall(function() return readfile("DeepBlueLang.txt") end)
    if ok and d and (d == "en" or d == "es") then currentLang = d end
end
local T = {
    es = { title = "DEEP BLUE HUB", subtitle = "CRYSTAL EDITION", tab_main = "PRINCIPAL", tab_combat = "COMBATE", tab_visual = "VISUAL", tab_movement = "MOVIMIENTO", tab_farm = "AUTO FARM", tab_config = "CONFIG", rejoin = "RECONECTAR", lang_sel = "IDIOMA", lang_desc = "Selecciona idioma.", auto_combat = "AUTO COMBAT", m1_delay = "RETRASO M1", hitbox = "HITBOX", hitbox_size = "TAMAÑO", attack_distance = "ATTACK DISTANCE X2", attack_all_warn = "Auto ataque sigiloso.", select_element = "ELEMENTO", esp = "ESP", boxes = "CAJAS", tracers = "TRACERS", health = "VIDA", speed = "SPEED", speed_val = "VELOCIDAD", jump = "JUMP", jump_val = "SALTO", farm_players = "FARM", farm_desc = "Elige elemento.", touch_tp = "TOUCH TP", tourney_desc = "PvP.", silent_collect = "SILENT COLLECT", no_robux = "NO ROBUX", no_robux_desc = "Bloquea tiendas.", no_popups = "NO POPUPS", no_popups_desc = "Bloquea ventanas.", dev_zone = "DEV ZONE", pass = "CLAVE", unlock = "DESBLOQUEAR", destroy_ui = "DESTRUIR UI", webhook_url = "URL WEBHOOK DISCORD", save_cfg = "GUARDAR CONFIG", del_cfg = "BORRAR CONFIG" },
    en = { title = "DEEP BLUE HUB", subtitle = "CRYSTAL EDITION", tab_main = "MAIN", tab_combat = "COMBAT", tab_visual = "VISUAL", tab_movement = "MOVEMENT", tab_farm = "AUTO FARM", tab_config = "CONFIG", rejoin = "REJOIN", lang_sel = "LANGUAGE", lang_desc = "Select language.", auto_combat = "AUTO COMBAT", m1_delay = "M1 DELAY", hitbox = "HITBOX", hitbox_size = "SIZE", attack_distance = "ATTACK DISTANCE X2", attack_all_warn = "Stealth auto attack.", select_element = "ELEMENT", esp = "ESP", boxes = "BOXES", tracers = "TRACERS", health = "HEALTH", speed = "SPEED", speed_val = "SPEED", jump = "JUMP", jump_val = "JUMP", farm_players = "FARM", farm_desc = "Select element.", touch_tp = "TOUCH TP", tourney_desc = "PvP.", silent_collect = "SILENT COLLECT", no_robux = "NO ROBUX", no_robux_desc = "Blocks shops.", no_popups = "NO POPUPS", no_popups_desc = "Blocks menus.", dev_zone = "DEV ZONE", pass = "PASS", unlock = "UNLOCK", destroy_ui = "DESTROY UI", webhook_url = "DISCORD WEBHOOK URL", save_cfg = "SAVE CONFIG", del_cfg = "DELETE CONFIG" }
}
local function L(k) return T[currentLang][k] or T["en"][k] or k end
local SharedElements = {"energy","luz","fuego","agua","hielo","tierra","aire","oscuridad","lava","veneno","hierro","espiritu","destruccion","cristal","sonido","aurora","fenix","caos","tecnología","diamante","amor","demon","ilusion","campos de fuerza","relampago","telequinesis","life","mirror","time","sueño","creacion","espacio","realidad","dios de elementos"}
local UI_Library = loadstring(game:HttpGet(ROOT .. "design.lua?v=" .. os.time()))()
local Assets = loadstring(game:HttpGet(ROOT .. "assets.lua?v=" .. os.time()))()
env.BF_UI_LIBRARY = UI_Library
local Window = UI_Library.CreateWindow({Title = L("title"), Subtitle = L("subtitle"), Theme = SavedState.Theme or "crystal", Resizable = true})
env.BF_CURRENT_UI = Window
if Assets and type(Assets.Extend) == "function" then Assets.Extend(Window) end
if Window.WaitIntro then Window:WaitIntro() end
task.spawn(function()
    task.wait(3)
    local tcs = game:GetService("TextChatService")
    local rs = game:GetService("ReplicatedStorage")
    pcall(function()
        if tcs.ChatVersion == Enum.ChatVersion.TextChatService then
            tcs:WaitForChild("TextChannels"):WaitForChild("RBXGeneral"):SendAsync("DeepBlueScripts On Top")
        else
            rs:WaitForChild("DefaultChatSystemChatEvents").SayMessageRequest:FireServer("DeepBlueScripts On Top", "All")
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
        local fn = loadstring(res)
        if fn then pcall(fn) end
    else
        warn("Fallo: " .. name)
    end
    task.wait(0.1)
    return env[key] or _G[key]
end
local CombC = download("AutoCombat.lua", "BF_COMBAT_CONFIG")
local EspC = download("EspElemental.lua", "BF_ESP_CONFIG")
local HitC = download("HitboxExpander.lua", "BF_HITBOX_CONFIG")
local MoveC = download("Movement.lua", "BF_MOVE_CONFIG")
local AttackAllC = download("AttackAll.lua", "BF_ATTACKALL_CONFIG")
local FarmC = download("PlayerFarm.lua", "BF_PLAYERFARM_CONFIG")
local HopC = download("SmartServerHop.lua", "BF_SERVERHOP_CONFIG")
local TouchTPC = download("TouchTp.lua", "BF_TOUCHTP_CONFIG")
local NoRobuxC = download("NoRobux.lua", "BF_NOROBUX_CONFIG")
local NoPopUpsC = download("NoPopUps.lua", "BF_NOPOPUPS_CONFIG")
local ScraperC = download("GameScraper.lua", "BF_SCRAPER_CONFIG")
local StatsBarC = download("StatsBar.lua", "BF_STATSBAR_CONFIG")
local AutoSoulsC = download("AutoSoulsGifts.lua", "BF_AUTOSOULS_CONFIG")
local SurvivalFarmC = download("SurvivalFarm.lua", "BF_SURVIVALFARM_CONFIG")
if NoRobuxC then NoRobuxC.Enabled = true end
if NoPopUpsC then NoPopUpsC.Enabled = true end
if ScraperC then ScraperC.Enabled = true end
if AutoSoulsC then AutoSoulsC.Enabled = true end
local function restoreToggle(cfg, k, ui, def)
    if cfg and SavedState[k] ~= nil then
        cfg.Enabled = SavedState[k]
        if ui and ui.Set then ui:Set(SavedState[k]) end
    else
        if cfg then cfg.Enabled = def end
    end
end
TabMain:AddButton(L("rejoin"), function() game:GetService("TeleportService"):Teleport(game.PlaceId, LocalPlayer) end)
TabMain:AddSection(L("lang_sel"))
TabMain:AddDropdown(L("lang_sel"), {"en", "es"}, currentLang, function(v)
    if writefile then pcall(function() writefile("DeepBlueLang.txt", v) end) end
    Window:Notify({Title = "Language", Content = L("lang_desc"), Type = "info", Duration = 5})
end)
if CombC then
    local t = TabCombat:AddToggle(L("auto_combat"), false, function(s) CombC.Enabled = s; SavedState.AutoCombat = s; SaveConfig() end)
    restoreToggle(CombC, "AutoCombat", t, false)
    TabCombat:AddSlider(L("m1_delay"), 0.1, 1.0, CombC.M1Delay or 0.3, function(v) CombC.M1Delay = v; SavedState.M1Delay = v; SaveConfig() end, 0.1)
end
local hitboxSlider
local devZoneUnlocked = false
if HitC then
    local t = TabCombat:AddToggle(L("hitbox"), false, function(s) HitC.Enabled = s; SavedState.Hitbox = s; SaveConfig() end)
    restoreToggle(HitC, "Hitbox", t, false)
    hitboxSlider = TabCombat:AddSlider(L("hitbox_size"), 35, 500, HitC.Size or 35, function(v) HitC.Size = v; SavedState.HitboxSize = v; SaveConfig() end, 1)
    task.defer(function() pcall(function() if hitboxSlider.Instance then hitboxSlider.Instance.Visible = false end; if hitboxSlider.Frame then hitboxSlider.Frame.Visible = false end end) end)
end
if AttackAllC then
    TabCombat:AddSection(L("attack_distance"))
    local t = TabCombat:AddToggle(L("attack_distance"), false, function(s) AttackAllC.Enabled = s; SavedState.AttackAll = s; SaveConfig() end)
    restoreToggle(AttackAllC, "AttackAll", t, false)
    TabCombat:AddSlider(L("hitbox_size"), 10, 50, AttackAllC.Size or 20, function(v) AttackAllC.Size = v; SavedState.AttackAllSize = v; SaveConfig() end, 1)
    TabCombat:AddDropdown(L("select_element"), SharedElements, AttackAllC.SelectedElement or "energy", function(v) AttackAllC.SelectedElement = v; SavedState.AttackAllElement = v; SaveConfig() end)
    TabCombat:AddInfo(L("attack_all_warn"))
end
if TouchTPC then
    TabCombat:AddSection("UTILIDADES MÓVILES")
    local t = TabCombat:AddToggle(L("touch_tp"), false, function(s) if TouchTPC.SetEnabled then TouchTPC.SetEnabled(s) end; SavedState.TouchTP = s; SaveConfig() end)
    restoreToggle(TouchTPC, "TouchTP", t, false)
end
if EspC then
    local t1 = TabVisual:AddToggle(L("esp"), false, function(s) EspC.Enabled = s; SavedState.ESP = s; SaveConfig() end)
    restoreToggle(EspC, "ESP", t1, false)
    TabVisual:AddToggle(L("boxes"), false, function(s) EspC.Boxes = s end)
    TabVisual:AddToggle(L("tracers"), false, function(s) EspC.Tracers = s end)
    TabVisual:AddToggle(L("health"), false, function(s) EspC.HealthBar = s end)
end
if MoveC then
    local t = TabMovement:AddToggle(L("speed"), false, function(s) MoveC.SpeedEnabled = s; SavedState.Speed = s; SaveConfig() end)
    restoreToggle(MoveC, "Speed", t, false)
    TabMovement:AddSlider(L("speed_val"), 16, 200, MoveC.Speed or 60, function(v) MoveC.Speed = v; SavedState.SpeedVal = v; SaveConfig() end, 1)
    local tj = TabMovement:AddToggle(L("jump"), false, function(s) MoveC.JumpEnabled = s; SavedState.Jump = s; SaveConfig() end)
    restoreToggle(MoveC, "Jump", tj, false)
    TabMovement:AddSlider(L("jump_val"), 50, 300, MoveC.JumpPower or 100, function(v) MoveC.JumpPower = v; SavedState.JumpVal = v; SaveConfig() end, 1)
end
if FarmC then
    TabFarm:AddSection("AUTO FARM")
    local t = TabFarm:AddToggle(L("farm_players"), false, function(s) FarmC.Enabled = s; SavedState.Farm = s; SaveConfig() end)
    restoreToggle(FarmC, "Farm", t, false)
    TabFarm:AddDropdown(L("select_element"), SharedElements, FarmC.SelectedElement or "energy", function(v) FarmC.SelectedElement = v; SavedState.FarmElement = v; SaveConfig() end)
    TabFarm:AddInfo(L("farm_desc"))
end
if SurvivalFarmC then
    TabFarm:AddSection("SURVIVAL MODE")
    local survToggle = TabFarm:AddToggle("Farm Survival", false, function(s)
        if s and game.PlaceId == 7243409883 then
            Window:Notify({Title = "Survival", Content = "Ve al modo Supervivencia primero.", Type = "error", Duration = 5})
            if survToggle and survToggle.Set then survToggle:Set(false) end
            return
        end
        SurvivalFarmC.Enabled = s
        SavedState.Survival = s
        SaveConfig()
    end)
    if SavedState.Survival and game.PlaceId ~= 7243409883 then
        SurvivalFarmC.Enabled = true
        if survToggle and survToggle.Set then survToggle:Set(true) end
    end
    TabFarm:AddInfo("Farm de NPCs en supervivencia. AttackAll + Hitbox apuntan solo a NPCs mientras está activo.")
end
if HopC then
    TabConfig:AddSection("SEGURIDAD DE SESIÓN")
    local t = TabConfig:AddToggle("AUTO SERVER HOP", false, function(s) HopC.Enabled = s; SavedState.ServerHop = s; SaveConfig() end)
    restoreToggle(HopC, "ServerHop", t, false)
    TabConfig:AddSlider("TIEMPO (MIN)", 5, 60, (HopC.HopTime and HopC.HopTime / 60) or 20, function(v) HopC.HopTime = v * 60; SavedState.HopTime = v; SaveConfig() end, 1)
end
if NoRobuxC then
    TabConfig:AddSection("SEGURIDAD EXTRA")
    local t = TabConfig:AddToggle(L("no_robux"), true, function(s) NoRobuxC.Enabled = s; SavedState.NoRobux = s; SaveConfig() end)
end
if NoPopUpsC then
    local t = TabConfig:AddToggle(L("no_popups"), true, function(s) NoPopUpsC.Enabled = s; SavedState.NoPopUps = s; SaveConfig() end)
end
TabConfig:AddSection("CONFIGURACIÓN")
TabConfig:AddButton(L("save_cfg"), function() SaveConfig(); Window:Notify({Title = "Config", Content = "Guardada.", Type = "success", Duration = 3}) end)
TabConfig:AddButton(L("del_cfg"), function() DeleteConfig(); Window:Notify({Title = "Config", Content = "Borrada.", Type = "info", Duration = 4}) end)
TabConfig:AddSection("DATA SCRAPING")
local webhookBox = TabConfig:AddTextbox(L("webhook_url"), SavedState.WebhookURL or "", "https://discord.com/api/webhooks/...", function(txt)
    SavedState.WebhookURL = txt
    SaveConfig()
    if ScraperC and ScraperC.WebhookURL then ScraperC.WebhookURL = txt end
end)
if ScraperC then
    local t = TabConfig:AddToggle("DISCORD SCRAPER", true, function(s) ScraperC.Enabled = s; SavedState.Scraper = s; SaveConfig() end)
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
print("[DeepBlue] Hub V" .. SCRIPT_VERSION .. " cargado.")
