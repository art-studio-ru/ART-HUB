--[[
ART HUB
LocalScript / Executor (Safe Bootstrap + Full UI)
]]

if getgenv then
	local g = getgenv()
	if g.__ARTHUB_LOADING then
		warn("[ART HUB] Уже загружается...")
		return
	end
	g.__ARTHUB_LOADING = true
end

task.spawn(function()
	local function finishLoading()
		if getgenv then
			pcall(function() getgenv().__ARTHUB_LOADING = nil end)
		end
	end

	local okMain, errMain = pcall(function()
		local Players = game:GetService("Players")
		local TweenService = game:GetService("TweenService")
		local UserInputService = game:GetService("UserInputService")
		local ContextActionService = game:GetService("ContextActionService")
		local RunService = game:GetService("RunService")
		local HttpService = game:GetService("HttpService")
		local TeleportService = game:GetService("TeleportService")
		local GuiService = game:GetService("GuiService")
		local CoreGui = game:GetService("CoreGui")

		local function safeService(svc, fallback)
			local ok, res = pcall(function()
				return (cloneref and cloneref(svc)) or svc
			end)
			return (ok and res) or fallback
		end

		CoreGui = safeService(CoreGui, CoreGui)

		local VirtualUser = nil
		pcall(function()
			VirtualUser = safeService(game:GetService("VirtualUser"), nil)
		end)

		if not game:IsLoaded() then
			pcall(function() game.Loaded:Wait() end)
		end

		local player = Players.LocalPlayer
		if not player then
			Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
			player = Players.LocalPlayer
		end

		local playerGui = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 20)
		if not playerGui then
			error("PlayerGui не найден")
		end

		local function getSafeGuiParent()
			if type(gethui) == "function" then
				local ok, hui = pcall(gethui)
				if ok and typeof(hui) == "Instance" then
					return hui
				end
			end
			local okCore = pcall(function()
				local probe = Instance.new("Folder")
				probe.Name = "__ARTHUB_PROBE"
				probe.Parent = CoreGui
				probe:Destroy()
			end)
			if okCore then
				return CoreGui
			end
			return playerGui
		end

		local guiParent = getSafeGuiParent()
		local oldNames = {"ART HUB", "ArtHUB", "ARTHUB_TopbarGui", "ARTHUB_ShieldESP"}
		local cleanupRoots = {playerGui, guiParent}
		if CoreGui ~= guiParent then
			cleanupRoots[#cleanupRoots + 1] = CoreGui
		end

		for _, root in ipairs(cleanupRoots) do
			pcall(function()
				for _, name in ipairs(oldNames) do
					local oldGui = root:FindFirstChild(name)
					if oldGui then oldGui:Destroy() end
				end
			end)
		end

		local function create(class, props, parent)
			local obj = Instance.new(class)
			for k, v in pairs(props or {}) do obj[k] = v end
			obj.Parent = parent
			return obj
		end

		local cornerObjects = {}
		local function round(obj, radius, locked)
			local r = radius or 12
			local c = create("UICorner", {CornerRadius = UDim.new(0, r)}, obj)
			cornerObjects[#cornerObjects + 1] = {corner = c, base = r, locked = locked == true}
			return c
		end

		local function stroke(obj, color, transparency, thickness)
			return create("UIStroke", {
				Color = color,
				Transparency = transparency or 0.72,
				Thickness = thickness or 1,
				ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			}, obj)
		end

		local function tween(obj, duration, props, style, dir)
			if not obj or not obj.Parent then return end
			local t = TweenService:Create(
				obj,
				TweenInfo.new(duration or 0.22, style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out),
				props
			)
			t:Play()
			return t
		end

		local function polishButton(button, opts)
			opts = opts or {}
			local pressScale = opts.pressScale or 0.95
			local hoverAlpha = opts.hoverAlpha
			local sc = button:FindFirstChildOfClass("UIScale") or create("UIScale", {Scale = 1}, button)
			local hovered, pressed = false, false

			local function applyVisual()
				local targetScale = pressed and pressScale or (hovered and (opts.hoverScale or 1.015) or 1)
				tween(sc, pressed and 0.08 or 0.18, {Scale = targetScale}, Enum.EasingStyle.Quint)
				if hoverAlpha then
					local baseT = button:GetAttribute("BaseTransparency")
					if type(baseT) ~= "number" then baseT = button.BackgroundTransparency end
					local targetT = pressed and math.clamp(baseT - 0.12, 0, 1) or (hovered and math.clamp(baseT - hoverAlpha, 0, 1) or baseT)
					tween(button, 0.14, {BackgroundTransparency = targetT}, Enum.EasingStyle.Sine)
				end
			end

			button.MouseEnter:Connect(function() hovered = true; applyVisual() end)
			button.MouseLeave:Connect(function() hovered = false; pressed = false; applyVisual() end)
			button.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					pressed = true; applyVisual()
				end
			end)
			button.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
					pressed = false; applyVisual()
				end
			end)
		end

		-- === ФАЙЛОВАЯ СИСТЕМА ===
		local CONFIG_FOLDER = "ART HUB"
		local CONFIG_FILE = CONFIG_FOLDER .. "/configs.json"
		local hasFS = type(writefile) == "function" and type(readfile) == "function" and type(isfile) == "function"

		local function safeIsFile(path)
			if not hasFS then return false end
			local ok, res = pcall(isfile, path)
			return ok and res == true
		end

		local translations = {
			English = {
				player="PLAYER", visuals="VISUALS", esp="ESP", server="SERVER", settings="SETTINGS",
				movement="MOVEMENT", abilities="ABILITIES",
				speed="WalkSpeed", jump="JumpPower", flyspeed="Fly Speed",
				fly="Fly", noclip="NoClip",
				infJump="Infinity Jump", infJumpMode="Jump mode",
				modeTap="Tap", modeHold="Hold",
				antiAfk="Anti-AFK",
				camera="CAMERA", fov="Field of View", freeCam="Free Cam",
				freeCamSpeed="Free Cam Speed",
				spectate="Players & Actions", stopSpectate="Return to self",
				stopFling="Stop fling", searchPlayer="Search player...",
				playerList="Players on server", noPlayers="No other players",
				selectedPlayer="Selected: %s", noSelection="Select a player from the list",
				actionSpectate="Spectate", actionTeleport="Teleport", actionFling="Fling",
				spectating="Spectating: %s",
				notifTeleported="Teleported to %s",
				notifFlingStart="Flinging %s...",
				notifFlingDone="Fling finished for %s",
				notifFlingFail="Target unavailable for fling",
				notifLauncherLocked="Button locked (hold again to unlock)",
				notifLauncherUnlocked="Button movable (hold to lock)",
				notifWindowPinned="Window position pinned",
				notifWindowUnpinned="Window position movable",
				serverSection="SERVER ACTIONS",
				rejoin="REJOIN SERVER", serverHop="SERVER HOP",
				notifRejoining="Rejoining server...",
				notifServerHop="Searching for another server...",
				notifServerHopFail="Could not hop server in this environment",
				appearance="APPEARANCE", theme="Theme", language="Language",
				cornerRadius="Corner radius", menuScale="Menu scale (%)",
				on="ON", off="OFF", reset="RESET", interface="INTERFACE",
				espEnabled="Enable ESP", espPlayers="Players", espNPCs="NPCs",
				espShield="Shield & timer badge",
				espFill="Fill opacity", espOutline="Outline opacity",
				espPalette="Color palette", espRainbow="Rainbow chams",
				espDescription="Highlight players, NPCs, and active shields.",
				shieldTag="SHIELD", shieldTimerTag="SHIELD %.1fs",
				configs="CONFIGS", configName="Config name",
				createConfig="CREATE CONFIG", manualSave="SAVE CONFIG",
				manualLoad="LOAD CONFIG", saveConfig="AUTOSAVE",
				loadConfig="AUTOLOAD", deleteConfig="DELETE CONFIG",
				notifLoadingConfig="Loading config: %s",
				notifConfigLoaded="Config loaded: %s",
				notifConfigSaved="Config saved: %s",
				notifConfigCreated="Config created: %s",
				notifConfigDeleted="Config deleted: %s",
			},
			Russian = {
				player="ИГРОК", visuals="ВИЗУАЛЫ", esp="ESP", server="СЕРВЕР", settings="НАСТРОЙКИ",
				movement="ПЕРЕДВИЖЕНИЕ", abilities="ВОЗМОЖНОСТИ",
				speed="Скорость ходьбы", jump="Сила прыжка",
				flyspeed="Скорость полёта", fly="Полёт", noclip="Ноуклип",
				infJump="Бесконечный прыжок", infJumpMode="Режим прыжка",
				modeTap="Нажатие", modeHold="Удержание",
				antiAfk="Анти-АФК",
				camera="КАМЕРА", fov="Угол обзора (FOV)", freeCam="Свободная камера",
				freeCamSpeed="Скорость Free Cam",
				spectate="Игроки и действия", stopSpectate="Вернуться к себе",
				stopFling="Остановить флинг", searchPlayer="Поиск игрока...",
				playerList="Игроки на сервере", noPlayers="Других игроков нет",
				selectedPlayer="Выбран: %s", noSelection="Нажмите на игрока в списке",
				actionSpectate="Следить", actionTeleport="Телепорт", actionFling="Флинг",
				spectating="Наблюдаем за: %s",
				notifTeleported="Телепорт к %s",
				notifFlingStart="Флингуем %s...",
				notifFlingDone="Флинг завершён: %s",
				notifFlingFail="Цель недоступна для флинга",
				notifLauncherLocked="Кнопка закреплена (зажмите снова для разблокировки)",
				notifLauncherUnlocked="Кнопка подвижна (зажмите для закрепления)",
				notifWindowPinned="Положение меню зафиксировано",
				notifWindowUnpinned="Меню можно двигать",
				serverSection="ДЕЙСТВИЯ СЕРВЕРА",
				rejoin="ПЕРЕЗАЙТИ (REJOIN)", serverHop="СМЕНИТЬ СЕРВЕР",
				notifRejoining="Перезаходим на сервер...",
				notifServerHop="Ищем другой сервер...",
				notifServerHopFail="Не удалось сменить сервер в этом плейсе",
				appearance="ОФОРМЛЕНИЕ", theme="Тема", language="Язык",
				cornerRadius="Закругление углов", menuScale="Размер меню (%)",
				on="ВКЛ", off="ВЫКЛ", reset="СБРОС", interface="ИНТЕРФЕЙС",
				espEnabled="Включить ESP", espPlayers="Игроки", espNPCs="NPC",
				espShield="Щит и таймер",
				espFill="Непрозрачность заливки", espOutline="Непрозрачность контура",
				espPalette="Палитра цвета", espRainbow="Радужные чамсы",
				espDescription="Подсветка игроков, NPC и активных щитов.",
				shieldTag="ЩИТ", shieldTimerTag="ЩИТ %.1fс",
				configs="КОНФИГИ", configName="Название конфига",
				createConfig="СОЗДАТЬ КОНФИГ", manualSave="СОХРАНИТЬ КОНФИГ",
				manualLoad="ЗАГРУЗИТЬ КОНФИГ", saveConfig="АВТОСОХРАНЕНИЕ",
				loadConfig="АВТОЗАГРУЗКА", deleteConfig="УДАЛИТЬ КОНФИГ",
				notifLoadingConfig="Загрузка конфига: %s",
				notifConfigLoaded="Конфиг загружен: %s",
				notifConfigSaved="Конфиг сохранён: %s",
				notifConfigCreated="Конфиг создан: %s",
				notifConfigDeleted="Конфиг удалён: %s",
			}
		}

		local state = {
			language="Russian", theme="Electric", cornerRadius=12,
			menuScale=UserInputService.TouchEnabled and 82 or 100,
			windowPinned=false,
			speed=16, jump=50, flySpeed=80, flying=false, noclip=false,
			infJump=false, infJumpMode="Tap", antiAfk=false,
			fov=70, freeCam=false, freeCamSpeed=55,
			espEnabled=false, espPlayers=true, espNPCs=true, espShield=true,
			espFillTransparency=0.45, espOutlineTransparency=0,
			espHue=0.56, espSat=0.85, espVal=1,
			espColor=Color3.fromHSV(0.56, 0.85, 1),
			espOutlineColor=Color3.fromRGB(255,255,255)
		}

		local function tr(key, ...)
			local text = (translations[state.language] and translations[state.language][key]) or key
			if select("#", ...) > 0 then return string.format(text, ...) end
			return text
		end

		local themes = {
			Electric={"111318","171A22","212632","4CC9F0","6C8EFF"},
			SunsetWave={"161217","201922","2C2230","FF6B6B","FF9E7D"},
			MintPulse={"101718","152124","1D2E32","2EC4B6","52E5B7"},
			BerryGlow={"15111A","1F1827","2B2136","D972FF","8A8CFF"},
			AmberRush={"171411","221C17","302720","F4A261","E9C46A"},
			CobaltSky={"10141C","161D29","202A3B","4EA8DE","72EFDD"},
			CrimsonPop={"171114","23171D","322029","EF476F","FF758F"},
			LimeNeon={"111713","17221B","213127","70E000","9EF01A"},
			RoyalIris={"13111C","1C1929","27233A","9D4EDD","C77DFF"},
			Christmas={"111714","17221D","242329","E63946","F1FAEE"}
		}

		local function getColors()
			local c = themes[state.theme] or themes.Electric
			return {
				bg=Color3.fromHex(c[1]), panel=Color3.fromHex(c[2]), card=Color3.fromHex(c[3]),
				accent=Color3.fromHex(c[4]), accent2=Color3.fromHex(c[5]),
				text=Color3.fromRGB(242,245,250), muted=Color3.fromRGB(154,163,182), border=Color3.fromRGB(58,66,84)
			}
		end

		local colors = getColors()
		local themeBindings = {}
		local function registerTheme(obj, fn)
			themeBindings[#themeBindings + 1] = {obj = obj, fn = fn}
			pcall(fn, colors)
		end

		local gui = create("ScreenGui", {
			Name="ART HUB", ResetOnSpawn=false, IgnoreGuiInset=true,
			ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=80
		}, guiParent)
		local uiScale = create("UIScale", {Scale=state.menuScale / 100}, gui)

		-- === УВЕДОМЛЕНИЯ ===
		local notifHolder = create("Frame", {
			Name="Notifications", AnchorPoint=Vector2.new(1, 0),
			Position=UDim2.new(1, -18, 0, 68), Size=UDim2.new(0, 320, 0, 260),
			BackgroundTransparency=1, ClipsDescendants=false, ZIndex=120
		}, gui)
		create("UIListLayout", {
			Padding=UDim.new(0, 8), VerticalAlignment=Enum.VerticalAlignment.Top,
			HorizontalAlignment=Enum.HorizontalAlignment.Right, SortOrder=Enum.SortOrder.LayoutOrder
		}, notifHolder)

		local notifOrder = 0
		local function notify(title, duration)
			duration = duration or 2.2
			notifOrder += 1
			local wrapper = create("Frame", {Size=UDim2.new(1, 0, 0, 44), BackgroundTransparency=1, LayoutOrder=notifOrder, ZIndex=120}, notifHolder)
			local card = create("Frame", {
				AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 36, 0, 0), Size=UDim2.new(1, 0, 1, 0),
				BackgroundColor3=colors.panel, BackgroundTransparency=1, BorderSizePixel=0, ClipsDescendants=true, ZIndex=121
			}, wrapper)
			round(card, 10)
			local cardStroke = stroke(card, colors.border, 1, 1)
			local accentLine = create("Frame", {Size=UDim2.new(0, 3, 1, 0), BackgroundColor3=colors.accent, BorderSizePixel=0, ZIndex=122}, card)
			local label = create("TextLabel", {
				Position=UDim2.fromOffset(14, 0), Size=UDim2.new(1, -24, 1, 0), BackgroundTransparency=1,
				Text=tostring(title), TextColor3=colors.text, TextTransparency=1, Font=Enum.Font.GothamMedium,
				TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd, ZIndex=122
			}, card)
			local progressBg = create("Frame", {
				AnchorPoint=Vector2.new(0, 1), Position=UDim2.new(0, 0, 1, 0), Size=UDim2.new(1, 0, 0, 2),
				BackgroundColor3=colors.card, BackgroundTransparency=0.5, BorderSizePixel=0, ZIndex=122
			}, card)
			local progressFill = create("Frame", {Size=UDim2.new(1, 0, 1, 0), BackgroundColor3=colors.accent, BorderSizePixel=0, ZIndex=123}, progressBg)

			registerTheme(card, function(c)
				tween(card, 0.18, {BackgroundColor3 = c.panel})
				tween(cardStroke, 0.18, {Color = c.border})
				accentLine.BackgroundColor3 = c.accent
				progressBg.BackgroundColor3 = c.card
				progressFill.BackgroundColor3 = c.accent
			end)
			tween(card, 0.22, {Position=UDim2.new(1, 0, 0, 0), BackgroundTransparency=0.04}, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
			tween(cardStroke, 0.22, {Transparency=0.45})
			tween(label, 0.18, {TextTransparency=0})
			tween(progressFill, duration, {Size=UDim2.new(0, 0, 1, 0)}, Enum.EasingStyle.Linear)

			task.delay(duration, function()
				if not wrapper or not wrapper.Parent then return end
				tween(card, 0.16, {Position=UDim2.new(1, 32, 0, 0), BackgroundTransparency=1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
				tween(cardStroke, 0.14, {Transparency=1})
				local out = tween(label, 0.12, {TextTransparency=1})
				if out then out.Completed:Connect(function() if wrapper.Parent then wrapper:Destroy() end end) end
			end)
		end

		-- === ГЛАВНОЕ ОКНО ===
		local main = create("Frame", {
			Name="Main", AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.new(0.5, 0, 0.5, 0),
			Size=UDim2.fromOffset(820, 530), BackgroundColor3=colors.bg, BorderSizePixel=0, ClipsDescendants=false, ZIndex=10
		}, gui)
		round(main, 16)
		local mainScale = create("UIScale", {Scale=1}, main)
		local mainStroke = stroke(main, colors.border, 0.45, 1.2)
		registerTheme(main, function(c) tween(main, 0.2, {BackgroundColor3 = c.bg}); tween(mainStroke, 0.2, {Color = c.border}) end)

		local header = create("Frame", {Name="Header", Size=UDim2.new(1, 0, 0, 60), BackgroundColor3=colors.panel, BorderSizePixel=0, Active=true, ZIndex=25}, main)
		round(header, 16)
		create("Frame", {AnchorPoint=Vector2.new(0, 1), Position=UDim2.new(0, 0, 1, 0), Size=UDim2.new(1, 0, 0, 1), BackgroundColor3=colors.border, BackgroundTransparency=0.65, BorderSizePixel=0, ZIndex=26}, header)
		registerTheme(header, function(c) tween(header, 0.2, {BackgroundColor3 = c.panel}) end)

		create("TextLabel", {Position=UDim2.fromOffset(22, 0), Size=UDim2.new(0, 220, 1, 0), BackgroundTransparency=1, Text="ART HUB", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=21, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=27}, header)

		local minimize = create("TextButton", {
			AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, -16, 0.5, 0), Size=UDim2.fromOffset(36, 36),
			BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="—", TextColor3=colors.text,
			Font=Enum.Font.GothamBold, TextSize=18, AutoButtonColor=false, ZIndex=35
		}, header)
		minimize:SetAttribute("BaseTransparency", 0.1); round(minimize, 10); stroke(minimize, colors.border, 0.55, 1)
		registerTheme(minimize, function(c) tween(minimize, 0.18, {BackgroundColor3 = c.card}) end)

		local pinButton = create("TextButton", {
			AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, -60, 0.5, 0), Size=UDim2.fromOffset(36, 36),
			BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="📌", TextColor3=colors.text,
			Font=Enum.Font.GothamBold, TextSize=15, AutoButtonColor=false, ZIndex=35
		}, header)
		pinButton:SetAttribute("BaseTransparency", 0.1); round(pinButton, 10)
		local pinStroke = stroke(pinButton, colors.border, 0.55, 1)
		polishButton(pinButton, {pressScale=0.88, hoverAlpha=0.1})

		local function refreshPinVisual()
			local pinned = state.windowPinned == true
			tween(pinButton, 0.16, {BackgroundColor3 = pinned and colors.accent or colors.card})
			tween(pinStroke, 0.16, {Color = pinned and colors.text or colors.border, Transparency = pinned and 0.2 or 0.55})
		end
		registerTheme(pinButton, refreshPinVisual)

		local body = create("Frame", {Name="Body", Position=UDim2.fromOffset(14, 74), Size=UDim2.new(1, -28, 1, -88), BackgroundTransparency=1, ClipsDescendants=false, ZIndex=15}, main)

		local sidebar = create("Frame", {Name="Sidebar", Size=UDim2.new(0, 184, 1, 0), BackgroundColor3=colors.panel, BackgroundTransparency=0.12, BorderSizePixel=0, ClipsDescendants=false, ZIndex=30}, body)
		round(sidebar, 14)
		local sideStroke = stroke(sidebar, colors.border, 0.65, 1)
		registerTheme(sidebar, function(c) tween(sidebar, 0.2, {BackgroundColor3 = c.panel}); tween(sideStroke, 0.2, {Color = c.border}) end)
		create("UIListLayout", {Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, sidebar)
		create("UIPadding", {PaddingTop=UDim.new(0, 12), PaddingLeft=UDim.new(0, 10), PaddingRight=UDim.new(0, 10)}, sidebar)

		local content = create("Frame", {Name="Content", Position=UDim2.new(0, 196, 0, 0), Size=UDim2.new(1, -196, 1, 0), BackgroundTransparency=1, ZIndex=18}, body)

		local pages, navButtons, navLabels, navIndicators = {}, {}, {}, {}
		local function makePage(name)
			local page = create("ScrollingFrame", {
				Name=name, Size=UDim2.fromScale(1, 1), BackgroundTransparency=1, BorderSizePixel=0,
				ScrollBarThickness=3, ScrollBarImageColor3=colors.accent,
				AutomaticCanvasSize=Enum.AutomaticSize.Y, CanvasSize=UDim2.new(), Visible=false, ZIndex=20
			}, content)
			registerTheme(page, function(c) page.ScrollBarImageColor3 = c.accent end)
			create("UIPadding", {PaddingRight=UDim.new(0, 6), PaddingBottom=UDim.new(0, 12)}, page)
			create("UIListLayout", {Padding=UDim.new(0, 10), SortOrder=Enum.SortOrder.LayoutOrder}, page)
			pages[name] = page
			return page
		end

		local playerPage = makePage("Player")
		local visualsPage = makePage("Visuals")
		local espPage = makePage("ESP")
		local serverPage = makePage("Server")
		local settingsPage = makePage("Settings")

		local currentPage = "Player"
		local function refreshNavColors()
			for pageName, button in pairs(navButtons) do
				local selected = pageName == currentPage
				tween(button, 0.2, {BackgroundColor3 = selected and colors.accent or colors.card, BackgroundTransparency = selected and 0.14 or 0.52})
				tween(navLabels[pageName], 0.18, {TextColor3 = selected and colors.text or colors.muted})
				local bar = navIndicators[pageName]
				if bar then
					bar.BackgroundColor3 = colors.text
					tween(bar, 0.22, {Size = selected and UDim2.new(0, 3, 0, 22) or UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint)
				end
			end
		end

		local function switchPage(name)
			if not pages[name] or (currentPage == name and pages[name].Visible) then return end
			currentPage = name
			for pageName, page in pairs(pages) do
				if pageName == name then
					page.Visible = true
					page.Position = UDim2.fromOffset(0, 6)
					tween(page, 0.18, {Position = UDim2.fromOffset(0, 0)}, Enum.EasingStyle.Quint)
				else
					page.Visible = false
				end
			end
			refreshNavColors()
		end

		local function makeNav(name, key, order)
			local button = create("TextButton", {Name=name, Size=UDim2.new(1, 0, 0, 42), BackgroundColor3=colors.card, BackgroundTransparency=0.52, Text="", AutoButtonColor=false, LayoutOrder=order, ZIndex=32}, sidebar)
			round(button, 10); polishButton(button, {pressScale=0.96, hoverScale=1.01})
			local bar = create("Frame", {AnchorPoint=Vector2.new(0, 0.5), Position=UDim2.new(0, 5, 0.5, 0), Size=UDim2.new(0, 0, 0, 0), BackgroundColor3=colors.text, BorderSizePixel=0, ZIndex=33}, button)
			round(bar, 3); navIndicators[name] = bar
			local label = create("TextLabel", {Position=UDim2.fromOffset(16, 0), Size=UDim2.new(1, -24, 1, 0), BackgroundTransparency=1, Text=tr(key), TextColor3=colors.muted, Font=Enum.Font.GothamBold, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left, ZIndex=33}, button)
			navButtons[name], navLabels[name] = button, label
			button.MouseButton1Click:Connect(function() switchPage(name) end)
			button.MouseEnter:Connect(function() if currentPage ~= name then tween(button, 0.14, {BackgroundTransparency=0.3}) end end)
			button.MouseLeave:Connect(function() if currentPage ~= name then tween(button, 0.14, {BackgroundTransparency=0.52}) end end)
		end

		makeNav("Player", "player", 1); makeNav("Visuals", "visuals", 2); makeNav("ESP", "esp", 3); makeNav("Server", "server", 4); makeNav("Settings", "settings", 5)

		local textObjects = {}
		local function keyedLabel(parent, key, height, bold)
			local label = create("TextLabel", {
				Size=UDim2.new(1, 0, 0, height or 22), BackgroundTransparency=1, Text=tr(key), TextColor3=colors.text,
				Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium, TextSize=bold and 11 or 13,
				TextXAlignment=Enum.TextXAlignment.Left, TextWrapped=true
			}, parent)
			textObjects[#textObjects + 1] = {object=label, key=key}
			return label
		end

		local function section(parent, key)
			local box = create("Frame", {Size=UDim2.new(1, 0, 0, 48), AutomaticSize=Enum.AutomaticSize.Y, BackgroundColor3=colors.panel, BorderSizePixel=0}, parent)
			round(box, 14)
			local s = stroke(box, colors.border, 0.65, 1)
			registerTheme(box, function(c) tween(box, 0.2, {BackgroundColor3 = c.panel}); tween(s, 0.2, {Color = c.border}) end)
			create("UIPadding", {PaddingTop=UDim.new(0, 12), PaddingBottom=UDim.new(0, 12), PaddingLeft=UDim.new(0, 14), PaddingRight=UDim.new(0, 14)}, box)
			create("UIListLayout", {Padding=UDim.new(0, 10), SortOrder=Enum.SortOrder.LayoutOrder}, box)
			keyedLabel(box, key, 20, true).TextColor3 = colors.muted
			return box
		end

		local triggerAutoSave = function() end
		local activeSlider
		UserInputService.InputChanged:Connect(function(input)
			if activeSlider and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
				activeSlider(input.Position.X)
			end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
				if activeSlider then activeSlider = nil; triggerAutoSave() end
			end
		end)

		local function makeSlider(parent, key, getValue, setValue, defaultValue, maxValue, minValue)
			minValue, maxValue = minValue or 0, maxValue or 500
			local span = math.max(maxValue - minValue, 1)
			local row = create("Frame", {Size=UDim2.new(1, 0, 0, 62), BackgroundTransparency=1}, parent)
			keyedLabel(row, key, 22, false)

			local valueBox = create("TextBox", {
				AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, 0, 0, 0), Size=UDim2.fromOffset(62, 22),
				BackgroundColor3=colors.card, BackgroundTransparency=0.15,
				Text=tostring(getValue()), TextColor3=colors.text, Font=Enum.Font.GothamBold,
				TextSize=12, TextXAlignment=Enum.TextXAlignment.Center, ClearTextOnFocus=true
			}, row)
			round(valueBox, 6); stroke(valueBox, colors.border, 0.55, 1)
			registerTheme(valueBox, function(c) valueBox.BackgroundColor3 = c.card end)

			local reset = create("TextButton", {
				AnchorPoint=Vector2.new(1, 0), Position=UDim2.new(1, -68, 0, 1), Size=UDim2.fromOffset(56, 20),
				BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr("reset"),
				TextColor3=colors.muted, Font=Enum.Font.GothamBold, TextSize=9, AutoButtonColor=false
			}, row)
			reset:SetAttribute("BaseTransparency", 0.1); round(reset, 6); polishButton(reset, {pressScale=0.9, hoverAlpha=0.12})
			registerTheme(reset, function(c) tween(reset, 0.18, {BackgroundColor3 = c.card}) end)
			textObjects[#textObjects + 1] = {object=reset, key="reset"}

			local track = create("Frame", {Position=UDim2.fromOffset(0, 38), Size=UDim2.new(1, 0, 0, 6), BackgroundColor3=colors.card, BorderSizePixel=0}, row)
			round(track, 8); registerTheme(track, function(c) track.BackgroundColor3 = c.card end)
			local fraction = math.clamp((getValue() - minValue) / span, 0, 1)
			local fill = create("Frame", {Size=UDim2.new(fraction, 0, 1, 0), BackgroundColor3=colors.accent, BorderSizePixel=0}, track)
			round(fill, 8); registerTheme(fill, function(c) fill.BackgroundColor3 = c.accent end)
			local knob = create("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.new(fraction, 0, 0.5, 0), Size=UDim2.fromOffset(16, 16), BackgroundColor3=Color3.new(1,1,1), ZIndex=3}, track)
			round(knob, 20)

			local function applyNumeric(n, animate)
				n = math.clamp(math.floor(n + 0.5), minValue, maxValue)
				setValue(n); valueBox.Text = tostring(n)
				local f = (n - minValue) / span
				if animate then
					tween(fill, 0.1, {Size=UDim2.new(f, 0, 1, 0)}); tween(knob, 0.1, {Position=UDim2.new(f, 0, 0.5, 0)})
				else
					fill.Size = UDim2.new(f, 0, 1, 0); knob.Position = UDim2.new(f, 0, 0.5, 0)
				end
			end
			local function updateFromX(x)
				local width = math.max(track.AbsoluteSize.X, 1)
				applyNumeric(minValue + math.clamp((x - track.AbsolutePosition.X) / width, 0, 1) * span, true)
			end
			track.InputBegan:Connect(function(input)
				if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
					activeSlider = updateFromX; tween(knob, 0.1, {Size=UDim2.fromOffset(19, 19)}); updateFromX(input.Position.X)
				end
			end)
			track.InputEnded:Connect(function(input)
				if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
					tween(knob, 0.15, {Size=UDim2.fromOffset(16, 16)})
				end
			end)
			valueBox.FocusLost:Connect(function()
				local parsed = tonumber(valueBox.Text)
				if parsed then applyNumeric(parsed, false); triggerAutoSave() else valueBox.Text = tostring(getValue()) end
			end)
			reset.MouseButton1Click:Connect(function() applyNumeric(defaultValue, true); triggerAutoSave() end)
			return {Set=function(n)
				n = math.clamp(math.floor(n + 0.5), minValue, maxValue)
				valueBox.Text = tostring(n); local f = (n - minValue) / span
				fill.Size = UDim2.new(f, 0, 1, 0); knob.Position = UDim2.new(f, 0, 0.5, 0)
			end}
		end

		local function makeToggle(parent, key, callback, initial)
			local row = create("Frame", {Size=UDim2.new(1, 0, 0, 40), BackgroundTransparency=1}, parent)
			keyedLabel(row, key, 40, false)
			local enabled = initial == true
			local button = create("TextButton", {
				AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, 0, 0.5, 0), Size=UDim2.fromOffset(74, 28),
				BackgroundColor3=enabled and colors.accent or colors.card, Text=enabled and tr("on") or tr("off"),
				TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=10, AutoButtonColor=false
			}, row)
			round(button, 8); polishButton(button, {pressScale=0.9})
			local function refresh()
				tween(button, 0.18, {BackgroundColor3 = enabled and colors.accent or colors.card})
				button.Text = enabled and tr("on") or tr("off")
			end
			registerTheme(button, refresh)
			button.MouseButton1Click:Connect(function()
				local wanted = not enabled
				local ok, err = pcall(callback, wanted)
				if ok then enabled = wanted; refresh() else warn("[ART HUB] " .. tostring(err)) end
			end)
			return {Set=function(value) enabled = value == true; refresh() end}
		end

		-- === КОНФИГИ ===
		local configSchema, configBindings = {}, {}
		local function bindState(key, defaultValue, opts)
			opts = opts or {}
			if state[key] == nil then state[key] = defaultValue end
			configSchema[key] = {
				get=function() return opts.get and opts.get() or state[key] end,
				set=function(raw)
					local val = raw
					if type(defaultValue)=="number" and type(val)=="number" and opts.clampMin and opts.clampMax then
						val = math.clamp(val, opts.clampMin, opts.clampMax)
					elseif type(defaultValue)=="boolean" and type(val)~="boolean" then val = defaultValue
					elseif type(defaultValue)=="string" and type(val)~="string" then val = defaultValue end
					if opts.validate and not opts.validate(val) then return false end
					state[key] = val
					if opts.apply then pcall(opts.apply, val) end
					if configBindings[key] and configBindings[key].setUI then pcall(configBindings[key].setUI, val) end
					return true
				end
			}
		end
		local function bindToggle(parent, key, opts)
			opts = opts or {}
			bindState(key, opts.default == true, {validate=function(v) return type(v)=="boolean" end, apply=opts.onChange})
			local ctrl = makeToggle(parent, key, function(enabled)
				state[key] = enabled; if opts.onChange then opts.onChange(enabled) end
				if opts.autoSave ~= false then triggerAutoSave() end
			end, state[key])
			configBindings[key] = {setUI=function(v) ctrl.Set(v == true) end}
			return ctrl
		end
		local function bindSlider(parent, key, opts)
			opts = opts or {}
			local minV, maxV, def = opts.min or 0, opts.max or 500, opts.default or 0
			bindState(key, def, {clampMin=minV, clampMax=maxV, apply=opts.onChange})
			local ctrl = makeSlider(parent, key, function() return state[key] end, function(v)
				state[key] = math.clamp(v, minV, maxV); if opts.onChange then opts.onChange(state[key]) end
			end, def, maxV, minV)
			configBindings[key] = {setUI=function(v) ctrl.Set(math.clamp(v, minV, maxV)) end}
			return ctrl
		end

		-- === PLAYER ===
		local movement = section(playerPage, "movement")
		local function getHumanoid() local c = player.Character; return c and c:FindFirstChildOfClass("Humanoid") end
		local function getRoot() local c = player.Character; return c and c:FindFirstChild("HumanoidRootPart") end

		bindSlider(movement, "speed", {default=16, min=0, max=500, onChange=function(v) local h = getHumanoid(); if h and not state.flying then h.WalkSpeed = v end end})
		bindSlider(movement, "jump", {default=50, min=0, max=500, onChange=function(v) local h = getHumanoid(); if h and not state.flying then h.UseJumpPower = true; h.JumpPower = v end end})
		bindSlider(movement, "flyspeed", {default=80, min=0, max=500})

		local abilities = section(playerPage, "abilities")
		local flightConnection, flightObjects = nil, {}
		local oldAutoRotate, oldAnimateDisabled, flightCharacter

		local function stopFlight()
			state.flying = false
			if flightConnection then flightConnection:Disconnect(); flightConnection = nil end
			for _, obj in ipairs(flightObjects) do if obj.Parent then obj:Destroy() end end
			table.clear(flightObjects)
			local char = flightCharacter or player.Character
			local h = char and char:FindFirstChildOfClass("Humanoid")
			if h then
				h.AutoRotate = oldAutoRotate == nil and true or oldAutoRotate
				h.PlatformStand = false
				local animate = char:FindFirstChild("Animate")
				if animate and oldAnimateDisabled ~= nil then animate.Disabled = oldAnimateDisabled end
				if h.Health > 0 then
					h:ChangeState(Enum.HumanoidStateType.GettingUp)
					h.WalkSpeed = state.speed; h.UseJumpPower = true; h.JumpPower = state.jump
				end
			end
			oldAutoRotate, oldAnimateDisabled, flightCharacter = nil, nil, nil
		end

		local function startFlight()
			local char, h, root = player.Character, getHumanoid(), getRoot()
			if not char or not h or not root or h.Health <= 0 then return false end
			stopFlight(); state.flying = true; flightCharacter = char; oldAutoRotate = h.AutoRotate; h.AutoRotate = false
			local animate = char:FindFirstChild("Animate")
			if animate then oldAnimateDisabled = animate.Disabled; animate.Disabled = true end
			local att = create("Attachment", {}, root)
			local vel = create("LinearVelocity", {Attachment0=att, RelativeTo=Enum.ActuatorRelativeTo.World, VectorVelocity=Vector3.zero, MaxForce=1e8}, root)
			local ori = create("AlignOrientation", {Attachment0=att, Mode=Enum.OrientationAlignmentMode.OneAttachment, Responsiveness=38, MaxTorque=1e8, RigidityEnabled=false}, root)
			flightObjects = {att, vel, ori}
			local currentVel = Vector3.zero
			flightConnection = RunService.Heartbeat:Connect(function(dt)
				if not state.flying or not root.Parent or not h.Parent or h.Health <= 0 or player.Character ~= char then stopFlight(); return end
				local cam = workspace.CurrentCamera; if not cam then return end
				h:ChangeState(Enum.HumanoidStateType.Physics)
				local cf = cam.CFrame; local look, right = cf.LookVector, cf.RightVector; local move = h.MoveDirection
				local flatF = Vector3.new(look.X, 0, look.Z); local flatR = Vector3.new(right.X, 0, right.Z)
				flatF = flatF.Magnitude > 0.001 and flatF.Unit or Vector3.new(0, 0, -1)
				flatR = flatR.Magnitude > 0.001 and flatR.Unit or Vector3.new(1, 0, 0)
				local dir = look * move:Dot(flatF) + right * move:Dot(flatR)
				if dir.Magnitude > 1 then dir = dir.Unit end
				currentVel = currentVel:Lerp(dir * state.flySpeed, 1 - math.exp(-22 * math.max(dt, 0)))
				vel.VectorVelocity = currentVel; ori.CFrame = CFrame.lookAt(Vector3.zero, look, cf.UpVector)
			end)
			return true
		end

		local flyToggle = makeToggle(abilities, "fly", function(enabled) if enabled then if not startFlight() then error("Character is not ready") end else stopFlight() end end)

		local noclipConnection, oldCollision = nil, {}
		local function stopNoClip()
			if noclipConnection then noclipConnection:Disconnect(); noclipConnection = nil end
			for part, orig in pairs(oldCollision) do if part.Parent then part.CanCollide = orig end end
			table.clear(oldCollision)
		end
		local function startNoClip()
			stopNoClip()
			noclipConnection = RunService.Stepped:Connect(function()
				if not state.noclip then return end
				local char = player.Character; if not char then return end
				for _, part in ipairs(char:GetDescendants()) do
					if part:IsA("BasePart") then
						if oldCollision[part] == nil then oldCollision[part] = part.CanCollide end
						part.CanCollide = false
					end
				end
			end)
		end
		bindToggle(abilities, "noclip", {default=false, onChange=function(enabled)
			if enabled then startNoClip() else stopNoClip() end
		end})

		local infJumpConn, infJumpHoldConn, lastJumpTime, jumpHeld = nil, nil, 0, false
		local function stopInfJump()
			if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
			if infJumpHoldConn then infJumpHoldConn:Disconnect(); infJumpHoldConn = nil end
			jumpHeld = false
		end
		local function performJump() local h = getHumanoid(); if h and h.Health > 0 then h:ChangeState(Enum.HumanoidStateType.Jumping) end end
		local function startInfJump()
			stopInfJump()
			infJumpConn = UserInputService.JumpRequest:Connect(function()
				if not state.infJump then return end
				local now = os.clock(); if now - lastJumpTime < 0.12 then return end
				lastJumpTime = now; jumpHeld = true; performJump()
			end)
			infJumpHoldConn = RunService.Heartbeat:Connect(function()
				if not state.infJump or state.infJumpMode ~= "Hold" then return end
				local h = getHumanoid()
				if (h and h.Jump) or UserInputService:IsKeyDown(Enum.KeyCode.Space) or jumpHeld then
					local now = os.clock(); if now - lastJumpTime >= 0.15 then lastJumpTime = now; performJump() end
				end
			end)
		end
		UserInputService.InputEnded:Connect(function(input)
			if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.Touch then jumpHeld = false end
		end)
		bindToggle(abilities, "infJump", {default=false, onChange=function(e) if e then startInfJump() else stopInfJump() end end})

		local modeRow = create("Frame", {Size=UDim2.new(1, 0, 0, 36), BackgroundTransparency=1}, abilities)
		keyedLabel(modeRow, "infJumpMode", 36, false)
		local modeBtn = create("TextButton", {AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, 0, 0.5, 0), Size=UDim2.fromOffset(104, 28), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=10, AutoButtonColor=false}, modeRow)
		modeBtn:SetAttribute("BaseTransparency", 0.1); round(modeBtn, 8); polishButton(modeBtn, {pressScale=0.92, hoverAlpha=0.1})
		registerTheme(modeBtn, function(c) tween(modeBtn, 0.18, {BackgroundColor3 = c.card}) end)
		local function refreshJumpModeText() modeBtn.Text = state.infJumpMode == "Hold" and tr("modeHold") or tr("modeTap") end
		refreshJumpModeText()
		bindState("infJumpMode", "Tap", {validate=function(v) return v=="Tap" or v=="Hold" end, apply=refreshJumpModeText})
		modeBtn.MouseButton1Click:Connect(function() state.infJumpMode = state.infJumpMode == "Tap" and "Hold" or "Tap"; refreshJumpModeText(); triggerAutoSave() end)

		local antiAfkConn
		local function stopAntiAfk() if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end end
		local function startAntiAfk()
			stopAntiAfk()
			antiAfkConn = player.Idled:Connect(function()
				if not state.antiAfk or not VirtualUser then return end
				pcall(function() VirtualUser:CaptureController(); VirtualUser:ClickButton2(Vector2.zero) end)
			end)
		end
		bindToggle(abilities, "antiAfk", {default=false, onChange=function(e) if e then startAntiAfk() else stopAntiAfk() end end})

		-- === VISUALS ===
		local cameraSection = section(visualsPage, "camera")
		local function applyFOV(v) local cam = workspace.CurrentCamera; if cam then cam.FieldOfView = math.clamp(v, 30, 120) end end
		bindSlider(cameraSection, "fov", {default=70, min=30, max=120, onChange=applyFOV})
		bindSlider(cameraSection, "freeCamSpeed", {default=55, min=10, max=250})

		local freeCamConn, freeCamTouchConn, freeCamToggle = nil, nil, nil
		local freeCamPos, freeCamYaw, freeCamPitch = nil, 0, 0
		local frozenRoot, oldRootAnchored = nil, nil
		local spectateActive, spectateTarget, selectedPlayer, stopSpectate, refreshSpectateList = false, nil, nil, nil, nil
		local avatarCache = {}
		local playerSearchQuery = ""

		local function unfreezeCharacter()
			if frozenRoot and frozenRoot.Parent and oldRootAnchored ~= nil then frozenRoot.Anchored = oldRootAnchored end
			frozenRoot, oldRootAnchored = nil, nil
		end
		local function freezeCharacter()
			unfreezeCharacter()
			local root = getRoot()
			if root then frozenRoot = root; oldRootAnchored = root.Anchored; root.AssemblyLinearVelocity = Vector3.zero; root.Anchored = true end
		end
		local function stopFreeCam()
			state.freeCam = false
			if freeCamConn then freeCamConn:Disconnect(); freeCamConn = nil end
			if freeCamTouchConn then freeCamTouchConn:Disconnect(); freeCamTouchConn = nil end
			freeCamPos = nil; unfreezeCharacter()
			local cam = workspace.CurrentCamera
			if cam then cam.CameraType = Enum.CameraType.Custom; local h = getHumanoid(); if h then cam.CameraSubject = h end; cam.FieldOfView = state.fov end
		end
		local function startFreeCam()
			local cam = workspace.CurrentCamera; if not cam then return false end
			if stopSpectate then stopSpectate() end
			stopFreeCam(); state.freeCam = true; freezeCharacter()
			local cf = cam.CFrame; freeCamPos = cf.Position; local look = cf.LookVector
			freeCamYaw = math.atan2(-look.X, -look.Z); freeCamPitch = math.asin(math.clamp(look.Y, -0.92, 0.92))
			cam.CameraType = Enum.CameraType.Scriptable

			freeCamTouchConn = UserInputService.TouchMoved:Connect(function(touch, gameProcessed)
				if not state.freeCam then return end
				local vp = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
				if gameProcessed or (touch.Position.X < vp.X * 0.42 and touch.Position.Y > vp.Y * 0.45) then return end
				local d = touch.Delta
				if d.Magnitude > 55 then return end
				freeCamYaw -= d.X * 0.0045
				freeCamPitch = math.clamp(freeCamPitch - d.Y * 0.0045, -1.25, 1.25)
			end)

			local lastMousePos, hasMouseBaseline = Vector2.zero, false
			pcall(function() lastMousePos = UserInputService:GetMouseLocation() end)
			freeCamConn = RunService.RenderStepped:Connect(function(dt)
				if not state.freeCam then stopFreeCam(); return end
				local camera = workspace.CurrentCamera; if not camera then return end
				camera.CameraType = Enum.CameraType.Scriptable; camera.FieldOfView = state.fov
				if not UserInputService.TouchEnabled or UserInputService.MouseEnabled then
					local delta = Vector2.zero
					pcall(function() delta = UserInputService:GetMouseDelta() end)
					local locked = UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter or UserInputService.MouseBehavior == Enum.MouseBehavior.LockCurrentPosition
					if locked or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2) then
						freeCamYaw -= delta.X * 0.004; freeCamPitch = math.clamp(freeCamPitch - delta.Y * 0.004, -1.25, 1.25); hasMouseBaseline = false
					else
						local mousePos = lastMousePos
						pcall(function() mousePos = UserInputService:GetMouseLocation() end)
						if hasMouseBaseline and UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1) then
							local d = mousePos - lastMousePos
							freeCamYaw -= d.X * 0.0045; freeCamPitch = math.clamp(freeCamPitch - d.Y * 0.0045, -1.25, 1.25)
						end
						lastMousePos = mousePos; hasMouseBaseline = true
					end
				end
				local rotCF = CFrame.fromEulerAnglesYXZ(freeCamPitch, freeCamYaw, 0)
				local camLook, camRight = rotCF.LookVector, rotCF.RightVector
				local h = getHumanoid(); local move = h and h.MoveDirection or Vector3.zero
				local flatLook = Vector3.new(camLook.X, 0, camLook.Z)
				flatLook = flatLook.Magnitude > 0.001 and flatLook.Unit or Vector3.new(0, 0, -1)
				local localMove = CFrame.lookAt(Vector3.zero, flatLook, Vector3.yAxis):VectorToObjectSpace(move)
				local forwardAmt, rightAmt = -localMove.Z, localMove.X
				if UserInputService:IsKeyDown(Enum.KeyCode.W) or UserInputService:IsKeyDown(Enum.KeyCode.Up) then forwardAmt = 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.S) or UserInputService:IsKeyDown(Enum.KeyCode.Down) then forwardAmt = -1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.D) or UserInputService:IsKeyDown(Enum.KeyCode.Right) then rightAmt = 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.A) or UserInputService:IsKeyDown(Enum.KeyCode.Left) then rightAmt = -1 end
				local vert = 0
				if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then vert += 1 end
				if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vert -= 1 end
				local dir = camLook * forwardAmt + camRight * rightAmt + Vector3.yAxis * vert
				if dir.Magnitude > 1 then dir = dir.Unit end
				freeCamPos += dir * state.freeCamSpeed * math.max(dt, 0)
				camera.CFrame = camera.CFrame:Lerp(CFrame.new(freeCamPos) * rotCF, 1 - math.exp(-18 * math.max(dt, 0)))
			end)
			return true
		end
		freeCamToggle = bindToggle(cameraSection, "freeCam", {default=false, autoSave=false, onChange=function(e) if e then if not startFreeCam() then error("Camera is not ready") end else stopFreeCam() end end})

		-- === ТАБЛИЦА ИГРОКОВ ===
		local spectateSection = section(visualsPage, "spectate")
		local spectateStatus = create("TextLabel", {Size=UDim2.new(1, 0, 0, 20), BackgroundTransparency=1, Text=tr("noSelection"), TextColor3=colors.accent, Font=Enum.Font.GothamBold, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left}, spectateSection)
		registerTheme(spectateStatus, function(c) spectateStatus.TextColor3 = c.accent end)

		local actionBar = create("Frame", {Size=UDim2.new(1, 0, 0, 36), BackgroundTransparency=1}, spectateSection)
		create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, actionBar)

		local function makeActionBtn(key, order)
			local btn = create("TextButton", {Size=UDim2.new(0.3333, -4, 1, 0), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr(key), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=order, AutoButtonColor=false}, actionBar)
			btn:SetAttribute("BaseTransparency", 0.1); round(btn, 8); polishButton(btn, {pressScale=0.95, hoverAlpha=0.1})
			registerTheme(btn, function(c) tween(btn, 0.18, {BackgroundColor3 = c.card}) end)
			textObjects[#textObjects + 1] = {object=btn, key=key}
			return btn
		end

		local btnSpectate = makeActionBtn("actionSpectate", 1)
		local btnTeleport = makeActionBtn("actionTeleport", 2)
		local btnFling = makeActionBtn("actionFling", 3)

		local utilityRow = create("Frame", {Size=UDim2.new(1, 0, 0, 34), BackgroundTransparency=1}, spectateSection)
		create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, utilityRow)

		local stopSpectateBtn = create("TextButton", {Size=UDim2.new(0.5, -3, 1, 0), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr("stopSpectate"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=1, AutoButtonColor=false}, utilityRow)
		stopSpectateBtn:SetAttribute("BaseTransparency", 0.1); round(stopSpectateBtn, 8); polishButton(stopSpectateBtn, {pressScale=0.96, hoverAlpha=0.1})
		registerTheme(stopSpectateBtn, function(c) tween(stopSpectateBtn, 0.18, {BackgroundColor3 = c.card}) end)
		textObjects[#textObjects + 1] = {object=stopSpectateBtn, key="stopSpectate"}

		local stopFlingBtn = create("TextButton", {Size=UDim2.new(0.5, -3, 1, 0), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr("stopFling"), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=2, AutoButtonColor=false}, utilityRow)
		stopFlingBtn:SetAttribute("BaseTransparency", 0.1); round(stopFlingBtn, 8); polishButton(stopFlingBtn, {pressScale=0.96, hoverAlpha=0.1})
		registerTheme(stopFlingBtn, function(c) tween(stopFlingBtn, 0.18, {BackgroundColor3 = c.card}) end)
		textObjects[#textObjects + 1] = {object=stopFlingBtn, key="stopFling"}

		local searchBox = create("TextBox", {
			Size=UDim2.new(1, 0, 0, 34), BackgroundColor3=colors.card, Text="",
			PlaceholderText=tr("searchPlayer"), PlaceholderColor3=colors.muted,
			TextColor3=colors.text, Font=Enum.Font.Gotham, TextSize=12, ClearTextOnFocus=false
		}, spectateSection)
		round(searchBox, 8); create("UIPadding", {PaddingLeft=UDim.new(0, 10), PaddingRight=UDim.new(0, 10)}, searchBox)
		registerTheme(searchBox, function(c) searchBox.BackgroundColor3 = c.card end)
		textObjects[#textObjects + 1] = {object=searchBox, key="searchPlayer"}

		keyedLabel(spectateSection, "playerList", 18, true).TextColor3 = colors.muted
		local playerListFrame = create("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1}, spectateSection)
		create("UIListLayout", {Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, playerListFrame)

		local function applyCameraToTarget(targetPlayer)
			if not targetPlayer or not targetPlayer.Parent or targetPlayer == player or state.freeCam then return end
			local cam = workspace.CurrentCamera
			local hum = targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid")
			if cam and hum then cam.CameraType = Enum.CameraType.Custom; cam.CameraSubject = hum end
		end

		local function refreshPlayerStatus()
			if spectateActive and spectateTarget and spectateTarget.Parent then
				spectateStatus.Text = tr("spectating", spectateTarget.DisplayName or spectateTarget.Name)
			elseif selectedPlayer and selectedPlayer.Parent then
				spectateStatus.Text = tr("selectedPlayer", selectedPlayer.DisplayName or selectedPlayer.Name)
			else
				spectateStatus.Text = tr("noSelection")
			end
		end

		stopSpectate = function()
			spectateActive, spectateTarget = false, nil
			local cam = workspace.CurrentCamera
			if cam and not state.freeCam then
				cam.CameraType = Enum.CameraType.Custom
				local h = getHumanoid(); if h then cam.CameraSubject = h end
			end
			refreshPlayerStatus()
			if refreshSpectateList then refreshSpectateList() end
		end

		local function startSpectate(targetPlayer)
			if not targetPlayer or targetPlayer == player then return end
			if state.freeCam then freeCamToggle.Set(false); stopFreeCam() end
			selectedPlayer, spectateActive, spectateTarget = targetPlayer, true, targetPlayer
			applyCameraToTarget(targetPlayer)
			refreshPlayerStatus()
			if refreshSpectateList then refreshSpectateList() end
		end

		local function teleportToPlayer(targetPlayer)
			if not targetPlayer or targetPlayer == player then return end
			local myRoot, theirRoot = getRoot(), targetPlayer.Character and targetPlayer.Character:FindFirstChild("HumanoidRootPart")
			if not myRoot or not theirRoot then return end
			if state.freeCam then freeCamToggle.Set(false); stopFreeCam() end
			unfreezeCharacter()
			myRoot.AssemblyLinearVelocity = Vector3.zero
			myRoot.CFrame = theirRoot.CFrame * CFrame.new(0, 0, 3.5)
			notify(tr("notifTeleported", targetPlayer.DisplayName or targetPlayer.Name), 1.8)
		end

		local flingGeneration, activeFlingCleanup = 0, nil
		local function stopActiveFling(silent)
			flingGeneration += 1
			if activeFlingCleanup then local fn = activeFlingCleanup; activeFlingCleanup = nil; fn(silent) end
		end

		local function flingPlayer(targetPlayer)
			if not targetPlayer or targetPlayer == player then return end
			local myChar, myRoot, myHum = player.Character, getRoot(), getHumanoid()
			local theirChar = targetPlayer.Character
			local theirRoot = theirChar and theirChar:FindFirstChild("HumanoidRootPart")
			local theirHum = theirChar and theirChar:FindFirstChildOfClass("Humanoid")
			if not myChar or not myRoot or not myHum or not theirRoot or not theirHum or theirHum.Health <= 0 then
				notify(tr("notifFlingFail"), 1.8); return
			end

			stopActiveFling(true)
			selectedPlayer, spectateActive, spectateTarget = targetPlayer, true, targetPlayer
			applyCameraToTarget(targetPlayer)
			refreshPlayerStatus()
			if refreshSpectateList then refreshSpectateList() end

			flingGeneration += 1
			local myGen = flingGeneration
			if state.freeCam then freeCamToggle.Set(false); stopFreeCam() end
			unfreezeCharacter()

			local savedCF, originPos = myRoot.CFrame, theirRoot.Position
			local fallLimit = workspace.FallenPartsDestroyHeight or -500
			local savedCollisions = {}
			for _, part in ipairs(myChar:GetDescendants()) do
				if part:IsA("BasePart") then savedCollisions[part] = part.CanCollide; part.CanCollide = false end
			end

			local att = create("Attachment", {}, myRoot)
			local lv = create("LinearVelocity", {Attachment0=att, RelativeTo=Enum.ActuatorRelativeTo.World, MaxForce=math.huge, VectorVelocity=Vector3.zero}, myRoot)
			local av = create("AngularVelocity", {Attachment0=att, RelativeTo=Enum.ActuatorRelativeTo.World, MaxTorque=math.huge, AngularVelocity=Vector3.new(0, 9500, 0)}, myRoot)

			local startClock, finished, conn = os.clock(), false, nil
			local function cleanup(silent)
				if finished then return end
				finished = true
				if activeFlingCleanup == cleanup then activeFlingCleanup = nil end
				if conn and conn.Connected then conn:Disconnect() end
				if lv.Parent then lv:Destroy() end
				if av.Parent then av:Destroy() end
				if att.Parent then att:Destroy() end
				if myRoot.Parent and flingGeneration == myGen then
					myRoot.AssemblyLinearVelocity = Vector3.zero; myRoot.AssemblyAngularVelocity = Vector3.zero; myRoot.CFrame = savedCF
				end
				for part, orig in pairs(savedCollisions) do if part.Parent then part.CanCollide = orig end end
				if not silent then notify(tr("notifFlingDone", targetPlayer.DisplayName or targetPlayer.Name), 1.8) end
			end

			activeFlingCleanup = cleanup
			notify(tr("notifFlingStart", targetPlayer.DisplayName or targetPlayer.Name), 2.0)

			conn = RunService.Heartbeat:Connect(function()
				if flingGeneration ~= myGen then cleanup(true); return end
				local curChar = targetPlayer.Character
				local curRoot = curChar and curChar:FindFirstChild("HumanoidRootPart")
				local curHum = curChar and curChar:FindFirstChildOfClass("Humanoid")
				if not myRoot.Parent or not curRoot or not curRoot.Parent or not curHum or curHum.Health <= 0 or os.clock() - startClock > 8.0 then
					cleanup(false); return
				end
				local tPos = curRoot.Position
				if (tPos.Y <= fallLimit + 35) or ((tPos - originPos).Magnitude >= 650) then cleanup(false); return end
				local exactTargetPos = tPos + curRoot.AssemblyLinearVelocity * 0.08
				local spin = os.clock() * 48
				myRoot.CFrame = CFrame.new(exactTargetPos) * CFrame.Angles(spin * 0.5, spin, -spin * 0.35)
				local delta = exactTargetPos - myRoot.Position
				lv.VectorVelocity = delta * 24 + curRoot.AssemblyLinearVelocity * 0.5
			end)
		end

		btnSpectate.MouseButton1Click:Connect(function()
			if not selectedPlayer then return end
			if spectateActive and spectateTarget == selectedPlayer then stopSpectate() else startSpectate(selectedPlayer) end
		end)
		btnTeleport.MouseButton1Click:Connect(function() if selectedPlayer then teleportToPlayer(selectedPlayer) end end)
		btnFling.MouseButton1Click:Connect(function() if selectedPlayer then flingPlayer(selectedPlayer) end end)
		stopSpectateBtn.MouseButton1Click:Connect(stopSpectate)
		stopFlingBtn.MouseButton1Click:Connect(function() stopActiveFling(false) end)

		local function loadAvatarAsync(userId, img)
			if avatarCache[userId] then if img.Parent then img.Image = avatarCache[userId] end; return end
			task.spawn(function()
				local ok, content = pcall(function() return Players:GetUserThumbnailAsync(userId, Enum.ThumbnailType.HeadShot, Enum.ThumbnailSize.Size100x100) end)
				if ok and type(content) == "string" and content ~= "" then
					avatarCache[userId] = content
					if img.Parent then img.Image = content end
				end
			end)
		end

		refreshSpectateList = function()
			for _, child in ipairs(playerListFrame:GetChildren()) do
				if not child:IsA("UIListLayout") then child:Destroy() end
			end
			local q = playerSearchQuery:lower()
			local list = {}
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= player then
					local hay = ((p.DisplayName or "") .. " " .. p.Name):lower()
					if q == "" or hay:find(q, 1, true) then list[#list + 1] = p end
				end
			end
			table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
			if selectedPlayer and not Players:FindFirstChild(selectedPlayer.Name) then selectedPlayer = nil end
			if #list == 0 then
				create("TextLabel", {Size=UDim2.new(1, 0, 0, 28), BackgroundTransparency=1, Text=tr("noPlayers"), TextColor3=colors.muted, Font=Enum.Font.Gotham, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left}, playerListFrame)
				refreshPlayerStatus(); return
			end
			for i, p in ipairs(list) do
				local isSelected = selectedPlayer == p
				local isSpect = spectateActive and spectateTarget == p
				local row = create("TextButton", {Size=UDim2.new(1, 0, 0, 40), BackgroundColor3=isSelected and colors.accent or colors.card, BackgroundTransparency=0.1, Text="", LayoutOrder=i, AutoButtonColor=false}, playerListFrame)
				row:SetAttribute("BaseTransparency", 0.1); round(row, 10); polishButton(row, {pressScale=0.98, hoverAlpha=0.1})
				local avatar = create("ImageLabel", {AnchorPoint=Vector2.new(0, 0.5), Position=UDim2.new(0, 6, 0.5, 0), Size=UDim2.fromOffset(28, 28), BackgroundColor3=colors.panel, BorderSizePixel=0, Image=""}, row)
				round(avatar, 999, true); stroke(avatar, colors.border, 0.45, 1); loadAvatarAsync(p.UserId, avatar)
				create("TextLabel", {
					Position=UDim2.fromOffset(42, 0), Size=UDim2.new(1, -50, 1, 0), BackgroundTransparency=1,
					Text=((p.DisplayName ~= p.Name) and (p.DisplayName .. " (@" .. p.Name .. ")") or p.Name) .. (isSpect and " [CAM]" or ""),
					TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, TextXAlignment=Enum.TextXAlignment.Left, TextTruncate=Enum.TextTruncate.AtEnd
				}, row)
				row.MouseButton1Click:Connect(function()
					selectedPlayer = p
					if spectateActive then spectateTarget = p; applyCameraToTarget(p) end
					refreshPlayerStatus(); refreshSpectateList()
				end)
			end
			refreshPlayerStatus()
		end

		searchBox:GetPropertyChangedSignal("Text"):Connect(function() playerSearchQuery = searchBox.Text; refreshSpectateList() end)
		Players.PlayerAdded:Connect(refreshSpectateList)
		Players.PlayerRemoving:Connect(function(p)
			if selectedPlayer == p then selectedPlayer = nil end
			if spectateTarget == p then stopSpectate() else refreshSpectateList() end
		end)

		local camCheckAcc = 0
		RunService.RenderStepped:Connect(function(dt)
			local cam = workspace.CurrentCamera; if not cam then return end
			if math.abs(cam.FieldOfView - state.fov) > 0.05 then cam.FieldOfView = state.fov end
			camCheckAcc += dt
			if camCheckAcc < 0.15 then return end
			camCheckAcc = 0
			if spectateActive and spectateTarget and spectateTarget.Parent and not state.freeCam then
				local hum = spectateTarget.Character and spectateTarget.Character:FindFirstChildOfClass("Humanoid")
				if hum and cam.CameraSubject ~= hum then cam.CameraType = Enum.CameraType.Custom; cam.CameraSubject = hum end
			end
		end)
		workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function() task.defer(function() applyFOV(state.fov) end) end)

		-- === ESP + ЩИТ И ТАЙМЕР ===
		local espCard = section(espPage, "esp")
		keyedLabel(espCard, "espDescription", 24, false)

		local espHighlights, shieldBadges, shieldTrackers = {}, {}, {}
		local rainbowEnabled, rainbowConn = false, nil
		local shieldGui = create("ScreenGui", {
			Name="ARTHUB_ShieldESP", ResetOnSpawn=false, IgnoreGuiInset=true,
			ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=70
		}, guiParent)

		local function isPlayerCharacter(model) return Players:GetPlayerFromCharacter(model) ~= nil end
		local function validESPModel(model)
			if not model or not model:IsA("Model") or model == player.Character or model:IsDescendantOf(playerGui) then return false end
			if not model:FindFirstChildOfClass("Humanoid") then return false end
			return isPlayerCharacter(model) and (state.espPlayers == true) or (state.espNPCs == true)
		end

		local function getShieldInfo(model)
			local hasForceField = model:FindFirstChildOfClass("ForceField") ~= nil
			local now = os.clock()
			local tracker = shieldTrackers[model]
			if hasForceField then
				if not tracker then
					tracker = {startClock = now, duration = nil}
					for _, attrName in ipairs({"ShieldTime", "ForceFieldTime", "ShieldDuration", "InvincibilityTime", "ProtectionTime"}) do
						local v = model:GetAttribute(attrName)
						if type(v) == "number" and v > 0 then tracker.duration = v; break end
					end
					if not tracker.duration then
						for _, child in ipairs(model:GetDescendants()) do
							if child:IsA("NumberValue") or child:IsA("IntValue") then
								local n = child.Name:lower()
								if (n:find("shield") or n:find("forcefield") or n:find("invinc")) and child.Value > 0 and child.Value <= 120 then
									tracker.duration = child.Value; break
								end
							end
						end
					end
					shieldTrackers[model] = tracker
				end
				local remaining = tracker.duration and math.max(0, tracker.duration - (now - tracker.startClock)) or nil
				return true, remaining
			else
				shieldTrackers[model] = nil
				return false, nil
			end
		end

		local function ensureShieldBadge(model)
			if shieldBadges[model] then return shieldBadges[model] end
			local head = model:FindFirstChild("Head") or model:FindFirstChild("HumanoidRootPart")
			if not head then return nil end

			local bb = Instance.new("BillboardGui")
			bb.Name = "ARTHUB_ShieldBadge"
			bb.Adornee = head
			bb.Size = UDim2.fromOffset(132, 26)
			bb.StudsOffset = Vector3.new(0, 2.7, 0)
			bb.AlwaysOnTop = true
			bb.MaxDistance = 240
			bb.Parent = shieldGui

			local pill = create("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = colors.panel, BackgroundTransparency = 0.14, BorderSizePixel = 0}, bb)
			round(pill, 999, true)
			local pStroke = stroke(pill, colors.accent, 0.25, 1.3)
			local dot = create("Frame", {AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 8, 0.5, 0), Size = UDim2.fromOffset(8, 8), BackgroundColor3 = colors.accent, BorderSizePixel = 0}, pill)
			round(dot, 999, true)
			local txt = create("TextLabel", {Position = UDim2.fromOffset(22, 0), Size = UDim2.new(1, -28, 1, 0), BackgroundTransparency = 1, Text = "", TextColor3 = colors.text, Font = Enum.Font.GothamBold, TextSize = 11, TextXAlignment = Enum.TextXAlignment.Left}, pill)

			local entry = {gui = bb, pill = pill, stroke = pStroke, dot = dot, label = txt}
			shieldBadges[model] = entry
			return entry
		end

		local function removeShieldBadge(model)
			local entry = shieldBadges[model]
			if entry then
				if entry.gui and entry.gui.Parent then entry.gui:Destroy() end
				shieldBadges[model] = nil
			end
		end

		local function updateHighlight(model)
			local h = espHighlights[model]; if not h then return end
			h.Enabled = state.espEnabled; h.FillColor = state.espColor; h.OutlineColor = state.espOutlineColor
			h.FillTransparency = state.espFillTransparency; h.OutlineTransparency = state.espOutlineTransparency
			h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
		end
		local function addESP(model)
			if not state.espEnabled or not validESPModel(model) or espHighlights[model] then return end
			local h = model:FindFirstChild("ARTHUB_ESP") or Instance.new("Highlight")
			h.Name, h.Adornee, h.DepthMode, h.Parent = "ARTHUB_ESP", model, Enum.HighlightDepthMode.AlwaysOnTop, model
			h.FillColor, h.OutlineColor = state.espColor, state.espOutlineColor
			h.FillTransparency, h.OutlineTransparency, h.Enabled = state.espFillTransparency, state.espOutlineTransparency, true
			espHighlights[model] = h
		end
		local function removeESP(model)
			local h = espHighlights[model]; if h then if h.Parent then h:Destroy() end; espHighlights[model] = nil end
			removeShieldBadge(model)
		end
		local function clearESP()
			for m, h in pairs(espHighlights) do if h.Parent then h:Destroy() end; espHighlights[m] = nil end
			for m in pairs(shieldBadges) do removeShieldBadge(m) end
		end
		local function scanESP()
			for _, p in ipairs(Players:GetPlayers()) do if p ~= player and p.Character then addESP(p.Character) end end
			if state.espNPCs then
				for _, obj in ipairs(workspace:GetChildren()) do if obj:IsA("Model") and validESPModel(obj) then addESP(obj) end end
			end
		end
		local function refreshESP()
			if not state.espEnabled then clearESP(); return end
			for m in pairs(espHighlights) do if not m.Parent or not validESPModel(m) then removeESP(m) else updateHighlight(m) end end
			scanESP()
		end

		bindToggle(espCard, "espEnabled", {default=false, onChange=refreshESP})
		bindToggle(espCard, "espPlayers", {default=true, onChange=refreshESP})
		bindToggle(espCard, "espNPCs", {default=true, onChange=refreshESP})
		bindToggle(espCard, "espShield", {default=true, onChange=function(e) if not e then for m in pairs(shieldBadges) do removeShieldBadge(m) end end})
		bindState("espFillTransparency", 0.45, {clampMin=0, clampMax=1, apply=function() for m in pairs(espHighlights) do updateHighlight(m) end end})
		local espFillSlider = makeSlider(espCard, "espFill", function() return math.floor((1 - state.espFillTransparency) * 100) end, function(v) state.espFillTransparency = 1 - v / 100; for m in pairs(espHighlights) do updateHighlight(m) end end, 55, 100)
		configBindings.espFillTransparency = {setUI=function(v) espFillSlider.Set(math.floor((1 - v) * 100)) end}
		bindState("espOutlineTransparency", 0, {clampMin=0, clampMax=1, apply=function() for m in pairs(espHighlights) do updateHighlight(m) end end})
		local espOutlineSlider = makeSlider(espCard, "espOutline", function() return math.floor((1 - state.espOutlineTransparency) * 100) end, function(v) state.espOutlineTransparency = 1 - v / 100; for m in pairs(espHighlights) do updateHighlight(m) end end, 100, 100)
		configBindings.espOutlineTransparency = {setUI=function(v) espOutlineSlider.Set(math.floor((1 - v) * 100)) end}

		keyedLabel(espCard, "espPalette", 20, true).TextColor3 = colors.muted
		local paletteBox = create("Frame", {Size=UDim2.new(1, 0, 0, 66), BackgroundColor3=colors.card, BorderSizePixel=0, ClipsDescendants=false}, espCard)
		round(paletteBox, 10); stroke(paletteBox, colors.border, 0.7, 1); registerTheme(paletteBox, function(c) paletteBox.BackgroundColor3 = c.card end)
		create("UIPadding", {PaddingTop=UDim.new(0, 10), PaddingBottom=UDim.new(0, 10), PaddingLeft=UDim.new(0, 12), PaddingRight=UDim.new(0, 14)}, paletteBox)
		create("UIListLayout", {FillDirection=Enum.FillDirection.Horizontal, VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0, 12)}, paletteBox)
		local swatch = create("Frame", {Size=UDim2.fromOffset(44, 44), BackgroundColor3=state.espColor, BorderSizePixel=0, LayoutOrder=1}, paletteBox)
		round(swatch, 9); stroke(swatch, Color3.new(1,1,1), 0.55, 1)
		local barsHolder = create("Frame", {Size=UDim2.new(1, -56, 1, 0), BackgroundTransparency=1, LayoutOrder=2}, paletteBox)
		create("UIListLayout", {FillDirection=Enum.FillDirection.Vertical, VerticalAlignment=Enum.VerticalAlignment.Center, Padding=UDim.new(0, 8)}, barsHolder)

		local hueBar = create("Frame", {Size=UDim2.new(1, 0, 0, 14), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0}, barsHolder)
		round(hueBar, 6)
		create("UIGradient", {Color=ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromHSV(0,1,1)), ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17,1,1)),
			ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33,1,1)), ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5,1,1)),
			ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67,1,1)), ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83,1,1)),
			ColorSequenceKeypoint.new(1, Color3.fromHSV(1,1,1))
		})}, hueBar)
		local hueKnob = create("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.new(state.espHue, 0, 0.5, 0), Size=UDim2.fromOffset(10, 18), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, ZIndex=3}, hueBar)
		round(hueKnob, 4)

		local satBar = create("Frame", {Size=UDim2.new(1, 0, 0, 14), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0}, barsHolder)
		round(satBar, 6)
		local satGrad = create("UIGradient", {Color=ColorSequence.new(Color3.new(1,1,1), Color3.fromHSV(state.espHue, 1, 1))}, satBar)
		local satKnob = create("Frame", {AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.new(state.espSat, 0, 0.5, 0), Size=UDim2.fromOffset(10, 18), BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0, ZIndex=3}, satBar)
		round(satKnob, 4)

		local lastPaletteSync = 0
		local function syncPaletteUI(force)
			local now = os.clock()
			if not force and now - lastPaletteSync < 0.03 then return end
			lastPaletteSync = now
			state.espHue = math.clamp(state.espHue, 0, 1)
			state.espSat = math.clamp(state.espSat, 0, 1)
			state.espColor = Color3.fromHSV(state.espHue, state.espSat, state.espVal)
			swatch.BackgroundColor3 = state.espColor
			hueKnob.Position = UDim2.new(state.espHue, 0, 0.5, 0)
			satKnob.Position = UDim2.new(state.espSat, 0, 0.5, 0)
			satGrad.Color = ColorSequence.new(Color3.new(1,1,1), Color3.fromHSV(state.espHue, 1, 1))
			for m in pairs(espHighlights) do updateHighlight(m) end
		end
		hueBar.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
				activeSlider = function(x) state.espHue = math.clamp((x - hueBar.AbsolutePosition.X) / math.max(hueBar.AbsoluteSize.X, 1), 0, 1); syncPaletteUI(true) end
				activeSlider(input.Position.X)
			end
		end)
		satBar.InputBegan:Connect(function(input)
			if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
				activeSlider = function(x) state.espSat = math.clamp((x - satBar.AbsolutePosition.X) / math.max(satBar.AbsoluteSize.X, 1), 0, 1); syncPaletteUI(true) end
				activeSlider(input.Position.X)
			end
		end)
		bindState("espHue", 0.56, {clampMin=0, clampMax=1, apply=function() syncPaletteUI(true) end})
		bindState("espSat", 0.85, {clampMin=0, clampMax=1, apply=function() syncPaletteUI(true) end})

		local function setRainbowState(enabled)
			rainbowEnabled = enabled
			if rainbowConn then rainbowConn:Disconnect(); rainbowConn = nil end
			if enabled then rainbowConn = RunService.RenderStepped:Connect(function() state.espHue = (os.clock() * 0.14) % 1; syncPaletteUI(false) end) end
		end
		local espRainbowToggle = makeToggle(espCard, "espRainbow", function(enabled) setRainbowState(enabled); triggerAutoSave() end, false)
		bindState("espRainbow", false, {get=function() return rainbowEnabled end, apply=function(v) espRainbowToggle.Set(v == true); setRainbowState(v == true) end})

		local shieldTickAcc = 0
		RunService.RenderStepped:Connect(function(dt)
			shieldTickAcc += dt
			if shieldTickAcc < 0.08 then return end
			shieldTickAcc = 0
			if not state.espEnabled or not state.espShield then
				for m in pairs(shieldBadges) do removeShieldBadge(m) end
				return
			end
			for _, p in ipairs(Players:GetPlayers()) do
				local char = p.Character
				if p ~= player and char and validESPModel(char) then
					local active, rem = getShieldInfo(char)
					if active then
						local badge = ensureShieldBadge(char)
						if badge then
							badge.gui.Enabled = true
							badge.pill.BackgroundColor3 = colors.panel
							badge.stroke.Color = colors.accent
							badge.dot.BackgroundColor3 = colors.accent
							badge.label.Text = rem and tr("shieldTimerTag", rem) or tr("shieldTag")
						end
					else
						removeShieldBadge(char)
					end
				end
			end
			for m in pairs(shieldBadges) do
				if not m.Parent then removeShieldBadge(m) end
			end
		end)

		workspace.ChildAdded:Connect(function(obj)
			if not state.espEnabled or not state.espNPCs or not obj:IsA("Model") then return end
			task.delay(0.25, function() if obj.Parent and validESPModel(obj) then addESP(obj) end end)
		end)
		workspace.ChildRemoved:Connect(function(obj) if espHighlights[obj] then removeESP(obj) end end)
		local function connectESPPlayer(p)
			if p == player then return end
			p.CharacterAdded:Connect(function(c) task.wait(0.35); addESP(c) end)
			p.CharacterRemoving:Connect(removeESP)
			if p.Character then addESP(p.Character) end
		end
		for _, p in ipairs(Players:GetPlayers()) do connectESPPlayer(p) end
		Players.PlayerAdded:Connect(connectESPPlayer)
		Players.PlayerRemoving:Connect(function(p) if p.Character then removeESP(p.Character) end end)

		-- === SERVER ===
		local serverCard = section(serverPage, "serverSection")
		local function makeServerBtn(key, cb)
			local btn = create("TextButton", {Size=UDim2.new(1, 0, 0, 42), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr(key), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false}, serverCard)
			btn:SetAttribute("BaseTransparency", 0.1); round(btn, 10); polishButton(btn, {pressScale=0.96, hoverAlpha=0.12})
			registerTheme(btn, function(c) tween(btn, 0.18, {BackgroundColor3 = c.card}) end)
			textObjects[#textObjects + 1] = {object=btn, key=key}
			btn.MouseButton1Click:Connect(cb)
		end

		makeServerBtn("rejoin", function()
			notify(tr("notifRejoining"), 2.2)
			pcall(function()
				if game.JobId and game.JobId ~= "" then TeleportService:TeleportToPlaceInstance(game.PlaceId, game.JobId, player)
				else TeleportService:Teleport(game.PlaceId, player) end
			end)
		end)

		makeServerBtn("serverHop", function()
			notify(tr("notifServerHop"), 2.4)
			task.spawn(function()
				local targetJobId = nil
				local req = (syn and syn.request) or http_request or request
				if type(req) == "function" then
					pcall(function()
						local res = req({Url=string.format("https://games.roblox.com/v1/games/%d/servers/Public?sortOrder=Asc&limit=100", game.PlaceId), Method="GET"})
						if res and res.Body then
							local decoded = HttpService:JSONDecode(res.Body)
							if decoded and type(decoded.data) == "table" then
								for _, srv in ipairs(decoded.data) do
									if type(srv.id) == "string" and srv.id ~= game.JobId and (srv.playing or 0) < (srv.maxPlayers or 1) then
										targetJobId = srv.id; break
									end
								end
							end
						end
					end)
				end
				local ok = pcall(function()
					if targetJobId then TeleportService:TeleportToPlaceInstance(game.PlaceId, targetJobId, player)
					else TeleportService:Teleport(game.PlaceId, player) end
				end)
				if not ok then notify(tr("notifServerHopFail"), 2.4) end
			end)
		end)

		-- === SETTINGS ===
		local appearance = section(settingsPage, "appearance")
		keyedLabel(appearance, "theme", 20, true)
		local themeGrid = create("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1}, appearance)
		create("UIGridLayout", {CellSize=UDim2.new(0.25, -6, 0, 52), CellPadding=UDim2.fromOffset(8, 8), SortOrder=Enum.SortOrder.LayoutOrder}, themeGrid)

		local themeButtons = {}
		local function updateTheme()
			colors = getColors()
			local alive = {}
			for _, item in ipairs(themeBindings) do
				if item.obj and item.obj.Parent then pcall(item.fn, colors); alive[#alive + 1] = item end
			end
			themeBindings = alive
			refreshNavColors()
			for name, btn in pairs(themeButtons) do
				local selected = name == state.theme
				local s = btn:FindFirstChildOfClass("UIStroke")
				if s then tween(s, 0.18, {Color = selected and Color3.new(1,1,1) or colors.border, Transparency = selected and 0.15 or 0.65}) end
			end
		end
		bindState("theme", "Electric", {validate=function(v) return themes[v] ~= nil end, apply=updateTheme})

		local themeNames = {}; for name in pairs(themes) do themeNames[#themeNames + 1] = name end; table.sort(themeNames)
		for i, name in ipairs(themeNames) do
			local c = themes[name]
			local btn = create("TextButton", {Name=name, LayoutOrder=i, BackgroundColor3=Color3.fromHex(c[2]), Text="", AutoButtonColor=false}, themeGrid)
			round(btn, 10); polishButton(btn, {pressScale=0.94, hoverScale=1.02}); stroke(btn, Color3.fromHex(c[4]), 0.55, 1.2)
			local dot = create("Frame", {AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, -10, 0.5, 0), Size=UDim2.fromOffset(10, 10), BackgroundColor3=Color3.fromHex(c[4]), BorderSizePixel=0}, btn)
			round(dot, 10, true)
			create("TextLabel", {Position=UDim2.fromOffset(10, 0), Size=UDim2.new(1, -30, 1, 0), BackgroundTransparency=1, Text=name, TextColor3=Color3.new(1,1,1), Font=Enum.Font.GothamBold, TextSize=10, TextXAlignment=Enum.TextXAlignment.Left}, btn)
			themeButtons[name] = btn
			btn.MouseButton1Click:Connect(function() state.theme = name; updateTheme(); triggerAutoSave() end)
		end

		local languageSection = section(settingsPage, "language")
		local languageButton = create("TextButton", {Size=UDim2.new(1, 0, 0, 38), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text="Русский", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false}, languageSection)
		languageButton:SetAttribute("BaseTransparency", 0.1); round(languageButton, 8); polishButton(languageButton, {pressScale=0.97, hoverAlpha=0.1})
		registerTheme(languageButton, function(c) tween(languageButton, 0.18, {BackgroundColor3 = c.card}) end)
		local function refreshLanguage()
			for _, item in ipairs(textObjects) do
				if item.object and item.object.Parent then
					if item.object:IsA("TextBox") then item.object.PlaceholderText = tr(item.key) else item.object.Text = tr(item.key) end
				end
			end
			navLabels.Player.Text = tr("player"); navLabels.Visuals.Text = tr("visuals"); navLabels.ESP.Text = tr("esp")
			navLabels.Server.Text = tr("server"); navLabels.Settings.Text = tr("settings")
			languageButton.Text = state.language == "Russian" and "Русский" or "English"
			refreshJumpModeText(); if refreshSpectateList then refreshSpectateList() end
		end
		bindState("language", "Russian", {validate=function(v) return v=="Russian" or v=="English" end, apply=refreshLanguage})
		languageButton.MouseButton1Click:Connect(function() state.language = state.language == "Russian" and "English" or "Russian"; refreshLanguage(); triggerAutoSave() end)

		local function applyCornerRadius(px)
			px = math.clamp(math.floor(px + 0.5), 0, 30); state.cornerRadius = px; local ratio = px / 12
			for _, item in ipairs(cornerObjects) do
				local c = item.corner
				if c.Parent and not item.locked then
					c.CornerRadius = UDim.new(0, math.clamp(math.floor(item.base * ratio + 0.5), 0, 30))
				end
			end
		end

		local applyWindowPosition = function() end
		local function applyMenuScale(pct)
			pct = math.clamp(math.floor(pct + 0.5), 50, 150)
			state.menuScale = pct
			uiScale.Scale = pct / 100
			applyWindowPosition()
		end

		local scaleSection = section(settingsPage, "interface")
		bindSlider(scaleSection, "cornerRadius", {default=12, min=0, max=30, onChange=applyCornerRadius})
		bindSlider(scaleSection, "menuScale", {default=UserInputService.TouchEnabled and 82 or 100, min=50, max=150, onChange=applyMenuScale})

		-- === CONFIGS ===
		local function captureConfig()
			local snap = {}; for k, entry in pairs(configSchema) do if k ~= "freeCam" then snap[k] = entry.get() end end; return snap
		end
		local configs = {Default = captureConfig()}
		local selectedConfig, autoSaveEnabled, autoLoadEnabled = "Default", true, true

		local function saveConfigsToDisk()
			if not hasFS then return end
			pcall(function()
				if type(isfolder)=="function" and type(makefolder)=="function" then
					local okFolder, exists = pcall(isfolder, CONFIG_FOLDER)
					if not okFolder or not exists then pcall(makefolder, CONFIG_FOLDER) end
				end
				writefile(CONFIG_FILE, HttpService:JSONEncode({selectedConfig=selectedConfig, autoSaveEnabled=autoSaveEnabled, autoLoadEnabled=autoLoadEnabled, configs=configs}))
			end)
		end
		local function loadConfigsFromDisk()
			if not safeIsFile(CONFIG_FILE) then return end
			pcall(function()
				local data = HttpService:JSONDecode(readfile(CONFIG_FILE))
				if type(data) ~= "table" then return end
				if type(data.configs) == "table" then configs = data.configs end
				if not configs.Default then configs.Default = captureConfig() end
				if type(data.selectedConfig)=="string" and configs[data.selectedConfig] then selectedConfig=data.selectedConfig end
				if type(data.autoSaveEnabled)=="boolean" then autoSaveEnabled=data.autoSaveEnabled end
				if type(data.autoLoadEnabled)=="boolean" then autoLoadEnabled=data.autoLoadEnabled end
			end)
		end
		loadConfigsFromDisk()
		triggerAutoSave = function() if autoSaveEnabled and configs[selectedConfig] then configs[selectedConfig] = captureConfig(); saveConfigsToDisk() end end

		local configSection = section(settingsPage, "configs")
		local configNameBox = create("TextBox", {Size=UDim2.new(1, 0, 0, 38), BackgroundColor3=colors.card, Text="", PlaceholderText=tr("configName"), PlaceholderColor3=colors.muted, TextColor3=colors.text, Font=Enum.Font.Gotham, TextSize=12, ClearTextOnFocus=false}, configSection)
		round(configNameBox, 8); create("UIPadding", {PaddingLeft=UDim.new(0, 10), PaddingRight=UDim.new(0, 10)}, configNameBox)
		registerTheme(configNameBox, function(c) configNameBox.BackgroundColor3 = c.card end)
		textObjects[#textObjects + 1] = {object=configNameBox, key="configName"}

		local configList = create("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1}, configSection)
		create("UIListLayout", {Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, configList)
		local refreshConfigList

		local function applyConfig(data, name, showNotif)
			if type(data) ~= "table" then return end
			if showNotif then notify(tr("notifLoadingConfig", name or selectedConfig), 1.4) end
			for k, entry in pairs(configSchema) do if k ~= "freeCam" and data[k] ~= nil then pcall(entry.set, data[k]) end end
			syncPaletteUI(true); refreshESP(); updateTheme(); refreshLanguage(); applyCornerRadius(state.cornerRadius); applyMenuScale(state.menuScale); refreshPinVisual()
			if refreshConfigList then refreshConfigList() end
			if showNotif then task.delay(0.3, function() notify(tr("notifConfigLoaded", name or selectedConfig), 2.0) end) end
		end
		refreshConfigList = function()
			for _, child in ipairs(configList:GetChildren()) do if child:IsA("TextButton") then child:Destroy() end end
			local names = {}; for k in pairs(configs) do names[#names + 1] = k end; table.sort(names)
			for i, name in ipairs(names) do
				local btn = create("TextButton", {Size=UDim2.new(1, 0, 0, 32), BackgroundColor3=name==selectedConfig and colors.accent or colors.card, BackgroundTransparency=0.1, Text=name, TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=i, AutoButtonColor=false}, configList)
				btn:SetAttribute("BaseTransparency", 0.1); round(btn, 8); polishButton(btn, {pressScale=0.97, hoverAlpha=0.1})
				btn.MouseButton1Click:Connect(function() selectedConfig=name; refreshConfigList(); saveConfigsToDisk(); applyConfig(configs[name], name, true) end)
			end
		end
		local function cfgBtn(key, cb)
			local btn = create("TextButton", {Size=UDim2.new(1, 0, 0, 36), BackgroundColor3=colors.card, BackgroundTransparency=0.1, Text=tr(key), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=10, AutoButtonColor=false}, configSection)
			btn:SetAttribute("BaseTransparency", 0.1); round(btn, 8); polishButton(btn, {pressScale=0.97, hoverAlpha=0.1})
			registerTheme(btn, function(c) tween(btn, 0.18, {BackgroundColor3 = c.card}) end)
			textObjects[#textObjects + 1] = {object=btn, key=key}; btn.MouseButton1Click:Connect(cb)
		end
		cfgBtn("createConfig", function()
			local name = configNameBox.Text:match("^%s*(.-)%s*$"); if name == "" or #name > 32 then return end
			configs[name] = configs[name] or captureConfig(); selectedConfig = name; configNameBox.Text = ""
			refreshConfigList(); saveConfigsToDisk(); notify(tr("notifConfigCreated", name), 1.8)
		end)
		cfgBtn("manualSave", function() configs[selectedConfig] = captureConfig(); saveConfigsToDisk(); notify(tr("notifConfigSaved", selectedConfig), 1.8) end)
		cfgBtn("manualLoad", function() if configs[selectedConfig] then applyConfig(configs[selectedConfig], selectedConfig, true) end end)
		cfgBtn("deleteConfig", function()
			if selectedConfig == "Default" or not configs[selectedConfig] then return end
			local del = selectedConfig; configs[selectedConfig] = nil; selectedConfig = "Default"
			refreshConfigList(); saveConfigsToDisk(); notify(tr("notifConfigDeleted", del), 1.8)
		end)
		local autoSaveToggle = makeToggle(configSection, "saveConfig", function(e) autoSaveEnabled = e; saveConfigsToDisk() end, autoSaveEnabled)
		local autoLoadToggle = makeToggle(configSection, "loadConfig", function(e) autoLoadEnabled = e; saveConfigsToDisk() end, autoLoadEnabled)
		refreshConfigList()
		if autoLoadEnabled and configs[selectedConfig] then
			pcall(applyConfig, configs[selectedConfig], selectedConfig, false)
			autoSaveToggle.Set(autoSaveEnabled); autoLoadToggle.Set(autoLoadEnabled)
		end

		-- === TOPBAR LAUNCHER ===
		local launcherGui = create("ScreenGui", {Name="ARTHUB_TopbarGui", ResetOnSpawn=false, IgnoreGuiInset=true, ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=120}, guiParent)
		local launcher = create("TextButton", {
			Name="ARTHUB_Launcher", AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.fromOffset(210, 28), Size=UDim2.fromOffset(38, 38),
			BackgroundColor3=colors.panel, BackgroundTransparency=0.14, Text="A", TextColor3=colors.text, Font=Enum.Font.GothamBlack, TextSize=16, Visible=false, AutoButtonColor=false, ZIndex=125
		}, launcherGui)
		launcher:SetAttribute("BaseTransparency", 0.14); round(launcher, 999, true); polishButton(launcher, {pressScale=0.9, hoverAlpha=0.06})
		local launcherStroke = stroke(launcher, colors.border, 0.35, 1.3)
		registerTheme(launcher, function(c) tween(launcher, 0.18, {BackgroundColor3 = c.panel}); tween(launcherStroke, 0.18, {Color = c.border}) end)

		local launcherMovable, launcherHasCustomPos, launcherPosPx = true, false, Vector2.new(210, 28)
		local function getViewportPx() local cam = workspace.CurrentCamera; return cam and cam.ViewportSize or Vector2.new(1280, 720) end

		local function clampLauncherToScreen()
			local vp = getViewportPx()
			local radius = math.max(launcher.AbsoluteSize.X * 0.5, 20)
			local pad = 6
			launcherPosPx = Vector2.new(
				math.clamp(launcherPosPx.X, radius + pad, math.max(radius + pad, vp.X - radius - pad)),
				math.clamp(launcherPosPx.Y, radius + pad, math.max(radius + pad, vp.Y - radius - pad))
			)
			launcher.Position = UDim2.fromOffset(launcherPosPx.X, launcherPosPx.Y)
		end

		local function measureTopbarButtonsRightPx()
			local maxRight = 0
			pcall(function()
				for _, obj in ipairs(CoreGui:GetDescendants()) do
					if (obj:IsA("TextButton") or obj:IsA("ImageButton")) and obj.Visible then
						local pos, sz = obj.AbsolutePosition, obj.AbsoluteSize
						if sz.X >= 24 and sz.Y >= 24 and sz.Y <= 60 and pos.Y <= 64 and pos.X >= 80 and pos.X <= 460 then
							local fullName = obj:GetFullName():lower()
							if fullName:find("topbar") or fullName:find("unibar") or fullName:find("chat") or fullName:find("chrome") then
								maxRight = math.max(maxRight, pos.X + sz.X)
							end
						end
					end
				end
			end)
			return maxRight
		end

		local function positionTopbarLauncher()
			local insetMin, insetMax = Vector2.zero, Vector2.zero
			pcall(function() insetMin, insetMax = GuiService:GetGuiInset() end)
			local barH = math.max(insetMax.Y - insetMin.Y, 36)
			local sizePx = math.clamp(barH - 4, 34, 40)
			launcher.Size = UDim2.fromOffset(sizePx, sizePx)
			if launcherHasCustomPos then clampLauncherToScreen(); return end
			local leftEdge = math.max(math.max(insetMin.X + 148, 174), measureTopbarButtonsRightPx() + 10)
			launcherPosPx = Vector2.new(leftEdge + sizePx * 0.5, insetMin.Y + barH * 0.5)
			clampLauncherToScreen()
		end

		-- === DRAG & НАДЁЖНОЕ СВОРАЧИВАНИЕ ===
		local animToken = 0
		local hasCustomWindowPos = false
		local windowCenterPx = nil

		local function getDefaultWindowCenter()
			local vp = getViewportPx()
			return Vector2.new(vp.X * 0.5, vp.Y * 0.5)
		end

		local function clampWindowCenter(px)
			local vp = getViewportPx()
			local s = uiScale.Scale
			local halfW = (820 * s) * 0.5
			local halfH = (530 * s) * 0.5
			local pad = 12
			local minX = math.min(vp.X * 0.5, halfW + pad)
			local minY = math.min(vp.Y * 0.5, halfH + pad)
			return Vector2.new(
				math.clamp(px.X, minX, math.max(minX, vp.X - halfW - pad)),
				math.clamp(px.Y, minY, math.max(minY, vp.Y - halfH - pad))
			)
		end

		applyWindowPosition = function()
			local center = hasCustomWindowPos and windowCenterPx or getDefaultWindowCenter()
			center = clampWindowCenter(center)
			if hasCustomWindowPos then windowCenterPx = center end
			local s = math.max(uiScale.Scale, 0.01)
			main.Position = UDim2.fromOffset(center.X / s, center.Y / s)
		end

		local function setCameraDragLock(locked)
			local actionName = "ARTHUB_LockCameraDrag"
			if locked then
				pcall(function()
					ContextActionService:BindActionAtPriority(
						actionName,
						function() return Enum.ContextActionResult.Sink end,
						false,
						Enum.ContextActionPriority.High.Value + 500,
						Enum.UserInputType.Touch,
						Enum.UserInputType.MouseMovement
					)
				end)
			else
				pcall(function() ContextActionService:UnbindAction(actionName) end)
			end
		end

		pinButton.MouseButton1Click:Connect(function()
			state.windowPinned = not state.windowPinned
			refreshPinVisual()
			notify(tr(state.windowPinned and "notifWindowPinned" or "notifWindowUnpinned"), 1.6)
			triggerAutoSave()
		end)

		do
			local dragging, dragInput, dragStartPos, dragStartCenter = false, nil, Vector2.zero, Vector2.zero
			header.InputBegan:Connect(function(input)
				if state.windowPinned then return end
				if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
					dragging = true
					dragInput = input
					dragStartPos = Vector2.new(input.Position.X, input.Position.Y)
					dragStartCenter = hasCustomWindowPos and windowCenterPx or getDefaultWindowCenter()
					setCameraDragLock(true)
				end
			end)
			UserInputService.InputChanged:Connect(function(input)
				if not dragging or state.windowPinned or input ~= dragInput then return end
				if input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch then
					hasCustomWindowPos = true
					windowCenterPx = clampWindowCenter(dragStartCenter + (Vector2.new(input.Position.X, input.Position.Y) - dragStartPos))
					applyWindowPosition()
				end
			end)
			UserInputService.InputEnded:Connect(function(input)
				if input == dragInput or input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
					if dragging then
						dragging = false
						dragInput = nil
						setCameraDragLock(false)
					end
				end
			end)
		end

		local function openMenuDroplet()
			animToken += 1
			local myToken = animToken
			launcher.Visible = false
			applyWindowPosition()
			mainScale.Scale = 0.85
			main.BackgroundTransparency = 0.85
			main.Visible = true
			TweenService:Create(mainScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
			local t = TweenService:Create(main, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0})
			t:Play()
			t.Completed:Connect(function()
				if animToken == myToken then mainScale.Scale = 1; main.BackgroundTransparency = 0 end
			end)
		end

		local function closeMenuDroplet()
			if not main.Visible then return end
			setCameraDragLock(false)
			animToken += 1
			local myToken = animToken
			TweenService:Create(mainScale, TweenInfo.new(0.16, Enum.EasingStyle.Expo, Enum.EasingDirection.In), {Scale = 0.86}):Play()
			local t = TweenService:Create(main, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {BackgroundTransparency = 1})
			t:Play()
			t.Completed:Connect(function()
				if animToken ~= myToken then return end
				main.Visible = false
				main.BackgroundTransparency = 0
				mainScale.Scale = 1
				positionTopbarLauncher()
				launcher.Visible = true
				local ls = launcher:FindFirstChildOfClass("UIScale")
				if ls then ls.Scale = 0.72; TweenService:Create(ls, TweenInfo.new(0.18, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play() end
			end)
		end

		minimize.MouseButton1Click:Connect(closeMenuDroplet)

		do
			local activeInput, pressOrigin, dragOriginPx = nil, Vector2.zero, Vector2.zero
			local movedEnough, holdToken, holdToggledThisPress = false, 0, false

			launcher.InputBegan:Connect(function(input)
				if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
				activeInput = input
				pressOrigin = Vector2.new(input.Position.X, input.Position.Y)
				dragOriginPx = launcherPosPx
				movedEnough, holdToggledThisPress = false, false
				holdToken += 1
				local myToken = holdToken
				task.delay(0.45, function()
					if holdToken ~= myToken or activeInput ~= input or movedEnough then return end
					launcherMovable = not launcherMovable
					holdToggledThisPress = true
					launcherStroke.Color = launcherMovable and colors.accent or colors.border
					notify(tr(launcherMovable and "notifLauncherUnlocked" or "notifLauncherLocked"), 1.6)
				end)
			end)

			UserInputService.InputChanged:Connect(function(input)
				if not activeInput or input ~= activeInput or not launcherMovable then return end
				local delta = Vector2.new(input.Position.X, input.Position.Y) - pressOrigin
				if delta.Magnitude > 8 then
					movedEnough = true; holdToken += 1; launcherHasCustomPos = true
					launcherPosPx = dragOriginPx + delta
					clampLauncherToScreen()
				end
			end)

			UserInputService.InputEnded:Connect(function(input)
				if not activeInput or input ~= activeInput then return end
				local wasDrag, wasHoldToggle = movedEnough, holdToggledThisPress
				activeInput = nil; holdToken += 1
				if wasDrag or wasHoldToggle then return end
				openMenuDroplet()
			end)
		end

		player.CharacterAdded:Connect(function(char)
			stopActiveFling(true); stopFlight(); stopNoClip(); stopInfJump(); stopFreeCam()
			flyToggle.Set(false); freeCamToggle.Set(false)
			if state.noclip then startNoClip() end
			if state.infJump then startInfJump() end
			task.defer(function()
				local h = char:WaitForChild("Humanoid", 10)
				if h then h.WalkSpeed = state.speed; h.UseJumpPower = true; h.JumpPower = state.jump end
				applyFOV(state.fov)
				if spectateActive and spectateTarget and spectateTarget.Parent then applyCameraToTarget(spectateTarget) end
			end)
		end)

		local function fitViewport()
			local vp = getViewportPx()
			local baseRatio = math.clamp(math.min((vp.X - 28) / 820, (vp.Y - 40) / 530), 0.4, 1)
			uiScale.Scale = math.clamp((state.menuScale / 100) * baseRatio, 0.35, 1.5)
			applyWindowPosition()
			clampLauncherToScreen()
		end

		switchPage("Player")
		updateTheme(); refreshLanguage(); syncPaletteUI(true); applyCornerRadius(state.cornerRadius); applyFOV(state.fov); fitViewport()
		refreshSpectateList()
		mainScale.Scale = 0.86; main.BackgroundTransparency = 0.85
		TweenService:Create(mainScale, TweenInfo.new(0.22, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {Scale = 1}):Play()
		TweenService:Create(main, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {BackgroundTransparency = 0}):Play()
		if workspace.CurrentCamera then workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitViewport) end
		pcall(function() GuiService:GetPropertyChangedSignal("TopbarInset"):Connect(positionTopbarLauncher) end)
		task.spawn(function()
			while gui and gui.Parent do
				task.wait(1.5)
				if launcher and launcher.Visible then positionTopbarLauncher() end
			end
		end)

		print("[ART HUB] Loaded successfully -> " .. guiParent:GetFullName())
	end)

	finishLoading()
	if not okMain then
		warn("[ART HUB] Ошибка запуска: " .. tostring(errMain))
	end
end)