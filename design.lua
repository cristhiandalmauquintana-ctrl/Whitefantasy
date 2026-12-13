--[[
================================================================================
  DEEP BLUE HUB  -  UI LIBRARY   (design.lua  v5.1  "Crystal Edition")
  Tema cristal afilado (por defecto): bordes rectos, esquinas en punta en X, grietas
  de luz y emblema de cristal. El tema "ocean" (suave, con ballena) sigue disponible.
  Tema oceano profundo: azules oscuros, burbujas, rayos de luz, olas animadas y
  una ballena chibi como mascota. Al abrir, la pantalla se oscurece y el logo
  de Deep Blue Hub aparece poco a poco (dibujado con codigo, sin imagenes).
  Todo son Frames animados con TweenService. Un clic salta la intro.

  USO RAPIDO
  ----------
  local UI = loadstring(game:HttpGet("URL/design.lua"))()

  local Window = UI.CreateWindow({
      Title     = "DEEP BLUE HUB",
      Subtitle  = "DEEP OCEAN EDITION",    -- opcional: si no lo pones, usa el del tema
      ToggleKey = Enum.KeyCode.RightShift, -- mostrar / ocultar
      LogEvents = true,                    -- pildora inferior con cada accion
      Resizable = true,
      Intro     = true,                    -- false = sin intro del logo
      Theme     = "xmas",                  -- "xmas" (por defecto) | "auto" | "ocean" | "fall" | "pastel"
  })

  local Main = Window:CreateTab("MAIN")
  Main:AddSection("AUTOMATION")
  local t = Main:AddToggle("Auto Farm", false, function(v) end)   -- t:Set(true) / t:Get()
  Main:AddSlider("WalkSpeed", 16, 200, 16, function(v) end, 1)    -- (texto,min,max,def,cb,step,sufijo)
  Main:AddButton("Splash", function() end)
  Main:AddDropdown("Modo", {"A","B","C"}, "A", function(v) end)   -- 5to arg true = multiple
  Main:AddKeybind("Tecla", Enum.KeyCode.F, function() end)
  Main:AddTextbox("Nombre", "", "escribe...", function(txt, enter) end)
  Main:AddInfo("Titulo", "texto largo...")   -- tambien AddLabel(texto) / AddParagraph(t, c)
  Main:AddDivider()

  Window:Notify({Title = "Hola", Content = "Mensaje", Duration = 4, Type = "success"})
  -- Type: "info" | "success" | "warning" | "error"
  Window:Toggle() / :Minimize() / :Restore() / :SetTitle() / :Destroy()
  Window:WaitIntro()   -- espera a que termine la intro (antes de cargar otros modulos)

  local Farm = UI.CreateFarmPanel(function() print("DETENER") end)
  Farm:UpdateUI(hp, maxHp, kills, diamonds, souls, fps)

  UI.Demo()  -> ventana de ejemplo.
  Para quitar la intro globalmente:  UI.Intro = false
================================================================================
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local TextService = game:GetService("TextService")
local GuiService = game:GetService("GuiService")
local UIS = UserInputService

local rng = Random.new()
local UI_Library = { Version = "5.1.0" }

--------------------------------------------------------------------------
-- PALETA CHIBI
--------------------------------------------------------------------------
local function rgb(r, g, b)
	return Color3.fromRGB(r, g, b)
end

local C = {
	Plum = rgb(88, 56, 108),
	PlumSoft = rgb(150, 118, 170),
	Pink = rgb(255, 128, 176),
	PinkDark = rgb(214, 84, 138),
	PinkLight = rgb(255, 200, 224),
	Lav = rgb(190, 160, 255),
	LavLight = rgb(232, 220, 255),
	Sky = rgb(126, 200, 255),
	Mint = rgb(120, 226, 184),
	MintDark = rgb(64, 168, 128),
	Lemon = rgb(255, 222, 110),
	Peach = rgb(255, 178, 140),
	Red = rgb(255, 96, 110),
	RedDark = rgb(196, 56, 78),
	Frog = rgb(132, 222, 112),
	FrogDark = rgb(58, 140, 78),
	Belly = rgb(222, 248, 196),
	Ink = rgb(88, 56, 108),
	Hi = rgb(214, 84, 138),
}
local WHITE = Color3.new(1, 1, 1)
local SURF, EDGE, FOCUS = WHITE, WHITE, WHITE -- superficie / borde / foco (cambian con el tema)
local SHARP = false -- (legado) siempre false: el tema cristal fue eliminado
local GLASS, ROUND = 0, 1 -- transparencia y redondeo extra del tema
local CONFETTI = { C.Pink, C.Lav, C.Sky, C.Mint, C.Lemon, C.Peach }

local FONT = Enum.Font.FredokaOne
local FONT_BODY = Enum.Font.GothamMedium

local EASE_BACK = Enum.EasingStyle.Back
local function fontNamed(n, fb)
	local ok, f = pcall(function()
		return Enum.Font[n]
	end)
	return (ok and f) or fb
end
local OUT = Enum.EasingDirection.Out
local IN = Enum.EasingDirection.In

--------------------------------------------------------------------------
-- UTILIDADES
--------------------------------------------------------------------------
local function new(class, props, parent)
	local o = Instance.new(class)
	if props then
		for k, v in pairs(props) do
			o[k] = v
		end
	end
	if parent then
		o.Parent = parent
	end
	return o
end

local function corner(o, r)
	if type(r) == "number" then
		r = UDim.new(0, r)
	end
	if SHARP then
		r = UDim.new(0, 0)
	end
	r = r or UDim.new(0, 8)
	if ROUND ~= 1 and r.Scale == 0 then
		r = UDim.new(0, math.floor(r.Offset * ROUND))
	end
	return new("UICorner", { CornerRadius = r }, o)
end

local function stroke(o, color, thickness, transparency)
	if SHARP then
		thickness = math.min(thickness or 1, 1.5)
		if color == WHITE then
			color = Color3.fromRGB(170, 232, 255)
		end
	end
	return new("UIStroke", {
		Color = color or C.Pink,
		Thickness = thickness or 1,
		Transparency = transparency or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	}, o)
end

local function grad(o, props)
	return new("UIGradient", props, o)
end

local function cseq(...)
	local cols = { ... }
	local n = #cols
	if n == 1 then
		return ColorSequence.new(cols[1])
	end
	local k = {}
	for i, c in ipairs(cols) do
		k[i] = ColorSequenceKeypoint.new((i - 1) / (n - 1), c)
	end
	return ColorSequence.new(k)
end

local function nsq(points)
	local k = {}
	for i, p in ipairs(points) do
		k[i] = NumberSequenceKeypoint.new(p[1], p[2])
	end
	return NumberSequence.new(k)
end

--------------------------------------------------------------------------
-- TEMAS: "pastel" (clasico) | "xmas" (Navidad) | "fall" (Otono) | "auto"
-- Edicion Navidad: "xmas" es el tema por defecto ("auto" tambien apunta a el).
-- El tema "crystal" fue eliminado.
-- Los colores se aplican al crear la ventana (CreateWindow({Theme = "xmas"})).
-- Tambien: UI_Library.Theme = "fall"  o  getgenv().FroggyTheme = "xmas"
--------------------------------------------------------------------------
local BASE = {}
for k, v in pairs(C) do
	BASE[k] = v
end
local NOTIFY_COLORS = {}
local RAINBOW, BG_SEQ, CANDY, BLOB_SEQ, STOP_SEQ, TRACK_A, TRACK_B
local CUR_THEME

local THEMES = {
	ocean = {
		Subtitle = "DEEP OCEAN EDITION",
		Decor = "ocean",
		Surf = rgb(6, 20, 52),
		Edge = rgb(34, 92, 172),
		Focus = rgb(20, 56, 118),
		C = {
			Plum = rgb(224, 241, 255),
			PlumSoft = rgb(126, 170, 218),
			Pink = rgb(64, 196, 255),
			PinkDark = rgb(8, 78, 168),
			PinkLight = rgb(24, 66, 134),
			Lav = rgb(72, 124, 244),
			LavLight = rgb(10, 34, 80),
			Sky = rgb(112, 216, 255),
			Mint = rgb(66, 224, 204),
			MintDark = rgb(20, 130, 134),
			Lemon = rgb(255, 214, 112),
			Peach = rgb(92, 152, 255),
			Red = rgb(255, 98, 122),
			RedDark = rgb(170, 40, 72),
			Ink = rgb(6, 22, 58),
			Hi = rgb(132, 224, 255),
		},
		Confetti = { "Pink", "Sky", "Mint", "Lav", "Peach", "Lemon" },
		Rainbow = { "Pink", "Lav", "Mint", "Sky", "Lav", "Pink" },
		BG = { rgb(3, 14, 46), rgb(6, 30, 82), rgb(3, 12, 40) },
		Candy = { rgb(66, 208, 255), rgb(28, 118, 232) },
		Blob = { rgb(40, 172, 255), rgb(72, 112, 242) },
		Stop = { rgb(255, 112, 132), rgb(200, 52, 82) },
		TrackA = rgb(18, 46, 98),
		TrackB = rgb(16, 40, 90),
	},
	pastel = {
		Subtitle = "200 MEMBERS EDITION",
		Decor = "bubbles",
		C = {},
		Confetti = { "Pink", "Lav", "Sky", "Mint", "Lemon", "Peach" },
		Rainbow = { "Pink", "Lav", "Sky", "Mint", "Lemon", "Pink" },
		BG = { rgb(255, 242, 250), rgb(243, 232, 255), rgb(224, 238, 255) },
		Candy = { rgb(255, 160, 196), rgb(255, 118, 168) },
		Blob = { rgb(255, 150, 190), rgb(255, 184, 150) },
		Stop = { rgb(255, 130, 140), rgb(255, 84, 100) },
		TrackA = rgb(226, 216, 240),
		TrackB = rgb(232, 222, 246),
	},
	xmas = {
		Subtitle = "MERRY CHRISTMAS",
		Decor = "snow",
		Glass = 1, -- ventana y paneles semitransparentes
		Round = 1.4, -- esquinas mas redondeadas
		C = {
			Plum = rgb(34, 52, 46),
			PlumSoft = rgb(96, 124, 114),
			Pink = rgb(198, 34, 56),
			PinkDark = rgb(128, 18, 40),
			PinkLight = rgb(242, 176, 186),
			Lav = rgb(26, 124, 86),
			LavLight = rgb(204, 232, 218),
			Sky = rgb(150, 206, 236),
			Mint = rgb(44, 152, 100),
			MintDark = rgb(18, 98, 64),
			Lemon = rgb(246, 196, 82),
			Peach = rgb(242, 160, 120),
			Red = rgb(214, 40, 58),
			RedDark = rgb(128, 18, 40),
			Snow = rgb(246, 251, 255),
			SnowShade = rgb(168, 200, 230),
		},
		Confetti = { "Pink", "Mint", "Lemon", "Sky", "Lav", "Peach" },
		Rainbow = { "Pink", "Lemon", "Mint", "Pink", "Lemon", "Mint" },
		BG = { rgb(236, 248, 250), rgb(222, 240, 236), rgb(246, 232, 236) },
		Candy = { rgb(220, 62, 80), rgb(150, 24, 46) },
		Blob = { rgb(210, 50, 70), rgb(246, 196, 82) },
		Stop = { rgb(222, 80, 90), rgb(150, 24, 46) },
		TrackA = rgb(214, 226, 222),
		TrackB = rgb(226, 214, 218),
	},
	fall = {
		Subtitle = "AUTUMN EDITION",
		Decor = "leaves",
		C = {
			Plum = rgb(86, 52, 36),
			PlumSoft = rgb(152, 118, 98),
			Pink = rgb(238, 128, 48),
			PinkDark = rgb(186, 86, 28),
			PinkLight = rgb(255, 214, 172),
			Lav = rgb(196, 142, 92),
			LavLight = rgb(246, 230, 208),
			Sky = rgb(166, 194, 164),
			Mint = rgb(148, 188, 88),
			MintDark = rgb(94, 132, 52),
			Lemon = rgb(250, 204, 84),
			Peach = rgb(240, 160, 120),
			Red = rgb(214, 84, 60),
			RedDark = rgb(160, 52, 36),
		},
		Confetti = { "Pink", "Lemon", "Red", "Mint", "Lav", "Peach" },
		Rainbow = { "Pink", "Lemon", "Red", "Mint", "Lav", "Pink" },
		BG = { rgb(255, 247, 234), rgb(251, 235, 214), rgb(240, 226, 200) },
		Candy = { rgb(246, 156, 76), rgb(206, 100, 34) },
		Blob = { rgb(238, 130, 52), rgb(250, 182, 74) },
		Stop = { rgb(228, 104, 72), rgb(184, 58, 40) },
		TrackA = rgb(238, 226, 210),
		TrackB = rgb(232, 220, 202),
	},
}

local function resolveTheme(name)
	name = type(name) == "string" and string.lower(name) or "auto"
	if name == "christmas" or name == "navidad" then
		name = "xmas"
	elseif name == "autumn" or name == "otono" then
		name = "fall"
	end
	if name == "auto" then
		name = "xmas"
	end
	if not THEMES[name] then
		name = "xmas"
	end
	return name
end

local function applyTheme(name)
	name = resolveTheme(name)
	local T = THEMES[name]
	for k, v in pairs(BASE) do
		C[k] = v
	end
	for k, v in pairs(T.C) do
		C[k] = v
	end
	if not T.C.Ink then
		C.Ink = C.Plum
	end
	if not T.C.Hi then
		C.Hi = C.PinkDark
	end
	SURF, EDGE, FOCUS = T.Surf or WHITE, T.Edge or WHITE, T.Focus or WHITE
	SHARP = T.Sharp == true
	GLASS, ROUND = T.Glass or 0, T.Round or 1
	FONT = T.Font and fontNamed(T.Font, Enum.Font.GothamBold) or Enum.Font.FredokaOne
	FONT_BODY = T.FontBody and fontNamed(T.FontBody, Enum.Font.GothamMedium) or Enum.Font.GothamMedium
	EASE_BACK = SHARP and Enum.EasingStyle.Quint or Enum.EasingStyle.Back
	for i = #CONFETTI, 1, -1 do
		CONFETTI[i] = nil
	end
	for i, k in ipairs(T.Confetti) do
		CONFETTI[i] = C[k]
	end
	local r = {}
	for i, k in ipairs(T.Rainbow) do
		r[i] = C[k]
	end
	RAINBOW = cseq(table.unpack(r))
	BG_SEQ = cseq(table.unpack(T.BG))
	CANDY = cseq(table.unpack(T.Candy))
	BLOB_SEQ = cseq(table.unpack(T.Blob))
	STOP_SEQ = cseq(table.unpack(T.Stop))
	TRACK_A, TRACK_B = T.TrackA, T.TrackB
	NOTIFY_COLORS.info = C.Sky
	NOTIFY_COLORS.success = C.Mint
	NOTIFY_COLORS.warning = C.Lemon
	NOTIFY_COLORS.error = C.Red
	T.Name = name
	CUR_THEME = T
	return T
end

local function themeRequest(cfgTheme)
	if cfgTheme ~= nil then
		return cfgTheme
	end
	if UI_Library.Theme ~= nil then
		return UI_Library.Theme
	end
	local ok, v = pcall(function()
		return getgenv and (getgenv().DeepBlueTheme or getgenv().FroggyTheme)
	end)
	return ok and v or nil
end

UI_Library.Themes = { "xmas", "auto", "ocean", "fall", "pastel" }
function UI_Library.SetTheme(name)
	UI_Library.Theme = name
	return applyTheme(name).Name
end
function UI_Library.GetTheme()
	return CUR_THEME and CUR_THEME.Name or "xmas"
end
applyTheme(themeRequest(nil))

local function clampN(x, a, b)
	if a > b then
		a, b = b, a
	end
	return math.max(a, math.min(b, x))
end

local function tween(o, t, props, style, dir)
	local tw = TweenService:Create(
		o,
		TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or OUT),
		props
	)
	tw:Play()
	return tw
end

local function cleanup(x)
	pcall(function()
		local t = typeof(x)
		if t == "RBXScriptConnection" then
			x:Disconnect()
		elseif t == "Instance" then
			if x:IsA("TweenBase") then
				x:Cancel()
			else
				x:Destroy()
			end
		elseif t == "function" then
			x()
		elseif t == "table" and type(x.Destroy) == "function" then
			x:Destroy()
		end
	end)
end

local function newMaid()
	local m = { items = {}, dead = false }
	function m:Add(x)
		if self.dead then
			cleanup(x)
		else
			self.items[#self.items + 1] = x
		end
		return x
	end
	function m:Destroy()
		self.dead = true
		local items = self.items
		self.items = {}
		for i = #items, 1, -1 do
			cleanup(items[i])
		end
	end
	return m
end

local function loopTween(maid, o, t, props, style, reverse, dir)
	local tw = TweenService:Create(
		o,
		TweenInfo.new(t, style or Enum.EasingStyle.Sine, dir or Enum.EasingDirection.InOut, -1, reverse ~= false),
		props
	)
	tw:Play()
	if maid then
		maid:Add(tw)
	end
	return tw
end

local function fire(cb, ...)
	if type(cb) == "function" then
		task.spawn(cb, ...)
	end
end

local function viewport()
	local cam = workspace.CurrentCamera
	return cam and cam.ViewportSize or Vector2.new(1280, 720)
end

local function isPress(input)
	return input.UserInputType == Enum.UserInputType.MouseButton1
		or input.UserInputType == Enum.UserInputType.Touch
end

local function pointerPos(input)
	local inset = GuiService:GetGuiInset()
	return Vector2.new(input.Position.X, input.Position.Y + inset.Y)
end

-- gethui() -> CoreGui -> PlayerGui
local function mountGui(gui)
	local getters = {
		function()
			return gethui and gethui()
		end,
		function()
			return game:GetService("CoreGui")
		end,
		function()
			return Players.LocalPlayer:WaitForChild("PlayerGui")
		end,
	}
	for _, get in ipairs(getters) do
		local ok, p = pcall(get)
		if ok and p then
			local ok2 = pcall(function()
				gui.Parent = p
			end)
			if ok2 and gui.Parent == p then
				return p
			end
		end
	end
	error("[DeepBlueHub] no se pudo montar la interfaz en ningun contenedor")
end

local function mkText(parent, str, size, color, font, props)
	local l = new("TextLabel", {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = str,
		TextSize = size,
		TextColor3 = color or C.Plum,
		Font = font or FONT,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Center,
		Size = UDim2.fromScale(1, 1),
	})
	if props then
		for k, v in pairs(props) do
			l[k] = v
		end
	end
	l.Parent = parent
	return l
end

local function hover(maid, obj, onIn, onOut)
	maid:Add(obj.MouseEnter:Connect(onIn))
	maid:Add(obj.MouseLeave:Connect(onOut))
end

local function decimalsOf(step)
	local s = string.format("%.6f", step):gsub("0+$", "")
	local dot = s:find("%.")
	if not dot then
		return 0
	end
	return #s - dot
end

local function fmtNum(n)
	n = math.floor((tonumber(n) or 0) + 0.5)
	local s = tostring(math.abs(n))
	local out = s:reverse():gsub("(%d%d%d)", "%1,"):reverse()
	if out:sub(1, 1) == "," then
		out = out:sub(2)
	end
	return (n < 0 and "-" or "") .. out
end

--------------------------------------------------------------------------
-- DECORACION: confeti, destellos, burbujas
--------------------------------------------------------------------------
local function burst(parent, x, y, count, spread, colors, zi)
	colors = colors or CONFETTI
	for _ = 1, count do
		local sz = rng:NextInteger(5, 10)
		local p = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(sz, sz),
			Rotation = rng:NextInteger(0, 90),
			BackgroundColor3 = colors[rng:NextInteger(1, #colors)],
			BorderSizePixel = 0,
			ZIndex = zi or 20,
		}, parent)
		if rng:NextNumber() < 0.5 then
			corner(p, UDim.new(0.5, 0))
		end
		local a = rng:NextNumber() * math.pi * 2
		local d = spread * (0.45 + rng:NextNumber() * 0.8)
		local dur = 0.55 + rng:NextNumber() * 0.45
		tween(p, dur, {
			Position = UDim2.fromOffset(x + math.cos(a) * d, y + math.sin(a) * d - spread * 0.25),
			Rotation = p.Rotation + 200,
			BackgroundTransparency = 1,
			Size = UDim2.fromOffset(2, 2),
		}, Enum.EasingStyle.Quad)
		task.delay(dur + 0.05, function()
			p:Destroy()
		end)
	end
end

-- Destello de 4 puntas con UIScale (0 = invisible)
local function buildSparkle(parent, size, color)
	local f = new("Frame", {
		Size = UDim2.fromOffset(size, size),
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundTransparency = 1,
		ZIndex = 8,
	}, parent)
	local sc = new("UIScale", { Scale = 0 }, f)
	local h = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(1, 0, 0, 3),
		BackgroundColor3 = color or WHITE,
		BorderSizePixel = 0,
	}, f)
	corner(h, UDim.new(0.5, 0))
	grad(h, { Transparency = nsq({ { 0, 1 }, { 0.5, 0 }, { 1, 1 } }) })
	local v = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.new(0, 3, 1, 0),
		BackgroundColor3 = color or WHITE,
		BorderSizePixel = 0,
	}, f)
	corner(v, UDim.new(0.5, 0))
	grad(v, { Rotation = 90, Transparency = nsq({ { 0, 1 }, { 0.5, 0 }, { 1, 1 } }) })
	return f, sc
end

local function twinkle(maid, sc, period, delay)
	task.delay(delay or 0, function()
		if maid.dead then
			return
		end
		loopTween(maid, sc, period / 2, { Scale = 1 }, Enum.EasingStyle.Sine, true)
	end)
end

-- burbujas pastel que suben en bucle
local function floatBubbles(maid, parent, n, zi)
	for _ = 1, n do
		local s = rng:NextInteger(10, 34)
		local x = rng:NextNumber()
		local b = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(x, 0, 1.1, 0),
			Size = UDim2.fromOffset(s, s),
			BackgroundColor3 = CONFETTI[rng:NextInteger(1, #CONFETTI)],
			BackgroundTransparency = rng:NextNumber(0.6, 0.82),
			BorderSizePixel = 0,
			ZIndex = zi or 2,
		}, parent)
		corner(b, UDim.new(0.5, 0))
		stroke(b, WHITE, 1.5, 0.4)
		local dur = rng:NextNumber(7, 13)
		task.delay(rng:NextNumber(0, 6), function()
			if maid.dead then
				return
			end
			local tw = TweenService:Create(
				b,
				TweenInfo.new(dur, Enum.EasingStyle.Linear, OUT, -1, false),
				{ Position = UDim2.new(x, 0, -0.1, 0) }
			)
			tw:Play()
			maid:Add(tw)
		end)
	end
end

-- nieve que cae en bucle
local function snowfall(maid, parent, n, zi)
	for _ = 1, n do
		local s = rng:NextInteger(4, 9)
		local x = rng:NextNumber(0.02, 0.98)
		local drift = rng:NextNumber(-0.06, 0.06)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(x, 0, -0.08, 0),
			Size = UDim2.fromOffset(s, s),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = rng:NextNumber(0.05, 0.3),
			BorderSizePixel = 0,
			ZIndex = zi or 2,
		}, parent)
		corner(f, UDim.new(0.5, 0))
		stroke(f, C.Sky, 1, 0.55)
		local dur = rng:NextNumber(6, 12)
		task.delay(rng:NextNumber(0, 8), function()
			if maid.dead then
				return
			end
			local tw = TweenService:Create(
				f,
				TweenInfo.new(dur, Enum.EasingStyle.Linear, OUT, -1, false),
				{ Position = UDim2.new(x + drift, 0, 1.08, 0) }
			)
			tw:Play()
			maid:Add(tw)
		end)
	end
end

-- hojas de otono que caen girando
local function fallingLeaves(maid, parent, n, zi)
	local cols = { C.Pink, C.Lemon, C.Red, C.Peach, C.Mint }
	for _ = 1, n do
		local w = rng:NextInteger(10, 16)
		local x = rng:NextNumber(0.02, 0.98)
		local drift = rng:NextNumber(-0.12, 0.12)
		local r0 = rng:NextInteger(0, 360)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(x, 0, -0.08, 0),
			Size = UDim2.fromOffset(w, math.floor(w * 0.6)),
			Rotation = r0,
			BackgroundColor3 = cols[rng:NextInteger(1, #cols)],
			BackgroundTransparency = rng:NextNumber(0.1, 0.35),
			BorderSizePixel = 0,
			ZIndex = zi or 2,
		}, parent)
		corner(f, UDim.new(0.5, 0))
		stroke(f, C.PinkDark, 1, 0.5)
		local dur = rng:NextNumber(7, 13)
		task.delay(rng:NextNumber(0, 8), function()
			if maid.dead then
				return
			end
			local tw = TweenService:Create(
				f,
				TweenInfo.new(dur, Enum.EasingStyle.Linear, OUT, -1, false),
				{ Position = UDim2.new(x + drift, 0, 1.08, 0), Rotation = r0 + 300 }
			)
			tw:Play()
			maid:Add(tw)
		end)
	end
end

-- guirnalda de luces que parpadean en el borde superior de la ventana
local function stringLights(maid, win, n)
	local holder = new("Frame", {
		Name = "Lights",
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(16, 0),
		Size = UDim2.new(1, -32, 0, 16),
		ZIndex = 14,
	}, win)
	new("Frame", {
		Position = UDim2.fromOffset(0, 2),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = C.MintDark,
		BorderSizePixel = 0,
		ZIndex = 14,
	}, holder)
	local cols = { C.Red, C.Lemon, C.Mint, C.Sky }
	for i = 1, n do
		local b = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new((i - 0.5) / n, 0, 0, 3),
			Size = UDim2.fromOffset(8, 11),
			BackgroundColor3 = cols[(i - 1) % #cols + 1],
			BorderSizePixel = 0,
			ZIndex = 15,
		}, holder)
		corner(b, UDim.new(0.5, 0))
		stroke(b, WHITE, 1, 0.2)
		task.delay(rng:NextNumber(0, 1.2), function()
			if maid.dead then
				return
			end
			loopTween(maid, b, rng:NextNumber(0.6, 1.1), { BackgroundTransparency = 0.55 }, Enum.EasingStyle.Sine, true)
		end)
	end
end

--------------------------------------------------------------------------
-- NAVIDAD: nieve acumulada, bastones de caramelo y luces enredadas
--------------------------------------------------------------------------
-- monton de nieve en una esquina ("bl"|"br"|"tl"|"tr") con sombra, degradado y brillo
local function snowPile(maid, parent, side, z, w, h)
	local right = side == "br" or side == "tr"
	local top = side == "tl" or side == "tr"
	local holder = new("Frame", {
		Name = "SnowPile_" .. side,
		AnchorPoint = Vector2.new(right and 1 or 0, top and 0 or 1),
		Position = UDim2.new(right and 1 or 0, 0, top and 0 or 1, 0),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
		ZIndex = z,
	}, parent)
	local lumps = { { -0.02, 1.0, 1.7 }, { 0.44, 0.62, 1.15 }, { 0.82, 0.42, 0.75 } }
	local mid = C.SnowShade:Lerp(C.Snow, 0.55)
	for _, L in ipairs(lumps) do
		local lw, lh = math.floor(w * L[2]), math.floor(h * L[3] * 2)
		local px = right and (1 - L[1]) or L[1]
		local function ell(extra, col, tr, zo, dy)
			local e = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(px, 0, top and 0 or 1, dy or 0),
				Size = UDim2.fromOffset(lw + extra, lh + extra),
				BackgroundColor3 = col,
				BackgroundTransparency = tr,
				BorderSizePixel = 0,
				ZIndex = z + zo,
			}, holder)
			corner(e, UDim.new(0.5, 0))
			return e
		end
		ell(10, C.SnowShade, 0.6, 0, top and 3 or -3) -- sombra suave
		local body = ell(0, C.Snow, 0.02, 1)
		grad(body, { Rotation = top and -90 or 90, Color = ColorSequence.new(C.Snow, mid) })
		local crest = (lh / 2 - lh * 0.1)
		local hl = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(px, 0, top and 0 or 1, top and crest or -crest),
			Size = UDim2.fromOffset(math.floor(lw * 0.45), math.max(2, math.floor(lh * 0.08))),
			BackgroundColor3 = WHITE,
			BackgroundTransparency = 0.2,
			BorderSizePixel = 0,
			ZIndex = z + 2,
		}, holder)
		corner(hl, UDim.new(0.5, 0))
		task.delay(rng:NextNumber(0, 1.5), function()
			if not maid.dead then
				loopTween(maid, hl, rng:NextNumber(1.4, 2.4), { BackgroundTransparency = 0.6 }, Enum.EasingStyle.Sine, true)
			end
		end)
	end
	return holder
end

-- franjas rojas y blancas con UIGradient de cortes duros
local function stripeGrad(o, n, rot)
	local k = {}
	for i = 0, n - 1 do
		local col = (i % 2 == 0) and C.Snow or C.Red
		k[#k + 1] = ColorSequenceKeypoint.new(i == 0 and 0 or i / n, col)
		k[#k + 1] = ColorSequenceKeypoint.new(i == n - 1 and 1 or (i + 1) / n - 0.002, col)
	end
	return grad(o, { Rotation = rot or 55, Color = ColorSequence.new(k) })
end

-- baston de caramelo "enterrado": su base queda bajo el borde y el monton de nieve la cubre
local function candyCane(parent, h, x, fromRight, rot, dir, z)
	local root = new("Frame", {
		Name = "CandyCane",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(fromRight and 1 or 0, fromRight and -x or x, 1, 10),
		Size = UDim2.fromOffset(16, h),
		Rotation = rot,
		BackgroundTransparency = 1,
		ZIndex = z,
	}, parent)
	local function piece(px, py, pw, ph)
		local p = new("Frame", {
			Position = UDim2.fromOffset(px, py),
			Size = UDim2.fromOffset(pw, ph),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = z,
		}, root)
		corner(p, UDim.new(0.5, 0))
		stroke(p, C.RedDark, 1, 0.55)
		stripeGrad(p, 8, 55)
		return p
	end
	local xs = dir == 1 and 10 or 0
	local xd = dir == 1 and 0 or 10
	piece(xs, 4, 6, h - 4) -- tallo
	piece(0, 0, 16, 7) -- curva superior
	piece(xd, 2, 6, 11) -- punta del gancho
	return root
end

-- luces de navidad enredadas sobre un elemento (cable ondulado + focos que parpadean)
local function tangleLights(maid, row, h)
	local holder = new("Frame", {
		Name = "TangledLights",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 6,
	}, row)
	local cols = { C.Red, C.Lemon, C.Mint, C.Sky }
	local N = 16
	local function strand(baseY, phase, flip)
		local prev = baseY + math.sin(phase) * 4
		for i = 1, N do
			local y = baseY + math.sin(phase + i * 1.15) * 4
			local seg = new("Frame", {
				AnchorPoint = Vector2.new(0, 0.5),
				Position = UDim2.new((i - 1) / N, 0, 0, prev),
				Size = UDim2.new(1 / N + 0.008, 0, 0, 2),
				Rotation = math.deg(math.atan2(y - prev, 28)),
				BackgroundColor3 = C.MintDark,
				BorderSizePixel = 0,
				ZIndex = 6,
			}, holder)
			if i % 2 == 0 then
				local bulb = new("Frame", {
					AnchorPoint = Vector2.new(0.5, flip and 1 or 0),
					Position = UDim2.new((i - 0.5) / N, 0, 0, y + (flip and -1 or 1)),
					Size = UDim2.fromOffset(7, 9),
					BackgroundColor3 = cols[(i / 2 + (flip and 1 or 0)) % #cols + 1],
					BorderSizePixel = 0,
					ZIndex = 7,
				}, holder)
				corner(bulb, UDim.new(0.5, 0))
				stroke(bulb, WHITE, 1, 0.3)
				task.delay(rng:NextNumber(0, 1.2), function()
					if not maid.dead and bulb.Parent then
						loopTween(maid, bulb, rng:NextNumber(0.6, 1.1), { BackgroundTransparency = 0.55 }, Enum.EasingStyle.Sine, true)
					end
				end)
			end
			prev = y
		end
	end
	strand(3, rng:NextNumber(0, 6), false)
	strand(h - 6, rng:NextNumber(0, 6), true)
	-- cable suelto que cuelga del extremo
	local tail = new("Frame", {
		Position = UDim2.new(1, -6, 0, 6),
		Size = UDim2.fromOffset(2, 16),
		BackgroundColor3 = C.MintDark,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, holder)
	local tb = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, -1),
		Size = UDim2.fromOffset(7, 9),
		BackgroundColor3 = C.Lemon,
		BorderSizePixel = 0,
		ZIndex = 7,
	}, tail)
	corner(tb, UDim.new(0.5, 0))
	loopTween(maid, tb, 0.8, { BackgroundTransparency = 0.5 }, Enum.EasingStyle.Sine, true)
end

--------------------------------------------------------------------------
-- RANITA CHIBI (mascota). Se dibuja con Frames, tamanos en escala:
-- si cambias Root.Size se estira / aplasta toda la ranita.
--------------------------------------------------------------------------
local function buildFrog(parent, w, maid, props)
	local h = math.floor(w * 0.9)
	local ratio = w / h
	local ol = math.max(2, math.floor(w / 14))
	local root = new("Frame", {
		Name = "Frog",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
	})
	if props then
		for k, v in pairs(props) do
			root[k] = v
		end
	end
	root.Parent = parent

	local function blob(x, y, sw, sh, color)
		local o = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.new(sw, ol * 2, sh, ol * 2),
			BackgroundColor3 = C.FrogDark,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, root)
		corner(o, UDim.new(0.5, 0))
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(sw, sh),
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, root)
		corner(f, UDim.new(0.5, 0))
		return f
	end
	local function dot(x, y, sw, sh, color, z, transp, par)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(sw, sh),
			BackgroundColor3 = color,
			BackgroundTransparency = transp or 0,
			BorderSizePixel = 0,
			ZIndex = z,
		}, par or root)
		corner(f, UDim.new(0.5, 0))
		return f
	end

	blob(0.22, 0.93, 0.26, 0.26 * ratio, C.Frog) -- patitas
	blob(0.78, 0.93, 0.26, 0.26 * ratio, C.Frog)
	blob(0.25, 0.27, 0.4, 0.4 * ratio, C.Frog) -- bultos de los ojos
	blob(0.75, 0.27, 0.4, 0.4 * ratio, C.Frog)
	blob(0.5, 0.64, 0.98, 0.7, C.Frog) -- cuerpo
	dot(0.5, 0.84, 0.52, 0.26, C.Belly, 4)
	dot(0.15, 0.7, 0.15, 0.15 * ratio, C.Pink, 4, 0.3)
	dot(0.85, 0.7, 0.15, 0.15 * ratio, C.Pink, 4, 0.3)

	local eyes = {}
	for _, x in ipairs({ 0.25, 0.75 }) do
		local size = UDim2.fromScale(0.2, 0.2 * ratio)
		local e = dot(x, 0.3, 0.2, 0.2 * ratio, rgb(54, 34, 70), 6)
		dot(0.32, 0.3, 0.36, 0.36, WHITE, 7, 0, e)
		dot(0.68, 0.7, 0.18, 0.18, WHITE, 7, 0, e)
		eyes[#eyes + 1] = { F = e, S = size }
	end

	local mouth = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.7),
		Size = UDim2.fromScale(0.14, 0.06),
		BackgroundColor3 = rgb(120, 50, 80),
		BorderSizePixel = 0,
		ZIndex = 6,
	}, root)
	corner(mouth, UDim.new(0.5, 0))

	local decor = CUR_THEME and CUR_THEME.Decor
	if decor == "snow" then
		-- gorro de Santa
		local hat = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.fromScale(0.5, 0.17),
			Size = UDim2.fromScale(0.5, 0.34),
			Rotation = -10,
			BackgroundColor3 = C.Red,
			BorderSizePixel = 0,
			ZIndex = 9,
		}, root)
		corner(hat, UDim.new(0.5, 0))
		stroke(hat, C.RedDark, math.max(1, math.floor(ol / 2)), 0)
		local brim = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.18),
			Size = UDim2.fromScale(0.62, 0.11),
			Rotation = -10,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, root)
		corner(brim, UDim.new(0.5, 0))
		stroke(brim, C.PinkLight, 1, 0)
		local pom = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.66, -0.18),
			Size = UDim2.fromScale(0.17, 0.17 * ratio),
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, root)
		corner(pom, UDim.new(0.5, 0))
		stroke(pom, C.PinkLight, 1, 0)
	elseif decor == "leaves" then
		-- hojita de otono en la cabeza
		local leaf = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.1),
			Size = UDim2.fromScale(0.3, 0.15),
			Rotation = 25,
			BackgroundColor3 = C.Pink,
			BorderSizePixel = 0,
			ZIndex = 9,
		}, root)
		corner(leaf, UDim.new(0.5, 0))
		stroke(leaf, C.PinkDark, 1, 0)
		local stem = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(0.7, 0, 0, 1),
			BackgroundColor3 = C.PinkDark,
			BorderSizePixel = 0,
			ZIndex = 10,
		}, leaf)
	end

	local M = { Root = root, Mouth = mouth, Base = root.Position }
	function M:Blink()
		for _, e in ipairs(eyes) do
			tween(e.F, 0.07, { Size = UDim2.fromScale(e.S.X.Scale * 1.1, 0.015) })
			task.delay(0.11, function()
				tween(e.F, 0.12, { Size = e.S }, EASE_BACK)
			end)
		end
	end
	function M:Happy(on)
		tween(mouth, 0.2, {
			Size = on and UDim2.fromScale(0.26, 0.15) or UDim2.fromScale(0.14, 0.06),
		}, EASE_BACK)
	end
	function M:Hop()
		local base = M.Base
		tween(root, 0.14, { Position = base - UDim2.fromOffset(0, 12) })
		task.delay(0.14, function()
			tween(root, 0.5, { Position = base }, Enum.EasingStyle.Bounce)
		end)
		self:Happy(true)
		task.delay(0.9, function()
			self:Happy(false)
		end)
	end
	task.spawn(function()
		while not maid.dead do
			task.wait(rng:NextNumber(2, 4.5))
			if maid.dead then
				break
			end
			M:Blink()
		end
	end)
	return M
end

--------------------------------------------------------------------------
-- DEEP OCEAN: decoracion (burbujas, rayos de luz, olas), ballena chibi y
-- la INTRO con el logo dibujado 100% con codigo (sin imagenes).
--------------------------------------------------------------------------
local function oceanBubbles(maid, parent, n, zi)
	for _ = 1, n do
		local s = rng:NextInteger(6, 24)
		local x = rng:NextNumber(0.03, 0.97)
		local sway = rng:NextNumber(-0.05, 0.05)
		local b = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(x, 0, 1.1, 0),
			Size = UDim2.fromOffset(s, s),
			BackgroundColor3 = C.Sky,
			BackgroundTransparency = rng:NextNumber(0.84, 0.94),
			BorderSizePixel = 0,
			ZIndex = zi or 1,
		}, parent)
		corner(b, UDim.new(0.5, 0))
		if SHARP then
			b.Rotation = 45
		end
		stroke(b, C.Sky, 1.2, rng:NextNumber(0.4, 0.7))
		local dur = rng:NextNumber(7, 14)
		task.delay(rng:NextNumber(0, 7), function()
			if maid.dead then
				return
			end
			local tw = TweenService:Create(
				b,
				TweenInfo.new(dur, Enum.EasingStyle.Linear, OUT, -1, false),
				{ Position = UDim2.new(x + sway, 0, -0.1, 0) }
			)
			tw:Play()
			maid:Add(tw)
		end)
	end
end

-- rayos de luz que se mecen desde la superficie
local function lightRays(maid, parent, n)
	for i = 1, n do
		local ray = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale((i - 0.5) / n + rng:NextNumber(-0.05, 0.05), -0.2),
			Size = UDim2.new(0, rng:NextInteger(46, 100), 1.7, 0),
			Rotation = rng:NextInteger(14, 24),
			BackgroundColor3 = C.Sky,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, parent)
		grad(ray, { Rotation = 90, Transparency = nsq({ { 0, 0.86 }, { 0.55, 0.95 }, { 1, 1 } }) })
		task.delay(rng:NextNumber(0, 2), function()
			if maid.dead then
				return
			end
			loopTween(maid, ray, rng:NextNumber(4, 7), { Rotation = ray.Rotation - rng:NextInteger(6, 10) }, Enum.EasingStyle.Sine, true)
		end)
	end
end

-- banda de olas que avanza en bucle (circulos solapados + relleno)
local function waveBand(maid, parent, bottom, size, color, transp, period, dir, zi)
	local spacing = math.floor(size * 0.8)
	local count = math.ceil(1900 / spacing) + 3
	local holder = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 0, 1, bottom),
		Size = UDim2.new(1, 0, 0, size * 1.1),
		BackgroundTransparency = 1,
		ZIndex = zi or 1,
	}, parent)
	local strip = new("Frame", {
		Size = UDim2.fromOffset(count * spacing, size * 1.1),
		Position = UDim2.fromOffset(dir > 0 and -spacing or 0, 0),
		BackgroundTransparency = 1,
		ZIndex = zi or 1,
	}, holder)
	for i = 0, count - 1 do
		local c = new("Frame", {
			Position = UDim2.fromOffset(i * spacing - size * 0.2, 0),
			Size = UDim2.fromOffset(size, size),
			BackgroundColor3 = color,
			BackgroundTransparency = transp,
			BorderSizePixel = 0,
			ZIndex = zi or 1,
		}, strip)
		corner(c, UDim.new(0.5, 0))
	end
	new("Frame", {
		Position = UDim2.fromOffset(0, size * 0.5),
		Size = UDim2.new(1, 0, 0, size * 0.7),
		BackgroundColor3 = color,
		BackgroundTransparency = transp,
		BorderSizePixel = 0,
		ZIndex = zi or 1,
	}, strip)
	local tw = TweenService:Create(
		strip,
		TweenInfo.new(period, Enum.EasingStyle.Linear, OUT, -1, false),
		{ Position = UDim2.fromOffset(dir > 0 and 0 or -spacing, 0) }
	)
	tw:Play()
	maid:Add(tw)
end

--------------------------------------------------------------------------
-- BALLENA CHIBI (mascota del tema Deep Ocean). Misma API que la ranita.
--------------------------------------------------------------------------
local function buildWhale(parent, w, maid, props)
	local h = math.floor(w * 0.9)
	local ratio = w / h
	local ol = math.max(2, math.floor(w / 14))
	local OUTC, BODY, BELLY = rgb(8, 44, 124), rgb(58, 136, 244), rgb(206, 240, 255)
	local root = new("Frame", {
		Name = "Whale",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(w, h),
		BackgroundTransparency = 1,
	})
	if props then
		for k, v in pairs(props) do
			root[k] = v
		end
	end
	root.Parent = parent

	local function blob(x, y, sw, sh, color, rot)
		local o = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.new(sw, ol * 2, sh, ol * 2),
			Rotation = rot or 0,
			BackgroundColor3 = OUTC,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, root)
		corner(o, UDim.new(0.5, 0))
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(sw, sh),
			Rotation = rot or 0,
			BackgroundColor3 = color,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, root)
		corner(f, UDim.new(0.5, 0))
		return f
	end
	local function dot(x, y, sw, sh, color, z, transp, par)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(sw, sh),
			BackgroundColor3 = color,
			BackgroundTransparency = transp or 0,
			BorderSizePixel = 0,
			ZIndex = z,
		}, par or root)
		corner(f, UDim.new(0.5, 0))
		return f
	end

	blob(0.9, 0.5, 0.15, 0.3 * ratio, BODY, 12) -- cola
	blob(0.82, 0.27, 0.2, 0.1 * ratio, BODY, -38) -- aletas de la cola
	blob(0.97, 0.27, 0.2, 0.1 * ratio, BODY, 38)
	blob(0.46, 0.64, 0.88, 0.68, BODY) -- cuerpo
	dot(0.44, 0.82, 0.58, 0.28, BELLY, 4)
	dot(0.14, 0.74, 0.14, 0.14 * ratio, rgb(255, 150, 190), 4, 0.35)
	dot(0.76, 0.74, 0.14, 0.14 * ratio, rgb(255, 150, 190), 4, 0.35)

	local eyes = {}
	for _, x in ipairs({ 0.27, 0.62 }) do
		local size = UDim2.fromScale(0.17, 0.17 * ratio)
		local e = dot(x, 0.6, 0.17, 0.17 * ratio, rgb(6, 22, 58), 6)
		dot(0.32, 0.3, 0.36, 0.36, WHITE, 7, 0, e)
		dot(0.68, 0.7, 0.18, 0.18, WHITE, 7, 0, e)
		eyes[#eyes + 1] = { F = e, S = size }
	end
	local mouth = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.445, 0.76),
		Size = UDim2.fromScale(0.12, 0.05),
		BackgroundColor3 = rgb(20, 52, 120),
		BorderSizePixel = 0,
		ZIndex = 6,
	}, root)
	corner(mouth, UDim.new(0.5, 0))

	-- coronita
	local crown = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.42, 0.27),
		Size = UDim2.fromScale(0.3, 0.07),
		Rotation = -8,
		BackgroundColor3 = C.Lemon,
		BorderSizePixel = 0,
		ZIndex = 9,
	}, root)
	corner(crown, UDim.new(0.3, 0))
	for i, x in ipairs({ 0.18, 0.5, 0.82 }) do
		dot(x, i == 2 and -0.6 or -0.35, 0.26, 1.3, C.Lemon, 9, 0, crown)
	end

	local decor = CUR_THEME and CUR_THEME.Decor
	if decor == "snow" then
		blob(0.46, 0.2, 0.46, 0.22, C.Red, -10).ZIndex = 9
	end

	local M = { Root = root, Mouth = mouth, Base = root.Position }
	function M:Blink()
		for _, e in ipairs(eyes) do
			tween(e.F, 0.07, { Size = UDim2.fromScale(e.S.X.Scale * 1.1, 0.015) })
			task.delay(0.11, function()
				tween(e.F, 0.12, { Size = e.S }, EASE_BACK)
			end)
		end
	end
	function M:Happy(on)
		tween(mouth, 0.2, {
			Size = on and UDim2.fromScale(0.22, 0.14) or UDim2.fromScale(0.12, 0.05),
		}, EASE_BACK)
	end
	function M:Hop()
		local base = M.Base
		tween(root, 0.14, { Position = base - UDim2.fromOffset(0, 12) })
		task.delay(0.14, function()
			tween(root, 0.5, { Position = base }, Enum.EasingStyle.Bounce)
		end)
		self:Happy(true)
		task.delay(0.9, function()
			self:Happy(false)
		end)
	end
	task.spawn(function()
		while not maid.dead do
			task.wait(rng:NextNumber(2, 4.5))
			if maid.dead then
				break
			end
			M:Blink()
		end
	end)
	return M
end

--------------------------------------------------------------------------
-- CRYSTAL: decoracion afilada (grietas de cristal, esquinas en punta en X,
-- escaner de luz) y emblema de cristal como mascota.
--------------------------------------------------------------------------
-- Contorno de la ventana: lados metidos al centro, un pico en cada esquina y
-- dientes de hielo pequenos. Todo es UN solo poligono, asi los picos nacen del panel.
-- Perfil de los lados: baja rapido hacia el centro y se queda hundido (facetado, agresivo).
local function prof(u)
	return math.min(1, (1 - math.abs(2 * u - 1)) * 1.6)
end

local function crystalOutline(W, H)
	local d, cw, tip = 20, 22, 46
	local edges = {
		{ len = W, n = { 0, -1 }, t = { 1, 0 }, pos = function(sv) return sv, d * prof(sv / W) end, tipPt = { W + tip, -tip } },
		{ len = H, n = { 1, 0 }, t = { 0, 1 }, pos = function(sv) return W - d * prof(sv / H), sv end, tipPt = { W + tip, H + tip } },
		{ len = W, n = { 0, 1 }, t = { -1, 0 }, pos = function(sv) return W - sv, H - d * prof(sv / W) end, tipPt = { -tip, H + tip } },
		{ len = H, n = { -1, 0 }, t = { 0, -1 }, pos = function(sv) return d * prof(sv / H), H - sv end, tipPt = { -tip, -tip } },
	}
	local pts = {}
	for _, e in ipairs(edges) do
		local list = {}
		local teeth = {
			{ cw + 26, 16, 6, -0.35 },
			{ e.len * 0.36, 9, 5, 0 },
			{ e.len * 0.64, 9, 5, 0 },
			{ e.len - cw - 26, 16, 6, 0.35 },
		}
		local N = 24
		for k = 0, N do
			local sv = cw + (e.len - 2 * cw) * k / N
			local near = false
			for _, th in ipairs(teeth) do
				if math.abs(sv - th[1]) < th[3] + 0.5 then
					near = true
				end
			end
			if not near then
				local x, y = e.pos(sv)
				list[#list + 1] = { sv, x, y }
			end
		end
		for _, th in ipairs(teeth) do
			local x1, y1 = e.pos(th[1] - th[3])
			local x2, y2 = e.pos(th[1] + th[3])
			local xm, ym = e.pos(th[1])
			list[#list + 1] = { th[1] - th[3], x1, y1 }
			list[#list + 1] = { th[1], xm + e.n[1] * th[2] + e.t[1] * th[4] * th[2], ym + e.n[2] * th[2] + e.t[2] * th[4] * th[2] }
			list[#list + 1] = { th[1] + th[3], x2, y2 }
		end
		table.sort(list, function(a, b)
			return a[1] < b[1]
		end)
		for _, q in ipairs(list) do
			pts[#pts + 1] = { q[2], q[3] }
		end
		pts[#pts + 1] = { e.tipPt[1], e.tipPt[2] }
	end
	return pts
end

-- Silueta de la ventana: lados metidos hacia el centro y esquinas en punta.
-- Se rellena con franjas horizontales (borde brillante + fondo oscuro).
local function bowPoly(x0, y0, x1, y1, d)
	local pts, N = {}, 24
	local W, H = x1 - x0, y1 - y0
	for k = 0, N - 1 do
		pts[#pts + 1] = { x0 + W * k / N, y0 + d * prof(k / N) }
	end
	for k = 0, N - 1 do
		pts[#pts + 1] = { x1 - d * prof(k / N), y0 + H * k / N }
	end
	for k = 0, N - 1 do
		pts[#pts + 1] = { x1 - W * k / N, y1 - d * prof(k / N) }
	end
	for k = 0, N - 1 do
		pts[#pts + 1] = { x0 + d * prof(k / N), y1 - H * k / N }
	end
	return pts
end

local function fillShape(parent, pts, step, colorAt, H, ox, oy)
	ox, oy = ox or 0, oy or 0
	local ymin, ymax = math.huge, -math.huge
	for _, p in ipairs(pts) do
		ymin = math.min(ymin, p[2])
		ymax = math.max(ymax, p[2])
	end
	local n = #pts
	local y = ymin
	while y < ymax do
		local yc = y + step / 2
		local xs = {}
		for i = 1, n do
			local a, b = pts[i], pts[i % n + 1]
			if (a[2] <= yc and b[2] > yc) or (b[2] <= yc and a[2] > yc) then
				xs[#xs + 1] = a[1] + (yc - a[2]) * (b[1] - a[1]) / (b[2] - a[2])
			end
		end
		table.sort(xs)
		for k = 1, #xs - 1, 2 do
			if xs[k + 1] - xs[k] > 0.4 then
				new("Frame", {
					Position = UDim2.fromOffset(xs[k] + ox, y + oy),
					Size = UDim2.fromOffset(xs[k + 1] - xs[k], step + 1),
					BackgroundColor3 = colorAt(yc / H),
					BorderSizePixel = 0,
				}, parent)
			end
		end
		y = y + step
	end
end

local function crystalShape(maid, win)
	local S = { _last = 0 }
	local holder = new("Frame", {
		Name = "Shape",
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ZIndex = 1,
	}, win)
	function S:_build()
		if maid.dead or not holder.Parent then
			return
		end
		holder:ClearAllChildren()
		local W, H = win.Size.X.Offset, win.Size.Y.Offset
		local d, e = 20, 2.5
		local ok, edge = pcall(Instance.new, "CanvasGroup")
		if not ok then
			edge = Instance.new("Frame")
		end
		edge.Name = "Edge"
		edge.BackgroundTransparency = 1
		edge.BorderSizePixel = 0
		local PAD = 90
		edge.Position = UDim2.fromOffset(-PAD, -PAD)
		edge.Size = UDim2.fromOffset(W + PAD * 2, H + PAD * 2)
		edge.Parent = holder
		local cols = { C.Hi, C.Pink, C.Lav, C.Pink, C.Hi }
		fillShape(edge, crystalOutline(W, H), 3, function(q)
			local f = math.clamp(q, 0, 1) * (#cols - 1)
			local i = math.min(#cols - 2, math.floor(f))
			return cols[i + 1]:Lerp(cols[i + 2], f - i)
		end, H, PAD, PAD)
		fillShape(holder, bowPoly(e, e, W - e, H - e, d), 3, function(q)
			local bg = CUR_THEME and CUR_THEME.BG or { SURF, SURF, SURF }
			if q < 0.55 then
				return bg[1]:Lerp(bg[2], q / 0.55)
			end
			return bg[2]:Lerp(bg[3], (q - 0.55) / 0.45)
		end, H)
		if edge.ClassName == "CanvasGroup" then
			loopTween(maid, edge, 2.2, { GroupTransparency = 0.3 }, Enum.EasingStyle.Sine, true)
		end
	end
	S:_build()
	function S:Rebuild()
		if self._pending then
			return
		end
		self._pending = true
		task.delay(math.max(0, 0.2 - (os.clock() - self._last)), function()
			self._pending = false
			self._last = os.clock()
			self:_build()
		end)
	end
	return S
end

local function crystalDecor(maid, fx)
	-- grandes diagonales (la X de la imagen)
	for _, ang in ipairs({ 36, -36 }) do
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(1300, 2),
			Rotation = ang,
			BackgroundColor3 = C.Pink,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, fx)
		grad(f, { Transparency = nsq({ { 0, 1 }, { 0.18, 0.92 }, { 0.5, 0.55 }, { 0.82, 0.92 }, { 1, 1 } }) })
		task.delay(rng:NextNumber(0, 1.5), function()
			if not maid.dead then
				loopTween(maid, f, rng:NextNumber(2.5, 4), { BackgroundTransparency = 0.5 }, Enum.EasingStyle.Sine, true)
			end
		end)
	end
	-- grietas finas
	local angles = { 12, 28, 50, 64, 96, 118, 133, 152, 170 }
	for _ = 1, 20 do
		local len = rng:NextInteger(90, 280)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(rng:NextNumber(0.03, 0.97), rng:NextNumber(0.05, 0.95)),
			Size = UDim2.fromOffset(len, 1),
			Rotation = angles[rng:NextInteger(1, #angles)],
			BackgroundColor3 = rng:NextNumber() < 0.5 and C.Sky or C.Pink,
			BorderSizePixel = 0,
			ZIndex = 1,
		}, fx)
		grad(f, { Transparency = nsq({ { 0, 1 }, { 0.5, rng:NextNumber(0.6, 0.85) }, { 1, 1 } }) })
		if rng:NextNumber() < 0.45 then
			local n = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(5, 5),
				Rotation = 45,
				BackgroundColor3 = C.Hi,
				BackgroundTransparency = 0.2,
				BorderSizePixel = 0,
			}, f)
			task.delay(rng:NextNumber(0, 3), function()
				if not maid.dead then
					loopTween(maid, n, rng:NextNumber(1, 2.4), { BackgroundTransparency = 0.9 }, Enum.EasingStyle.Sine, true)
				end
			end)
		end
	end
	-- haz de luz que barre la ventana de arriba a abajo
	local scan = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, -0.05),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = C.Hi,
		BorderSizePixel = 0,
		ZIndex = 1,
	}, fx)
	grad(scan, { Transparency = nsq({ { 0, 1 }, { 0.5, 0.45 }, { 1, 1 } }) })
	loopTween(maid, scan, 5.5, { Position = UDim2.fromScale(0, 1.05) }, Enum.EasingStyle.Linear, false)
	-- esquirlas que suben despacio
	oceanBubbles(maid, fx, 9, 1)
end

-- emblema de cristal (misma API que la ranita / ballena)
local function buildCrystal(parent, w, maid, props)
	local root = new("Frame", {
		Name = "Crystal",
		AnchorPoint = Vector2.new(0.5, 1),
		Size = UDim2.fromOffset(w, w),
		BackgroundTransparency = 1,
	})
	if props then
		for k, v in pairs(props) do
			root[k] = v
		end
	end
	root.Parent = parent
	local function bar(sw, sh, rot, z, grot)
		local f = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.new(sw, 0, sh, 0),
			Rotation = rot,
			BackgroundColor3 = C.Hi,
			BorderSizePixel = 0,
			ZIndex = z,
		}, root)
		grad(f, { Rotation = grot or 0, Transparency = nsq({ { 0, 1 }, { 0.5, 0 }, { 1, 1 } }) })
		return f
	end
	local th = math.max(2, math.floor(w / 18))
	local outer = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.6, 0.6),
		Rotation = 45,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, root)
	stroke(outer, C.Pink, th * 0.6, 0)
	local inner = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.34, 0.34),
		Rotation = 45,
		BackgroundColor3 = C.Pink,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, root)
	grad(inner, { Rotation = 45, Color = cseq(C.Hi, C.Lav) })
	bar(1, 0, 0, 2, 0).Size = UDim2.new(1, 0, 0, th)
	bar(0, 1, 0, 2, 90).Size = UDim2.new(0, th, 1, 0)
	local d1 = bar(0.8, 0, 45, 2)
	d1.Size = UDim2.new(0.8, 0, 0, math.max(1, th - 1))
	local d2 = bar(0.8, 0, -45, 2)
	d2.Size = UDim2.new(0.8, 0, 0, math.max(1, th - 1))
	local core = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(0.14, 0.14),
		Rotation = 45,
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 6,
	}, root)
	local mouth = new("Frame", { Visible = false, Size = UDim2.fromOffset(1, 1), BackgroundTransparency = 1 }, root)
	loopTween(maid, outer, 6, { Rotation = 405 }, Enum.EasingStyle.Linear, false, IN)

	local M = { Root = root, Mouth = mouth, Base = root.Position }
	function M:Blink()
		tween(core, 0.06, { BackgroundTransparency = 0.85 })
		task.delay(0.1, function()
			tween(core, 0.2, { BackgroundTransparency = 0 })
		end)
	end
	function M:Happy(on)
		tween(inner, 0.2, { Size = on and UDim2.fromScale(0.44, 0.44) or UDim2.fromScale(0.34, 0.34) }, EASE_BACK)
	end
	function M:Hop()
		local base = M.Base
		tween(root, 0.1, { Position = base - UDim2.fromOffset(0, 8) })
		task.delay(0.1, function()
			tween(root, 0.35, { Position = base }, EASE_BACK)
		end)
		local ring = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromScale(0.3, 0.3),
			Rotation = 45,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 5,
		}, root)
		local rs = stroke(ring, C.Hi, 2, 0)
		tween(ring, 0.5, { Size = UDim2.fromScale(1.1, 1.1) }, Enum.EasingStyle.Quad)
		tween(rs, 0.5, { Transparency = 1 }, Enum.EasingStyle.Quad)
		task.delay(0.55, function()
			ring:Destroy()
		end)
		self:Happy(true)
		task.delay(0.6, function()
			self:Happy(false)
		end)
	end
	task.spawn(function()
		while not maid.dead do
			task.wait(rng:NextNumber(2, 4.5))
			if maid.dead then
				break
			end
			M:Blink()
		end
	end)
	return M
end

local function buildMascot(parent, w, maid, props)
	if CUR_THEME and CUR_THEME.Decor == "crystal" then
		return buildCrystal(parent, w, maid, props)
	end
	if CUR_THEME and CUR_THEME.Decor == "ocean" then
		return buildWhale(parent, w, maid, props)
	end
	return buildFrog(parent, w, maid, props)
end

--------------------------------------------------------------------------
-- LOGO DEEP BLUE HUB dibujado con codigo.
-- Cada figura es una lista de poligonos en un cuadrado de 1254 x 1254; se
-- rellenan con franjas horizontales (regla par-impar) usando Frames.
--------------------------------------------------------------------------
local LOGO_N = 1254
local LOGO_BG = Color3.fromRGB(1, 9, 34)
local LOGO = {
	dark = {
		{735,593,722,611,706,641,685,699,705,708,710,664,712,659,716,657,715,649,718,645,723,620},
		{696,505,651,523,549,551,546,558,516,571,473,597,451,614,426,640,468,639,495,611,545,576,599,549,674,519},
		{670,412,668,417,678,426,674,413},
		{666,394,662,395,657,401,663,410,669,406,669,398},
		{658,385,652,385,651,392,655,392},
		{641,295,649,340,656,355,666,367,693,383,734,394,764,406,780,420,785,430,786,450,781,467,769,490,740,530,792,489,826,468,848,458,890,447,953,441,993,429,1052,380,1085,341,1084,339,1060,351,1027,361,995,366,942,370,898,381,853,405,831,423,811,444,810,441,820,411,820,394,815,379,807,369,777,352,717,336,680,320,658,302,646,281},
	},
	mid = {
		{161,753,224,740,275,733,306,731,364,733,440,748,594,796,658,808,708,812,769,810,840,800,913,783,984,759,910,774,841,784,800,787,714,785,664,778,612,766,467,717,427,708,394,704,336,705,275,715,234,726},
		{741,721,759,726,814,714,864,712,897,717,971,735,1018,736,1056,729,1083,718,1043,722,1011,719,917,691,892,687,864,686,837,689,802,697,767,709},
		{712,661,707,708,724,713,723,703,720,701,721,697,718,691,719,687,711,676,717,673,717,665,715,661},
		{546,556,541,555,520,561,452,592,412,617,378,646,424,640,451,613,473,596,516,570},
		{666,389,659,386,659,389,653,393,654,398,659,399,662,394,667,393},
		{1076,355,1037,395,996,426,970,452,938,474,943,474,972,461,997,446,1024,425,1060,384,1074,362},
		{641,299,637,314,636,343,638,344,637,352,643,370,642,373,650,386,660,384,660,381,665,378,665,366,655,355,648,340,643,321},
	},
	cyan = {
		{204,725,206,726,273,701,336,686,392,679,444,679,483,684,528,695,667,746,741,764,790,769,827,769,880,764,923,756,835,757,796,753,759,746,695,727,591,682,549,667,503,656,458,652,407,655,338,669,266,694},
		{928,637,920,627,903,620,883,620,865,625,846,634,821,651,804,666,785,688,829,659,861,645,894,637,911,636,926,639},
	},
	white = {
		{715,469,711,463,712,474,706,485,697,493,682,501,647,513,527,545,476,563,417,589,350,628,315,654,294,674,332,659,373,648,402,623,431,603,501,567,565,544,648,522,683,510,695,504,710,492,716,479},
		{1118,299,1092,318,1058,333,1019,341,952,347,908,359,866,382,833,413,841,387,841,374,835,360,825,350,794,334,720,312,686,296,675,288,660,271,653,255,650,239,637,266,626,305,624,319,626,362,633,383,647,407,669,429,698,449,656,404,639,368,635,348,635,318,639,295,646,277,659,301,685,321,723,336,779,351,803,364,816,378,822,396,821,416,814,438,852,404,896,380,944,368,1024,360,1058,350,1087,335,1089,336,1075,363,1051,398,1021,429,1002,444,971,463,944,475,831,509,798,527,762,558,743,582,734,598,721,634,718,669,722,697,727,712,753,701,748,688,744,666,746,628,760,589,775,565,792,545,815,525,847,507,870,499,916,490,963,476,996,461,1024,443,1059,410,1084,375,1108,328},
	},
	star = {
		{627,937,620,959,610,965,597,969,612,973,620,979,627,1001,629,990,635,977,642,973,657,969,644,965,634,959},
	},
}

local function fillPolys(parent, polys, color, step)
	local ymin, ymax = math.huge, -math.huge
	for _, p in ipairs(polys) do
		for i = 2, #p, 2 do
			ymin = math.min(ymin, p[i])
			ymax = math.max(ymax, p[i])
		end
	end
	local made = 0
	local y = ymin
	while y < ymax do
		local yc = y + step / 2
		local xs = {}
		for _, p in ipairs(polys) do
			local n = #p / 2
			for i = 1, n do
				local j = i % n + 1
				local x1, y1, x2, y2 = p[2 * i - 1], p[2 * i], p[2 * j - 1], p[2 * j]
				if (y1 <= yc and y2 > yc) or (y2 <= yc and y1 > yc) then
					xs[#xs + 1] = x1 + (yc - y1) * (x2 - x1) / (y2 - y1)
				end
			end
		end
		table.sort(xs)
		for k = 1, #xs - 1, 2 do
			local a, b = xs[k], xs[k + 1]
			if b - a > 0.4 then
				new("Frame", {
					Position = UDim2.fromScale(a / LOGO_N, y / LOGO_N),
					Size = UDim2.fromScale((b - a) / LOGO_N, (step * 1.4) / LOGO_N),
					BackgroundColor3 = color,
					BorderSizePixel = 0,
				}, parent)
				made = made + 1
				if made % 300 == 0 then
					task.wait()
				end
			end
		end
		y = y + step
	end
end

-- construye el logo completo dentro de "parent" (un cuadrado de S pixeles)
local function buildLogo(parent, S)
	local step = 4
	fillPolys(parent, LOGO.dark, rgb(1, 43, 122), step)
	fillPolys(parent, LOGO.mid, rgb(6, 68, 175), step)
	fillPolys(parent, LOGO.cyan, rgb(76, 210, 250), step)
	fillPolys(parent, LOGO.white, rgb(250, 250, 252), step)
	fillPolys(parent, LOGO.star, rgb(86, 214, 252), 3)
	-- lineas a los lados de la estrella (se desvanecen hacia afuera)
	local function line(x0, x1, fadeLeft)
		local l = new("Frame", {
			Position = UDim2.fromScale(x0 / LOGO_N, 960 / LOGO_N),
			Size = UDim2.fromScale((x1 - x0) / LOGO_N, 10 / LOGO_N),
			BackgroundColor3 = rgb(70, 196, 228),
			BorderSizePixel = 0,
		}, parent)
		corner(l, UDim.new(0.5, 0))
		grad(l, {
			Transparency = fadeLeft and nsq({ { 0, 0.9 }, { 0.35, 0.1 }, { 1, 0 } })
				or nsq({ { 0, 0 }, { 0.65, 0.1 }, { 1, 0.9 } }),
		})
	end
	line(155, 571, true)
	line(684, 1096, false)
	-- letras "D E E P  B L U E  H U B"
	local letters = {
		{ "D", 85, 69, false }, { "E", 190, 52, false }, { "E", 279, 52, false }, { "P", 369, 58, false },
		{ "B", 508, 59, true }, { "L", 603, 50, true }, { "U", 687, 60, true }, { "E", 785, 52, true },
		{ "H", 918, 60, false }, { "U", 1016, 60, false }, { "B", 1113, 59, false },
	}
	for _, L in ipairs(letters) do
		new("TextLabel", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale((L[2] + L[3] / 2) / LOGO_N, 884 / LOGO_N),
			Size = UDim2.fromScale(0.09, 0.1),
			BackgroundTransparency = 1,
			Text = L[1],
			Font = Enum.Font.GothamBlack,
			TextSize = math.max(10, math.floor(S * 0.078)),
			TextColor3 = L[4] and rgb(78, 210, 250) or rgb(250, 250, 252),
		}, parent)
	end
end

local function skippableWait(state, t)
	local t0 = os.clock()
	while os.clock() - t0 < t and not state.skip and not state.dead do
		task.wait(0.05)
	end
end

-- INTRO: la pantalla se oscurece y el logo aparece poco a poco hasta
-- quedar completamente claro. Un clic la salta.
local function playIntro(self, gui)
	local maid = self.Maid
	local state = { skip = false, dead = false }
	maid:Add(function()
		state.dead = true
	end)
	local vp = viewport()
	local S = math.floor(math.min(vp.X * 0.9, vp.Y * 0.88, 640))
	local overlay = new("TextButton", {
		Name = "DBH_Splash",
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = LOGO_BG,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		AutoButtonColor = false,
		Text = "",
		ZIndex = 200,
		Active = true,
	}, gui)
	maid:Add(overlay.MouseButton1Click:Connect(function()
		state.skip = true
	end))
	maid:Add(overlay.AncestryChanged:Connect(function(_, parent)
		if not parent and not state.done and not state.dead then
			warn("[DeepBlueHub] intro: otro script destruyo la pantalla de carga")
		end
	end))
	print("[DeepBlueHub] intro: inicio")

	-- 1) oscurecer toda la pantalla
	tween(overlay, 0.9, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine)
	skippableWait(state, 1.0)
	if state.dead then
		return
	end

	-- 2) dibujar el logo (oculto tras una cortina del mismo color del fondo)
	local logo = new("Frame", {
		Name = "Logo",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(S, S),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
	}, overlay)
	local lsc = new("UIScale", { Scale = 0.9 }, logo)
	if not state.skip then
		buildLogo(logo, S)
	end
	print("[DeepBlueHub] intro: logo dibujado (" .. #logo:GetChildren() .. " piezas), skip=" .. tostring(state.skip))
	if state.dead then
		return
	end
	local cover = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = LOGO_BG,
		BorderSizePixel = 0,
		ZIndex = 50,
	}, logo)
	-- burbujas subiendo por encima de todo
	local bubs = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 60 }, overlay)
	oceanBubbles(maid, bubs, 22, 60)

	-- 3) aparece poco a poco, cada vez mas claro
	if not state.skip then
		tween(lsc, 3.6, { Scale = 1 }, Enum.EasingStyle.Sine)
		tween(cover, 3.4, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		skippableWait(state, 3.5)
	end
	if state.dead then
		return
	end

	-- 4) destello de luz que cruza el logo
	if not state.skip then
		local shine = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(-0.2, 0.5),
			Size = UDim2.new(0.14, 0, 1.6, 0),
			Rotation = 18,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 55,
		}, logo)
		grad(shine, { Transparency = nsq({ { 0, 1 }, { 0.5, 0.82 }, { 1, 1 } }) })
		tween(shine, 0.9, { Position = UDim2.fromScale(1.2, 0.5) }, Enum.EasingStyle.Sine)
		skippableWait(state, 1.9)
	end
	if state.dead then
		return
	end

	-- 5) salida
	tween(cover, 0.5, { BackgroundTransparency = 0 }, Enum.EasingStyle.Sine)
	bubs:Destroy()
	task.wait(0.55)
	if state.dead then
		return
	end
	tween(overlay, 0.5, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
	task.wait(0.5)
	state.done = true
	overlay:Destroy()
	print("[DeepBlueHub] intro: fin")
end

--------------------------------------------------------------------------
-- VENTANA
--------------------------------------------------------------------------
local Window = {}
Window.__index = Window
local Tab = {}
Tab.__index = Tab

local MIN_W, MIN_H = 340, 260
local TAB_H, TAB_GAP = 36, 6

function UI_Library.CreateWindow(cfg)
	cfg = cfg or {}
	local THEME = applyTheme(themeRequest(cfg.Theme))
	if UI_Library._current then
		pcall(function()
			UI_Library._current:Destroy()
		end)
	end
	local self = setmetatable({}, Window)
	UI_Library._current = self
	local maid = newMaid()
	self.Maid = maid
	self.Tabs = {}
	self.Title = cfg.Title or "DEEP BLUE HUB"
	self.Subtitle = cfg.Subtitle or THEME.Subtitle
	self.ThemeName = THEME.Name
	self.LogEvents = cfg.LogEvents ~= false
	self.ToggleKey = cfg.ToggleKey or Enum.KeyCode.RightShift
	self.OnClose = cfg.OnClose
	self.State = "hidden"
	self._prev = "open"
	self._notifN = 0
	self._logN = 0
	self._tok = 0
	local resizable = cfg.Resizable ~= false

	local gui = new("ScreenGui", {
		Name = "DeepBlueHub_" .. tostring(rng:NextInteger(1000, 9999)),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		DisplayOrder = 9999,
	})
	pcall(function()
		if syn and syn.protect_gui then
			syn.protect_gui(gui)
		end
	end)
	mountGui(gui)
	maid:Add(gui)
	self.Gui = gui

	local vp = viewport()
	self.Size = Vector2.new(math.floor(math.min(560, vp.X * 0.94)), math.floor(math.min(400, vp.Y * 0.74)))
	self.Pos = Vector2.new(0, 0)

	local win = new("Frame", {
		Name = "Window",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 0),
		Size = UDim2.fromOffset(self.Size.X, self.Size.Y),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ClipsDescendants = not SHARP,
		Active = true,
		Visible = false,
		ZIndex = 10,
	}, gui)
	corner(win, 22)
	if GLASS > 0 then
		win.BackgroundTransparency = 0.2
	end
	grad(win, { Rotation = 60, Color = BG_SEQ })
	local wscale = new("UIScale", { Scale = 0.001 }, win)
	local wst = stroke(win, WHITE, 4, 0)
	if SHARP then
		wst.Transparency = 1
		win.BackgroundTransparency = 1
		self._shape = crystalShape(maid, win)
	end
	local wg = grad(wst, { Color = RAINBOW })
	loopTween(maid, wg, 6, { Rotation = 360 }, Enum.EasingStyle.Linear, false, IN)
	self._win, self._wscale = win, wscale

	-- fondo: manchas suaves, burbujas y destellos
	local fx = new("Frame", {
		Name = "FX",
		Position = SHARP and UDim2.fromOffset(14, 14) or UDim2.new(),
		Size = SHARP and UDim2.new(1, -28, 1, -28) or UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		ClipsDescendants = true,
		ZIndex = 1,
	}, win)
	local function softBlob(x, y, s, color)
		local b = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(s, s),
			BackgroundColor3 = color,
			BackgroundTransparency = 0.8,
			BorderSizePixel = 0,
		}, fx)
		corner(b, UDim.new(0.5, 0))
		loopTween(maid, b, rng:NextNumber(3, 5), { Position = UDim2.fromScale(x, y + 0.04) }, Enum.EasingStyle.Sine, true)
	end
	if not SHARP then
		softBlob(0.92, 0.08, 220, C.Pink)
		softBlob(0.05, 0.95, 240, C.Sky)
		softBlob(0.6, 0.55, 160, C.Lav)
	end
	if THEME.Decor == "crystal" then
		crystalDecor(maid, fx)
	elseif THEME.Decor == "ocean" then
		lightRays(maid, fx, 4)
		oceanBubbles(maid, fx, 16, 1)
		waveBand(maid, fx, 6, 46, C.Lav, 0.9, 9, 1, 1)
		waveBand(maid, fx, 14, 38, C.Pink, 0.92, 6, -1, 1)
	elseif THEME.Decor == "snow" then
		snowfall(maid, fx, 24, 1)
		stringLights(maid, win, 14)
		snowPile(maid, win, "tl", 2, 90, 12)
		snowPile(maid, win, "tr", 2, 90, 12)
		candyCane(win, 42, 30, false, -10, 1, 11)
		candyCane(win, 32, 54, false, 9, 1, 11)
		candyCane(win, 42, 30, true, 10, -1, 11)
		candyCane(win, 32, 54, true, -9, -1, 11)
		snowPile(maid, win, "bl", 12, 130, 20)
		snowPile(maid, win, "br", 12, 130, 20)
	elseif THEME.Decor == "leaves" then
		fallingLeaves(maid, fx, 12, 1)
	else
		floatBubbles(maid, fx, 10, 1)
	end
	for i = 1, 5 do
		local f, sc = buildSparkle(fx, rng:NextInteger(10, 16), CONFETTI[i])
		f.Position = UDim2.fromScale(rng:NextNumber(0.1, 0.95), rng:NextNumber(0.1, 0.9))
		twinkle(maid, sc, rng:NextNumber(2, 3.4), rng:NextNumber(0, 2))
	end

	----------------------------------------------------------------------
	-- barra superior
	----------------------------------------------------------------------
	local top = new("Frame", {
		Name = "TopBar",
		Position = SHARP and UDim2.fromOffset(24, 26) or UDim2.fromOffset(8, 8),
		Size = SHARP and UDim2.new(1, -48, 0, 46) or UDim2.new(1, -16, 0, 48),
		BackgroundColor3 = SURF,
		BackgroundTransparency = SHARP and 0.04 or (0.3 + GLASS * 0.1),
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 3,
	}, win)
	corner(top, 16)
	stroke(top, C.PinkLight, 2, 0)
	if SHARP then
		new("Frame", {
			Size = UDim2.new(0, 4, 1, 0),
			BackgroundColor3 = C.Pink,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, top)
		local ln = new("Frame", {
			AnchorPoint = Vector2.new(0, 1),
			Position = UDim2.fromScale(0, 1),
			Size = UDim2.new(1, 0, 0, 2),
			BackgroundColor3 = C.Hi,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, top)
		grad(ln, { Transparency = nsq({ { 0, 0 }, { 0.6, 0.6 }, { 1, 1 } }) })
	end

	local mascot = buildMascot(top, 38, maid, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 10, 0.5, 3),
		ZIndex = 5,
	})
	mascot.Base = mascot.Root.Position
	mascot.Root.Rotation = -5
	loopTween(maid, mascot.Root, 1.3, { Rotation = 5 }, Enum.EasingStyle.Sine, true)
	self._mascot = mascot

	local titleLbl = mkText(top, self.Title, SHARP and 20 or 22, C.Pink, SHARP and fontNamed("SciFi", FONT) or FONT, {
		Position = UDim2.fromOffset(58, 3),
		Size = UDim2.new(1, -150, 0, 26),
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextStrokeColor3 = SURF,
		TextStrokeTransparency = 0,
		ZIndex = 4,
	})
	local subLbl = mkText(top, string.upper(self.Subtitle), 11, C.PlumSoft, FONT_BODY, {
		Position = UDim2.fromOffset(59, 28),
		Size = UDim2.new(1, -150, 0, 14),
		TextTruncate = Enum.TextTruncate.AtEnd,
		ZIndex = 4,
	})
	self._titleLbl, self._subLbl = titleLbl, subLbl

	local function dotButton(pos, color, kind)
		local b = new("TextButton", {
			AnchorPoint = Vector2.new(1, 0.5),
			Position = pos,
			Size = UDim2.fromOffset(28, 28),
			BackgroundColor3 = SHARP and SURF or color,
			Text = "",
			AutoButtonColor = false,
			ZIndex = 5,
		}, top)
		corner(b, UDim.new(0.5, 0))
		local col = SHARP and (kind == "x" and C.Red or C.Pink) or color
		stroke(b, SHARP and col or WHITE, 2.5, 0)
		local ic = new("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 6 }, b)
		local n = (kind == "x") and 2 or 1
		for i = 1, n do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(12, 3),
				BackgroundColor3 = SHARP and col or WHITE,
				BorderSizePixel = 0,
				Rotation = (kind == "x") and (i == 1 and 45 or -45) or 0,
				ZIndex = 7,
			}, ic).ZIndex = 7
		end
		hover(maid, b, function()
			tween(b, 0.3, { Size = UDim2.fromOffset(32, 32) }, EASE_BACK)
			tween(ic, 0.4, { Rotation = 90 }, EASE_BACK)
		end, function()
			tween(b, 0.3, { Size = UDim2.fromOffset(28, 28) }, EASE_BACK)
			tween(ic, 0.4, { Rotation = 0 }, EASE_BACK)
		end)
		return b
	end
	local btnMin = dotButton(UDim2.new(1, -46, 0.5, 0), C.Lemon, "min")
	local btnCls = dotButton(UDim2.new(1, -10, 0.5, 0), C.Pink, "x")
	maid:Add(btnMin.MouseButton1Click:Connect(function()
		self:Minimize()
	end))
	maid:Add(btnCls.MouseButton1Click:Connect(function()
		self:Destroy()
	end))

	----------------------------------------------------------------------
	-- cuerpo: barra lateral + paginas
	----------------------------------------------------------------------
	local body = new("Frame", {
		Position = SHARP and UDim2.fromOffset(26, 80) or UDim2.fromOffset(10, 64),
		Size = SHARP and UDim2.new(1, -52, 1, -106) or UDim2.new(1, -20, 1, -74),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, win)
	local SIDE_W = 116
	local side = new("Frame", {
		Size = UDim2.new(0, SIDE_W, 1, 0),
		BackgroundColor3 = SURF,
		BackgroundTransparency = SHARP and 0.06 or (0.45 + GLASS * 0.15),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, body)
	corner(side, 16)
	stroke(side, C.PinkLight, 2, 0)
	local tabScroll = new("ScrollingFrame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
	}, side)
	local blob = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromOffset(6, 26),
		Size = UDim2.new(1, -12, 0, TAB_H - 4),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Visible = false,
		ZIndex = 1,
	}, tabScroll)
	corner(blob, UDim.new(0.5, 0))
	grad(blob, { Rotation = 0, Color = BLOB_SEQ })
	stroke(blob, WHITE, 2, 0)
	local tabList = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		ZIndex = 2,
	}, tabScroll)
	new("UIListLayout", { Padding = UDim.new(0, TAB_GAP), SortOrder = Enum.SortOrder.LayoutOrder }, tabList)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 8),
		PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
	}, tabList)
	self._blob, self._tabList = blob, tabList

	local pages = new("Frame", {
		Position = UDim2.fromOffset(SIDE_W + 8, 0),
		Size = UDim2.new(1, -(SIDE_W + 8), 1, 0),
		BackgroundColor3 = SURF,
		BackgroundTransparency = SHARP and 0.08 or (0.35 + GLASS * 0.15),
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, body)
	corner(pages, 16)
	stroke(pages, C.LavLight, 2, 0)
	self._pages = pages

	----------------------------------------------------------------------
	-- arrastrar (barra superior)
	----------------------------------------------------------------------
	local drag
	maid:Add(top.InputBegan:Connect(function(input)
		if isPress(input) then
			drag = { start = input.Position, from = self.Pos, input = input }
		end
	end))
	maid:Add(UIS.InputChanged:Connect(function(input)
		if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = input.Position - drag.start
			self:_setPos(drag.from + Vector2.new(d.X, d.Y))
		end
	end))
	maid:Add(UIS.InputEnded:Connect(function(input)
		if drag and (input == drag.input or isPress(input)) then
			drag = nil
		end
	end))

	----------------------------------------------------------------------
	-- redimensionar
	----------------------------------------------------------------------
	if resizable then
		local grip = new("TextButton", {
			AnchorPoint = Vector2.new(1, 1),
			Position = UDim2.new(1, -4, 1, -4),
			Size = UDim2.fromOffset(22, 22),
			BackgroundTransparency = 1,
			Text = "",
			ZIndex = 20,
		}, win)
		for _, p in ipairs({ { 16, 16 }, { 10, 16 }, { 16, 10 } }) do
			local d = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(p[1], p[2]),
				Size = UDim2.fromOffset(5, 5),
				BackgroundColor3 = C.Pink,
				BorderSizePixel = 0,
				ZIndex = 21,
			}, grip)
			corner(d, UDim.new(0.5, 0))
		end
		local rs
		maid:Add(grip.InputBegan:Connect(function(input)
			if isPress(input) then
				rs = { start = input.Position, size0 = self.Size, pos0 = self.Pos, input = input }
			end
		end))
		maid:Add(UIS.InputChanged:Connect(function(input)
			if rs and (input == rs.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
				local d = input.Position - rs.start
				local v = viewport()
				local ns = Vector2.new(
					clampN(rs.size0.X + d.X, MIN_W, math.max(MIN_W, v.X - 20)),
					clampN(rs.size0.Y + d.Y, MIN_H, math.max(MIN_H, v.Y - 20))
				)
				self.Size = ns
				win.Size = UDim2.fromOffset(ns.X, ns.Y)
				if self._shape then
					self._shape:Rebuild()
				end
				self:_setPos(rs.pos0 + (ns - rs.size0) / 2)
			end
		end))
		maid:Add(UIS.InputEnded:Connect(function(input)
			if rs and (input == rs.input or isPress(input)) then
				rs = nil
			end
		end))
	end

	----------------------------------------------------------------------
	-- burbuja (minimizado): la ranita flotando
	----------------------------------------------------------------------
	local bub = new("TextButton", {
		Name = "Bubble",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(56, 96),
		Size = UDim2.fromOffset(64, 64),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		Visible = false,
		ZIndex = 30,
	}, gui)
	corner(bub, UDim.new(0.5, 0))
	grad(bub, { Rotation = 60, Color = BG_SEQ })
	local bubScale = new("UIScale", { Scale = 0.001 }, bub)
	local bst = stroke(bub, WHITE, 4, 0)
	if SHARP then
		bst.Thickness = 2
	end
	local bgr = grad(bst, { Color = RAINBOW })
	loopTween(maid, bgr, 3.5, { Rotation = 360 }, Enum.EasingStyle.Linear, false, IN)
	if SHARP then
		-- burbuja cristal: rombo de hielo con brillo, X de rayos y puntas
		bub.BackgroundTransparency = 1
		bst.Enabled = false
		local function dia(size, col, tr, z, rot, ox, oy)
			return new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.new(0.5, ox or 0, 0.5, oy or 0),
				Size = UDim2.fromOffset(size, size),
				Rotation = rot or 45,
				BackgroundColor3 = col,
				BackgroundTransparency = tr,
				BorderSizePixel = 0,
				ZIndex = z,
			}, bub)
		end
		local glow = dia(58, C.Pink, 0.8, 29)
		loopTween(maid, glow, 1.4, { BackgroundTransparency = 0.96, Size = UDim2.fromOffset(70, 70) }, Enum.EasingStyle.Sine, true)
		for _, r in ipairs({ 45, -45 }) do
			new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				Size = UDim2.fromOffset(78, 3),
				Rotation = r,
				BackgroundColor3 = C.Hi,
				BackgroundTransparency = 0.25,
				BorderSizePixel = 0,
				ZIndex = 29,
			}, bub)
		end
		for _, t in ipairs({ { 0, -34 }, { 0, 34 }, { -34, 0 }, { 34, 0 } }) do
			dia(10, C.Hi, 0, 30, 45, t[1], t[2])
		end
		dia(48, C.Pink, 0, 30)
		local inner = dia(42, C.LavLight, 0, 30)
		grad(inner, { Rotation = 90, Color = BG_SEQ })
	end
	local bfrog = buildMascot(bub, 40, maid, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0.5, 4),
		ZIndex = 31,
	})
	bfrog.Root.Position = UDim2.new(0.5, 0, 0.5, 8)
	loopTween(maid, bfrog.Root, 0.7, { Position = UDim2.new(0.5, 0, 0.5, 2) }, Enum.EasingStyle.Sine, true)
	self._bub, self._bubScale = bub, bubScale

	local bd
	maid:Add(bub.InputBegan:Connect(function(input)
		if isPress(input) then
			bd = { start = input.Position, from = bub.AbsolutePosition + bub.AbsoluteSize / 2, moved = false, input = input }
		end
	end))
	maid:Add(UIS.InputChanged:Connect(function(input)
		if bd and (input == bd.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = input.Position - bd.start
			local dv = Vector2.new(d.X, d.Y)
			if dv.Magnitude > 6 then
				bd.moved = true
			end
			if bd.moved then
				local v = viewport()
				local p = bd.from + dv
				bub.Position = UDim2.fromOffset(clampN(p.X, 34, v.X - 34), clampN(p.Y, 34, v.Y - 34))
			end
		end
	end))
	maid:Add(UIS.InputEnded:Connect(function(input)
		if bd and (input == bd.input or isPress(input)) then
			local wasClick = not bd.moved
			bd = nil
			if wasClick then
				self:Restore()
			end
		end
	end))

	----------------------------------------------------------------------
	-- notificaciones y log
	----------------------------------------------------------------------
	local notifList = new("Frame", {
		Name = "Notifications",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -16, 1, -64),
		Size = UDim2.new(0, 300, 1, -96),
		BackgroundTransparency = 1,
		ZIndex = 60,
	}, gui)
	new("UIListLayout", {
		Padding = UDim.new(0, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
		VerticalAlignment = Enum.VerticalAlignment.Bottom,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
	}, notifList)
	self._notifList = notifList

	local pill = new("Frame", {
		Name = "LogPill",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -16),
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		BackgroundColor3 = SURF,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ZIndex = 70,
	}, gui)
	corner(pill, UDim.new(0.5, 0))
	new("UIPadding", {
		PaddingLeft = UDim.new(0, 16), PaddingRight = UDim.new(0, 16),
		PaddingTop = UDim.new(0, 7), PaddingBottom = UDim.new(0, 7),
	}, pill)
	local pillSt = stroke(pill, C.Pink, 2.5, 1)
	local pillLbl = mkText(pill, "", 13, C.Plum, FONT, {
		AutomaticSize = Enum.AutomaticSize.XY,
		Size = UDim2.fromOffset(0, 0),
		TextTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	self._pill, self._pillSt, self._pillLbl = pill, pillSt, pillLbl

	maid:Add(UIS.InputBegan:Connect(function(input, gpe)
		if gpe or self._listening then
			return
		end
		if input.KeyCode == self.ToggleKey and self.ToggleKey ~= Enum.KeyCode.Unknown then
			self:Toggle()
		end
	end))

	-- intro del logo (solo tema Deep Ocean). Cfg: Intro = false para saltarla
	if (THEME.Decor == "ocean" or THEME.Decor == "crystal") and cfg.Intro ~= false and UI_Library.Intro ~= false then
		self._intro = true
		task.spawn(function()
			local ok, err = pcall(playIntro, self, gui)
			if not ok then
				warn("[DeepBlueHub] intro: " .. tostring(err))
			end
			self._intro = false
			if not self.Destroyed and self.State == "hidden" then
				self:_open()
			end
		end)
	else
		self:_open()
	end
	return self
end

--------------------------------------------------------------------------
-- ESTADOS (abierta / minimizada / oculta) con rebote
--------------------------------------------------------------------------
function Window:_clampPos(p)
	local vp = viewport()
	local w, h = self.Size.X, self.Size.Y
	return Vector2.new(
		clampN(p.X, 100 - vp.X / 2 - w / 2, vp.X / 2 - 100 + w / 2),
		clampN(p.Y, -vp.Y / 2 + h / 2, vp.Y / 2 - 44 + h / 2)
	)
end

function Window:_setPos(p)
	self.Pos = self:_clampPos(p)
	self._win.Position = UDim2.new(0.5, self.Pos.X, 0.5, self.Pos.Y)
end

function Window:_showBubble()
	self._tok = self._tok + 1
	self._bub.Visible = true
	self._bubScale.Scale = 0.2
	tween(self._bubScale, 0.55, { Scale = 1 }, EASE_BACK)
end

function Window:_hideBubble()
	if not self._bub.Visible then
		return
	end
	self._tok = self._tok + 1
	local tok = self._tok
	tween(self._bubScale, 0.25, { Scale = 0.001 }, EASE_BACK, IN)
	task.delay(0.27, function()
		if self._tok == tok and self._bub then
			self._bub.Visible = false
		end
	end)
end

function Window:_hideWindow()
	self._tok = self._tok + 1
	local tok = self._tok
	tween(self._wscale, 0.3, { Scale = 0.001 }, EASE_BACK, IN)
	task.delay(0.32, function()
		if self._tok == tok and self._win then
			self._win.Visible = false
		end
	end)
end

function Window:_open()
	if self.Destroyed then
		return
	end
	self.State = "open"
	self._tok = self._tok + 1
	if not self._win.Visible then
		self._win.Visible = true
		self._wscale.Scale = 0.55
	end
	tween(self._wscale, 0.6, { Scale = 1 }, EASE_BACK)
	if self._bub.Visible then
		self:_hideBubble()
	end
	self._mascot:Hop()
end

function Window:Minimize()
	if self.Destroyed or self.State ~= "open" then
		return
	end
	self.State = "min"
	self:_hideWindow()
	task.delay(0.15, function()
		if self.State == "min" and not self.Destroyed then
			self:_showBubble()
		end
	end)
end

function Window:Restore()
	if self.Destroyed then
		return
	end
	if self.State == "min" then
		self:_open()
	end
end

-- Espera (yield) a que termine la intro del logo. Util en tu Main antes de
-- cargar modulos que destruyen GUIs (NoPopUps, etc.).
function Window:WaitIntro()
	local t0 = os.clock()
	while self._intro and not self.Destroyed and os.clock() - t0 < 14 do
		task.wait(0.1)
	end
	if self._intro then
		warn("[DeepBlueHub] WaitIntro: la intro tardo demasiado, se continua igual")
	end
end

function Window:Toggle()
	if self.Destroyed or self._intro then
		return
	end
	if self.State == "hidden" then
		if self._prev == "min" then
			self.State = "min"
			self:_showBubble()
		else
			self:_open()
		end
	else
		self._prev = self.State
		self.State = "hidden"
		self:_hideWindow()
		self:_hideBubble()
	end
end

function Window:SetToggleKey(key)
	self.ToggleKey = key
end

function Window:SetTitle(title, subtitle)
	if title then
		self.Title = title
		self._titleLbl.Text = title
	end
	if subtitle then
		self.Subtitle = subtitle
		self._subLbl.Text = string.upper(subtitle)
	end
end

function Window:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	if UI_Library._current == self then
		UI_Library._current = nil
	end
	self.State = "closed"
	if self._bub then
		self._bub.Visible = false
	end
	if self._win and self._win.Visible then
		tween(self._wscale, 0.3, { Scale = 0.001 }, EASE_BACK, IN)
	end
	if type(self.OnClose) == "function" then
		task.spawn(self.OnClose)
	end
	task.delay(0.4, function()
		self.Maid:Destroy()
	end)
end

--------------------------------------------------------------------------
-- LOG (pildora) y NOTIFICACIONES
--------------------------------------------------------------------------
function Window:_log(msg)
	if not self.LogEvents or self.Destroyed then
		return
	end
	self._logN = self._logN + 1
	local n = self._logN
	self._pillLbl.Text = msg
	tween(self._pill, 0.25, { BackgroundTransparency = 0.05 })
	tween(self._pillSt, 0.25, { Transparency = 0 })
	tween(self._pillLbl, 0.25, { TextTransparency = 0 })
	task.delay(1.8, function()
		if self._logN == n and not self.Destroyed then
			tween(self._pill, 0.3, { BackgroundTransparency = 1 })
			tween(self._pillSt, 0.3, { Transparency = 1 })
			tween(self._pillLbl, 0.3, { TextTransparency = 1 })
		end
	end)
end

-- NOTIFY_COLORS se rellena en applyTheme()

local function noteIcon(parent, kind, accent)
	local circ = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(32, 32),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, parent)
	corner(circ, UDim.new(0.5, 0))
	stroke(circ, WHITE, 2.5, 0)
	local function bar(x, y, w, h, rot)
		local b = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, y),
			Size = UDim2.fromOffset(w, h),
			Rotation = rot,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
			ZIndex = 4,
		}, circ)
		corner(b, UDim.new(0.5, 0))
	end
	if kind == "success" then
		bar(0.38, 0.58, 8, 3.5, 45)
		bar(0.6, 0.5, 14, 3.5, -50)
	elseif kind == "error" then
		bar(0.5, 0.5, 15, 3.5, 45)
		bar(0.5, 0.5, 15, 3.5, -45)
	else
		mkText(circ, kind == "warning" and "!" or "i", 20, WHITE, FONT, {
			TextXAlignment = Enum.TextXAlignment.Center,
			ZIndex = 4,
		})
	end
end

function Window:Notify(opts)
	if self.Destroyed then
		return
	end
	if type(opts) ~= "table" then
		opts = { Content = tostring(opts) }
	end
	local kind = opts.Type or "info"
	if kind == "warn" then
		kind = "warning"
	end
	local title = tostring(opts.Title or self.Title)
	local content = tostring(opts.Content or "")
	local dur = opts.Duration or 4
	local accent = NOTIFY_COLORS[kind] or C.Sky
	local textW = 300 - 66
	local th = TextService:GetTextSize(title, 15, FONT, Vector2.new(textW, 1000)).Y
	local ch = 0
	if content ~= "" then
		ch = TextService:GetTextSize(content, 13, FONT_BODY, Vector2.new(textW, 1000)).Y
	end
	local h = math.max(58, 12 + th + (ch > 0 and 4 + ch or 0) + 16)

	self._notifN = self._notifN + 1
	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, h),
		BackgroundTransparency = 1,
		LayoutOrder = self._notifN,
	}, self._notifList)
	local card = new("Frame", {
		Position = UDim2.new(1.4, 0, 0, 0),
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ClipsDescendants = true,
	}, holder)
	corner(card, 16)
	grad(card, { Rotation = 60, Color = BG_SEQ })
	stroke(card, accent, 3, 0)
	noteIcon(card, kind, accent)
	mkText(card, title, 15, C.Plum, FONT, {
		Position = UDim2.fromOffset(54, 10),
		Size = UDim2.new(1, -66, 0, th),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	if ch > 0 then
		mkText(card, content, 13, C.PlumSoft, FONT_BODY, {
			Position = UDim2.fromOffset(54, 10 + th + 4),
			Size = UDim2.new(1, -66, 0, ch),
			TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Top,
		})
	end
	local timeline = new("Frame", {
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1),
		Size = UDim2.new(1, 0, 0, 4),
		BackgroundColor3 = accent,
		BorderSizePixel = 0,
	}, card)
	local hit = new("TextButton", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Text = "", ZIndex = 8 }, card)

	tween(card, 0.6, { Position = UDim2.new(0, 0, 0, 0) }, EASE_BACK)
	if dur > 0 then
		tween(timeline, dur, { Size = UDim2.new(0, 0, 0, 4) }, Enum.EasingStyle.Linear)
	end

	local closed = false
	local obj = {}
	function obj:Close()
		if closed then
			return
		end
		closed = true
		tween(card, 0.35, { Position = UDim2.new(1.4, 0, 0, 0) }, EASE_BACK, IN)
		task.delay(0.35, function()
			tween(holder, 0.25, { Size = UDim2.new(1, 0, 0, 0) }, Enum.EasingStyle.Quart)
			task.delay(0.3, function()
				holder:Destroy()
			end)
		end)
	end
	hit.MouseButton1Click:Connect(function()
		obj:Close()
	end)
	if dur > 0 then
		task.delay(dur, function()
			obj:Close()
		end)
	end
	return obj
end

--------------------------------------------------------------------------
-- PESTANAS (cambio con slide, tinta elastica y filas que rebotan una a una)
--------------------------------------------------------------------------
function Window:CreateTab(name)
	name = tostring(name or "TAB")
	local tab = setmetatable({}, Tab)
	local maid = self.Maid
	tab.Window = self
	tab.Name = name
	tab.Index = #self.Tabs + 1
	tab.Color = CONFETTI[(tab.Index - 1) % #CONFETTI + 1]
	tab._n = 0
	tab.Items = {}

	local btn = new("TextButton", {
		Name = name,
		Size = UDim2.new(1, 0, 0, TAB_H),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
		LayoutOrder = tab.Index,
	}, self._tabList)
	local dot = new("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 12, 0.5, 0),
		Size = UDim2.fromOffset(11, 11),
		BackgroundColor3 = tab.Color,
		BorderSizePixel = 0,
	}, btn)
	corner(dot, UDim.new(0.5, 0))
	if SHARP then
		dot.Rotation = 45
	end
	local lbl = mkText(btn, string.upper(name), 13, C.PlumSoft, FONT, {
		Position = UDim2.fromOffset(32, 0),
		Size = UDim2.new(1, -34, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	tab.Button, tab.Label, tab.Dot = btn, lbl, dot

	local page = new("ScrollingFrame", {
		Name = name,
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 4,
		ScrollBarImageColor3 = C.Pink,
		ScrollBarImageTransparency = 0.2,
		VerticalScrollBarInset = Enum.ScrollBarInset.None,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		Visible = false,
	}, self._pages)
	new("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }, page)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 12),
	}, page)
	tab.Page = page

	hover(maid, btn, function()
		if self.ActiveTab ~= tab then
			tween(lbl, 0.2, { TextColor3 = C.Pink })
			tween(dot, 0.3, { Size = UDim2.fromOffset(15, 15) }, EASE_BACK)
		end
	end, function()
		if self.ActiveTab ~= tab then
			tween(lbl, 0.2, { TextColor3 = C.PlumSoft })
			tween(dot, 0.3, { Size = UDim2.fromOffset(11, 11) }, EASE_BACK)
		end
	end)
	maid:Add(btn.MouseButton1Click:Connect(function()
		self:SelectTab(tab)
	end))

	self.Tabs[#self.Tabs + 1] = tab
	if #self.Tabs == 1 then
		self:SelectTab(tab, true)
	end
	return tab
end

function Window:SelectTab(t, instant)
	if type(t) == "string" then
		for _, x in ipairs(self.Tabs) do
			if x.Name == t then
				t = x
				break
			end
		end
	end
	if type(t) ~= "table" or self.ActiveTab == t then
		return
	end
	local old = self.ActiveTab
	local dir = 1
	if old then
		dir = (t.Index > old.Index) and 1 or -1
		old.Page.Visible = false
		tween(old.Label, 0.25, { TextColor3 = C.PlumSoft })
		tween(old.Dot, 0.3, { BackgroundColor3 = old.Color, Size = UDim2.fromOffset(11, 11) }, EASE_BACK)
	end
	self.ActiveTab = t
	t.Page.Visible = true
	tween(t.Label, 0.25, { TextColor3 = WHITE })
	tween(t.Dot, 0.3, { BackgroundColor3 = WHITE, Size = UDim2.fromOffset(13, 13) }, EASE_BACK)

	-- tinta elastica: se mueve con rebote y se estira como gelatina
	local blob = self._blob
	local y = 8 + (t.Index - 1) * (TAB_H + TAB_GAP) + TAB_H / 2
	blob.Visible = true
	if instant then
		blob.Position = UDim2.fromOffset(6, y)
	else
		tween(blob, 0.5, { Position = UDim2.fromOffset(6, y) }, EASE_BACK)
		tween(blob, 0.14, { Size = UDim2.new(1, -4, 0, TAB_H + 12) })
		task.delay(0.14, function()
			if not self.Destroyed then
				tween(blob, 0.4, { Size = UDim2.new(1, -12, 0, TAB_H - 4) }, EASE_BACK)
			end
		end)
		self._mascot:Hop()
	end

	if not instant then
		t.Page.CanvasPosition = Vector2.new(0, 0)
		t.Page.Position = UDim2.fromOffset(dir * 34, 0)
		tween(t.Page, 0.5, { Position = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Quart)
		for i, it in ipairs(t.Items) do
			it.Frame.Visible = false
			it.Frame.Position = UDim2.fromOffset(dir * 70, 0)
			it.Scale.Scale = 0.8
			task.delay(math.min((i - 1) * 0.05, 0.55), function()
				if self.Destroyed then
					return
				end
				it.Frame.Visible = true
				tween(it.Frame, 0.55, { Position = UDim2.fromOffset(0, 0) }, EASE_BACK)
				tween(it.Scale, 0.55, { Scale = 1 }, EASE_BACK)
			end)
		end
	end
end

function Tab:Select()
	self.Window:SelectTab(self)
end

--------------------------------------------------------------------------
-- BASE DE FILAS
-- Devuelve: row (el marco visible), stroke, holder (contenedor del layout).
-- Para ocultar un elemento por completo usa holder (row.Parent).
--------------------------------------------------------------------------
local function makeItem(tab, h, plain)
	tab._n = tab._n + 1
	local holder = new("Frame", {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		LayoutOrder = tab._n,
	}, tab.Page)
	local row = new("Frame", {
		Size = UDim2.new(1, 0, 0, h),
		BackgroundColor3 = SHARP and C.LavLight or SURF,
		BackgroundTransparency = plain and 1 or (SHARP and 0.1 or (0.12 + GLASS * 0.16)),
		BorderSizePixel = 0,
	}, holder)
	local st
	if not plain then
		corner(row, 16)
		st = stroke(row, C.PinkLight, 2, 0)
		if SHARP then
			new("Frame", {
				Size = UDim2.new(0, 3, 1, 0),
				BackgroundColor3 = C.Pink,
				BackgroundTransparency = 0.35,
				BorderSizePixel = 0,
				ZIndex = 2,
			}, row)
		end
		hover(tab.Window.Maid, row, function()
			tween(st, 0.2, { Color = C.Pink })
		end, function()
			tween(st, 0.2, { Color = C.PinkLight })
		end)
	end
	local sc = new("UIScale", { Scale = 1 }, row)
	tab.Items[#tab.Items + 1] = { Frame = row, Scale = sc }
	return row, st, holder
end

-- API para modulos externos (assets.lua): orden de filas y animacion de entrada
function Tab:NextOrder()
	self._n = self._n + 1
	return self._n
end

function Tab:Register(frame)
	local sc = new("UIScale", { Scale = 1 }, frame)
	self.Items[#self.Items + 1] = { Frame = frame, Scale = sc }
	return sc
end

local function hitButton(parent, z)
	return new("TextButton", {
		Size = UDim2.fromScale(1, 1),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = z or 6,
	}, parent)
end

local function faceDots(parent, z)
	if SHARP then
		return
	end
	for _, x in ipairs({ 0.32, 0.68 }) do
		local e = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.42),
			Size = UDim2.fromOffset(3, 4),
			BackgroundColor3 = C.Ink,
			BorderSizePixel = 0,
			ZIndex = z,
		}, parent)
		corner(e, UDim.new(0.5, 0))
	end
end

--------------------------------------------------------------------------
-- SECCION / LABEL / INFO / DIVISOR
--------------------------------------------------------------------------
function Tab:AddSection(str)
	local row = makeItem(self, 30, true)
	local pill = new("Frame", {
		Position = UDim2.fromOffset(2, 3),
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		BackgroundColor3 = C.Lav,
		BorderSizePixel = 0,
	}, row)
	corner(pill, UDim.new(0.5, 0))
	stroke(pill, WHITE, 2, 0)
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 14) }, pill)
	local lbl = mkText(pill, string.upper(str), 12, WHITE, FONT, {
		AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 24),
		TextStrokeColor3 = C.Ink,
		TextStrokeTransparency = 0.75,
	})
	local obj = { Instance = row }
	function obj:SetText(s)
		lbl.Text = string.upper(s)
	end
	return obj
end

function Tab:AddInfo(title, body)
	local row = makeItem(self, 0)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.new(1, 0, 0, 0)
	new("UIPadding", {
		PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10),
		PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12),
	}, row)
	local ic = new("Frame", {
		Size = UDim2.fromOffset(28, 28),
		BackgroundColor3 = C.Sky,
		BorderSizePixel = 0,
	}, row)
	corner(ic, UDim.new(0.5, 0))
	stroke(ic, WHITE, 2, 0)
	mkText(ic, "i", 17, WHITE, FONT, { TextXAlignment = Enum.TextXAlignment.Center })
	local col = new("Frame", {
		Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -38, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
	}, row)
	new("UIListLayout", { Padding = UDim.new(0, 3), SortOrder = Enum.SortOrder.LayoutOrder }, col)
	local t = mkText(col, title or "", 15, C.Pink, FONT, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = 1,
	})
	local b = mkText(col, body or "", 13, C.PlumSoft, FONT_BODY, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
		LayoutOrder = 2,
	})
	local obj = { Instance = row }
	function obj:Set(ti, bo)
		if ti then
			t.Text = ti
		end
		if bo then
			b.Text = bo
		end
	end
	obj.SetText = function(_, s)
		b.Text = s
	end
	return obj
end

function Tab:AddParagraph(title, body)
	return self:AddInfo(title, body)
end

function Tab:AddLabel(str)
	local row = makeItem(self, 0, true)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.Size = UDim2.new(1, 0, 0, 0)
	local lbl = mkText(row, str, 13, C.PlumSoft, FONT_BODY, {
		Size = UDim2.new(1, 0, 0, 0),
		AutomaticSize = Enum.AutomaticSize.Y,
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	new("UIPadding", { PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6) }, lbl)
	local obj = { Instance = row }
	function obj:SetText(s)
		lbl.Text = s
	end
	return obj
end

function Tab:AddDivider()
	local row = makeItem(self, 14, true)
	local box = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(0, 8),
		AutomaticSize = Enum.AutomaticSize.X,
		BackgroundTransparency = 1,
	}, row)
	new("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 8),
		VerticalAlignment = Enum.VerticalAlignment.Center,
	}, box)
	for i = 1, 7 do
		local d = new("Frame", {
			Size = UDim2.fromOffset(i == 4 and 10 or 6, i == 4 and 10 or 6),
			BackgroundColor3 = CONFETTI[i % #CONFETTI + 1],
			BorderSizePixel = 0,
			LayoutOrder = i,
		}, box)
		corner(d, UDim.new(0.5, 0))
		if SHARP then
			d.Rotation = 45
		end
	end
	return { Instance = row }
end

--------------------------------------------------------------------------
-- TOGGLE (interruptor con carita que se sonroja)
--------------------------------------------------------------------------
function Tab:AddToggle(str, default, callback)
	local win = self.Window
	local maid = win.Maid
	local row = makeItem(self, 46)
	local state = default and true or false
	local label = mkText(row, str, 15, C.Plum, FONT, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -88, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local btn = hitButton(row)

	local trk = new("Frame", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(54, 28),
		BackgroundColor3 = TRACK_A,
		BorderSizePixel = 0,
	}, row)
	corner(trk, UDim.new(0.5, 0))
	stroke(trk, EDGE, 2, 0)
	local fill = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
	}, trk)
	corner(fill, UDim.new(0.5, 0))
	grad(fill, { Color = cseq(C.Pink, C.Peach) })
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(15, 14),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, trk)
	corner(knob, UDim.new(0.5, 0))
	stroke(knob, C.PinkLight, 1.5, 0)
	faceDots(knob, 4)
	local cheeks = {}
	for _, x in ipairs({ 0.12, 0.88 }) do
		local c = new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(x, 0.68),
			Size = UDim2.fromOffset(6, 4),
			BackgroundColor3 = C.Pink,
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			ZIndex = 4,
			Visible = not SHARP,
		}, knob)
		corner(c, UDim.new(0.5, 0))
		cheeks[#cheeks + 1] = c
	end

	local function render(animate)
		local x = state and 39 or 15
		if animate then
			tween(knob, 0.4, { Position = UDim2.fromOffset(x, 14) }, EASE_BACK)
			tween(knob, 0.09, { Size = UDim2.fromOffset(30, 18) })
			task.delay(0.09, function()
				tween(knob, 0.35, { Size = UDim2.fromOffset(22, 22) }, EASE_BACK)
			end)
			tween(fill, 0.25, { BackgroundTransparency = state and 0 or 1 })
			for _, c in ipairs(cheeks) do
				tween(c, 0.25, { BackgroundTransparency = state and 0.15 or 1 })
			end
			tween(label, 0.25, { TextColor3 = state and C.Hi or C.Plum })
		else
			knob.Position = UDim2.fromOffset(x, 14)
			fill.BackgroundTransparency = state and 0 or 1
			for _, c in ipairs(cheeks) do
				c.BackgroundTransparency = state and 0.15 or 1
			end
			label.TextColor3 = state and C.Hi or C.Plum
		end
	end
	render(false)

	local obj = { Instance = row }
	local function set(v, silent)
		v = v and true or false
		if v == state then
			return
		end
		state = v
		render(true)
		if not silent then
			win:_log(string.format("Toggle %s -> %s", str, tostring(v)))
			fire(callback, v)
		end
	end
	function obj:Set(v, silent)
		set(v, silent)
	end
	function obj:Get()
		return state
	end
	maid:Add(btn.MouseButton1Click:Connect(function()
		set(not state, false)
	end))
	return obj
end

--------------------------------------------------------------------------
-- SLIDER (perilla con carita)
--------------------------------------------------------------------------
function Tab:AddSlider(str, min, max, default, callback, step, suffix)
	local win = self.Window
	local maid = win.Maid
	min, max = min or 0, max or 100
	step = (step and step > 0) and step or 1
	suffix = suffix or ""
	local dec = decimalsOf(step)
	local function fmt(v)
		return string.format("%." .. dec .. "f", v) .. suffix
	end
	local val = clampN(default or min, min, max)
	local row = makeItem(self, 66)

	mkText(row, str, 15, C.Plum, FONT, {
		Position = UDim2.fromOffset(14, 6),
		Size = UDim2.new(1, -110, 0, 24),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local pill = new("Frame", {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -12, 0, 8),
		Size = UDim2.fromOffset(72, 22),
		BackgroundColor3 = C.Pink,
		BorderSizePixel = 0,
	}, row)
	corner(pill, UDim.new(0.5, 0))
	stroke(pill, EDGE, 2, 0)
	local vlbl = mkText(pill, fmt(val), 13, WHITE, FONT, { TextXAlignment = Enum.TextXAlignment.Center })

	local bar = new("Frame", {
		Position = UDim2.new(0, 16, 0, 46),
		Size = UDim2.new(1, -32, 0, 10),
		BackgroundColor3 = TRACK_B,
		BorderSizePixel = 0,
	}, row)
	corner(bar, UDim.new(0.5, 0))
	stroke(bar, EDGE, 2, 0)
	local fill = new("Frame", { Size = UDim2.fromScale(0, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 }, bar)
	corner(fill, UDim.new(0.5, 0))
	grad(fill, { Color = cseq(C.Pink, C.Lav) })
	local knob = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.fromOffset(22, 22),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, bar)
	corner(knob, UDim.new(0.5, 0))
	stroke(knob, C.Pink, 2.5, 0)
	faceDots(knob, 4)
	if SHARP then
		knob.Rotation = 45
	end
	local hit = new("TextButton", {
		Position = UDim2.new(0, 8, 0, 34),
		Size = UDim2.new(1, -16, 0, 32),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 6,
	}, row)

	local function frac(v)
		return max > min and (v - min) / (max - min) or 0
	end
	local function place(q, animated)
		if animated then
			tween(fill, 0.1, { Size = UDim2.fromScale(q, 1) })
			tween(knob, 0.1, { Position = UDim2.fromScale(q, 0.5) })
		else
			fill.Size = UDim2.fromScale(q, 1)
			knob.Position = UDim2.fromScale(q, 0.5)
		end
	end
	place(frac(val), false)

	local function snapVal(v)
		v = clampN(v, min, max)
		v = min + math.floor((v - min) / step + 0.5) * step
		v = clampN(v, min, max)
		return tonumber(string.format("%." .. dec .. "f", v))
	end
	local function set(v, silent)
		v = snapVal(v)
		local changed = v ~= val
		val = v
		vlbl.Text = fmt(v)
		place(frac(v), true)
		if changed and not silent then
			win:_log(string.format("Slider %s -> %s", str, fmt(v)))
			fire(callback, v)
		end
	end

	local dragging, dragInput = false, nil
	local function fromInput(input)
		local a = (input.Position.X - bar.AbsolutePosition.X) / math.max(bar.AbsoluteSize.X, 1)
		set(min + clampN(a, 0, 1) * (max - min), false)
	end
	local function stop()
		if not dragging then
			return
		end
		dragging, dragInput = false, nil
		self.Page.ScrollingEnabled = true
		tween(knob, 0.35, { Size = UDim2.fromOffset(22, 22) }, EASE_BACK)
		tween(pill, 0.3, { Size = UDim2.fromOffset(72, 22) }, EASE_BACK)
	end
	maid:Add(hit.InputBegan:Connect(function(input)
		if isPress(input) then
			dragging, dragInput = true, input
			self.Page.ScrollingEnabled = false
			tween(knob, 0.3, { Size = UDim2.fromOffset(30, 30) }, EASE_BACK)
			tween(pill, 0.3, { Size = UDim2.fromOffset(82, 26) }, EASE_BACK)
			fromInput(input)
		end
	end))
	maid:Add(UIS.InputChanged:Connect(function(input)
		if dragging and (input == dragInput or input.UserInputType == Enum.UserInputType.MouseMovement) then
			fromInput(input)
		end
	end))
	maid:Add(UIS.InputEnded:Connect(function(input)
		if dragging and (input == dragInput or isPress(input)) then
			stop()
		end
	end))

	local obj = { Instance = row }
	function obj:Set(v, silent)
		set(v, silent)
	end
	function obj:Get()
		return val
	end
	return obj
end

--------------------------------------------------------------------------
-- BOTON (caramelo 3D que se hunde, con chispitas)
--------------------------------------------------------------------------
function Tab:AddButton(str, callback)
	local win = self.Window
	local maid = win.Maid
	local row = makeItem(self, 46, true)

	local shadow = new("Frame", {
		Position = UDim2.fromOffset(0, 6),
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = C.PinkDark,
		BorderSizePixel = 0,
	}, row)
	corner(shadow, 16)
	local face = new("Frame", {
		Size = UDim2.new(1, 0, 0, 38),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ClipsDescendants = true,
		ZIndex = 2,
	}, row)
	corner(face, 16)
	grad(face, { Rotation = 90, Color = CANDY })
	stroke(face, WHITE, 2.5, 0)
	local shine = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(-0.2, 0, 0.5, 0),
		Size = UDim2.new(0, 26, 2, 0),
		Rotation = 20,
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.55,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, face)
	local gloss = new("Frame", {
		Position = UDim2.fromOffset(14, 5),
		Size = UDim2.new(0.5, 0, 0, 5),
		BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.6,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, face)
	corner(gloss, UDim.new(0.5, 0))
	if SHARP then
		gloss.Visible = false
		new("Frame", { Size = UDim2.new(0, 4, 1, 0), BackgroundColor3 = C.Hi, BorderSizePixel = 0, ZIndex = 3 }, face)
		new("Frame", {
			Size = UDim2.new(1, 0, 0, 1),
			BackgroundColor3 = C.Hi,
			BackgroundTransparency = 0.35,
			BorderSizePixel = 0,
			ZIndex = 3,
		}, face)
	end
	local lbl = mkText(face, str, 15, WHITE, FONT, {
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = C.PinkDark,
		TextStrokeTransparency = 0.55,
		ZIndex = 4,
	})
	local btn = hitButton(row, 8)
	btn.Size = UDim2.new(1, 0, 0, 44)
	if CUR_THEME and CUR_THEME.Decor == "snow" then
		win._btnN = (win._btnN or 0) + 1
		if win._btnN % 2 == 1 then
			tangleLights(maid, row, 44)
		end
	end

	hover(maid, btn, function()
		tween(face, 0.2, { Position = UDim2.fromOffset(0, -2) }, EASE_BACK)
		shine.Position = UDim2.new(-0.2, 0, 0.5, 0)
		tween(shine, 0.7, { Position = UDim2.new(1.2, 0, 0.5, 0) })
	end, function()
		tween(face, 0.25, { Position = UDim2.fromOffset(0, 0) }, EASE_BACK)
	end)
	maid:Add(btn.InputBegan:Connect(function(input)
		if not isPress(input) then
			return
		end
		tween(face, 0.06, { Position = UDim2.fromOffset(0, 5) })
		local p = pointerPos(input) - row.AbsolutePosition
		burst(row, p.X, p.Y, 9, 44, CONFETTI, 9)
	end))
	maid:Add(btn.InputEnded:Connect(function(input)
		if isPress(input) then
			tween(face, 0.35, { Position = UDim2.fromOffset(0, 0) }, EASE_BACK)
		end
	end))
	maid:Add(btn.Activated:Connect(function()
		win:_log(string.format("Button %s clicked", str))
		win._mascot:Hop()
		fire(callback)
	end))

	local obj = { Instance = row }
	function obj:SetText(s)
		lbl.Text = s
	end
	function obj:Fire()
		fire(callback)
	end
	return obj
end

--------------------------------------------------------------------------
-- DROPDOWN (simple o multiple)
--------------------------------------------------------------------------
function Tab:AddDropdown(str, options, default, callback, multi)
	local win = self.Window
	local maid = win.Maid
	options = options or {}
	local row, st = makeItem(self, 46)
	row.ClipsDescendants = true
	local isOpen = false
	local current, picked = nil, {}
	local optBtns = {}

	local head = hitButton(row, 6)
	head.Size = UDim2.new(1, 0, 0, 46)
	mkText(row, str, 15, C.Plum, FONT, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(0.5, -14, 0, 46),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local vlbl = mkText(row, "", 13, C.Hi, FONT, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -46, 0, 0),
		Size = UDim2.new(0.5, -50, 0, 46),
		TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local chev = new("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -24, 0, 23),
		Size = UDim2.fromOffset(24, 24),
		BackgroundColor3 = C.Pink,
		BorderSizePixel = 0,
	}, row)
	corner(chev, UDim.new(0.5, 0))
	for i = 1, 2 do
		new("Frame", {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.new(0.5, i == 1 and -3 or 3, 0.5, 1),
			Size = UDim2.fromOffset(8, 3),
			Rotation = i == 1 and 45 or -45,
			BackgroundColor3 = WHITE,
			BorderSizePixel = 0,
		}, chev)
	end

	local list = new("ScrollingFrame", {
		Position = UDim2.fromOffset(10, 52),
		Size = UDim2.new(1, -20, 0, 0),
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		ScrollBarThickness = 3,
		ScrollBarImageColor3 = C.Pink,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y,
		ZIndex = 4,
	}, row)
	new("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }, list)

	local function listHeight()
		local vis = math.min(#options, 5)
		return vis * 32 + math.max(vis - 1, 0) * 4
	end
	local function display()
		if multi then
			local t = {}
			for _, o in ipairs(options) do
				if picked[o] then
					t[#t + 1] = tostring(o)
				end
			end
			vlbl.Text = #t > 0 and table.concat(t, ", ") or "None"
		else
			vlbl.Text = current ~= nil and tostring(current) or "Select"
		end
	end
	local function getValue()
		if not multi then
			return current
		end
		local t = {}
		for _, o in ipairs(options) do
			if picked[o] then
				t[#t + 1] = o
			end
		end
		return t
	end
	local function paint()
		for i, ob in ipairs(optBtns) do
			local v = options[i]
			local on = (multi and picked[v]) or (not multi and current == v)
			tween(ob.Label, 0.2, { TextColor3 = on and WHITE or C.PlumSoft })
			tween(ob.Btn, 0.25, { BackgroundTransparency = on and 0 or 1 })
			tween(ob.Dot, 0.3, { BackgroundTransparency = on and 0 or 1 }, EASE_BACK)
		end
	end
	local function resize()
		local h = isOpen and (46 + 6 + listHeight() + 10) or 46
		tween(row, 0.45, { Size = UDim2.new(1, 0, 0, h) }, EASE_BACK)
		tween(list, 0.45, { Size = UDim2.new(1, -20, 0, listHeight()) }, EASE_BACK)
	end
	local function setOpen(o)
		isOpen = o
		resize()
		tween(chev, 0.4, { Rotation = o and 180 or 0 }, EASE_BACK)
		tween(st, 0.25, { Color = o and C.Pink or C.PinkLight })
	end
	local function choose(i)
		local v = options[i]
		if multi then
			picked[v] = (not picked[v]) or nil
		else
			current = v
		end
		display()
		paint()
		local out = getValue()
		local shown = multi and ("{" .. #out .. "}") or tostring(out)
		win:_log(string.format("Dropdown %s -> %s", str, shown))
		fire(callback, out)
		if not multi then
			setOpen(false)
		end
	end
	local function build()
		for _, ob in ipairs(optBtns) do
			ob.Btn:Destroy()
		end
		optBtns = {}
		for i, o in ipairs(options) do
			local b = new("TextButton", {
				Size = UDim2.new(1, 0, 0, 32),
				BackgroundColor3 = C.Pink,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				Text = "",
				AutoButtonColor = false,
				LayoutOrder = i,
				ZIndex = 5,
			}, list)
			corner(b, UDim.new(0.5, 0))
			local dot = new("Frame", {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromOffset(16, 16),
				Size = UDim2.fromOffset(8, 8),
				BackgroundColor3 = WHITE,
				BackgroundTransparency = 1,
				BorderSizePixel = 0,
				ZIndex = 6,
			}, b)
			corner(dot, UDim.new(0.5, 0))
			local l = mkText(b, tostring(o), 14, C.PlumSoft, FONT, {
				Position = UDim2.fromOffset(30, 0),
				Size = UDim2.new(1, -36, 1, 0),
				TextTruncate = Enum.TextTruncate.AtEnd,
				ZIndex = 6,
			})
			maid:Add(b.MouseButton1Click:Connect(function()
				choose(i)
			end))
			optBtns[i] = { Btn = b, Label = l, Dot = dot }
		end
		paint()
	end

	if multi and type(default) == "table" then
		for _, v in ipairs(default) do
			picked[v] = true
		end
	elseif default ~= nil and not multi then
		current = default
	end
	build()
	display()
	maid:Add(head.MouseButton1Click:Connect(function()
		setOpen(not isOpen)
	end))

	local obj = { Instance = row }
	function obj:Get()
		return getValue()
	end
	function obj:Set(v, silent)
		if multi then
			picked = {}
			for _, x in ipairs(type(v) == "table" and v or { v }) do
				picked[x] = true
			end
		else
			current = v
		end
		display()
		paint()
		if not silent then
			fire(callback, getValue())
		end
	end
	function obj:Refresh(newOptions, keep)
		options = newOptions or {}
		if not keep then
			current, picked = nil, {}
		end
		build()
		display()
		if isOpen then
			resize()
		end
	end
	function obj:Close()
		setOpen(false)
	end
	return obj
end

--------------------------------------------------------------------------
-- KEYBIND
--------------------------------------------------------------------------
function Tab:AddKeybind(str, default, callback, changed)
	local win = self.Window
	local maid = win.Maid
	local row = makeItem(self, 46)
	local key = default
	local listening = false
	mkText(row, str, 15, C.Plum, FONT, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(1, -130, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local btn = new("TextButton", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(104, 28),
		BackgroundColor3 = C.LavLight,
		BorderSizePixel = 0,
		Text = "",
		AutoButtonColor = false,
	}, row)
	corner(btn, UDim.new(0.5, 0))
	local bst = stroke(btn, C.Lav, 2, 0)
	local btxt = mkText(btn, "", 13, C.Plum, FONT, {
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local function show()
		btxt.Text = listening and "..." or (key and string.upper(key.Name) or "NONE")
		tween(bst, 0.2, { Color = listening and C.Pink or C.Lav })
		tween(btn, 0.2, { BackgroundColor3 = listening and C.PinkLight or C.LavLight })
	end
	show()

	maid:Add(btn.MouseButton1Click:Connect(function()
		listening = not listening
		win._listening = listening
		show()
		tween(btn, 0.3, { Size = UDim2.fromOffset(112, 30) }, EASE_BACK)
		task.delay(0.15, function()
			tween(btn, 0.3, { Size = UDim2.fromOffset(104, 28) }, EASE_BACK)
		end)
	end))
	maid:Add(UIS.InputBegan:Connect(function(input, gpe)
		if listening then
			if input.UserInputType == Enum.UserInputType.Keyboard then
				listening = false
				if input.KeyCode == Enum.KeyCode.Escape then
					-- cancelar
				elseif input.KeyCode == Enum.KeyCode.Backspace then
					key = nil
				else
					key = input.KeyCode
				end
				show()
				task.defer(function()
					win._listening = false
				end)
				win:_log(string.format("Keybind %s -> %s", str, key and key.Name or "NONE"))
				fire(changed, key)
			end
			return
		end
		if not gpe and key and input.KeyCode == key then
			win:_log(string.format("Keybind %s pressed", str))
			fire(callback, key)
		end
	end))

	local obj = { Instance = row }
	function obj:Set(k)
		key = k
		show()
	end
	function obj:Get()
		return key
	end
	return obj
end

--------------------------------------------------------------------------
-- TEXTBOX
--------------------------------------------------------------------------
function Tab:AddTextbox(str, default, placeholder, callback)
	local win = self.Window
	local maid = win.Maid
	local row = makeItem(self, 46)
	mkText(row, str, 15, C.Plum, FONT, {
		Position = UDim2.fromOffset(14, 0),
		Size = UDim2.new(0.5, -14, 1, 0),
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	local box = new("TextBox", {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.new(0.5, -14, 0, 30),
		BackgroundColor3 = C.LavLight,
		BorderSizePixel = 0,
		Text = default or "",
		PlaceholderText = placeholder or "",
		PlaceholderColor3 = C.PlumSoft,
		TextColor3 = C.Plum,
		Font = FONT_BODY,
		TextSize = 14,
		ClearTextOnFocus = false,
		TextXAlignment = Enum.TextXAlignment.Left,
		ClipsDescendants = true,
	}, row)
	corner(box, UDim.new(0.5, 0))
	new("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }, box)
	local bst = stroke(box, C.Lav, 2, 0)
	maid:Add(box.Focused:Connect(function()
		tween(bst, 0.2, { Color = C.Pink })
		tween(box, 0.3, { BackgroundColor3 = FOCUS })
	end))
	maid:Add(box.FocusLost:Connect(function(enter)
		tween(bst, 0.2, { Color = C.Lav })
		tween(box, 0.3, { BackgroundColor3 = C.LavLight })
		-- no se registra el texto en el log (puede ser una contrasena)
		win:_log(string.format("Textbox %s updated", str))
		fire(callback, box.Text, enter)
	end))

	local obj = { Instance = row }
	function obj:Set(s)
		box.Text = tostring(s)
	end
	function obj:Get()
		return box.Text
	end
	return obj
end

--------------------------------------------------------------------------
-- PANEL DE FARMEO (flotante)
-- UI_Library.CreateFarmPanel(onStop | {OnStop=fn, Title="AUTO FARM"})
-- Panel:UpdateUI(hp, maxHp, kills, diamonds, souls, fps)
--------------------------------------------------------------------------
local FarmPanel = {}
FarmPanel.__index = FarmPanel

function UI_Library.CreateFarmPanel(opts)
	local onStop
	local title = "AUTO FARM"
	if type(opts) == "function" then
		onStop = opts
	elseif type(opts) == "table" then
		onStop = opts.OnStop or opts.Callback
		title = opts.Title or title
	end
	local self = setmetatable({}, FarmPanel)
	self.OnStop = onStop
	local maid = newMaid()
	self.Maid = maid

	local gui = new("ScreenGui", {
		Name = "FroggyFarm_" .. tostring(rng:NextInteger(1000, 9999)),
		ResetOnSpawn = false,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
		IgnoreGuiInset = true,
		DisplayOrder = 9998,
	})
	pcall(function()
		if syn and syn.protect_gui then
			syn.protect_gui(gui)
		end
	end)
	mountGui(gui)
	maid:Add(gui)
	self.Gui = gui

	local panel = new("Frame", {
		Name = "FarmPanel",
		Position = UDim2.fromOffset(16, 90),
		Size = UDim2.fromOffset(250, 262),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 2,
	}, gui)
	corner(panel, 22)
	grad(panel, { Rotation = 60, Color = BG_SEQ })
	local pst = stroke(panel, WHITE, 4, 0)
	local pg = grad(pst, { Color = RAINBOW })
	loopTween(maid, pg, 6, { Rotation = 360 }, Enum.EasingStyle.Linear, false, IN)
	local pscale = new("UIScale", { Scale = 0.3 }, panel)
	tween(pscale, 0.6, { Scale = 1 }, EASE_BACK)

	local head = new("Frame", {
		Position = UDim2.fromOffset(8, 8),
		Size = UDim2.new(1, -16, 0, 40),
		BackgroundColor3 = SURF,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Active = true,
		ZIndex = 3,
	}, panel)
	corner(head, 14)
	stroke(head, C.PinkLight, 2, 0)
	local fr = buildMascot(head, 32, maid, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 8, 0.5, 3),
		ZIndex = 5,
	})
	fr.Base = fr.Root.Position
	mkText(head, title, 17, C.Pink, FONT, {
		Position = UDim2.fromOffset(50, 0),
		Size = UDim2.new(1, -58, 1, 0),
		TextStrokeColor3 = SURF,
		TextStrokeTransparency = 0,
		ZIndex = 4,
	})

	-- barra de vida
	local hpTrack = new("Frame", {
		Position = UDim2.fromOffset(14, 58),
		Size = UDim2.new(1, -28, 0, 22),
		BackgroundColor3 = TRACK_B,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, panel)
	corner(hpTrack, UDim.new(0.5, 0))
	stroke(hpTrack, EDGE, 2.5, 0)
	local hpFill = new("Frame", {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.Mint,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, hpTrack)
	corner(hpFill, UDim.new(0.5, 0))
	local hpText = mkText(hpTrack, "HP 0 / 0", 12, C.Plum, FONT, {
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 6,
	})

	-- tarjetas
	local grid = new("Frame", {
		Position = UDim2.fromOffset(14, 90),
		Size = UDim2.new(1, -28, 0, 104),
		BackgroundTransparency = 1,
		ZIndex = 3,
	}, panel)
	new("UIGridLayout", {
		CellSize = UDim2.new(0.5, -4, 0, 48),
		CellPadding = UDim2.fromOffset(8, 8),
		SortOrder = Enum.SortOrder.LayoutOrder,
	}, grid)
	local values = {}
	local defs = {
		{ "KILLS", C.Pink, "kills" },
		{ "DIAMANTES", C.Sky, "diamonds" },
		{ "ALMAS", C.Lav, "souls" },
		{ "FPS", C.Mint, "fps" },
	}
	for i, d in ipairs(defs) do
		local card = new("Frame", {
			BackgroundColor3 = SURF,
			BackgroundTransparency = 0.1,
			BorderSizePixel = 0,
			LayoutOrder = i,
			ZIndex = 3,
		}, grid)
		corner(card, 14)
		stroke(card, d[2], 2.5, 0)
		mkText(card, d[1], 10, d[2], FONT, {
			Position = UDim2.fromOffset(10, 4),
			Size = UDim2.new(1, -10, 0, 14),
			ZIndex = 4,
		})
		values[d[3]] = mkText(card, "0", 18, C.Plum, FONT, {
			Position = UDim2.fromOffset(10, 18),
			Size = UDim2.new(1, -10, 0, 26),
			ZIndex = 4,
		})
	end

	-- boton DETENER
	local shadow = new("Frame", {
		Position = UDim2.fromOffset(14, 208),
		Size = UDim2.new(1, -28, 0, 40),
		BackgroundColor3 = C.RedDark,
		BorderSizePixel = 0,
		ZIndex = 3,
	}, panel)
	corner(shadow, 16)
	shadow.Position = UDim2.fromOffset(14, 212)
	local stopFace = new("Frame", {
		Position = UDim2.fromOffset(14, 206),
		Size = UDim2.new(1, -28, 0, 40),
		BackgroundColor3 = WHITE,
		BorderSizePixel = 0,
		ZIndex = 4,
	}, panel)
	corner(stopFace, 16)
	grad(stopFace, { Rotation = 90, Color = STOP_SEQ })
	stroke(stopFace, WHITE, 2.5, 0)
	mkText(stopFace, "DETENER", 16, WHITE, FONT, {
		TextXAlignment = Enum.TextXAlignment.Center,
		TextStrokeColor3 = C.RedDark,
		TextStrokeTransparency = 0.5,
		ZIndex = 5,
	})
	local stopBtn = new("TextButton", {
		Position = UDim2.fromOffset(14, 206),
		Size = UDim2.new(1, -28, 0, 46),
		BackgroundTransparency = 1,
		Text = "",
		AutoButtonColor = false,
		ZIndex = 8,
	}, panel)
	self.StopButton = stopBtn
	hover(maid, stopBtn, function()
		tween(stopFace, 0.2, { Position = UDim2.fromOffset(14, 204) }, EASE_BACK)
	end, function()
		tween(stopFace, 0.25, { Position = UDim2.fromOffset(14, 206) }, EASE_BACK)
	end)
	maid:Add(stopBtn.InputBegan:Connect(function(input)
		if isPress(input) then
			tween(stopFace, 0.06, { Position = UDim2.fromOffset(14, 211) })
		end
	end))
	maid:Add(stopBtn.InputEnded:Connect(function(input)
		if isPress(input) then
			tween(stopFace, 0.35, { Position = UDim2.fromOffset(14, 206) }, EASE_BACK)
		end
	end))
	maid:Add(stopBtn.Activated:Connect(function()
		fr:Hop()
		fire(self.OnStop)
	end))

	-- arrastrar por la cabecera
	local drag
	maid:Add(head.InputBegan:Connect(function(input)
		if isPress(input) then
			drag = { start = input.Position, from = panel.AbsolutePosition, input = input }
		end
	end))
	maid:Add(UIS.InputChanged:Connect(function(input)
		if drag and (input == drag.input or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local d = input.Position - drag.start
			local v = viewport()
			local p = drag.from + Vector2.new(d.X, d.Y)
			panel.Position = UDim2.fromOffset(clampN(p.X, 0, v.X - 60), clampN(p.Y, 0, v.Y - 60))
		end
	end))
	maid:Add(UIS.InputEnded:Connect(function(input)
		if drag and (input == drag.input or isPress(input)) then
			drag = nil
		end
	end))

	self._panel, self._scale = panel, pscale
	self._hpFill, self._hpText, self._values = hpFill, hpText, values
	self._frog = fr
	return self
end

function FarmPanel:UpdateUI(hp, maxHp, kills, diamonds, souls, fps)
	if self.Destroyed then
		return
	end
	hp, maxHp = tonumber(hp) or 0, tonumber(maxHp) or 0
	local q = maxHp > 0 and clampN(hp / maxHp, 0, 1) or 0
	local col = q > 0.5 and C.Mint or (q > 0.25 and C.Lemon or C.Red)
	tween(self._hpFill, 0.35, { Size = UDim2.fromScale(q, 1), BackgroundColor3 = col }, EASE_BACK)
	self._hpText.Text = "HP " .. fmtNum(hp) .. " / " .. fmtNum(maxHp)
	local v = self._values
	v.kills.Text = fmtNum(kills)
	v.diamonds.Text = fmtNum(diamonds)
	v.souls.Text = fmtNum(souls)
	v.fps.Text = fmtNum(fps)
end

function FarmPanel:SetVisible(on)
	if self.Destroyed then
		return
	end
	if on then
		self._panel.Visible = true
		self._scale.Scale = 0.3
		tween(self._scale, 0.5, { Scale = 1 }, EASE_BACK)
	else
		tween(self._scale, 0.25, { Scale = 0.001 }, EASE_BACK, IN)
		task.delay(0.27, function()
			if not self.Destroyed then
				self._panel.Visible = false
			end
		end)
	end
end

function FarmPanel:Destroy()
	if self.Destroyed then
		return
	end
	self.Destroyed = true
	tween(self._scale, 0.25, { Scale = 0.001 }, EASE_BACK, IN)
	task.delay(0.3, function()
		self.Maid:Destroy()
	end)
end

--------------------------------------------------------------------------
-- DEMO
--------------------------------------------------------------------------
function UI_Library.Demo()
	local W = UI_Library.CreateWindow({
		Title = "DEEP BLUE HUB",
		Theme = UI_Library.Theme,
		ToggleKey = Enum.KeyCode.RightShift,
		LogEvents = true,
		Resizable = true,
	})

	local Main = W:CreateTab("MAIN")
	Main:AddSection("AUTOMATION")
	Main:AddToggle("Auto Farm", false, function() end)
	Main:AddToggle("God Mode", true, function() end)
	Main:AddSlider("WalkSpeed", 16, 200, 16, function(v)
		local char = Players.LocalPlayer.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum then
			hum.WalkSpeed = v
		end
	end, 1)
	Main:AddButton("Splash", function()
		W:Notify({ Title = "Splash!", Content = "Deep Blue Hub funcionando.", Duration = 3, Type = "success" })
	end)

	local Visual = W:CreateTab("VISUAL")
	Visual:AddSection("ESP")
	Visual:AddToggle("Player ESP", false, function() end)
	Visual:AddSlider("FOV", 70, 120, 90, function(v)
		local cam = workspace.CurrentCamera
		if cam then
			cam.FieldOfView = v
		end
	end, 1)
	Visual:AddButton("Reset Camera", function()
		local cam = workspace.CurrentCamera
		if cam then
			cam.FieldOfView = 70
		end
		W:Notify({ Title = "Camera", Content = "FOV restablecido a 70.", Type = "info" })
	end)

	local Extra = W:CreateTab("EXTRA")
	Extra:AddSection("COMPONENTES")
	Extra:AddDropdown("Modo", { "Normal", "Rapido", "Sigiloso" }, "Normal", function() end)
	Extra:AddDropdown("Objetivos", { "Jugadores", "NPCs", "Items", "Cofres" }, { "Items" }, function() end, true)
	Extra:AddKeybind("Tecla", Enum.KeyCode.F, function()
		W:Notify({ Title = "Keybind", Content = "Presionaste la tecla.", Duration = 2 })
	end)
	Extra:AddTextbox("Nombre", "", "escribe...", function() end)
	Extra:AddDivider()
	Extra:AddInfo("Deep Blue Hub", "Bienvenido a las profundidades! Arrastra la barra superior, minimiza con el boton amarillo y cambia el tamano desde la esquina.")
	Extra:AddButton("Probar notificaciones", function()
		W:Notify({ Title = "Info", Content = "Mensaje informativo.", Type = "info" })
		task.delay(0.3, function()
			W:Notify({ Title = "Listo", Content = "Operacion completada.", Type = "success" })
		end)
		task.delay(0.6, function()
			W:Notify({ Title = "Cuidado", Content = "Esto es una advertencia.", Type = "warning" })
		end)
		task.delay(0.9, function()
			W:Notify({ Title = "Error", Content = "Algo salio mal.", Type = "error" })
		end)
	end)

	return W
end

return UI_Library
