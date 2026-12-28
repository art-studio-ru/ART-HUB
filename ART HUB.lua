--[[
	ART HUB — v9.1 (стабильная: v9.0 + фиксы из 10.0, аккуратно)
	Загружается в Delta, меню появляется.
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local ContextActionService = game:GetService("ContextActionService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local TeleportService = game:GetService("TeleportService")
local GuiService = game:GetService("GuiService")

local VirtualUser
pcall(function()
	local ok, vu = pcall(function()
		return (cloneref and cloneref(game:GetService("VirtualUser"))) or game:GetService("VirtualUser")
	end)
	if ok and vu then VirtualUser = vu end
end)

local player = Players.LocalPlayer
if not player then return end
local playerGui = player:WaitForChild("PlayerGui")

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, hui = pcall(gethui)
		if ok and hui and typeof(hui) == "Instance" then return hui end
	end
	local okCore, coreGui = pcall(function() return game:GetService("CoreGui") end)
	if okCore and coreGui then
		local testOk = pcall(function() coreGui.Name = coreGui.Name end)
		if testOk then return coreGui end
	end
	return playerGui
end
local guiParent = getGuiParent()

local GUI_NAMES = {"ART HUB","ArtHUB","ARTHUB_TopbarGui","ARTHUB_ShieldESP","ARTHUB_ESP_Folder","ARTHUB_ConfirmGui","ARTHUB_Launcher","ARTHUB_Particles"}
local function destroyExistingGuis()
	for _, root in ipairs({playerGui, guiParent}) do
		if root then
			for _, name in ipairs(GUI_NAMES) do
				local oldGui = root:FindFirstChild(name)
				if oldGui then pcall(function() oldGui:Destroy() end) end
			end
		end
	end
end
destroyExistingGuis()

local connections = {}
local function trackConn(conn) connections[#connections+1] = conn; return conn end
local function create(class, props, parent)
	local obj = Instance.new(class)
	for k,v in pairs(props or {}) do obj[k] = v end
	if parent then obj.Parent = parent end
	return obj
end

-- CORNER MANAGER
local CornerManager = { entries = {}, scaleFactor = 1 }
local function _computeEffective(entry)
	local minSide = entry.lastMinSide or 0
	if not entry.obj or not entry.obj.Parent then return entry.base * CornerManager.scaleFactor end
	local size = entry.obj.AbsoluteSize
	local s = math.min(size.X, size.Y)
	if s > 0 then entry.lastMinSide = s; minSide = s end
	if entry.locked then
		if minSide > 0 then return math.min(entry.base, minSide * 0.5) end
		return entry.base
	end
	local target = entry.base * CornerManager.scaleFactor
	if minSide > 0 then target = math.min(target, minSide * 0.5) end
	return target
end
local function _applyEntry(entry)
	if not entry.obj or not entry.obj.Parent or not entry.corner then return end
	local eff = _computeEffective(entry)
	entry.corner.CornerRadius = UDim.new(0, math.clamp(math.floor(eff + 0.5), 0, 50))
end
local function round(obj, radius, locked)
	local r = radius or 12
	local c = create("UICorner", {CornerRadius = UDim.new(0, r)}, obj)
	local entry = { corner = c, base = r, locked = locked == true, obj = obj, lastMinSide = 0 }
	CornerManager.entries[obj] = entry
	trackConn(obj:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
		local size = obj.AbsoluteSize
		local s = math.min(size.X, size.Y)
		if s > 0 then entry.lastMinSide = s end
		_applyEntry(entry)
	end))
	task.defer(function() _applyEntry(entry) end)
	return c
end
local function applyCornerRadiusGlobal(px)
	px = math.clamp(math.floor(px + 0.5), 0, 50)
	CornerManager.scaleFactor = px / 12
	for _, entry in pairs(CornerManager.entries) do _applyEntry(entry) end
end

local function stroke(obj, color, transparency, thickness)
	return create("UIStroke", {Color=color, Transparency=transparency or 0.72, Thickness=thickness or 1, ApplyStrokeMode=Enum.ApplyStrokeMode.Border}, obj)
end
local function tween(obj, duration, props, style, dir)
	if not obj or not obj.Parent then return end
	local ok, t = pcall(function() return TweenService:Create(obj, TweenInfo.new(duration or 0.22, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out), props) end)
	if ok and t then t:Play(); return t end
end

local function addRipple(button)
	trackConn(button.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		if not button or not button.Parent then return end
		local abs, size = button.AbsolutePosition, button.AbsoluteSize
		local ripple = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromOffset(i.Position.X - abs.X, i.Position.Y - abs.Y), Size=UDim2.fromOffset(4,4), BackgroundColor3=Color3.new(1,1,1), BackgroundTransparency=0.7, BorderSizePixel=0, ZIndex=10, Active=false}, button)
		round(ripple, 999, true)
		local maxSize = math.max(size.X, size.Y) * 2
		TweenService:Create(ripple, TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Size=UDim2.fromOffset(maxSize, maxSize), BackgroundTransparency=1}):Play()
		task.delay(0.6, function() if ripple and ripple.Parent then ripple:Destroy() end end)
	end))
end
local function polishButton(button, opts)
	opts = opts or {}
	local pressScale = opts.pressScale or 0.95
	local hoverAlpha = opts.hoverAlpha
	local sc = button:FindFirstChildOfClass("UIScale") or create("UIScale", {Scale=1}, button)
	local hovered, pressed = false, false
	local function applyVisual()
		if not button or not button.Parent then return end
		local targetScale = pressed and pressScale or (hovered and (opts.hoverScale or 1.015) or 1)
		tween(sc, pressed and 0.08 or 0.18, {Scale=targetScale}, Enum.EasingStyle.Quint)
		if hoverAlpha then
			local baseT = button:GetAttribute("BaseTransparency")
			if type(baseT) ~= "number" then baseT = button.BackgroundTransparency end
			local targetT = pressed and math.clamp(baseT-0.12,0,1) or (hovered and math.clamp(baseT-hoverAlpha,0,1) or baseT)
			tween(button, 0.14, {BackgroundTransparency=targetT}, Enum.EasingStyle.Sine)
		end
	end
	trackConn(button.MouseEnter:Connect(function() hovered = true; applyVisual() end))
	trackConn(button.MouseLeave:Connect(function() hovered = false; pressed = false; applyVisual() end))
	trackConn(button.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then pressed = true; applyVisual() end
	end))
	trackConn(button.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then pressed = false; applyVisual() end
	end))
	if opts.ripple ~= false then addRipple(button) end
end

local CONFIG_FOLDER = "ART HUB"
local CONFIG_FILE = CONFIG_FOLDER .. "/configs.json"
local CONFIG_TMP = CONFIG_FOLDER .. "/configs.json.tmp"
local CONFIG_VERSION = 6
local hasFS = type(writefile)=="function" and type(readfile)=="function" and type(isfile)=="function"

local translations = {
	English = {
		player="PLAYER", visuals="VISUALS", esp="ESP", server="SERVER", settings="SETTINGS",
		movement="MOVEMENT", abilities="ABILITIES", speed="WalkSpeed", jump="JumpPower", flyspeed="Fly Speed",
		fly="Fly", noclip="NoClip", infJump="Infinity Jump", infJumpMode="Jump mode", modeTap="Tap", modeHold="Hold",
		antiAfk="Anti-AFK", camera="CAMERA", fov="Field of View", freeCam="Free Cam", freeCamSpeed="Free Cam Speed",
		spectate="Players & Actions", stopSpectate="Return to self", stopFling="Stop fling", searchPlayer="Search player...",
		playerList="Players on server", noPlayers="No other players", selectedPlayer="Selected: %s", noSelection="Select a player from the list",
		actionSpectate="Spectate", actionTeleport="Teleport", actionFling="Fling", spectating="Spectating: %s",
		notifTeleported="Teleported to %s", notifFlingStart="Flinging %s...", notifFlingDone="Fling finished for %s", notifFlingFail="Target unavailable for fling",
		notifLauncherLocked="Button locked (hold again to unlock)", notifLauncherUnlocked="Button movable (hold to lock)",
		notifWindowPinned="Window position pinned", notifWindowUnpinned="Window position movable",
		notifLauncherPinned="Launcher pinned", notifLauncherUnpinned="Launcher movable",
		serverSection="SERVER ACTIONS", rejoin="REJOIN SERVER", serverHop="SERVER HOP",
		notifRejoining="Rejoining server...", notifServerHop="Searching for another server...", notifServerHopFail="Could not hop server in this environment",
		appearance="APPEARANCE", theme="Theme", language="Language", cornerRadius="Corner radius", menuSize="Menu size",
		sizeVeryCompact="Very compact", sizeCompact="Compact", sizeMedium="Medium", sizeLarge="Large",
		on="ON", off="OFF", reset="RESET", interface="INTERFACE", espEnabled="Enable ESP", espPlayers="Players", espNPCs="NPCs",
		espShield="Shield & timer badge", espFill="Fill opacity", espOutline="Outline opacity", espPalette="Color palette", espRainbow="Rainbow chams",
		espDescription="Highlight players, NPCs, and active shields.", shieldTag="SHIELD", shieldTimerTag="SHIELD %.1fs",
		configs="CONFIGS", configName="Config name", createConfig="CREATE CONFIG", manualSave="SAVE CONFIG", manualLoad="LOAD CONFIG",
		saveConfig="AUTOSAVE", loadConfig="AUTOLOAD", deleteConfig="DELETE CONFIG",
		notifLoadingConfig="Loading config: %s", notifConfigLoaded="Config loaded: %s", notifConfigSaved="Config saved: %s",
		notifConfigCreated="Config created: %s", notifConfigDeleted="Config deleted: %s", notifConfigExists="Config already exists",
		confirmTitle="Remove ART HUB?", confirmDesc="This will completely remove the script and all UI from your screen.",
		confirmDelete="DELETE", confirmCancel="CANCEL",
		pagePlayer="Player", pageVisuals="Visuals", pageESP="ESP", pageServer="Server", pageSettings="Settings",
		hue="Hue", sat="Saturation", val="Brightness", preview="Preview",
	},
	Russian = {
		player="ИГРОК", visuals="ВИЗУАЛЫ", esp="ESP", server="СЕРВЕР", settings="НАСТРОЙКИ",
		movement="ПЕРЕДВИЖЕНИЕ", abilities="ВОЗМОЖНОСТИ", speed="Скорость ходьбы", jump="Сила прыжка", flyspeed="Скорость полёта",
		fly="Полёт", noclip="Ноуклип", infJump="Бесконечный прыжок", infJumpMode="Режим прыжка", modeTap="Нажатие", modeHold="Удержание",
		antiAfk="Анти-АФК", camera="КАМЕРА", fov="Угол обзора (FOV)", freeCam="Свободная камера", freeCamSpeed="Скорость Free Cam",
		spectate="Игроки и действия", stopSpectate="Вернуться к себе", stopFling="Остановить флинг", searchPlayer="Поиск игрока...",
		playerList="Игроки на сервере", noPlayers="Других игроков нет", selectedPlayer="Выбран: %s", noSelection="Нажмите на игрока в списке",
		actionSpectate="Следить", actionTeleport="Телепорт", actionFling="Флинг", spectating="Наблюдаем за: %s",
		notifTeleported="Телепорт к %s", notifFlingStart="Флингуем %s...", notifFlingDone="Флинг завершён: %s", notifFlingFail="Цель недоступна для флинга",
		notifLauncherLocked="Кнопка закреплена (зажмите снова для разблокировки)", notifLauncherUnlocked="Кнопка подвижна (зажмите для закрепления)",
		notifWindowPinned="Положение меню зафиксировано", notifWindowUnpinned="Меню можно двигать",
		notifLauncherPinned="Лаунчер закреплён", notifLauncherUnpinned="Лаунчер можно двигать",
		serverSection="ДЕЙСТВИЯ СЕРВЕРА", rejoin="ПЕРЕЗАЙТИ (REJOIN)", serverHop="СМЕНИТЬ СЕРВЕР",
		notifRejoining="Перезаходим на сервер...", notifServerHop="Ищем другой сервер...", notifServerHopFail="Не удалось сменить сервер в этом плейсе",
		appearance="ОФОРМЛЕНИЕ", theme="Тема", language="Язык", cornerRadius="Закругление углов", menuSize="Размер меню",
		sizeVeryCompact="Очень компактный", sizeCompact="Компактный", sizeMedium="Средний", sizeLarge="Большой",
		on="ВКЛ", off="ВЫКЛ", reset="СБРОС", interface="ИНТЕРФЕЙС", espEnabled="Включить ESP", espPlayers="Игроки", espNPCs="NPC",
		espShield="Щит и таймер", espFill="Непрозрачность заливки", espOutline="Непрозрачность контура", espPalette="Палитра цвета", espRainbow="Радужные чамсы",
		espDescription="Подсветка игроков, NPC и активных щитов.", shieldTag="ЩИТ", shieldTimerTag="ЩИТ %.1fс",
		configs="КОНФИГИ", configName="Название конфига", createConfig="СОЗДАТЬ КОНФИГ", manualSave="СОХРАНИТЬ КОНФИГ", manualLoad="ЗАГРУЗИТЬ КОНФИГ",
		saveConfig="АВТОСОХРАНЕНИЕ", loadConfig="АВТОЗАГРУЗКА", deleteConfig="УДАЛИТЬ КОНФИГ",
		notifLoadingConfig="Загрузка конфига: %s", notifConfigLoaded="Конфиг загружен: %s", notifConfigSaved="Конфиг сохранён: %s",
		notifConfigCreated="Конфиг создан: %s", notifConfigDeleted="Конфиг удалён: %s", notifConfigExists="Конфиг с таким именем уже существует",
		confirmTitle="Удалить ART HUB?", confirmDesc="Скрипт и весь интерфейс будут полностью убраны с экрана.",
		confirmDelete="УДАЛИТЬ", confirmCancel="ОТМЕНА",
		pagePlayer="Игрок", pageVisuals="Визуалы", pageESP="ESP", pageServer="Сервер", pageSettings="Настройки",
		hue="Оттенок", sat="Насыщенность", val="Яркость", preview="Превью",
	}
}

local MENU_W, MENU_H = 820, 530
local menuSizePresets = {
	VeryCompact={factor=0.58,labelKey="sizeVeryCompact",order=1},
	Compact={factor=0.74,labelKey="sizeCompact",order=2},
	Medium={factor=0.88,labelKey="sizeMedium",order=3},
	Large={factor=1.00,labelKey="sizeLarge",order=4},
}
local DEFAULT_SPEED, DEFAULT_JUMP, DEFAULT_FLY, DEFAULT_FOV, DEFAULT_FREECAM_SPEED = 16, 50, 80, 70, 55

local themes = {
	Crimson    = {bg="111318", panel="171A22", card="212632", accent="FF5B6E", accent2="FF8A5B", grad1="1A0A10", grad2="2A1218", effect=nil},
	Girly      = {bg="15111A", panel="1F1827", card="2B2136", accent="FF7EB6", accent2="D972FF", grad1="1A0F1E", grad2="2A1830", effect=nil},
	Nebula     = {bg="0F0B1A", panel="1A1330", card="261C45", accent="9D4EDD", accent2="C77DFF", grad1="120A24", grad2="22154A", effect="stars"},
	Celestial  = {bg="0A1428", panel="102040", card="18305C", accent="4CC9F0", accent2="6C8EFF", grad1="0A1430", grad2="1A2858", effect="stars"},
	Frosty     = {bg="0C1620", panel="132234", card="1D3248", accent="8EE3F5", accent2="B8F2FF", grad1="0A1828", grad2="183048", effect="snow"},
	Cyberpunk  = {bg="0A0F14", panel="102029", card="173040", accent="00F0FF", accent2="FF00AA", grad1="0A1420", grad2="1A2A38", effect=nil},
	Aurora     = {bg="0A1712", panel="102B22", card="184A38", accent="2EE6A6", accent2="7CFFCB", grad1="0A1A14", grad2="143A2C", effect=nil},
	Solar      = {bg="1A120A", panel="2A1C10", card="3D2818", accent="FFD166", accent2="FFA737", grad1="1E140A", grad2="3A2414", effect=nil},
	Abyss      = {bg="0A0D17", panel="121829", card="1C2540", accent="6C63FF", accent2="A29BFF", grad1="0A0E20", grad2="182038", effect=nil},
	Starlight  = {bg="101014", panel="1A1A22", card="262634", accent="E0E1DD", accent2="A5A8B3", grad1="141418", grad2="28283A", effect="stars"},
	Eclipse    = {bg="080808", panel="111111", card="1A1A1A", accent="9A9A9A", accent2="D4D4D4", grad1="0A0A0A", grad2="1C1C1C", effect=nil},
	Sunset     = {bg="1A0E0A", panel="2A1710", card="3D2218", accent="FF7E5F", accent2="FEB47B", grad1="1E100A", grad2="3A2010", effect=nil},
	Christmas  = {bg="0A1A0F", panel="0F2B18", card="183D22", accent="E63946", accent2="2EC46E", grad1="0A1E12", grad2="1A3A20", effect="snow"},
	Gold       = {bg="0D0A05", panel="1A1408", card="2B1F0C", accent="FFD700", accent2="FFB800", grad1="100C06", grad2="2A1E0C", effect="stars"},
	Valentine  = {bg="1A0A14", panel="2A1020", card="3D1830", accent="FF4D8D", accent2="FF7EB6", grad1="200C18", grad2="3A1830", effect="stars"},
	Ocean      = {bg="051220", panel="0A2138", card="123452", accent="1E90FF", accent2="4CC9F0", grad1="061428", grad2="0E2A46", effect=nil},
	Lava       = {bg="1A0505", panel="2A0A0A", card="3D1010", accent="FF4500", accent2="FF8C00", grad1="200606", grad2="3A1010", effect=nil},
	Matrix     = {bg="020A02", panel="041804", card="082A08", accent="00FF41", accent2="39FF14", grad1="031003", grad2="082208", effect=nil},
	Ice        = {bg="0A141A", panel="102430", card="18384A", accent="A8E6FF", accent2="E0F8FF", grad1="0A1820", grad2="183040", effect="snow"},
	Royal      = {bg="0A0A1E", panel="101036", card="181850", accent="7B2FFF", accent2="B366FF", grad1="0A0A22", grad2="18184A", effect=nil},
	BloodMoon  = {bg="140306", panel="24060C", card="340A14", accent="B30000", accent2="FF0000", grad1="180408", grad2="300A12", effect=nil},
	Sakura     = {bg="1A1014", panel="2B1A22", card="402836", accent="FFB7C5", accent2="FF8FA8", grad1="1E1218", grad2="3A222C", effect=nil},
	Toxic      = {bg="0A1405", panel="12240A", card="1C3810", accent="A3FF00", accent2="CFFF4D", grad1="0C1806", grad2="1A300C", effect=nil},
	Copper     = {bg="140E08", panel="241810", card="382418", accent="D88C4A", accent2="F0A868", grad1="18100A", grad2="301E12", effect=nil},
	Midnight   = {bg="050814", panel="0A1024", card="121A38", accent="3D5AFE", accent2="536DFE", grad1="060A18", grad2="121C38", effect="stars"},
	Firefly    = {bg="0A140A", panel="122412", card="1A3818", accent="FFE066", accent2="FFF59D", grad1="0C180C", grad2="183018", effect="stars"},
	Ghost      = {bg="0F0F14", panel="1A1A22", card="282833", accent="D0D0E0", accent2="F0F0FF", grad1="101016", grad2="20202C", effect=nil},
	Vaporwave  = {bg="140A1A", panel="240F2E", card="381A48", accent="FF6EC7", accent2="FFB3E6", grad1="180C20", grad2="301A3C", effect=nil},
	Lavender   = {bg="0F0A1A", panel="1A122E", card="282048", accent="B388FF", accent2="D4B8FF", grad1="120C20", grad2="241A3C", effect=nil},
	Emerald    = {bg="051410", panel="0A2818", card="123C24", accent="10B981", accent2="34D399", grad1="06180F", grad2="0E3220", effect=nil},
	Terracotta = {bg="141008", panel="241C10", card="382A18", accent="D97757", accent2="F0A080", grad1="18120A", grad2="302414", effect=nil},
}

local state = {
	language="Russian", theme="Crimson", cornerRadius=12, menuSize="Medium", windowPinned=false,
	launcherPinned=false,
	speed=DEFAULT_SPEED, jump=DEFAULT_JUMP, flySpeed=DEFAULT_FLY, flying=false, noclip=false,
	infJump=false, infJumpMode="Tap", antiAfk=false,
	fov=DEFAULT_FOV, freeCam=false, freeCamSpeed=DEFAULT_FREECAM_SPEED,
	espEnabled=false, espPlayers=true, espNPCs=true, espShield=true,
	espFillTransparency=0.45, espOutlineTransparency=0, espHue=0.56, espSat=0.85, espVal=1,
	espColor=Color3.fromHSV(0.56, 0.85, 1), espOutlineColor=Color3.fromRGB(255,255,255)
}

local function tr(key, ...)
	local text = (translations[state.language] and translations[state.language][key]) or key
	if select("#", ...) > 0 then
		local ok, f = pcall(string.format, text, ...)
		if ok then return f end
	end
	return text
end

local function getColors()
	local c = themes[state.theme] or themes.Crimson
	return {
		bg=Color3.fromHex(c.bg), panel=Color3.fromHex(c.panel), card=Color3.fromHex(c.card),
		accent=Color3.fromHex(c.accent), accent2=Color3.fromHex(c.accent2),
		grad1=Color3.fromHex(c.grad1), grad2=Color3.fromHex(c.grad2),
		text=Color3.fromRGB(242,245,250), muted=Color3.fromRGB(154,163,182), border=Color3.fromRGB(58,66,84)
	}
end

local colors = getColors()
local themeBindings = {}
local function registerTheme(obj, fn) themeBindings[#themeBindings+1] = {obj=obj, fn=fn}; pcall(fn, colors) end

local isDestroyed = false
local gui = create("ScreenGui", {Name="ART HUB", ResetOnSpawn=false, IgnoreGuiInset=true, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=80}, guiParent)
local uiScale = create("UIScale", {Scale=menuSizePresets[state.menuSize].factor}, gui)

-- Функции-заглушки, назначаются позже
local getViewportPx = function()
	local cam = workspace.CurrentCamera; local vp = cam and cam.ViewportSize
	if vp and vp.X > 0 and vp.Y > 0 then return vp end
	return Vector2.new(1280, 720)
end
local computeMaxScale = function()
	local vp = getViewportPx()
	return math.min(math.max(vp.X-32,200)/MENU_W, math.max(vp.Y-32,200)/MENU_H)
end
local applyWindowPosition = function() end
local updateTheme = function() end
local refreshLanguage = function() end
local applyCornerRadius = function(px) applyCornerRadiusGlobal(px) end
local applyMenuSize = function(k)
	if not menuSizePresets[k] then k = "Medium" end
	state.menuSize = k
	local pr = menuSizePresets[k]
	local maxScale = computeMaxScale()
	uiScale.Scale = maxScale * pr.factor
	if applyWindowPosition then applyWindowPosition() end
	applyCornerRadiusGlobal(state.cornerRadius)
end
local refreshSizeUI = function() end
local syncPaletteUI = function() end
local refreshESP = function() end
local stopRainbow = function() end
local clearESP = function() end
local stopActiveFling = function() end
local stopFreeCam = function() end
local stopSpectate = function() end
local refreshSpectateList = function() end
local freeCamToggle, flyToggle, noclipToggle, infJumpToggle, antiAfkToggle

-- Notifications
local notifHolder = create("Frame", {Name="Notifications", AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-18,0,68), Size=UDim2.new(0,320,0,260), BackgroundTransparency=1, ZIndex=200, Active=false}, gui)
create("UIListLayout", {Padding=UDim.new(0,8), VerticalAlignment=Enum.VerticalAlignment.Top, HorizontalAlignment=Enum.HorizontalAlignment.Right, SortOrder=Enum.SortOrder.LayoutOrder}, notifHolder)
local notifOrder = 0
local function notify(title, duration)
	if isDestroyed then return end
	duration = duration or 2.2; notifOrder += 1
	local w = create("Frame", {Size=UDim2.new(1,0,0,44), BackgroundTransparency=1, LayoutOrder=notifOrder, ZIndex=200, Active=false}, notifHolder)
	local card = create("Frame", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,36,0,0), Size=UDim2.new(1,0,1,0), BackgroundColor3=colors.panel, BackgroundTransparency=1, BorderSizePixel=0, ClipsDescendants=true, ZIndex=201, Active=false}, w)
	round(card, 10)
	local s = stroke(card, colors.border, 1, 1)
	local line = create("Frame", {Size=UDim2.new(0,3,1,0), BackgroundColor3=colors.accent, BorderSizePixel=0, ZIndex=202, Active=false}, card)
	local lbl = create("TextLabel", {Position=UDim2.fromOffset(14,0), Size=UDim2.new(1,-24,1,0), BackgroundTransparency=1, Text=tostring(title), TextColor3=colors.text, TextTransparency=1, Font=Enum.Font.GothamMedium, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, ZIndex=202, Active=false}, card)
	local pbg = create("Frame", {AnchorPoint=Vector2.new(0,1), Position=UDim2.new(0,0,1,0), Size=UDim2.new(1,0,0,2), BackgroundColor3=colors.card, BackgroundTransparency=0.5, BorderSizePixel=0, ZIndex=202, Active=false}, card)
	local pfill = create("Frame", {Size=UDim2.new(1,0,1,0), BackgroundColor3=colors.accent, BorderSizePixel=0, ZIndex=203, Active=false}, pbg)
	registerTheme(card, function(c) tween(card, 0.18, {BackgroundColor3=c.panel}); tween(s, 0.18, {Color=c.border}); line.BackgroundColor3=c.accent; pbg.BackgroundColor3=c.card; pfill.BackgroundColor3=c.accent end)
	tween(card, 0.28, {Position=UDim2.new(1,0,0,0), BackgroundTransparency=0.04}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	tween(s, 0.22, {Transparency=0.45}); tween(lbl, 0.18, {TextTransparency=0}); tween(pfill, duration, {Size=UDim2.new(0,0,1,0)}, Enum.EasingStyle.Linear)
	task.delay(duration, function()
		if isDestroyed or not w or not w.Parent then return end
		tween(card, 0.16, {Position=UDim2.new(1,32,0,0), BackgroundTransparency=1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		tween(s, 0.14, {Transparency=1})
		local out = tween(lbl, 0.12, {TextTransparency=1})
		if out then out.Completed:Connect(function() if w.Parent then w:Destroy() end end) else w:Destroy() end
		task.delay(0.4, function() if w and w.Parent then w:Destroy() end end)
	end)
end

-- Main
local main = create("Frame", {Name="Main", AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,0), Size=UDim2.fromOffset(MENU_W, MENU_H), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, Active=false, ZIndex=10, ClipsDescendants=true}, gui)
round(main, 18)
local mainGradient = create("UIGradient", {Color=ColorSequence.new(colors.grad1, colors.grad2), Rotation=135}, main)
local mainScale = create("UIScale", {Scale=1}, main)
local mainStroke = stroke(main, colors.border, 0.45, 1.2)
registerTheme(main, function(c) mainGradient.Color = ColorSequence.new(c.grad1, c.grad2); tween(mainStroke, 0.25, {Color=c.border}) end)

-- Particles INSIDE main
local particleHolder = create("Frame", {Name="ParticleHolder", Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Active=false, ClipsDescendants=true, ZIndex=50}, main)
local particleConn, particleMode, particles = nil, nil, {}
local function clearParticles()
	if particleConn then pcall(function() particleConn:Disconnect() end); particleConn = nil end
	for i = #particles, 1, -1 do
		local p = particles[i]
		if p and p.obj and p.obj.Parent then pcall(function() p.obj:Destroy() end) end
		particles[i] = nil
	end
	table.clear(particles)
end
local function spawnParticle()
	local vp = main.AbsoluteSize
	if vp.X <= 0 or vp.Y <= 0 then return end
	local isSnow = particleMode == "snow"
	local size = isSnow and math.random(10,20) or math.random(2,4)
	local p = create(isSnow and "TextLabel" or "Frame", {
		Size=UDim2.fromOffset(size,size),
		Position=UDim2.fromOffset(math.random(0, math.max(vp.X,1)), -size-4),
		BackgroundTransparency = isSnow and 1 or 0.3,
		BackgroundColor3 = colors.accent,
		BorderSizePixel = 0,
		Text = isSnow and "❄" or "",
		TextColor3 = Color3.new(1,1,1),
		TextTransparency = isSnow and math.random(15,50)/100 or 1,
		Font = Enum.Font.GothamBold, TextSize = size,
		Active = false, ZIndex = 50
	}, particleHolder)
	if not isSnow then round(p, 999, true) end
	local speed = isSnow and math.random(40,90) or math.random(10,30)
	local swayAmp = isSnow and math.random(8,24) or 0
	local swaySpeed = isSnow and math.random(2,5)/10 or 0
	local phase = math.random()*math.pi*2
	local baseX = math.random(0, math.max(vp.X,1))
	particles[#particles+1] = {obj=p, x=baseX, y=-size-4, speed=speed, swayAmp=swayAmp, swaySpeed=swaySpeed, phase=phase, rot=0, rotSpeed=isSnow and math.random(-20,20)/100 or 0, baseX=baseX}
end
local function setParticleEffect(effect)
	clearParticles()
	particleMode = effect
	if effect == nil then return end
	local lastSpawn = 0
	particleConn = RunService.Heartbeat:Connect(function(dt)
		if isDestroyed then clearParticles(); return end
		if not main.Visible then return end
		local vp = main.AbsoluteSize
		if vp.X <= 0 or vp.Y <= 0 then return end
		lastSpawn += dt
		local targetCount = effect == "snow" and 28 or 20
		local spawnInterval = 1/(effect == "snow" and 18 or 10)
		while lastSpawn >= spawnInterval and #particles < targetCount do
			lastSpawn -= spawnInterval
			spawnParticle()
		end
		local t = os.clock()
		for i = #particles, 1, -1 do
			local d = particles[i]; local p = d.obj
			if not p or not p.Parent then table.remove(particles, i)
			else
				d.y += d.speed * dt
				local sway = d.swayAmp * math.sin(t * d.swaySpeed * 6 + d.phase)
				p.Position = UDim2.fromOffset(d.baseX + sway, d.y)
				if d.rotSpeed ~= 0 then d.rot += d.rotSpeed*dt*60; p.Rotation = d.rot end
				if d.y > vp.Y + 30 then p:Destroy(); table.remove(particles, i) end
			end
		end
	end)
end

-- Header
local header = create("Frame", {Name="Header", Size=UDim2.new(1,0,0,60), BackgroundColor3=colors.panel, BorderSizePixel=0, Active=true, ZIndex=25, ClipsDescendants=true}, main)
round(header, 16)
local headerGrad = create("UIGradient", {Color=ColorSequence.new(colors.panel, colors.card), Rotation=0}, header)
registerTheme(header, function(c) headerGrad.Color = ColorSequence.new(c.panel, c.card); tween(header, 0.25, {BackgroundColor3=c.panel}) end)
local headerTitle = create("TextLabel", {Position=UDim2.fromOffset(22,8), Size=UDim2.new(0,320,0,26), BackgroundTransparency=1, Text=tr("pagePlayer"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=20, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=27, Active=false}, header)
local headerSub = create("TextLabel", {Position=UDim2.fromOffset(22,34), Size=UDim2.new(0,420,0,18), BackgroundTransparency=1, Text="ART HUB", TextColor3=colors.muted, Font=Enum.Font.GothamMedium, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=27, Active=false}, header)

local closeBtn = create("TextButton", {AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-16,0.5,0), Size=UDim2.fromOffset(36,36), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="", AutoButtonColor=false, ZIndex=45}, header)
closeBtn:SetAttribute("BaseTransparency", 0.1); round(closeBtn, 10); stroke(closeBtn, colors.border, 0.55, 1); polishButton(closeBtn, {pressScale=0.88, hoverAlpha=0.1})
registerTheme(closeBtn, function(c) tween(closeBtn, 0.18, {BackgroundColor3=c.card}) end)
local closeColor = Color3.fromRGB(255,110,120)
local closeBarA = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(16,2.5), Rotation=45, BackgroundColor3=closeColor, BorderSizePixel=0, ZIndex=46, Active=false}, closeBtn); round(closeBarA, 2, true)
local closeBarB = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(16,2.5), Rotation=-45, BackgroundColor3=closeColor, BorderSizePixel=0, ZIndex=46, Active=false}, closeBtn); round(closeBarB, 2, true)

local minimize = create("TextButton", {AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-60,0.5,0), Size=UDim2.fromOffset(36,36), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="", AutoButtonColor=false, ZIndex=45}, header)
minimize:SetAttribute("BaseTransparency", 0.1); round(minimize, 10); stroke(minimize, colors.border, 0.55, 1); polishButton(minimize, {pressScale=0.88, hoverAlpha=0.1})
registerTheme(minimize, function(c) tween(minimize, 0.18, {BackgroundColor3=c.card}) end)
local minBar = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(16,2.5), BackgroundColor3=colors.text, BorderSizePixel=0, ZIndex=46, Active=false}, minimize); round(minBar, 2, true)
registerTheme(minBar, function(c) minBar.BackgroundColor3 = c.text end)

local pinButton = create("TextButton", {AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-104,0.5,0), Size=UDim2.fromOffset(36,36), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="📌", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=15, AutoButtonColor=false, ZIndex=45}, header)
pinButton:SetAttribute("BaseTransparency", 0.1); round(pinButton, 10)
local pinStroke = stroke(pinButton, colors.border, 0.55, 1); polishButton(pinButton, {pressScale=0.88, hoverAlpha=0.1})
local function refreshPinVisual()
	local pinned = state.windowPinned == true
	tween(pinButton, 0.16, {BackgroundColor3 = pinned and colors.accent or colors.card})
	tween(pinStroke, 0.16, {Color = pinned and colors.text or colors.border, Transparency = pinned and 0.2 or 0.55})
end
registerTheme(pinButton, refreshPinVisual)

-- Body / sidebar / content
local body = create("Frame", {Name="Body", Position=UDim2.fromOffset(14,74), Size=UDim2.new(1,-28,1,-88), BackgroundTransparency=1, Active=false, ZIndex=15}, main)
local sidebar = create("Frame", {Name="Sidebar", Size=UDim2.new(0,184,1,0), BackgroundColor3=colors.panel, BackgroundTransparency=0.12, BorderSizePixel=0, Active=false, ZIndex=30}, body)
round(sidebar, 14)
local sideStroke = stroke(sidebar, colors.border, 0.65, 1)
registerTheme(sidebar, function(c) tween(sidebar, 0.25, {BackgroundColor3=c.panel}); tween(sideStroke, 0.25, {Color=c.border}) end)
create("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, sidebar)
create("UIPadding", {PaddingTop=UDim.new(0,12), PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10), PaddingBottom=UDim.new(0,12)}, sidebar)
create("TextLabel", {Size=UDim2.new(1,0,0,24), BackgroundTransparency=1, Text="ART HUB", TextColor3=colors.text, Font=Enum.Font.GothamBlack, TextSize=16, TextXAlignment=Enum.TextXAlignment.Left, LayoutOrder=0, ZIndex=33, Active=false}, sidebar)

local textObjects = {}

local content = create("Frame", {Name="Content", Position=UDim2.new(0,196,0,0), Size=UDim2.new(1,-196,1,0), BackgroundTransparency=1, Active=false, ZIndex=18}, body)
local pages, navButtons, navLabels, navIndicators = {}, {}, {}, {}

local function makePage(name)
	local p = create("ScrollingFrame", {
		Name=name, Size=UDim2.fromScale(1,1), BackgroundTransparency=1, BorderSizePixel=0,
		ScrollBarThickness=6, ScrollBarImageColor3=colors.accent, ScrollBarImageTransparency=0.2,
		Active=true, CanvasSize=UDim2.new(), Visible=false, ZIndex=20,
		ScrollingEnabled=true, ScrollingDirection=Enum.ScrollingDirection.Y,
		ElasticBehavior=Enum.ElasticBehavior.Never, AutomaticCanvasSize=Enum.AutomaticSize.Y,
		ClipsDescendants=true,
	}, content)
	registerTheme(p, function(c) p.ScrollBarImageColor3 = c.accent end)
	create("UIPadding", {PaddingRight=UDim.new(0,10), PaddingBottom=UDim.new(0,20), PaddingTop=UDim.new(0,4)}, p)
	local layout = create("UIListLayout", {Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, p)
	layout.Name = "PageLayout"
	local function updateCanvas()
		if not p or not p.Parent then return end
		local contentY = layout.AbsoluteContentSize.Y
		if contentY > 0 then p.CanvasSize = UDim2.new(0,0,0,contentY+28) end
	end
	trackConn(layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(updateCanvas))
	trackConn(p:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateCanvas))
	task.spawn(function() while not isDestroyed and p and p.Parent do task.wait(0.5); updateCanvas() end end)
	pages[name] = p; return p
end

local playerPage, visualsPage, espPage, serverPage, settingsPage = makePage("Player"), makePage("Visuals"), makePage("ESP"), makePage("Server"), makePage("Settings")
local currentPage = "Player"
local function refreshNavColors()
	for name, btn in pairs(navButtons) do
		local sel = name == currentPage
		tween(btn, 0.25, {BackgroundColor3 = sel and colors.accent or colors.card, BackgroundTransparency = sel and 0.05 or 0.55})
		tween(navLabels[name], 0.2, {TextColor3 = sel and colors.text or colors.muted})
		local icon = btn:FindFirstChild("Icon"); if icon then tween(icon, 0.2, {TextColor3 = sel and colors.text or colors.muted}) end
		local bar = navIndicators[name]
		if bar then bar.BackgroundColor3 = colors.text; tween(bar, 0.22, {Size = sel and UDim2.new(0,3,0,22) or UDim2.new()}, Enum.EasingStyle.Quint) end
	end
end
local function switchPage(name)
	if not pages[name] or (currentPage == name and pages[name].Visible) then return end
	currentPage = name
	for k, p in pairs(pages) do
		if k == name then p.Visible = true; p.Position = UDim2.fromOffset(0,10); tween(p, 0.26, {Position=UDim2.fromOffset(0,0)}, Enum.EasingStyle.Quint)
		else p.Visible = false end
	end
	refreshNavColors()
	if headerTitle then headerTitle.Text = tr("page"..name) end
end
local function makeNav(name, key, icon, order)
	local btn = create("TextButton", {Name=name, Size=UDim2.new(1,0,0,44), BackgroundColor3=colors.card, BackgroundTransparency=0.55, Text="", AutoButtonColor=false, LayoutOrder=order, ZIndex=32}, sidebar)
	round(btn, 12); polishButton(btn, {pressScale=0.96, hoverScale=1.02, ripple=false})
	create("TextLabel", {Name="Icon", Position=UDim2.fromOffset(12,0), Size=UDim2.fromOffset(24,44), BackgroundTransparency=1, Text=icon, TextColor3=colors.muted, Font=Enum.Font.GothamBold, TextSize=18, TextXAlignment=Enum.TextXAlignment.Center, ZIndex=33, Active=false}, btn)
	local lbl = create("TextLabel", {Position=UDim2.fromOffset(44,0), Size=UDim2.new(1,-50,1,0), BackgroundTransparency=1, Text=tr(key), TextColor3=colors.muted, Font=Enum.Font.GothamBold, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=33, Active=false}, btn)
	navButtons[name], navLabels[name] = btn, lbl
	trackConn(btn.Activated:Connect(function() switchPage(name) end))
end
makeNav("Player","player","⚙",1); makeNav("Visuals","visuals","👁",2); makeNav("ESP","esp","⚡",3); makeNav("Server","server","🌐",4); makeNav("Settings","settings","🎨",5)
create("TextLabel", {AnchorPoint=Vector2.new(0,1), Position=UDim2.new(0,12,1,-8), Size=UDim2.new(1,-24,0,16), BackgroundTransparency=1, Text="Made with love by ART HUB", TextColor3=colors.muted, Font=Enum.Font.Gotham, TextSize=9, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=33, Active=false}, sidebar)

trackConn(UserInputService.InputChanged:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseWheel then return end
	local page = pages[currentPage]; if not page or not page.Visible then return end
	local cur = page.CanvasPosition
	local maxScroll = math.max(0, page.CanvasSize.Y.Offset - page.AbsoluteSize.Y)
	page.CanvasPosition = Vector2.new(0, math.clamp(cur.Y - i.Position.Z*60, 0, maxScroll))
end))

local function keyedLabel(parent, key, height, bold)
	local l = create("TextLabel", {Size=UDim2.new(1,0,0,height or 22), BackgroundTransparency=1, Text=tr(key), TextColor3=colors.text, Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize=bold and 11 or 13, TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true, Active=false}, parent)
	textObjects[#textObjects+1] = {object=l, key=key}; return l
end
local function section(parent, key)
	local box = create("Frame", {Size=UDim2.new(1,0,0,48), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=colors.panel, BorderSizePixel=0, Active=false}, parent)
	round(box, 14); local s = stroke(box, colors.border, 0.65, 1)
	registerTheme(box, function(c) tween(box, 0.25, {BackgroundColor3=c.panel}); tween(s, 0.25, {Color=c.border}) end)
	create("UIPadding", {PaddingTop=UDim.new(0,12), PaddingBottom=UDim.new(0,12), PaddingLeft=UDim.new(0,14), PaddingRight=UDim.new(0,14)}, box)
	create("UIListLayout", {Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, box)
	keyedLabel(box, key, 20, true).TextColor3 = colors.muted; return box
end

-- Helpers
local function getHumanoid() local c = player.Character; return c and c:FindFirstChildOfClass("Humanoid") end
local function getRoot() local c = player.Character; return c and c:FindFirstChild("HumanoidRootPart") end
local function applySpeed() local h = getHumanoid(); if h and h.Health > 0 then pcall(function() h.WalkSpeed = math.clamp(state.speed, 0, 500) end) end end
local function applyJump() local h = getHumanoid(); if h and h.Health > 0 then pcall(function() h.UseJumpPower = true; h.JumpPower = math.clamp(state.jump, 0, 500) end) end end
local flySpeedRef = nil
local function applyFlySpeed() if flySpeedRef then flySpeedRef.Value = math.clamp(state.flySpeed, 0, 500) end end

local triggerAutoSave = function() end
local activeSlider = nil
trackConn(UserInputService.InputChanged:Connect(function(i)
	if not activeSlider then return end
	if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then pcall(activeSlider, i.Position.X) end
end))
trackConn(UserInputService.InputEnded:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		if activeSlider then local cb = triggerAutoSave; activeSlider = nil; if cb then pcall(cb) end end
	end
end))

local function makeSlider(parent, key, getV, setV, def, maxV, minV)
	minV, maxV = minV or 0, maxV or 500
	local span = math.max(maxV-minV, 1)
	local row = create("Frame", {Size=UDim2.new(1,0,0,62), BackgroundTransparency=1, Active=false}, parent)
	keyedLabel(row, key, 22, false)
	local vb = create("TextBox", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,0,0,0), Size=UDim2.fromOffset(62,22), BackgroundColor3=colors.card, BackgroundTransparency=0.15, Text=tostring(getV()), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=12, ClearTextOnFocus=true}, row)
	round(vb, 6); stroke(vb, colors.border, 0.55, 1); registerTheme(vb, function(c) vb.BackgroundColor3 = c.card end)
	local rst = create("TextButton", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-68,0,1), Size=UDim2.fromOffset(56,20), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr("reset"), TextColor3=colors.muted, Font=Enum.Font.GothamBold, TextSize=9, AutoButtonColor=false}, row)
	rst:SetAttribute("BaseTransparency", 0.1); round(rst, 6); polishButton(rst, {pressScale=0.9, hoverAlpha=0.12, ripple=false}); registerTheme(rst, function(c) tween(rst, 0.18, {BackgroundColor3=c.card}) end)
	textObjects[#textObjects+1] = {object=rst, key="reset"}
	local trk = create("Frame", {Position=UDim2.fromOffset(0,38), Size=UDim2.new(1,0,0,6), BackgroundColor3=colors.card, BorderSizePixel=0, Active=true}, row)
	round(trk, 8); registerTheme(trk, function(c) trk.BackgroundColor3 = c.card end)
	local f = math.clamp((getV()-minV)/span, 0, 1)
	local fill = create("Frame", {Size=UDim2.new(f,0,1,0), BackgroundColor3=colors.accent, BorderSizePixel=0, Active=false}, trk)
	round(fill, 8); registerTheme(fill, function(c) fill.BackgroundColor3 = c.accent end)
	local knob = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(f,0,0.5,0), Size=UDim2.fromOffset(16,16), BackgroundColor3=Color3.new(1,1,1), ZIndex=3, Active=false}, trk)
	round(knob, 20)
	local cachedAbsPos, cachedAbsSize = 0, 0
	local function applyN(n, anim)
		n = math.clamp(math.floor(n+0.5), minV, maxV); setV(n); vb.Text = tostring(n)
		local fr = (n-minV)/span
		if anim then tween(fill, 0.08, {Size=UDim2.new(fr,0,1,0)}); tween(knob, 0.08, {Position=UDim2.new(fr,0,0.5,0)})
		else fill.Size = UDim2.new(fr,0,1,0); knob.Position = UDim2.new(fr,0,0.5,0) end
	end
	local function upd(x)
		local pos = cachedAbsPos > 0 and cachedAbsPos or trk.AbsolutePosition.X
		local size = cachedAbsSize > 0 and cachedAbsSize or math.max(trk.AbsoluteSize.X, 1)
		applyN(minV + math.clamp((x-pos)/size, 0, 1)*span, true)
	end
	trackConn(trk.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			cachedAbsPos = trk.AbsolutePosition.X
			cachedAbsSize = math.max(trk.AbsoluteSize.X, 1)
			activeSlider = upd; upd(i.Position.X)
		end
	end))
	trackConn(vb.FocusLost:Connect(function() local p = tonumber(vb.Text); if p then applyN(p, false); if triggerAutoSave then pcall(triggerAutoSave) end else vb.Text = tostring(getV()) end end))
	trackConn(rst.Activated:Connect(function() applyN(def, true); if triggerAutoSave then pcall(triggerAutoSave) end end))
	return {Set=function(n) n = math.clamp(math.floor(n+0.5), minV, maxV); setV(n); vb.Text = tostring(n); local fr=(n-minV)/span; fill.Size=UDim2.new(fr,0,1,0); knob.Position=UDim2.new(fr,0,0.5,0) end}
end

local function makeToggle(parent, key, cb, init)
	local row = create("Frame", {Size=UDim2.new(1,0,0,40), BackgroundTransparency=1, Active=false}, parent)
	keyedLabel(row, key, 40, false)
	local en = init == true
	local btn = create("TextButton", {AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,0,0.5,0), Size=UDim2.fromOffset(56,28), BackgroundColor3=en and colors.accent or colors.card, Text="", AutoButtonColor=false}, row)
	round(btn, 999, true); polishButton(btn, {pressScale=0.92, ripple=false})
	local knob = create("Frame", {AnchorPoint=Vector2.new(0,0.5), Position=en and UDim2.new(1,-24,0.5,0) or UDim2.new(0,2,0.5,0), Size=UDim2.fromOffset(20,20), BackgroundColor3=Color3.new(1,1,1), ZIndex=3, Active=false}, btn)
	round(knob, 999, true)
	local function ref(anim)
		if anim then tween(btn, 0.2, {BackgroundColor3 = en and colors.accent or colors.card}, Enum.EasingStyle.Quint); tween(knob, 0.2, {Position = en and UDim2.new(1,-24,0.5,0) or UDim2.new(0,2,0.5,0)}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		else btn.BackgroundColor3 = en and colors.accent or colors.card; knob.Position = en and UDim2.new(1,-24,0.5,0) or UDim2.new(0,2,0.5,0) end
	end
	registerTheme(btn, function(c) tween(btn, 0.18, {BackgroundColor3 = en and c.accent or c.card}) end)
	trackConn(btn.Activated:Connect(function()
		local w = not en; local ok, err = pcall(cb, w)
		if ok then en = w; ref(true) else warn("[ART HUB] "..tostring(err)) end
	end))
	return {Set=function(v) v = v == true; if v ~= en then local ok, err = pcall(cb, v); if ok then en = v; ref(false) else warn("[ART HUB] Set: "..tostring(err)) end end end, Get=function() return en end}
end

local configSchema, configBindings, isApplyingConfig = {}, {}, false
local function bindState(key, def, opts)
	opts = opts or {}
	if state[key] == nil then state[key] = def end
	configSchema[key] = {
		get=function() return opts.get and opts.get() or state[key] end,
		set=function(raw)
			local val = raw
			if type(def)=="number" and type(val)=="number" and opts.clampMin and opts.clampMax then val = math.clamp(val, opts.clampMin, opts.clampMax)
			elseif type(def)=="boolean" and type(val)~="boolean" then val = def
			elseif type(def)=="string" and type(val)~="string" then val = def end
			if opts.validate and not opts.validate(val) then return false end
			state[key] = val
			if opts.apply and not isApplyingConfig then pcall(opts.apply, val) end
			if configBindings[key] and configBindings[key].setUI then pcall(configBindings[key].setUI, val) end
			return true
		end
	}
end
local function bindToggle(parent, key, opts)
	opts = opts or {}
	bindState(key, opts.default == true, {validate=function(v) return type(v)=="boolean" end, apply=opts.onChange})
	local c = makeToggle(parent, key, function(e) state[key]=e; if opts.onChange then pcall(opts.onChange, e) end; if opts.autoSave ~= false and triggerAutoSave then pcall(triggerAutoSave) end end, state[key])
	configBindings[key] = {setUI=function(v) if c.Set then c.Set(v == true) end end}; return c
end
local function bindSlider(parent, key, opts)
	opts = opts or {}
	local minV, maxV, def = opts.min or 0, opts.max or 500, opts.default or 0
	bindState(key, def, {clampMin=minV, clampMax=maxV, apply=opts.onChange})
	local c = makeSlider(parent, key, function() return state[key] end, function(v) state[key] = math.clamp(v, minV, maxV); if opts.onChange then pcall(opts.onChange, state[key]) end end, def, maxV, minV)
	configBindings[key] = {setUI=function(v) if c.Set then c.Set(math.clamp(v, minV, maxV)) end end}; return c
end

-- PLAYER
local movement = section(playerPage, "movement")
bindSlider(movement, "speed", {default=DEFAULT_SPEED, min=0, max=500, onChange=function(v) state.speed=v; applySpeed() end})
bindSlider(movement, "jump", {default=DEFAULT_JUMP, min=0, max=500, onChange=function(v) state.jump=v; applyJump() end})
bindSlider(movement, "flyspeed", {default=DEFAULT_FLY, min=0, max=500, onChange=function(v) state.flySpeed=v; applyFlySpeed() end})

local abilities = section(playerPage, "abilities")
local flightConn, flightObjs, oldAutoRotate, oldAnimateDisabled, flightChar
local function stopFlight()
	if flightConn then flightConn:Disconnect(); flightConn = nil end
	for _, o in ipairs(flightObjs or {}) do if o and o.Parent then o:Destroy() end end
	flightObjs = {}; flySpeedRef = nil
	local char = flightChar or player.Character; local h = char and char:FindFirstChildOfClass("Humanoid")
	if h then
		h.AutoRotate = oldAutoRotate == nil and true or oldAutoRotate; h.PlatformStand = false
		local anim = char:FindFirstChild("Animate"); if anim and oldAnimateDisabled ~= nil then anim.Disabled = oldAnimateDisabled end
		if h.Health > 0 then h:ChangeState(Enum.HumanoidStateType.GettingUp); applySpeed(); applyJump() end
	end
	state.flying = false; oldAutoRotate, oldAnimateDisabled, flightChar = nil, nil, nil
end
local function startFlight()
	local char, h, root = player.Character, getHumanoid(), getRoot()
	if not char or not h or not root or h.Health <= 0 then return false end
	stopFlight(); state.flying = true; flightChar = char; oldAutoRotate = h.AutoRotate; h.AutoRotate = false
	local anim = char:FindFirstChild("Animate"); if anim then oldAnimateDisabled = anim.Disabled; anim.Disabled = true end
	local att = create("Attachment", {}, root)
	local vel = create("LinearVelocity", {Attachment0=att, RelativeTo=Enum.ActuatorRelativeTo.World, VectorVelocity=Vector3.zero, MaxForce=1e8}, root)
	local ori = create("AlignOrientation", {Attachment0=att, Mode=Enum.OrientationAlignmentMode.OneAttachment, Responsiveness=38, MaxTorque=1e8, RigidityEnabled=false}, root)
	flightObjs = {att, vel, ori}; flySpeedRef = {Value=state.flySpeed}
	local curVel = Vector3.zero
	flightConn = RunService.Heartbeat:Connect(function(dt)
		if isDestroyed or not state.flying or not root.Parent or not h.Parent or h.Health <= 0 or player.Character ~= char then stopFlight(); return end
		local cam = workspace.CurrentCamera; if not cam then return end
		h:ChangeState(Enum.HumanoidStateType.Physics)
		local cf = cam.CFrame; local look, right = cf.LookVector, cf.RightVector; local move = h.MoveDirection
		local ff = Vector3.new(look.X, 0, look.Z); local fr = Vector3.new(right.X, 0, right.Z)
		ff = ff.Magnitude > 0.001 and ff.Unit or Vector3.new(0,0,-1); fr = fr.Magnitude > 0.001 and fr.Unit or Vector3.new(1,0,0)
		local dir = look*move:Dot(ff) + right*move:Dot(fr); if dir.Magnitude > 1 then dir = dir.Unit end
		local spd = flySpeedRef and flySpeedRef.Value or state.flySpeed
		curVel = curVel:Lerp(dir*spd, 1 - math.exp(-22*math.max(dt,0)))
		vel.VectorVelocity = curVel; ori.CFrame = CFrame.lookAt(Vector3.zero, look, cf.UpVector)
	end)
	return true
end
bindState("flying", false, {validate=function(v) return type(v)=="boolean" end, apply=function(v) if v then if not state.flying then local ok = startFlight(); if not ok then state.flying=false end end else if state.flying then stopFlight() end end end})
flyToggle = makeToggle(abilities, "fly", function(e) if e then local ok = startFlight(); if not ok then state.flying=false; error("Character is not ready") end else stopFlight() end; if triggerAutoSave then pcall(triggerAutoSave) end end, state.flying)
configBindings.flying = {setUI=function(v) if flyToggle and flyToggle.Set then flyToggle.Set(v == true) end end}

-- Noclip
local noclipConn, oldCol = nil, {}
local function stopNoClip()
	if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
	for p, o in pairs(oldCol) do if p and p.Parent then pcall(function() p.CanCollide = o end) end end
	table.clear(oldCol); state.noclip = false
end
local function startNoClip()
	if noclipConn then noclipConn:Disconnect(); noclipConn = nil end
	state.noclip = true
	noclipConn = RunService.Stepped:Connect(function()
		if isDestroyed then stopNoClip(); return end
		local c = player.Character; if not c then return end
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then
				if oldCol[p] == nil then oldCol[p] = p.CanCollide end
				pcall(function() p.CanCollide = false end)
			end
		end
	end)
end
bindState("noclip", false, {validate=function(v) return type(v)=="boolean" end, apply=function(v) if v then startNoClip() else stopNoClip() end end})
noclipToggle = makeToggle(abilities, "noclip", function(e) if e then startNoClip() else stopNoClip() end; if triggerAutoSave then pcall(triggerAutoSave) end end, state.noclip)
configBindings.noclip = {setUI=function(v) if noclipToggle and noclipToggle.Set then noclipToggle.Set(v == true) end end}

-- INFINITE JUMP (переписан, идемпотентный)
local ijConn, ijHoldConn = nil, nil
local lastJump, jumpHeld = 0, false
local function stopInfJump()
	if ijConn then ijConn:Disconnect(); ijConn = nil end
	if ijHoldConn then ijHoldConn:Disconnect(); ijHoldConn = nil end
	jumpHeld = false
end
local function tryJump()
	local h = getHumanoid()
	if h and h.Health > 0 then
		pcall(function() h.Jump = true; h:ChangeState(Enum.HumanoidStateType.Jumping) end)
		return true
	end
	return false
end
local function startInfJump()
	if ijConn then return end
	stopInfJump()
	ijConn = UserInputService.JumpRequest:Connect(function()
		if isDestroyed or not state.infJump then return end
		if os.clock() - lastJump >= 0.1 then lastJump = os.clock(); jumpHeld = true; tryJump() end
	end)
	ijHoldConn = RunService.Heartbeat:Connect(function()
		if isDestroyed or not state.infJump or state.infJumpMode ~= "Hold" then return end
		local h = getHumanoid(); if not h then return end
		local holding = h.Jump or UserInputService:IsKeyDown(Enum.KeyCode.Space) or jumpHeld
		if holding and os.clock() - lastJump >= 0.12 then lastJump = os.clock(); tryJump() end
	end)
end
trackConn(UserInputService.InputEnded:Connect(function(i)
	if i.KeyCode == Enum.KeyCode.Space or i.UserInputType == Enum.UserInputType.Touch then jumpHeld = false end
end))
bindState("infJump", false, {validate=function(v) return type(v)=="boolean" end, apply=function(v) if v then startInfJump() else stopInfJump() end end})
infJumpToggle = makeToggle(abilities, "infJump", function(e) if e then startInfJump() else stopInfJump() end; if triggerAutoSave then pcall(triggerAutoSave) end end, state.infJump)
configBindings.infJump = {setUI=function(v) if infJumpToggle and infJumpToggle.Set then infJumpToggle.Set(v == true) end end}

local modeBtn
local function refreshJumpModeText() if modeBtn then modeBtn.Text = state.infJumpMode == "Hold" and tr("modeHold") or tr("modeTap") end end
do
	local row = create("Frame", {Size=UDim2.new(1,0,0,36), BackgroundTransparency=1, Active=false}, abilities)
	keyedLabel(row, "infJumpMode", 36, false)
	modeBtn = create("TextButton", {AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,0,0.5,0), Size=UDim2.fromOffset(104,28), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=10, AutoButtonColor=false}, row)
	modeBtn:SetAttribute("BaseTransparency", 0.1); round(modeBtn, 8); polishButton(modeBtn, {pressScale=0.92, hoverAlpha=0.1, ripple=false}); registerTheme(modeBtn, function(c) tween(modeBtn, 0.18, {BackgroundColor3=c.card}) end)
	refreshJumpModeText()
	bindState("infJumpMode", "Tap", {validate=function(v) return v=="Tap" or v=="Hold" end, apply=refreshJumpModeText})
	trackConn(modeBtn.Activated:Connect(function() state.infJumpMode = state.infJumpMode == "Tap" and "Hold" or "Tap"; refreshJumpModeText(); if triggerAutoSave then pcall(triggerAutoSave) end end))
end

-- Anti-AFK
local antiAfkConn
local function stopAntiAfk() if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn=nil end; state.antiAfk=false end
local function startAntiAfk()
	if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end
	state.antiAfk = true
	antiAfkConn = player.Idled:Connect(function()
		if not isDestroyed and state.antiAfk and VirtualUser then
			pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.zero) end)
		end
	end)
end
bindState("antiAfk", false, {validate=function(v) return type(v)=="boolean" end, apply=function(v) if v then startAntiAfk() else stopAntiAfk() end end})
antiAfkToggle = makeToggle(abilities, "antiAfk", function(e) if e then startAntiAfk() else stopAntiAfk() end; if triggerAutoSave then pcall(triggerAutoSave) end end, state.antiAfk)
configBindings.antiAfk = {setUI=function(v) if antiAfkToggle and antiAfkToggle.Set then antiAfkToggle.Set(v == true) end end}

-- VISUALS
local function applyFOV(v) local cam = workspace.CurrentCamera; if cam and cam.Parent then pcall(function() cam.FieldOfView = math.clamp(v, 30, 120) end) end end
local spectateActive, spectateTarget, selectedPlayer = false, nil, nil
do
	local camSec = section(visualsPage, "camera")
	bindSlider(camSec, "fov", {default=DEFAULT_FOV, min=30, max=120, onChange=applyFOV})
	bindSlider(camSec, "freeCamSpeed", {default=DEFAULT_FREECAM_SPEED, min=10, max=250})
	local fcConn, fcTouchConn, fcPos, fcYaw, fcPitch, frozenRoot, oldAnchored
	local function unfreeze() if frozenRoot and frozenRoot.Parent and oldAnchored ~= nil then frozenRoot.Anchored = oldAnchored end; frozenRoot, oldAnchored = nil, nil end
	stopFreeCam = function()
		state.freeCam = false
		if fcConn then fcConn:Disconnect(); fcConn = nil end
		if fcTouchConn then fcTouchConn:Disconnect(); fcTouchConn = nil end
		fcPos = nil; unfreeze()
		local cam = workspace.CurrentCamera; if cam then cam.CameraType = Enum.CameraType.Custom; local h = getHumanoid(); if h then cam.CameraSubject = h end; cam.FieldOfView = state.fov end
	end
	local function startFC()
		local cam = workspace.CurrentCamera; if not cam then return false end
		if stopSpectate then stopSpectate() end
		stopFreeCam(); state.freeCam = true
		local r = getRoot(); if r then frozenRoot = r; oldAnchored = r.Anchored; r.AssemblyLinearVelocity = Vector3.zero; r.Anchored = true end
		local cf = cam.CFrame; fcPos = cf.Position; local look = cf.LookVector
		fcYaw = math.atan2(-look.X, -look.Z); fcPitch = math.asin(math.clamp(look.Y, -0.92, 0.92))
		cam.CameraType = Enum.CameraType.Scriptable
		fcTouchConn = UserInputService.TouchMoved:Connect(function(t, gp)
			if isDestroyed or not state.freeCam then return end
			local vp = cam.ViewportSize
			if gp and (t.Position.X < vp.X*0.42 and t.Position.Y > vp.Y*0.45) then return end
			fcYaw -= t.Delta.X*0.0055; fcPitch = math.clamp(fcPitch - t.Delta.Y*0.0055, -1.35, 1.35)
		end)
		fcConn = RunService.RenderStepped:Connect(function(dt)
			if isDestroyed or not state.freeCam then stopFreeCam(); return end
			cam.CameraType = Enum.CameraType.Scriptable; cam.FieldOfView = state.fov
			local rot = CFrame.fromEulerAnglesYXZ(fcPitch, fcYaw, 0)
			local lookV, rightV = rot.LookVector, rot.RightVector
			local h = getHumanoid(); local move = h and h.MoveDirection or Vector3.zero
			local fl = Vector3.new(lookV.X,0,lookV.Z); fl = fl.Magnitude > 0.001 and fl.Unit or Vector3.new(0,0,-1)
			local lm = CFrame.lookAt(Vector3.zero, fl, Vector3.yAxis):VectorToObjectSpace(move)
			local fwd, rgt, vrt = -lm.Z, lm.X, 0
			if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then fwd = 1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then fwd = -1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then rgt = 1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then rgt = -1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then vrt += 1 end
			if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vrt -= 1 end
			local dir = lookV*fwd + rightV*rgt + Vector3.yAxis*vrt; if dir.Magnitude > 1 then dir = dir.Unit end
			fcPos += dir*state.freeCamSpeed*math.max(dt,0)
			cam.CFrame = cam.CFrame:Lerp(CFrame.new(fcPos)*rot, 1 - math.exp(-18*math.max(dt,0)))
		end)
		return true
	end
	freeCamToggle = makeToggle(camSec, "freeCam", function(e) if e then if not startFC() then error("Camera is not ready") end else stopFreeCam() end end, false)
end

-- Spectate / Fling
do
	local sec = section(visualsPage, "spectate")
	local st = create("TextLabel", {Size=UDim2.new(1,0,0,20), BackgroundTransparency=1, Text=tr("noSelection"), TextColor3=colors.accent, Font=Enum.Font.GothamBold, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, Active=false}, sec)
	registerTheme(st, function(c) st.TextColor3 = c.accent end)
	local bar = create("Frame", {Size=UDim2.new(1,0,0,36), BackgroundTransparency=1, Active=false}, sec)
	create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, bar)
	local function mbtn(key, order)
		local b = create("TextButton", {Size=UDim2.new(0.3333,-4,1,0), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr(key), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=order, AutoButtonColor=false}, bar)
		b:SetAttribute("BaseTransparency", 0.1); round(b, 8); polishButton(b, {pressScale=0.95, hoverAlpha=0.1}); registerTheme(b, function(c) tween(b, 0.18, {BackgroundColor3=c.card}) end)
		textObjects[#textObjects+1] = {object=b, key=key}; return b
	end
	local bSpec, bTp, bFling = mbtn("actionSpectate",1), mbtn("actionTeleport",2), mbtn("actionFling",3)
	local urow = create("Frame", {Size=UDim2.new(1,0,0,34), BackgroundTransparency=1, Active=false}, sec)
	create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, urow)
	local bStopSpec = create("TextButton", {Size=UDim2.new(0.5,-3,1,0), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr("stopSpectate"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=1, AutoButtonColor=false}, urow)
	bStopSpec:SetAttribute("BaseTransparency", 0.1); round(bStopSpec, 8); polishButton(bStopSpec, {pressScale=0.96, hoverAlpha=0.1}); registerTheme(bStopSpec, function(c) tween(bStopSpec, 0.18, {BackgroundColor3=c.card}) end); textObjects[#textObjects+1] = {object=bStopSpec, key="stopSpectate"}
	local bStopFling = create("TextButton", {Size=UDim2.new(0.5,-3,1,0), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr("stopFling"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=2, AutoButtonColor=false}, urow)
	bStopFling:SetAttribute("BaseTransparency", 0.1); round(bStopFling, 8); polishButton(bStopFling, {pressScale=0.96, hoverAlpha=0.1}); registerTheme(bStopFling, function(c) tween(bStopFling, 0.18, {BackgroundColor3=c.card}) end); textObjects[#textObjects+1] = {object=bStopFling, key="stopFling"}
	local qBox = create("TextBox", {Size=UDim2.new(1,0,0,34), BackgroundColor3=colors.card, Text="", PlaceholderText=tr("searchPlayer"), PlaceholderColor3=colors.muted, TextColor3=colors.text, Font=Enum.Font.Gotham, TextSize=12, ClearTextOnFocus=false}, sec)
	round(qBox, 8); create("UIPadding", {PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10)}, qBox); registerTheme(qBox, function(c) qBox.BackgroundColor3=c.card end); textObjects[#textObjects+1] = {object=qBox, key="searchPlayer"}
	keyedLabel(sec, "playerList", 18, true).TextColor3 = colors.muted
	local listFrame = create("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, Active=false}, sec)
	create("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, listFrame)

	local function refStatus()
		if isDestroyed then return end
		if spectateActive and spectateTarget and spectateTarget.Parent then st.Text = tr("spectating", spectateTarget.DisplayName or spectateTarget.Name)
		elseif selectedPlayer and selectedPlayer.Parent then st.Text = tr("selectedPlayer", selectedPlayer.DisplayName or selectedPlayer.Name)
		else st.Text = tr("noSelection") end
	end
	local function camTo(tp)
		if isDestroyed or not tp or not tp.Parent or tp == player or state.freeCam then return end
		local cam = workspace.CurrentCamera; local hum = tp.Character and tp.Character:FindFirstChildOfClass("Humanoid")
		if cam and hum then cam.CameraType = Enum.CameraType.Custom; cam.CameraSubject = hum end
	end
	stopSpectate = function()
		spectateActive, spectateTarget = false, nil
		local cam = workspace.CurrentCamera; if cam and not state.freeCam then cam.CameraType = Enum.CameraType.Custom; local h = getHumanoid(); if h then cam.CameraSubject = h end end
		refStatus(); if refreshSpectateList then refreshSpectateList() end
	end
	local flingGen, activeCleanup = 0, nil
	stopActiveFling = function(silent) flingGen += 1; if activeCleanup then local fn = activeCleanup; activeCleanup = nil; fn(silent) end end

	trackConn(bSpec.Activated:Connect(function()
		if not selectedPlayer then return end
		if spectateActive and spectateTarget == selectedPlayer then stopSpectate()
		else if state.freeCam and freeCamToggle and freeCamToggle.Set then freeCamToggle.Set(false) end; spectateActive, spectateTarget = true, selectedPlayer; camTo(selectedPlayer); refStatus(); refreshSpectateList() end
	end))
	trackConn(bTp.Activated:Connect(function()
		if not selectedPlayer then return end
		local mr, trt = getRoot(), selectedPlayer.Character and selectedPlayer.Character:FindFirstChild("HumanoidRootPart")
		if mr and trt then
			if state.freeCam and freeCamToggle and freeCamToggle.Set then freeCamToggle.Set(false) end
			mr.Anchored = false; mr.AssemblyLinearVelocity = Vector3.zero
			mr.CFrame = trt.CFrame * CFrame.new(0,0,3.5)
			notify(tr("notifTeleported", selectedPlayer.DisplayName or selectedPlayer.Name), 1.8)
		end
	end))
	trackConn(bFling.Activated:Connect(function()
		if not selectedPlayer then return end
		local mc, mr, mh = player.Character, getRoot(), getHumanoid()
		local tc = selectedPlayer.Character; local trt = tc and tc:FindFirstChild("HumanoidRootPart"); local th = tc and tc:FindFirstChildOfClass("Humanoid")
		if not mc or not mr or not mh or not trt or not th or th.Health <= 0 then notify(tr("notifFlingFail"), 1.8); return end
		stopActiveFling(true); spectateActive, spectateTarget = true, selectedPlayer; camTo(selectedPlayer); refStatus(); refreshSpectateList()
		flingGen += 1; local myGen = flingGen; if state.freeCam and freeCamToggle and freeCamToggle.Set then freeCamToggle.Set(false) end; mr.Anchored = false
		local savedCF, origin, fall = mr.CFrame, trt.Position, workspace.FallenPartsDestroyHeight or -500
		local att = create("Attachment", {}, mr)
		local lv = create("LinearVelocity", {Attachment0=att, RelativeTo=Enum.ActuatorRelativeTo.World, MaxForce=1e6, VectorVelocity=Vector3.zero}, mr)
		local av = create("AngularVelocity", {Attachment0=att, RelativeTo=Enum.ActuatorRelativeTo.World, MaxTorque=1e6, AngularVelocity=Vector3.new(0,1200,0)}, mr)
		local t0, done, conn = os.clock(), false, nil
		local function cleanup(silent)
			if done then return end; done = true; if activeCleanup == cleanup then activeCleanup = nil end
			if conn then conn:Disconnect() end; if lv.Parent then lv:Destroy() end; if av.Parent then av:Destroy() end; if att.Parent then att:Destroy() end
			if mr.Parent and flingGen == myGen then mr.AssemblyLinearVelocity = Vector3.zero; mr.AssemblyAngularVelocity = Vector3.zero; mr.CFrame = savedCF end
			if not silent and not isDestroyed then notify(tr("notifFlingDone", selectedPlayer.DisplayName or selectedPlayer.Name), 1.8) end
		end
		activeCleanup = cleanup; notify(tr("notifFlingStart", selectedPlayer.DisplayName or selectedPlayer.Name), 2.0)
		conn = RunService.Heartbeat:Connect(function()
			if isDestroyed or flingGen ~= myGen then cleanup(true); return end
			local cr = tc and tc:FindFirstChild("HumanoidRootPart"); local ch = tc and tc:FindFirstChildOfClass("Humanoid")
			if not mr.Parent or not cr or not ch or ch.Health <= 0 or os.clock() - t0 > 8 then cleanup(false); return end
			local pos = cr.Position; if pos.Y <= fall+35 or (pos-origin).Magnitude >= 650 then cleanup(false); return end
			local spin = os.clock()*48; mr.CFrame = CFrame.new(pos)*CFrame.Angles(spin*0.5, spin, -spin*0.35); lv.VectorVelocity = (pos - mr.Position)*24
		end)
	end))
	trackConn(bStopSpec.Activated:Connect(stopSpectate))
	trackConn(bStopFling.Activated:Connect(function() stopActiveFling(false) end))

	local avatars = {}
	refreshSpectateList = function()
		if isDestroyed or not listFrame then return end
		for _, ch in ipairs(listFrame:GetChildren()) do if not ch:IsA("UIListLayout") then ch:Destroy() end end
		local q = qBox.Text:lower(); local list = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= player then local h = ((p.DisplayName or "").." "..p.Name):lower(); if q == "" or h:find(q,1,true) then list[#list+1] = p end end
		end
		table.sort(list, function(a,b) return a.Name:lower() < b.Name:lower() end)
		if selectedPlayer and not Players:FindFirstChild(selectedPlayer.Name) then selectedPlayer = nil end
		if #list == 0 then create("TextLabel", {Size=UDim2.new(1,0,0,28), BackgroundTransparency=1, Text=tr("noPlayers"), TextColor3=colors.muted, Font=Enum.Font.Gotham, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, Active=false}, listFrame); refStatus(); return end
		for i, p in ipairs(list) do
			local row = create("TextButton", {Size=UDim2.new(1,0,0,40), BackgroundColor3=selectedPlayer==p and colors.accent or colors.card, BackgroundTransparency=0.1, Text="", LayoutOrder=i, AutoButtonColor=false}, listFrame)
			row:SetAttribute("BaseTransparency", 0.1); round(row, 10); polishButton(row, {pressScale=0.98, hoverAlpha=0.1, ripple=false})
			local av = create("ImageLabel", {AnchorPoint=Vector2.new(0,0.5), Position=UDim2.new(0,6,0.5,0), Size=UDim2.fromOffset(28,28), BackgroundColor3=colors.panel, BorderSizePixel=0, Image="", Active=false}, row)
			round(av, 999, true)
			if avatars[p.UserId] then av.Image = avatars[p.UserId]
			else task.spawn(function() local ok,c = pcall(function() return Players:GetUserThumbnailAsync(p.UserId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end); if ok and c and not isDestroyed then avatars[p.UserId]=c; if av.Parent then av.Image=c end end end) end
			create("TextLabel", {Position=UDim2.fromOffset(42,0), Size=UDim2.new(1,-50,1,0), BackgroundTransparency=1, Text=((p.DisplayName ~= p.Name) and (p.DisplayName.." (@"..p.Name..")") or p.Name)..((spectateActive and spectateTarget==p) and " [CAM]" or ""), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, Active=false}, row)
			trackConn(row.Activated:Connect(function() selectedPlayer=p; if spectateActive then spectateTarget=p; camTo(p) end; refStatus(); refreshSpectateList() end))
		end
		refStatus()
	end
	trackConn(qBox:GetPropertyChangedSignal("Text"):Connect(refreshSpectateList))
	trackConn(Players.PlayerAdded:Connect(refreshSpectateList))
	trackConn(Players.PlayerRemoving:Connect(function(p) if selectedPlayer==p then selectedPlayer=nil end; if spectateTarget==p then stopSpectate() else refreshSpectateList() end end))
end

local camAcc = 0
trackConn(RunService.RenderStepped:Connect(function(dt)
	if isDestroyed then return end
	local cam = workspace.CurrentCamera; if not cam then return end
	if math.abs(cam.FieldOfView - state.fov) > 0.05 then cam.FieldOfView = state.fov end
	camAcc += dt; if camAcc < 0.15 then return end; camAcc = 0
	if spectateActive and spectateTarget and spectateTarget.Parent and not state.freeCam then
		local hum = spectateTarget.Character and spectateTarget.Character:FindFirstChildOfClass("Humanoid")
		if hum and cam.CameraSubject ~= hum then cam.CameraType = Enum.CameraType.Custom; cam.CameraSubject = hum end
	end
end))

-- ESP
local espHighlights, shieldBadges, shieldTrackers = {}, {}, {}
do
	local card = section(espPage, "esp"); keyedLabel(card, "espDescription", 24, false)
	local folder = create("Folder", {Name="ARTHUB_ESP_Folder"}, guiParent)
	local sgui = create("ScreenGui", {Name="ARTHUB_ShieldESP", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=70}, guiParent)

	local function isNPC(m)
		if not m or not m:IsA("Model") then return false end
		if Players:GetPlayerFromCharacter(m) then return false end
		return m:FindFirstChildOfClass("Humanoid") ~= nil or m.PrimaryPart ~= nil or m:FindFirstChild("HumanoidRootPart") ~= nil
	end
	local function valid(m)
		if not m or not m:IsA("Model") or m == player.Character or m:IsDescendantOf(guiParent) then return false end
		if Players:GetPlayerFromCharacter(m) then return state.espPlayers end
		if isNPC(m) then return state.espNPCs end
		return false
	end
	local function rmBadge(m) local b=shieldBadges[m]; if b then if b.gui and b.gui.Parent then b.gui:Destroy() end; shieldBadges[m]=nil end end
	local function updH(m)
		local h = espHighlights[m]; if not h then return end
		h.Enabled = state.espEnabled; h.FillColor = state.espColor; h.OutlineColor = state.espOutlineColor
		h.FillTransparency = state.espFillTransparency; h.OutlineTransparency = state.espOutlineTransparency
		h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
	end
	local function addESP(m)
		if isDestroyed or not state.espEnabled or not valid(m) or espHighlights[m] then return end
		local h = Instance.new("Highlight"); h.Name="ARTHUB_ESP"; h.Adornee=m; h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop; h.Parent=folder
		h.FillColor=state.espColor; h.OutlineColor=state.espOutlineColor; h.FillTransparency=state.espFillTransparency; h.OutlineTransparency=state.espOutlineTransparency; h.Enabled=true
		espHighlights[m] = h
	end
	local function rmESP(m) local h=espHighlights[m]; if h then h:Destroy(); espHighlights[m]=nil end; shieldTrackers[m]=nil; rmBadge(m) end
	clearESP = function() state.espEnabled=false; for m in pairs(espHighlights) do rmESP(m) end; for m in pairs(shieldBadges) do rmBadge(m) end end
	refreshESP = function()
		if isDestroyed or not state.espEnabled then for m in pairs(espHighlights) do rmESP(m) end; return end
		for m in pairs(espHighlights) do if not m.Parent or not valid(m) then rmESP(m) else updH(m) end end
		for _, p in ipairs(Players:GetPlayers()) do if p ~= player and p.Character then addESP(p.Character) end end
		if state.espNPCs then for _, o in ipairs(workspace:GetChildren()) do if o:IsA("Model") and valid(o) then addESP(o) end end end
	end
	bindToggle(card, "espEnabled", {default=false, onChange=refreshESP})
	bindToggle(card, "espPlayers", {default=true, onChange=refreshESP})
	bindToggle(card, "espNPCs", {default=true, onChange=refreshESP})
	bindToggle(card, "espShield", {default=true, onChange=function(e) if not e then for m in pairs(shieldBadges) do rmBadge(m) end end end})
	bindState("espFillTransparency", 0.45, {clampMin=0, clampMax=1, apply=function() for m in pairs(espHighlights) do updH(m) end end})
	local fs = makeSlider(card, "espFill", function() return math.floor((1 - state.espFillTransparency)*100) end, function(v) state.espFillTransparency = 1 - v/100; for m in pairs(espHighlights) do updH(m) end end, 55, 100)
	configBindings.espFillTransparency = {setUI=function(v) fs.Set(math.floor((1 - v)*100)) end}
	bindState("espOutlineTransparency", 0, {clampMin=0, clampMax=1, apply=function() for m in pairs(espHighlights) do updH(m) end end})
	local osS = makeSlider(card, "espOutline", function() return math.floor((1 - state.espOutlineTransparency)*100) end, function(v) state.espOutlineTransparency = 1 - v/100; for m in pairs(espHighlights) do updH(m) end end, 100, 100)
	configBindings.espOutlineTransparency = {setUI=function(v) osS.Set(math.floor((1 - v)*100)) end}

	-- Палитра: верхняя hue-полоса + слева круг+превью, справа Sat/Val
	keyedLabel(card, "espPalette", 20, true).TextColor3 = colors.muted
	local palOuter = create("Frame", {Size=UDim2.new(1,0,0,240), BackgroundColor3=colors.card, BorderSizePixel=0, Active=false}, card)
	round(palOuter, 12); registerTheme(palOuter, function(c) palOuter.BackgroundColor3 = c.card end)
	create("UIPadding", {PaddingTop=UDim.new(0,12), PaddingBottom=UDim.new(0,12), PaddingLeft=UDim.new(0,14), PaddingRight=UDim.new(0,14)}, palOuter)
	create("UIListLayout", {FillDirection=Enum.FillDirection.Vertical, Padding=UDim.new(0,10), SortOrder=Enum.SortOrder.LayoutOrder}, palOuter)

	local hueBarRow = create("Frame", {Size=UDim2.new(1,0,0,26), BackgroundTransparency=1, Active=false, LayoutOrder=1}, palOuter)
	local hueBar = create("Frame", {AnchorPoint=Vector2.new(0,0.5), Position=UDim2.new(0,0,0.5,0), Size=UDim2.new(1,0,0,14), BackgroundColor3=colors.accent, BorderSizePixel=0, Active=true}, hueBarRow)
	round(hueBar, 8)
	create("UIGradient", {Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(0,1,1)),
		ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17,1,1)),
		ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33,1,1)),
		ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5,1,1)),
		ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67,1,1)),
		ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83,1,1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV(1,1,1)),
	}), Rotation=0}, hueBar)
	local hueKnob = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(state.espHue,0,0.5,0), Size=UDim2.fromOffset(14,20), BackgroundColor3=Color3.new(1,1,1), ZIndex=3, Active=false}, hueBar)
	round(hueKnob, 4, true)

	local midRow = create("Frame", {Size=UDim2.new(1,0,0,120), BackgroundTransparency=1, Active=false, LayoutOrder=2}, palOuter)
	create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,12), SortOrder=Enum.SortOrder.LayoutOrder, VerticalAlignment=Enum.VerticalAlignment.Center}, midRow)

	local leftPart = create("Frame", {Size=UDim2.fromOffset(180,120), BackgroundTransparency=1, Active=false, LayoutOrder=1}, midRow)
	create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0,10), VerticalAlignment=Enum.VerticalAlignment.Center, SortOrder=Enum.SortOrder.LayoutOrder}, leftPart)

	local hueCircle = create("Frame", {Size=UDim2.fromOffset(100,100), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, LayoutOrder=1, Active=true, ClipsDescendants=true}, leftPart)
	round(hueCircle, 999, true)
	create("UIGradient", {Color=ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromHSV(0,1,1)),
		ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17,1,1)),
		ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33,1,1)),
		ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5,1,1)),
		ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67,1,1)),
		ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83,1,1)),
		ColorSequenceKeypoint.new(1, Color3.fromHSV(1,1,1)),
	}), Rotation=0}, hueCircle)
	local hueMarker = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(0.5,0,0.5,0), Size=UDim2.fromOffset(18,18), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, ZIndex=4, Active=false}, hueCircle)
	round(hueMarker, 999, true); stroke(hueMarker, Color3.new(0,0,0), 0.3, 2)

	local previewCol = create("Frame", {Size=UDim2.fromOffset(70,100), BackgroundColor3=state.espColor, BorderSizePixel=0, LayoutOrder=2, Active=false}, leftPart)
	round(previewCol, 10); stroke(previewCol, colors.border, 0.5, 1)
	local hexLbl = create("TextLabel", {AnchorPoint=Vector2.new(0,1), Position=UDim2.new(0.5,0,1,-6), Size=UDim2.new(1,-8,0,14), BackgroundTransparency=1, Text="#4CC9F0", TextColor3=Color3.new(1,1,1), Font=Enum.Font.GothamBold, TextSize=9, TextXAlignment=Enum.TextXAlignment.Center, ZIndex=4, Active=false}, previewCol)

	local rightPart = create("Frame", {Size=UDim2.new(1,-192,0,120), BackgroundTransparency=1, Active=false, LayoutOrder=2}, midRow)
	create("UIListLayout", {FillDirection=Enum.FillDirection.Vertical, Padding=UDim.new(0,8), VerticalAlignment=Enum.VerticalAlignment.Center, SortOrder=Enum.SortOrder.LayoutOrder}, rightPart)

	local function makePalSlider(order, labelKey, getV, setV)
		local row = create("Frame", {Size=UDim2.new(1,0,0,40), BackgroundTransparency=1, LayoutOrder=order, Active=false}, rightPart)
		local lbl = create("TextLabel", {Size=UDim2.new(1,0,0,16), BackgroundTransparency=1, Text=tr(labelKey), TextColor3=colors.muted, Font=Enum.Font.GothamMedium, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left, Active=false}, row)
		textObjects[#textObjects+1] = {object=lbl, key=labelKey}
		local trk = create("Frame", {Position=UDim2.fromOffset(0,22), Size=UDim2.new(1,0,0,10), BackgroundColor3=colors.panel, BorderSizePixel=0, Active=true}, row)
		round(trk, 5)
		local fill = create("Frame", {Size=UDim2.new(getV(),0,1,0), BackgroundColor3=state.espColor, BorderSizePixel=0, Active=false}, trk)
		round(fill, 5)
		local knob = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.new(getV(),0,0.5,0), Size=UDim2.fromOffset(14,14), BackgroundColor3=Color3.new(1,1,1), ZIndex=3, Active=false}, trk)
		round(knob, 999, true)
		local cachedPos, cachedSize = 0, 0
		local function updX(x)
			local fr = math.clamp((x - (cachedPos > 0 and cachedPos or trk.AbsolutePosition.X)) / math.max(cachedSize > 0 and cachedSize or trk.AbsoluteSize.X, 1), 0, 1)
			setV(fr); fill.Size = UDim2.new(fr,0,1,0); knob.Position = UDim2.new(fr,0,0.5,0)
		end
		trackConn(trk.InputBegan:Connect(function(i)
			if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
				cachedPos = trk.AbsolutePosition.X; cachedSize = math.max(trk.AbsoluteSize.X,1)
				activeSlider = updX; updX(i.Position.X)
			end
		end))
		return {fill=fill, setV=function(v) fill.Size=UDim2.new(v,0,1,0); knob.Position=UDim2.new(v,0,0.5,0) end}
	end
	local satRow = makePalSlider(1, "sat", function() return state.espSat end, function(v) state.espSat=v; syncPaletteUI() end)
	local valRow = makePalSlider(2, "val", function() return state.espVal end, function(v) state.espVal=v; syncPaletteUI() end)

	syncPaletteUI = function()
		if isDestroyed then return end
		state.espHue = math.clamp(state.espHue, 0, 1)
		state.espSat = math.clamp(state.espSat, 0, 1)
		state.espVal = math.clamp(state.espVal, 0, 1)
		state.espColor = Color3.fromHSV(state.espHue, state.espSat, state.espVal)
		local hex = "#"..string.format("%02X%02X%02X",
			math.floor(state.espColor.R*255+0.5),
			math.floor(state.espColor.G*255+0.5),
			math.floor(state.espColor.B*255+0.5))
		previewCol.BackgroundColor3 = state.espColor
		hexLbl.Text = hex
		if satRow then satRow.fill.BackgroundColor3 = state.espColor; satRow.setV(state.espSat) end
		if valRow then valRow.fill.BackgroundColor3 = state.espColor; valRow.setV(state.espVal) end
		hueKnob.Position = UDim2.new(state.espHue, 0, 0.5, 0)
		local ang = state.espHue * math.pi * 2
		local r = hueCircle.AbsoluteSize.X * 0.35
		if r > 0 then hueMarker.Position = UDim2.new(0.5, math.cos(ang)*r, 0.5, math.sin(ang)*r) end
		for m in pairs(espHighlights) do updH(m) end
	end

	trackConn(hueBar.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local abs = hueBar.AbsolutePosition; local size = hueBar.AbsoluteSize
		activeSlider = function(x)
				state.espHue = math.clamp((x - abs.X) / math.max(size.X,1), 0, 1)
			syncPaletteUI()
		end
		activeSlider(i.Position.X)
	end))

	local circleDrag = false
	local circlePos, circleSize = Vector2.new(), Vector2.new()
	trackConn(hueCircle.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			circleDrag = true
			circlePos = hueCircle.AbsolutePosition
			circleSize = hueCircle.AbsoluteSize
			local cx = circlePos.X + circleSize.X*0.5; local cy = circlePos.Y + circleSize.Y*0.5
			local dx, dy = i.Position.X - cx, i.Position.Y - cy
			local ang = math.atan2(dy, dx)
			state.espHue = (ang / (math.pi*2)) % 1
			syncPaletteUI()
		end
	end))
	trackConn(UserInputService.InputChanged:Connect(function(i)
		if not circleDrag then return end
		if i.UserInputType ~= Enum.UserInputType.MouseMovement and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local cx = circlePos.X + circleSize.X*0.5; local cy = circlePos.Y + circleSize.Y*0.5
		local dx, dy = i.Position.X - cx, i.Position.Y - cy
		local ang = math.atan2(dy, dx)
		state.espHue = (ang / (math.pi*2)) % 1
		syncPaletteUI()
	end))
	trackConn(UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then circleDrag = false end
	end))

	local rbConn, rbEn = nil, false
	stopRainbow = function() rbEn=false; if rbConn then rbConn:Disconnect(); rbConn=nil end end
	local function setRB(e)
		stopRainbow(); rbEn=e
		if e then
			rbConn = RunService.RenderStepped:Connect(function()
				if isDestroyed then stopRainbow(); return end
				state.espHue = (os.clock()*0.14) % 1; syncPaletteUI()
			end)
		end
	end
	local rbt = makeToggle(card, "espRainbow", function(e) setRB(e); if triggerAutoSave then pcall(triggerAutoSave) end end, false)
	bindState("espRainbow", false, {get=function() return rbEn end, apply=function(v) rbt.Set(v == true) end})
	bindState("espHue", 0.56, {clampMin=0, clampMax=1, apply=syncPaletteUI})
	bindState("espSat", 0.85, {clampMin=0, clampMax=1, apply=syncPaletteUI})
	bindState("espVal", 1, {clampMin=0, clampMax=1, apply=syncPaletteUI})

	local acc = 0
	trackConn(RunService.RenderStepped:Connect(function(dt)
		if isDestroyed then return end
		acc += dt; if acc < 0.08 then return end; acc = 0
		if not state.espEnabled or not state.espShield then for m in pairs(shieldBadges) do rmBadge(m) end; return end
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p.Character
			if p ~= player and c and valid(c) then
				if c:FindFirstChildOfClass("ForceField") then
					local b = shieldBadges[c]
					if not b then
						local head = c:FindFirstChild("Head") or c:FindFirstChild("HumanoidRootPart")
						if head then
							local bb = Instance.new("BillboardGui"); bb.Adornee=head; bb.Size=UDim2.fromOffset(120,24); bb.StudsOffset=Vector3.new(0,2.7,0); bb.AlwaysOnTop=true; bb.Parent=sgui
							local pill = create("Frame", {Size=UDim2.fromScale(1,1), BackgroundColor3=colors.panel, BackgroundTransparency=0.14, BorderSizePixel=0, Active=false}, bb); round(pill, 999, true)
							local lbl = create("TextLabel", {Size=UDim2.fromScale(1,1), BackgroundTransparency=1, Text=tr("shieldTag"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, Active=false}, pill)
							b = {gui=bb, pill=pill, lbl=lbl}; shieldBadges[c]=b
						end
					end
					if b then b.gui.Enabled=true; b.pill.BackgroundColor3=colors.panel; b.lbl.Text=tr("shieldTag") end
				else rmBadge(c) end
			end
		end
	end))
	trackConn(workspace.ChildAdded:Connect(function(o)
		if not isDestroyed and state.espEnabled and state.espNPCs and o:IsA("Model") then
			task.delay(0.25, function() if not isDestroyed and o.Parent and valid(o) then addESP(o) end end)
		end
	end))
	trackConn(workspace.ChildRemoved:Connect(function(o) if espHighlights[o] then rmESP(o) end end))
	local function hookP(p) if p==player then return end; trackConn(p.CharacterAdded:Connect(function(c) task.wait(0.35); addESP(c) end)); trackConn(p.CharacterRemoving:Connect(rmESP)); if p.Character then addESP(p.Character) end end
	for _, p in ipairs(Players:GetPlayers()) do hookP(p) end
	trackConn(Players.PlayerAdded:Connect(hookP)); trackConn(Players.PlayerRemoving:Connect(function(p) if p.Character then rmESP(p.Character) end end))
end

-- SERVER
do
	local card = section(serverPage, "serverSection")
	local function mbtn(key, cb)
		local b = create("TextButton", {Size=UDim2.new(1,0,0,42), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr(key), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false}, card)
		b:SetAttribute("BaseTransparency", 0.1); round(b, 10); polishButton(b, {pressScale=0.96, hoverAlpha=0.12}); registerTheme(b, function(c) tween(b, 0.18, {BackgroundColor3=c.card}) end)
		textObjects[#textObjects+1] = {object=b, key=key}; trackConn(b.Activated:Connect(cb))
	end
	mbtn("rejoin", function() notify(tr("notifRejoining"), 2.2); pcall(function() if game.JobId ~= "" then TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player) else TeleportService:Teleport(game.PlaceId, player) end end) end)
	mbtn("serverHop", function() notify(tr("notifServerHop"), 2.4); pcall(function() TeleportService:Teleport(game.PlaceId, player) end) end)
end

-- SETTINGS
do
	local app = section(settingsPage, "appearance"); keyedLabel(app, "theme", 20, true)
	local themeScroll = create("ScrollingFrame", {
		Size=UDim2.new(1,0,0,240), BackgroundTransparency=1, BorderSizePixel=0,
		ScrollBarThickness=4, ScrollBarImageColor3=colors.accent,
		ScrollingEnabled=true, ScrollingDirection=Enum.ScrollingDirection.Y,
		AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new(),
		ElasticBehavior=Enum.ElasticBehavior.Never, Active=true
	}, app)
	create("UIGridLayout", {CellSize=UDim2.new(0.25,-6,0,88), CellPadding=UDim2.fromOffset(8,8), SortOrder=Enum.SortOrder.LayoutOrder}, themeScroll)
	local tbtns = {}
	local function makeThemeCard(name, index)
		local th = themes[name]
		local b = create("TextButton", {Name=name, LayoutOrder=index, BackgroundColor3=Color3.new(1,1,1), Text="", AutoButtonColor=false, ClipsDescendants=true}, themeScroll)
		round(b, 12)
		create("UIGradient", {Color=ColorSequence.new(Color3.fromHex(th.grad1), Color3.fromHex(th.grad2)), Rotation=135}, b)
		local cardStroke = stroke(b, Color3.fromHex(th.accent), 0.35, 1.4)
		create("Frame", {Size=UDim2.new(0,14,1,0), BackgroundColor3=Color3.fromHex(th.bg), BorderSizePixel=0, BackgroundTransparency=0.15, ZIndex=2}, b)
		local miniA = create("Frame", {Position=UDim2.fromOffset(20,8), Size=UDim2.new(1,-28,0,12), BackgroundColor3=Color3.fromHex(th.accent), BorderSizePixel=0, ZIndex=2}, b); round(miniA, 3, true)
		local miniA2 = create("Frame", {Position=UDim2.fromOffset(20,24), Size=UDim2.new(0.6,-28,0,8), BackgroundColor3=Color3.fromHex(th.accent2), BorderSizePixel=0, BackgroundTransparency=0.3, ZIndex=2}, b); round(miniA2, 2, true)
		create("TextLabel", {AnchorPoint=Vector2.new(0,1), Position=UDim2.new(0,8,1,-6), Size=UDim2.new(1,-16,0,16), BackgroundTransparency=1, Text=name, TextColor3=Color3.new(1,1,1), Font=Enum.Font.GothamBold, TextSize=10, TextXAlignment=Enum.TextXAlignment.Left, TextStrokeTransparency=0.6, ZIndex=3, Active=false}, b)
		local dot = create("Frame", {AnchorPoint=Vector2.new(1,1), Position=UDim2.new(1,-6,1,-6), Size=UDim2.fromOffset(9,9), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, ZIndex=4, Visible=(name==state.theme)}, b); round(dot, 999, true)
		if th.effect == "snow" then
			create("TextLabel", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-6,0,4), Size=UDim2.fromOffset(16,16), BackgroundTransparency=1, Text="❄", TextColor3=Color3.new(1,1,1), Font=Enum.Font.GothamBold, TextSize=12, ZIndex=3, Active=false}, b)
		elseif th.effect == "stars" then
			create("TextLabel", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-6,0,4), Size=UDim2.fromOffset(16,16), BackgroundTransparency=1, Text="✦", TextColor3=Color3.new(1,1,1), Font=Enum.Font.GothamBold, TextSize=11, ZIndex=3, Active=false}, b)
		end
		polishButton(b, {pressScale=0.95, hoverScale=1.04, ripple=false})
		tbtns[name] = {btn=b, stroke=cardStroke, dot=dot}
		trackConn(b.Activated:Connect(function() state.theme=name; updateTheme(); if triggerAutoSave then pcall(triggerAutoSave) end end))
	end

	updateTheme = function()
		if isDestroyed then return end
		colors = getColors()
		local alive = {}; for _, it in ipairs(themeBindings) do if it.obj and it.obj.Parent then pcall(it.fn, colors); alive[#alive+1]=it end end; themeBindings = alive
		refreshNavColors()
		for name, tb in pairs(tbtns) do
			if tb.stroke and tb.stroke.Parent then
				tween(tb.stroke, 0.2, {Color = name==state.theme and Color3.new(1,1,1) or Color3.fromHex(themes[name].accent), Transparency = name==state.theme and 0.05 or 0.35, Thickness = name==state.theme and 2.2 or 1.4})
			end
			if tb.dot then tb.dot.Visible = (name == state.theme) end
		end
		local curTheme = themes[state.theme]
		setParticleEffect(curTheme and curTheme.effect or nil)
		if themeScroll then themeScroll.ScrollBarImageColor3 = colors.accent end
	end
	bindState("theme", "Crimson", {validate=function(v) return themes[v] ~= nil end, apply=updateTheme})
	local names = {}; for k in pairs(themes) do names[#names+1] = k end; table.sort(names)
	for i, name in ipairs(names) do makeThemeCard(name, i) end

	local lsec = section(settingsPage, "language")
	local lbtn = create("TextButton", {Size=UDim2.new(1,0,0,38), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="Русский", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false}, lsec)
	lbtn:SetAttribute("BaseTransparency", 0.1); round(lbtn, 8); polishButton(lbtn, {pressScale=0.97, hoverAlpha=0.1}); registerTheme(lbtn, function(c) tween(lbtn, 0.18, {BackgroundColor3=c.card}) end)

	local sbtns = {}
	refreshSizeUI = function()
		for k, b in pairs(sbtns) do
			local pr = menuSizePresets[k]
			if pr then b.Text = tr(pr.labelKey); local sel = state.menuSize == k; b.BackgroundColor3 = sel and colors.accent or colors.card; b.BackgroundTransparency = sel and 0.08 or 0.16 end
		end
	end
	refreshLanguage = function()
		if isDestroyed then return end
		for _, it in ipairs(textObjects) do if it.object and it.object.Parent then if it.object:IsA("TextBox") then it.object.PlaceholderText = tr(it.key) else it.object.Text = tr(it.key) end end end
		navLabels.Player.Text = tr("player"); navLabels.Visuals.Text = tr("visuals"); navLabels.ESP.Text = tr("esp"); navLabels.Server.Text = tr("server"); navLabels.Settings.Text = tr("settings")
		lbtn.Text = state.language == "Russian" and "Русский" or "English"
		refreshJumpModeText(); refreshSizeUI()
		if refreshSpectateList then pcall(refreshSpectateList) end
		if headerTitle then headerTitle.Text = tr("page"..currentPage) end
		local page = pages[currentPage]
		if page then local layout = page:FindFirstChild("PageLayout"); if layout then local contentY = layout.AbsoluteContentSize.Y; if contentY > 0 then page.CanvasSize = UDim2.new(0,0,0,contentY+28) end end end
	end
	bindState("language", "Russian", {validate=function(v) return v=="Russian" or v=="English" end, apply=refreshLanguage})
	trackConn(lbtn.Activated:Connect(function() state.language = state.language=="Russian" and "English" or "Russian"; refreshLanguage(); if triggerAutoSave then pcall(triggerAutoSave) end end))

	applyCornerRadius = function(px) px = math.clamp(math.floor(px+0.5),0,50); state.cornerRadius=px; applyCornerRadiusGlobal(px) end
	applyMenuSize = function(k)
		if not menuSizePresets[k] then k = "Medium" end
		local changed = state.menuSize ~= k; state.menuSize = k
		local pr = menuSizePresets[k]; local maxScale = computeMaxScale(); local finalScale = maxScale * pr.factor
		uiScale.Scale = finalScale
		if changed and hasCustomPos then hasCustomPos=false; winCenter=nil end
		refreshSizeUI(); if applyWindowPosition then applyWindowPosition() end
		applyCornerRadiusGlobal(state.cornerRadius)
	end

	local sc = section(settingsPage, "interface")
	bindSlider(sc, "cornerRadius", {default=12, min=0, max=50, onChange=applyCornerRadius})
	keyedLabel(sc, "menuSize", 20, true).TextColor3 = colors.muted
	local sg = create("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, Active=false}, sc)
	create("UIGridLayout", {CellSize=UDim2.new(0.5,-4,0,38), CellPadding=UDim2.fromOffset(8,8), SortOrder=Enum.SortOrder.LayoutOrder}, sg)
	for k, pr in pairs(menuSizePresets) do
		local b = create("TextButton", {Name=k, LayoutOrder=pr.order, BackgroundColor3=colors.card, BackgroundTransparency=0.16, Text=tr(pr.labelKey), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, AutoButtonColor=false}, sg)
		b:SetAttribute("BaseTransparency", 0.16); round(b, 8); stroke(b, colors.border, 0.6, 1); polishButton(b, {pressScale=0.96, hoverAlpha=0.08, ripple=false}); sbtns[k] = b
		trackConn(b.Activated:Connect(function() applyMenuSize(k); if triggerAutoSave then pcall(triggerAutoSave) end end))
	end
	bindState("menuSize", "Medium", {validate=function(v) return menuSizePresets[v] ~= nil end, apply=applyMenuSize})
end

-- CONFIG MANAGER
local ConfigManager = { configs={}, selected="Default", autoSaveEnabled=true, autoLoadEnabled=true, lastSaveTime=0, saveThrottle=0.35, initialized=false }
local function configCapture()
	local s = {}
	for k, e in pairs(configSchema) do if k ~= "freeCam" then local ok, v = pcall(e.get); if ok then s[k] = v end end end
	return s
end
local function configValidate(d)
	if type(d) ~= "table" then return false end
	for k in pairs(configSchema) do
		if d[k] ~= nil then
			local def = state[k]
			if type(def)=="number" and type(d[k])~="number" then d[k]=nil end
			if type(def)=="boolean" and type(d[k])~="boolean" then d[k]=nil end
			if type(def)=="string" and type(d[k])~="string" then d[k]=nil end
		end
	end
	return true
end
local function configSaveDisk()
	if not hasFS then return end
	pcall(function()
		if type(isfolder)=="function" and type(makefolder)=="function" and not isfolder(CONFIG_FOLDER) then makefolder(CONFIG_FOLDER) end
		local data = {version=CONFIG_VERSION, selectedConfig=ConfigManager.selected, autoSaveEnabled=ConfigManager.autoSaveEnabled, autoLoadEnabled=ConfigManager.autoLoadEnabled, configs=ConfigManager.configs}
		local encoded = HttpService:JSONEncode(data)
		pcall(function() writefile(CONFIG_TMP, encoded) end)
		pcall(function() if type(delfile)=="function" and type(isfile)=="function" and isfile(CONFIG_FILE) then delfile(CONFIG_FILE) end end)
		pcall(function() writefile(CONFIG_FILE, encoded) end)
	end)
end
local function configSaveNow()
	if not ConfigManager.autoSaveEnabled then return end
	ConfigManager.configs[ConfigManager.selected] = configCapture()
	local now = os.clock()
	if now - ConfigManager.lastSaveTime < ConfigManager.saveThrottle then return end
	ConfigManager.lastSaveTime = now; configSaveDisk()
end
local function configLoadDisk()
	if not hasFS then return end
	pcall(function()
		if not isfile(CONFIG_FILE) then return end
		local raw = readfile(CONFIG_FILE)
		if type(raw) ~= "string" or #raw == 0 then return end
		local d = HttpService:JSONDecode(raw); if type(d) ~= "table" then return end
		if type(d.configs) == "table" then
			for name, cfg in pairs(d.configs) do if type(name)=="string" and type(cfg)=="table" then configValidate(cfg); ConfigManager.configs[name]=cfg end end
		end
		if type(d.selectedConfig)=="string" and ConfigManager.configs[d.selectedConfig] then ConfigManager.selected = d.selectedConfig end
		if type(d.autoSaveEnabled)=="boolean" then ConfigManager.autoSaveEnabled = d.autoSaveEnabled end
		if type(d.autoLoadEnabled)=="boolean" then ConfigManager.autoLoadEnabled = d.autoLoadEnabled end
	end)
end
local function configApply(d, name, notif)
	if type(d) ~= "table" then return end
	if notif then notify(tr("notifLoadingConfig", name or ConfigManager.selected), 1.4) end
	isApplyingConfig = true
	for k, e in pairs(configSchema) do if k ~= "freeCam" and d[k] ~= nil then pcall(e.set, d[k]) end end
	isApplyingConfig = false
	pcall(applySpeed); pcall(applyJump); pcall(applyFlySpeed)
	if updateTheme then pcall(updateTheme) end
	if refreshLanguage then pcall(refreshLanguage) end
	if syncPaletteUI then pcall(syncPaletteUI) end
	if refreshESP then pcall(refreshESP) end
	if applyCornerRadius then pcall(applyCornerRadius, state.cornerRadius) end
	if applyMenuSize then pcall(applyMenuSize, state.menuSize) end
	pcall(refreshPinVisual)
	if notif then task.delay(0.3, function() notify(tr("notifConfigLoaded", name or ConfigManager.selected), 2.0) end) end
end
configLoadDisk()
if not ConfigManager.configs.Default then ConfigManager.configs.Default = configCapture() end
triggerAutoSave = configSaveNow
ConfigManager.initialized = true
if ConfigManager.autoLoadEnabled and ConfigManager.configs[ConfigManager.selected] then
	configApply(ConfigManager.configs[ConfigManager.selected], ConfigManager.selected, false)
end

do
	local sec = section(settingsPage, "configs")
	local nb = create("TextBox", {Size=UDim2.new(1,0,0,38), BackgroundColor3=colors.card, Text="", PlaceholderText=tr("configName"), PlaceholderColor3=colors.muted, TextColor3=colors.text, Font=Enum.Font.Gotham, TextSize=12, ClearTextOnFocus=false}, sec)
	round(nb, 8); create("UIPadding", {PaddingLeft=UDim.new(0,10), PaddingRight=UDim.new(0,10)}, nb); registerTheme(nb, function(c) nb.BackgroundColor3=c.card end); textObjects[#textObjects+1] = {object=nb, key="configName"}
	local list = create("Frame", {Size=UDim2.new(1,0,0,0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1, Active=false}, sec)
	create("UIListLayout", {Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, list)
	local refList
	refList = function()
		for _, ch in ipairs(list:GetChildren()) do if ch:IsA("TextButton") then ch:Destroy() end end
		local names = {}; for k in pairs(ConfigManager.configs) do names[#names+1]=k end; table.sort(names)
		for i, name in ipairs(names) do
			local b = create("TextButton", {Size=UDim2.new(1,0,0,32), BackgroundColor3=name==ConfigManager.selected and colors.accent or colors.card, BackgroundTransparency=0.1, Text=name, TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=i, AutoButtonColor=false}, list)
			b:SetAttribute("BaseTransparency", 0.1); round(b, 8); polishButton(b, {pressScale=0.97, hoverAlpha=0.1, ripple=false})
			trackConn(b.Activated:Connect(function() ConfigManager.selected=name; refList(); configSaveDisk(); if ConfigManager.configs[name] then configApply(ConfigManager.configs[name], name, true) end end))
		end
	end
	local function cbtn(key, cb)
		local b = create("TextButton", {Size=UDim2.new(1,0,0,36), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr(key), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=10, AutoButtonColor=false}, sec)
		b:SetAttribute("BaseTransparency", 0.1); round(b, 8); polishButton(b, {pressScale=0.97, hoverAlpha=0.1}); registerTheme(b, function(c) tween(b, 0.18, {BackgroundColor3=c.card}) end)
		textObjects[#textObjects+1] = {object=b, key=key}; trackConn(b.Activated:Connect(cb))
	end
	cbtn("createConfig", function()
		local n = nb.Text:match("^%s*(.-)%s*$"); if n == "" or #n > 32 then return end
		if ConfigManager.configs[n] then notify(tr("notifConfigExists"), 1.5); return end
		ConfigManager.configs[n] = configCapture(); ConfigManager.selected = n; nb.Text = ""
		refList(); ConfigManager.lastSaveTime = 0; configSaveDisk(); notify(tr("notifConfigCreated", n), 1.8)
	end)
	cbtn("manualSave", function() ConfigManager.configs[ConfigManager.selected] = configCapture(); ConfigManager.lastSaveTime = 0; configSaveDisk(); notify(tr("notifConfigSaved", ConfigManager.selected), 1.8) end)
	cbtn("manualLoad", function() local d = ConfigManager.configs[ConfigManager.selected]; if d then configApply(d, ConfigManager.selected, true) end end)
	cbtn("deleteConfig", function()
		if ConfigManager.selected == "Default" or not ConfigManager.configs[ConfigManager.selected] then return end
		local d = ConfigManager.selected; ConfigManager.configs[ConfigManager.selected] = nil; ConfigManager.selected = "Default"
		refList(); ConfigManager.lastSaveTime = 0; configSaveDisk(); notify(tr("notifConfigDeleted", d), 1.8)
	end)
	local tS = makeToggle(sec, "saveConfig", function(e) ConfigManager.autoSaveEnabled=e; ConfigManager.lastSaveTime=0; configSaveDisk() end, ConfigManager.autoSaveEnabled)
	local tL = makeToggle(sec, "loadConfig", function(e) ConfigManager.autoLoadEnabled=e; ConfigManager.lastSaveTime=0; configSaveDisk() end, ConfigManager.autoLoadEnabled)
	refList(); tS.Set(ConfigManager.autoSaveEnabled); tL.Set(ConfigManager.autoLoadEnabled)
end
pcall(function()
	game:BindToClose(function() ConfigManager.configs[ConfigManager.selected] = configCapture(); ConfigManager.lastSaveTime = 0; configSaveDisk() end)
end)

-- LAUNCHER
local launcherGui = create("ScreenGui", {Name="ARTHUB_TopbarGui", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=120}, guiParent)
local launcherContainer = create("Frame", {Name="ARTHUB_LauncherContainer", AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromOffset(210,28), Size=UDim2.new(0,60,0,38), AutomaticSize=Enum.AutomaticSize.X, BackgroundTransparency=1, BorderSizePixel=0, Visible=false, ZIndex=125, Active=false}, launcherGui)
create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0,6), SortOrder=Enum.SortOrder.LayoutOrder}, launcherContainer)
local launcher = create("TextButton", {Name="ARTHUB_Launcher", LayoutOrder=1, Size=UDim2.fromOffset(38,38), BackgroundColor3=colors.panel, BackgroundTransparency=0.14, Text="A", TextColor3=colors.text, Font=Enum.Font.GothamBlack, TextSize=16, AutoButtonColor=false, ZIndex=125}, launcherContainer)
launcher:SetAttribute("BaseTransparency", 0.14); round(launcher, 999, true); polishButton(launcher, {pressScale=0.9, hoverAlpha=0.06, ripple=false})
local launcherStroke = stroke(launcher, colors.border, 0.35, 1.3)
registerTheme(launcher, function(c) tween(launcher, 0.18, {BackgroundColor3=c.panel}); tween(launcherStroke, 0.18, {Color=c.border}) end)
local launcherPin = create("TextButton", {Name="ARTHUB_LauncherPin", LayoutOrder=2, Size=UDim2.fromOffset(24,24), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="📌", TextColor3=colors.muted, Font=Enum.Font.GothamBold, TextSize=13, AutoButtonColor=false, ZIndex=126}, launcherContainer)
launcherPin:SetAttribute("BaseTransparency", 0.1); round(launcherPin, 999, true)
local launcherPinStroke = stroke(launcherPin, colors.border, 0.5, 1); polishButton(launcherPin, {pressScale=0.88, hoverAlpha=0.1, ripple=false})
registerTheme(launcherPin, function(c) tween(launcherPin, 0.18, {BackgroundColor3=c.card}); tween(launcherPinStroke, 0.18, {Color=c.border}) end)
local function refreshLauncherPinVisual()
	local pinned = state.launcherPinned == true
	tween(launcherPin, 0.16, {BackgroundColor3 = pinned and colors.accent or colors.card, BackgroundTransparency = pinned and 0.08 or 0.1})
	tween(launcherPinStroke, 0.16, {Color = pinned and colors.text or colors.border, Transparency = pinned and 0.2 or 0.5})
	tween(launcherPin, 0.16, {TextColor3 = pinned and colors.text or colors.muted})
end
registerTheme(launcherPin, refreshLauncherPinVisual)

local launcherMovable, launcherHasCustomPos, launcherPosPx = true, false, Vector2.new(210,28)
local function clampLauncherToScreen()
	if isDestroyed then return end
	local vp = getViewportPx(); local halfW = math.max(launcherContainer.AbsoluteSize.X*0.5,30); local halfH = math.max(launcherContainer.AbsoluteSize.Y*0.5,19)
	local minX,maxX = halfW+6, math.max(halfW+6, vp.X-halfW-6); local minY,maxY = halfH+6, math.max(halfH+6, vp.Y-halfH-6)
	launcherPosPx = Vector2.new(math.clamp(launcherPosPx.X,minX,maxX), math.clamp(launcherPosPx.Y,minY,maxY))
	launcherContainer.Position = UDim2.fromOffset(launcherPosPx.X, launcherPosPx.Y)
end
local function positionTopbarLauncher()
	if isDestroyed then return end
	local ok, iMin, iMax = pcall(function() return GuiService:GetGuiInset() end)
	if not ok or not iMin or not iMax then iMin, iMax = Vector2.zero, Vector2.new(0,36) end
	local barH = math.max((iMax.Y-iMin.Y),36); if barH <= 0 then barH = 36 end
	local sz = math.clamp(barH-4,34,40); launcher.Size = UDim2.fromOffset(sz,sz)
	if launcherHasCustomPos then clampLauncherToScreen(); return end
	launcherPosPx = Vector2.new(math.max((iMin.X or 0)+148,174)+30, (iMin.Y or 0)+barH*0.5); clampLauncherToScreen()
end

local animToken, isClosing, hasCustomPos, winCenter = 0, false, false, nil
local function clampWin(px)
	local vp = getViewportPx(); local s = uiScale.Scale; local hw,hh = (MENU_W*s)*0.5, (MENU_H*s)*0.5
	return Vector2.new(math.clamp(px.X, math.min(vp.X*0.5,hw+12), math.max(math.min(vp.X*0.5,hw+12), vp.X-hw-12)), math.clamp(px.Y, math.min(vp.Y*0.5,hh+12), math.max(math.min(vp.Y*0.5,hh+12), vp.Y-hh-12)))
end
applyWindowPosition = function()
	if isDestroyed then return end
	local vp = getViewportPx(); local s = math.max(uiScale.Scale,0.01)
	if not hasCustomPos then main.Position = UDim2.fromScale(0.5,0.5); return end
	local c = clampWin(winCenter or Vector2.new(vp.X*0.5, vp.Y*0.5)); winCenter = c; main.Position = UDim2.fromOffset(c.X/s, c.Y/s)
end

local lockDepth = 0
local function setCamLock(locked)
	if locked then lockDepth += 1; if lockDepth == 1 then pcall(function() ContextActionService:BindActionAtPriority("ARTHUB_LockCameraDrag", function() return Enum.ContextActionResult.Sink end, false, Enum.ContextActionPriority.High.Value+500, Enum.UserInputType.Touch) end) end
	else lockDepth = math.max(0, lockDepth-1); if lockDepth == 0 then pcall(function() ContextActionService:UnbindAction("ARTHUB_LockCameraDrag") end) end end
end

-- Confirm dialog
local confirmGui = create("ScreenGui", {Name="ARTHUB_ConfirmGui", ResetOnSpawn=false, IgnoreGuiInset=true, DisplayOrder=200, Enabled=false}, guiParent)
local confirmBackdrop = create("Frame", {Size=UDim2.fromScale(1,1), BackgroundColor3=Color3.new(0,0,0), BackgroundTransparency=0.45, BorderSizePixel=0, Active=true}, confirmGui)
local confirmBox = create("Frame", {AnchorPoint=Vector2.new(0.5,0.5), Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(360,176), BackgroundColor3=colors.panel, BorderSizePixel=0, Active=false}, confirmBackdrop)
round(confirmBox, 14); local cStroke = stroke(confirmBox, colors.border, 0.35, 1.3)
local confirmTitle = create("TextLabel", {Position=UDim2.fromOffset(18,16), Size=UDim2.new(1,-36,0,26), BackgroundTransparency=1, Text=tr("confirmTitle"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=17, TextXAlignment=Enum.TextXAlignment.Left, Active=false}, confirmBox)
local confirmDesc = create("TextLabel", {Position=UDim2.fromOffset(18,48), Size=UDim2.new(1,-36,0,48), BackgroundTransparency=1, Text=tr("confirmDesc"), TextColor3=colors.muted, Font=Enum.Font.Gotham, TextSize=13, TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true, Active=false}, confirmBox)
local cancelConfirmBtn = create("TextButton", {Position=UDim2.fromOffset(18,118), Size=UDim2.new(0.5,-24,0,40), BackgroundColor3=colors.card, Text=tr("confirmCancel"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false}, confirmBox)
round(cancelConfirmBtn, 10); polishButton(cancelConfirmBtn, {pressScale=0.95, ripple=false})
local deleteConfirmBtn = create("TextButton", {AnchorPoint=Vector2.new(1,0), Position=UDim2.new(1,-18,0,118), Size=UDim2.new(0.5,-24,0,40), BackgroundColor3=Color3.fromRGB(210,58,74), Text=tr("confirmDelete"), TextColor3=Color3.new(1,1,1), Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false}, confirmBox)
round(deleteConfirmBtn, 10); polishButton(deleteConfirmBtn, {pressScale=0.95, ripple=false})

local function openConfirmDialog()
	if isDestroyed then return end
	confirmBox.BackgroundColor3 = colors.panel; cStroke.Color = colors.border
	cancelConfirmBtn.BackgroundColor3 = colors.card
	confirmTitle.Text = tr("confirmTitle"); confirmDesc.Text = tr("confirmDesc")
	cancelConfirmBtn.Text = tr("confirmCancel"); deleteConfirmBtn.Text = tr("confirmDelete")
	confirmGui.Enabled = true
end

local function destroyScriptCompletely()
	if isDestroyed then return end
	isDestroyed = true; activeSlider = nil
	if stopActiveFling then pcall(stopActiveFling, true) end
	if stopFlight then pcall(stopFlight) end
	if stopNoClip then pcall(stopNoClip) end
	if stopInfJump then pcall(stopInfJump) end
	if stopAntiAfk then pcall(stopAntiAfk) end
	if stopFreeCam then pcall(stopFreeCam) end
	if stopSpectate then pcall(stopSpectate) end
	if stopRainbow then pcall(stopRainbow) end
	if clearESP then pcall(clearESP) end
	clearParticles()
	lockDepth = 0
	pcall(function() ContextActionService:UnbindAction("ARTHUB_LockCameraDrag") end)
	for _, conn in ipairs(connections) do pcall(function() conn:Disconnect() end) end
	table.clear(connections); destroyExistingGuis()
end

trackConn(cancelConfirmBtn.Activated:Connect(function() confirmGui.Enabled=false end))
trackConn(deleteConfirmBtn.Activated:Connect(destroyScriptCompletely))
trackConn(closeBtn.Activated:Connect(openConfirmDialog))
trackConn(pinButton.Activated:Connect(function() state.windowPinned = not state.windowPinned; refreshPinVisual(); notify(tr(state.windowPinned and "notifWindowPinned" or "notifWindowUnpinned"), 1.6); if triggerAutoSave then pcall(triggerAutoSave) end end))

local function closeMenu()
	if not main.Visible or isClosing then return end
	isClosing = true; activeSlider = nil; lockDepth = 0
	pcall(function() ContextActionService:UnbindAction("ARTHUB_LockCameraDrag") end)
	animToken += 1; local tok = animToken; local done = false
	local function finish()
		if isDestroyed or done or animToken ~= tok then return end
		done = true
		main.Visible = false; main.BackgroundTransparency = 0; mainScale.Scale = 1; isClosing = false
		pcall(positionTopbarLauncher)
		launcherContainer.Visible = true
		launcherContainer.Position = UDim2.fromOffset(launcherPosPx.X, launcherPosPx.Y)
		launcherContainer.Size = UDim2.fromOffset(0,38)
		tween(launcherContainer, 0.32, {Size=UDim2.new(0,60,0,38)}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.defer(function() clampLauncherToScreen() end)
	end
	tween(mainScale, 0.32, {Scale=0.78}, Enum.EasingStyle.Back, Enum.EasingDirection.In)
	local t = tween(main, 0.28, {BackgroundTransparency=1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	if t then t.Completed:Connect(finish) end
	task.delay(0.4, finish)
end

do
	local dragging, dInput, dStart, dCenter = false, nil, Vector2.zero, Vector2.zero
	trackConn(header.InputBegan:Connect(function(i)
		if state.windowPinned then return end
		if i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch then
			dragging, dInput, dStart = true, i, Vector2.new(i.Position.X, i.Position.Y)
			local vp = getViewportPx(); dCenter = hasCustomPos and winCenter or Vector2.new(vp.X*0.5, vp.Y*0.5); setCamLock(true)
		end
	end))
	trackConn(UserInputService.InputChanged:Connect(function(i)
		if not dragging or state.windowPinned or i ~= dInput then return end
		hasCustomPos = true; winCenter = clampWin(dCenter + (Vector2.new(i.Position.X, i.Position.Y) - dStart)); applyWindowPosition()
	end))
	trackConn(UserInputService.InputEnded:Connect(function(i)
		if dragging and (i == dInput or i.UserInputType==Enum.UserInputType.MouseButton1 or i.UserInputType==Enum.UserInputType.Touch) then dragging, dInput = false, nil; setCamLock(false) end
	end))
end

do
	local act, origin, dragOrig, moved, hTok, hToggled = nil, Vector2.zero, Vector2.zero, false, 0, false
	trackConn(launcher.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
		act, origin, dragOrig, moved, hToggled = i, Vector2.new(i.Position.X, i.Position.Y), launcherPosPx, false, false
		hTok += 1; local tok = hTok
		task.delay(0.45, function()
			if isDestroyed or hTok ~= tok or act ~= i or moved then return end
			if state.launcherPinned then return end
			launcherMovable = not launcherMovable; hToggled = true
			launcherStroke.Color = launcherMovable and colors.accent or colors.border
			notify(tr(launcherMovable and "notifLauncherUnlocked" or "notifLauncherLocked"), 1.6)
		end)
	end))
	trackConn(UserInputService.InputChanged:Connect(function(i)
		if not act or i ~= act then return end
		if state.launcherPinned or not launcherMovable then return end
		local d = Vector2.new(i.Position.X, i.Position.Y) - origin
		if d.Magnitude > 8 then moved = true; hTok += 1; launcherHasCustomPos = true; launcherPosPx = dragOrig + d; clampLauncherToScreen() end
	end))
	trackConn(UserInputService.InputEnded:Connect(function(i)
		if not act or i ~= act then return end
		local wd, wh = moved, hToggled; act = nil; hTok += 1
		if wd or wh then return end
		isClosing = false; animToken += 1
		launcherContainer.Visible = false
		mainScale.Scale = 0.78; main.Visible = true
		tween(mainScale, 0.32, {Scale=1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
		task.defer(function() applyWindowPosition() end)
	end))
end

trackConn(launcherPin.Activated:Connect(function() state.launcherPinned = not state.launcherPinned; refreshLauncherPinVisual(); notify(tr(state.launcherPinned and "notifLauncherPinned" or "notifLauncherUnpinned"), 1.5); if triggerAutoSave then pcall(triggerAutoSave) end end))
trackConn(minimize.Activated:Connect(closeMenu))

trackConn(workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(function()
	if isDestroyed then return end
	task.defer(function()
		clampLauncherToScreen(); if applyWindowPosition then applyWindowPosition() end
		local k = state.menuSize
		if menuSizePresets[k] then local pr = menuSizePresets[k]; local maxScale = computeMaxScale(); uiScale.Scale = maxScale * pr.factor end
	end)
end))

trackConn(player.CharacterAdded:Connect(function(char)
	if isDestroyed then return end
	if stopActiveFling then pcall(stopActiveFling, true) end
	pcall(stopFlight); pcall(stopNoClip); pcall(stopInfJump)
	if flyToggle and flyToggle.Set then flyToggle.Set(false) end
	if state.noclip then pcall(startNoClip) end
	if state.infJump then pcall(startInfJump) end
	if state.antiAfk then pcall(startAntiAfk) end
	if freeCamToggle and freeCamToggle.Set then freeCamToggle.Set(false) end
	task.defer(function()
		local h = char:WaitForChild("Humanoid", 10)
		if h then pcall(function() h.WalkSpeed = math.clamp(state.speed,0,500) end); pcall(function() h.UseJumpPower = true; h.JumpPower = math.clamp(state.jump,0,500) end) end
		applyFOV(state.fov)
	end)
end))

switchPage("Player")
if updateTheme then updateTheme() end
if refreshLanguage then refreshLanguage() end
if syncPaletteUI then syncPaletteUI() end
if applyCornerRadius then applyCornerRadius(state.cornerRadius) end
if applyMenuSize then applyMenuSize(state.menuSize) end
applyFOV(state.fov); clampLauncherToScreen(); if refreshSpectateList then refreshSpectateList() end
applySpeed(); applyJump(); applyFlySpeed()
mainScale.Scale = 0.78; main.BackgroundTransparency = 0.85
tween(mainScale, 0.34, {Scale=1}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
tween(main, 0.3, {BackgroundTransparency=0}, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
print("ART HUB v9.1 loaded successfully")