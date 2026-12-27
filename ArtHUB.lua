--[[
ArtHUB
LocalScript / Executor
]]

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local HttpService = game:GetService("HttpService")
local VirtualUser = game:GetService("VirtualUser")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local old = playerGui:FindFirstChild("ArtHUB")
if old then old:Destroy() end

local function create(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props or {}) do obj[k] = v end
    obj.Parent = parent
    return obj
end

local function round(obj, radius)
    create("UICorner", {CornerRadius = UDim.new(0, radius or 12)}, obj)
end

local function stroke(obj, color, transparency, thickness)
    return create("UIStroke", {
        Color = color,
        Transparency = transparency or 0.65,
        Thickness = thickness or 1
    }, obj)
end

local function tween(obj, duration, props, style, dir)
    if not obj or not obj.Parent then return end
    local t = TweenService:Create(
        obj,
        TweenInfo.new(
            duration or 0.22,
            style or Enum.EasingStyle.Quint,
            dir or Enum.EasingDirection.Out
        ),
        props
    )
    t:Play()
    return t
end

-- === ФАЙЛОВАЯ СИСТЕМА ===
local CONFIG_FOLDER = "ArtHUB"
local CONFIG_FILE = CONFIG_FOLDER .. "/configs.json"
local hasFS = type(writefile) == "function"
    and type(readfile) == "function"
    and type(isfile) == "function"

local translations = {
    English = {
        player="PLAYER", visuals="VISUALS", esp="ESP", settings="SETTINGS",
        movement="MOVEMENT", abilities="ABILITIES",
        speed="WalkSpeed", jump="JumpPower", flyspeed="Fly Speed",
        fly="Fly", noclip="NoClip",
        infJump="Infinity Jump", infJumpMode="Jump mode",
        modeTap="Tap", modeHold="Hold",
        antiAfk="Anti-AFK",
        camera="CAMERA", fov="Field of View", freeCam="Free Cam",
        spectate="Spectate", stopSpectate="Return to self",
        playerList="Players on server", noPlayers="No other players",
        spectating="Spectating: %s",
        appearance="APPEARANCE", theme="Theme", language="Language",
        on="ON", off="OFF", reset="RESET", interface="Interface scale",
        espEnabled="Enable ESP", espPlayers="Players", espNPCs="NPCs",
        espFill="Fill opacity", espOutline="Outline opacity",
        espPalette="Color palette", espRainbow="Rainbow chams",
        espDescription="Highlight players and NPCs in this place.",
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
        player="ИГРОК", visuals="ВИЗУАЛЫ", esp="ESP", settings="НАСТРОЙКИ",
        movement="ПЕРЕДВИЖЕНИЕ", abilities="ВОЗМОЖНОСТИ",
        speed="Скорость ходьбы", jump="Сила прыжка",
        flyspeed="Скорость полёта", fly="Полёт", noclip="Ноуклип",
        infJump="Бесконечный прыжок", infJumpMode="Режим прыжка",
        modeTap="Нажатие", modeHold="Удержание",
        antiAfk="Анти-АФК",
        camera="КАМЕРА", fov="Угол обзора (FOV)", freeCam="Свободная камера",
        spectate="Наблюдение", stopSpectate="Вернуться к себе",
        playerList="Игроки на сервере", noPlayers="Других игроков нет",
        spectating="Наблюдаем за: %s",
        appearance="ОФОРМЛЕНИЕ", theme="Тема", language="Язык",
        on="ВКЛ", off="ВЫКЛ", reset="СБРОС", interface="Размер интерфейса",
        espEnabled="Включить ESP", espPlayers="Игроки", espNPCs="NPC",
        espFill="Непрозрачность заливки", espOutline="Непрозрачность контура",
        espPalette="Палитра цвета", espRainbow="Радужные чамсы",
        espDescription="Подсветка игроков и NPC в этом плейсе.",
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
    language="Russian", theme="Midnight", scale=0.8,
    speed=16, jump=50, flySpeed=80, flying=false, noclip=false,
    infJump=false, infJumpMode="Tap", antiAfk=false,
    fov=70, freeCam=false,
    espEnabled=false, espPlayers=true, espNPCs=true,
    espFillTransparency=0.45, espOutlineTransparency=0,
    espHue=0.56, espSat=0.85, espVal=1,
    espColor=Color3.fromHSV(0.56, 0.85, 1),
    espOutlineColor=Color3.fromRGB(255,255,255)
}

local function tr(key, ...)
    local text = (translations[state.language] and translations[state.language][key]) or key
    if select("#", ...) > 0 then
        return string.format(text, ...)
    end
    return text
end

local themes = {
    Midnight={"0D1017","151924","22293B","6C8CFF"},
    Crimson={"160B10","26111B","421B2C","FF4D6D"},
    Nebula={"0E0B1F","1A1536","2D245C","9D7BFF"},
    Cyberpunk={"120A1E","221238","3A1D5E","F15BB5"},
    Aurora={"091918","102B29","194744","4EF2C2"},
    Emerald={"091712","112B22","1B4737","4ADE80"},
    Solar={"1A1208","2E1F0E","4D3416","FBBF24"},
    Frosty={"0B1520","132436","1E3A54","7DD3FC"},
    Sakura={"1A0E17","2E1829","4D2644","F472B6"},
    Graphite={"0E1012","181B1F","282D34","CBD5E1"},
    Christmas={"0A1712","122920","2D1E24","E11D48"}
}

local function getColors()
    local c = themes[state.theme] or themes.Midnight
    return {
        bg=Color3.fromHex(c[1]),
        panel=Color3.fromHex(c[2]),
        card=Color3.fromHex(c[3]),
        accent=Color3.fromHex(c[4]),
        text=Color3.fromRGB(244,246,255),
        muted=Color3.fromRGB(148,156,178)
    }
end

local colors = getColors()

-- Реестр мгновенного обновления темы
local themeBindings = {}
local function registerTheme(obj, fn)
    table.insert(themeBindings, {obj = obj, fn = fn})
    fn(colors)
end

local gui = create("ScreenGui", {
    Name="ArtHUB", ResetOnSpawn=false, IgnoreGuiInset=true,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=80
}, playerGui)

local uiScale = create("UIScale", {Scale=state.scale}, gui)

-- === УВЕДОМЛЕНИЯ ===
local notifHolder = create("Frame", {
    Name="Notifications",
    AnchorPoint=Vector2.new(1, 0),
    Position=UDim2.new(1, -18, 0, 68),
    Size=UDim2.new(0, 310, 1, -86),
    BackgroundTransparency=1,
    ZIndex=120
}, gui)

create("UIListLayout", {
    Padding=UDim.new(0, 8),
    VerticalAlignment=Enum.VerticalAlignment.Top,
    HorizontalAlignment=Enum.HorizontalAlignment.Right,
    SortOrder=Enum.SortOrder.LayoutOrder
}, notifHolder)

local notifOrder = 0
local function notify(title, duration)
    duration = duration or 2.4
    notifOrder += 1

    local wrapper = create("Frame", {
        Size=UDim2.new(1, 0, 0, 52),
        BackgroundTransparency=1,
        LayoutOrder=notifOrder,
        ZIndex=120
    }, notifHolder)

    local card = create("Frame", {
        Size=UDim2.new(1, 0, 1, 0),
        Position=UDim2.new(1.18, 0, 0, 0),
        BackgroundColor3=colors.panel,
        BorderSizePixel=0,
        ClipsDescendants=true,
        ZIndex=121
    }, wrapper)
    round(card, 12)
    local cardStroke = stroke(card, colors.accent, 0.35, 1.2)
    registerTheme(card, function(c)
        tween(card, 0.18, {BackgroundColor3 = c.panel})
        cardStroke.Color = c.accent
    end)

    local barBg = create("Frame", {
        AnchorPoint=Vector2.new(0, 1),
        Position=UDim2.new(0, 0, 1, 0),
        Size=UDim2.new(1, 0, 0, 3),
        BackgroundColor3=colors.card,
        BorderSizePixel=0,
        ZIndex=122
    }, card)

    local barFill = create("Frame", {
        Size=UDim2.new(1, 0, 1, 0),
        BackgroundColor3=colors.accent,
        BorderSizePixel=0,
        ZIndex=123
    }, barBg)
    registerTheme(barFill, function(c) barFill.BackgroundColor3 = c.accent end)

    create("TextLabel", {
        Position=UDim2.fromOffset(14, 0),
        Size=UDim2.new(1, -28, 1, -3),
        BackgroundTransparency=1,
        Text=tostring(title),
        TextColor3=colors.text,
        Font=Enum.Font.GothamMedium,
        TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextTruncate=Enum.TextTruncate.AtEnd,
        ZIndex=122
    }, card)

    tween(card, 0.32, {Position=UDim2.new(0, 0, 0, 0)}, Enum.EasingStyle.Quint)
    tween(barFill, duration, {Size=UDim2.new(0, 0, 1, 0)}, Enum.EasingStyle.Linear)

    task.delay(duration, function()
        if not wrapper or not wrapper.Parent then return end
        tween(cardStroke, 0.2, {Transparency=1})
        local out = tween(card, 0.26, {Position=UDim2.new(1.18, 0, 0, 0)}, Enum.EasingStyle.Quint, Enum.EasingDirection.In)
        if out then
            out.Completed:Connect(function()
                if wrapper and wrapper.Parent then wrapper:Destroy() end
            end)
        end
    end)
end

-- === ГЛАВНОЕ ОКНО (С ОТСТУПОМ ОТ ТОПБАРА) ===
local main = create("Frame", {
    Name="Main",
    AnchorPoint=Vector2.new(0.5, 0.5),
    Position=UDim2.new(0.5, 22, 0.5, 18),
    Size=UDim2.fromOffset(820, 530),
    BackgroundColor3=colors.bg,
    BorderSizePixel=0,
    ClipsDescendants=true
}, gui)
round(main, 18)
local mainStroke = stroke(main, colors.accent, 0.55, 1.2)
registerTheme(main, function(c)
    tween(main, 0.18, {BackgroundColor3 = c.bg})
    tween(mainStroke, 0.18, {Color = c.accent})
end)

local header = create("Frame", {
    Size=UDim2.new(1, 0, 0, 62),
    BackgroundColor3=colors.panel,
    BorderSizePixel=0
}, main)
registerTheme(header, function(c) tween(header, 0.18, {BackgroundColor3 = c.panel}) end)

local accentBar = create("Frame", {
    AnchorPoint=Vector2.new(0, 1),
    Position=UDim2.new(0, 0, 1, 0),
    Size=UDim2.new(1, 0, 0, 1),
    BackgroundColor3=colors.accent,
    BackgroundTransparency=0.65,
    BorderSizePixel=0
}, header)
registerTheme(accentBar, function(c) accentBar.BackgroundColor3 = c.accent end)

create("TextLabel", {
    Position=UDim2.fromOffset(22, 0),
    Size=UDim2.new(0, 180, 1, 0),
    BackgroundTransparency=1,
    Text="ArtHUB",
    TextColor3=colors.text,
    Font=Enum.Font.GothamBold,
    TextSize=22,
    TextXAlignment=Enum.TextXAlignment.Left
}, header)

local minimize = create("TextButton", {
    AnchorPoint=Vector2.new(1, 0.5),
    Position=UDim2.new(1, -16, 0.5, 0),
    Size=UDim2.fromOffset(36, 36),
    BackgroundColor3=colors.card,
    Text="—",
    TextColor3=colors.text,
    Font=Enum.Font.GothamBold,
    TextSize=18,
    AutoButtonColor=false
}, header)
round(minimize, 10)
registerTheme(minimize, function(c) tween(minimize, 0.18, {BackgroundColor3 = c.card}) end)

local body = create("Frame", {
    Position=UDim2.fromOffset(14, 74),
    Size=UDim2.new(1, -28, 1, -88),
    BackgroundTransparency=1
}, main)

local sidebar = create("Frame", {
    Size=UDim2.new(0, 182, 1, 0),
    BackgroundColor3=colors.panel,
    BorderSizePixel=0
}, body)
round(sidebar, 14)
registerTheme(sidebar, function(c) tween(sidebar, 0.18, {BackgroundColor3 = c.panel}) end)

create("UIListLayout", {Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, sidebar)
create("UIPadding", {
    PaddingTop=UDim.new(0, 12), PaddingLeft=UDim.new(0, 10),
    PaddingRight=UDim.new(0, 10)
}, sidebar)

local content = create("Frame", {
    Position=UDim2.new(0, 194, 0, 0),
    Size=UDim2.new(1, -194, 1, 0),
    BackgroundTransparency=1
}, body)

local pages, navButtons, navLabels, navIndicators = {}, {}, {}, {}

local function makePage(name)
    local page = create("ScrollingFrame", {
        Name=name, Size=UDim2.fromScale(1, 1),
        BackgroundTransparency=1, BorderSizePixel=0,
        ScrollBarThickness=3, ScrollBarImageColor3=colors.accent,
        AutomaticCanvasSize=Enum.AutomaticSize.Y,
        CanvasSize=UDim2.new(), Visible=false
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
local settingsPage = makePage("Settings")

local currentPage = "Player"
local function refreshNavColors()
    for pageName, button in pairs(navButtons) do
        local selected = pageName == currentPage
        tween(button, 0.2, {BackgroundColor3 = selected and colors.card or Color3.fromRGB(0,0,0,0)})
        button.BackgroundTransparency = selected and 0.15 or 1
        navLabels[pageName].TextColor3 = selected and colors.text or colors.muted
        local bar = navIndicators[pageName]
        if bar then
            bar.BackgroundColor3 = colors.accent
            tween(bar, 0.22, {Size = selected and UDim2.new(0, 3, 0, 22) or UDim2.new(0, 0, 0, 0)})
        end
    end
end

local function switchPage(name)
    currentPage = name
    for pageName, page in pairs(pages) do
        page.Visible = pageName == name
    end
    refreshNavColors()
end

local function makeNav(name, key, order)
    local button = create("TextButton", {
        Name=name, Size=UDim2.new(1, 0, 0, 44),
        BackgroundColor3=colors.card, BackgroundTransparency=1,
        Text="", AutoButtonColor=false, LayoutOrder=order
    }, sidebar)
    round(button, 10)
    local bar = create("Frame", {
        AnchorPoint=Vector2.new(0, 0.5),
        Position=UDim2.new(0, 4, 0.5, 0),
        Size=UDim2.new(0, 0, 0, 0),
        BackgroundColor3=colors.accent,
        BorderSizePixel=0
    }, button)
    round(bar, 3)
    navIndicators[name] = bar

    local label = create("TextLabel", {
        Position=UDim2.fromOffset(16, 0),
        Size=UDim2.new(1, -24, 1, 0),
        BackgroundTransparency=1,
        Text=tr(key),
        TextColor3=colors.muted,
        Font=Enum.Font.GothamBold,
        TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left
    }, button)

    navButtons[name] = button
    navLabels[name] = label

    button.MouseButton1Click:Connect(function() switchPage(name) end)
    button.MouseEnter:Connect(function()
        if currentPage ~= name then
            tween(button, 0.14, {BackgroundTransparency=0.65})
        end
    end)
    button.MouseLeave:Connect(function()
        if currentPage ~= name then
            tween(button, 0.14, {BackgroundTransparency=1})
        end
    end)
end

makeNav("Player", "player", 1)
makeNav("Visuals", "visuals", 2)
makeNav("ESP", "esp", 3)
makeNav("Settings", "settings", 4)

local textObjects = {}
local function keyedLabel(parent, key, height, bold)
    local label = create("TextLabel", {
        Size=UDim2.new(1, 0, 0, height or 22),
        BackgroundTransparency=1,
        Text=tr(key),
        TextColor3=colors.text,
        Font=bold and Enum.Font.GothamBold or Enum.Font.GothamMedium,
        TextSize=bold and 11 or 13,
        TextXAlignment=Enum.TextXAlignment.Left,
        TextWrapped=true
    }, parent)
    table.insert(textObjects, {object=label, key=key})
    return label
end

local function section(parent, key)
    local box = create("Frame", {
        Size=UDim2.new(1, 0, 0, 48),
        AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=colors.panel,
        BorderSizePixel=0
    }, parent)
    round(box, 14)
    local s = stroke(box, colors.card, 0.5, 1)
    registerTheme(box, function(c)
        tween(box, 0.18, {BackgroundColor3 = c.panel})
        s.Color = c.card
    end)
    create("UIPadding", {
        PaddingTop=UDim.new(0, 12), PaddingBottom=UDim.new(0, 12),
        PaddingLeft=UDim.new(0, 14), PaddingRight=UDim.new(0, 14)
    }, box)
    create("UIListLayout", {Padding=UDim.new(0, 10), SortOrder=Enum.SortOrder.LayoutOrder}, box)
    local heading = keyedLabel(box, key, 20, true)
    heading.TextColor3 = colors.muted
    return box
end

local triggerAutoSave = function() end

local activeSlider
UserInputService.InputChanged:Connect(function(input)
    if activeSlider and (input.UserInputType==Enum.UserInputType.MouseMovement
        or input.UserInputType==Enum.UserInputType.Touch) then
        activeSlider(input.Position.X)
    end
end)
UserInputService.InputEnded:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1
        or input.UserInputType==Enum.UserInputType.Touch then
        if activeSlider then
            activeSlider = nil
            triggerAutoSave()
        end
    end
end)

local function makeSlider(parent, key, getValue, setValue, defaultValue, maxValue, minValue)
    minValue = minValue or 0
    maxValue = maxValue or 500
    local span = math.max(maxValue - minValue, 1)

    local row = create("Frame", {Size=UDim2.new(1, 0, 0, 64), BackgroundTransparency=1}, parent)
    keyedLabel(row, key, 22, false)

    local value = create("TextLabel", {
        Position=UDim2.new(1, -46, 0, 0), Size=UDim2.fromOffset(46, 22),
        BackgroundTransparency=1, Text=tostring(getValue()),
        TextColor3=colors.text, Font=Enum.Font.GothamBold,
        TextSize=12, TextXAlignment=Enum.TextXAlignment.Right
    }, row)

    local reset = create("TextButton", {
        Position=UDim2.new(1, -108, 0, 1), Size=UDim2.fromOffset(56, 20),
        BackgroundColor3=colors.card, Text=tr("reset"),
        TextColor3=colors.muted, Font=Enum.Font.GothamBold,
        TextSize=9, AutoButtonColor=false
    }, row)
    round(reset, 6)
    registerTheme(reset, function(c) tween(reset, 0.18, {BackgroundColor3 = c.card}) end)
    table.insert(textObjects, {object=reset, key="reset"})

    local track = create("Frame", {
        Position=UDim2.fromOffset(0, 38), Size=UDim2.new(1, 0, 0, 7),
        BackgroundColor3=colors.card, BorderSizePixel=0
    }, row)
    round(track, 8)
    registerTheme(track, function(c) track.BackgroundColor3 = c.card end)

    local fraction = math.clamp((getValue() - minValue) / span, 0, 1)
    local fill = create("Frame", {
        Size=UDim2.new(fraction, 0, 1, 0),
        BackgroundColor3=colors.accent, BorderSizePixel=0
    }, track)
    round(fill, 8)
    registerTheme(fill, function(c) fill.BackgroundColor3 = c.accent end)

    local knob = create("Frame", {
        AnchorPoint=Vector2.new(0.5, 0.5),
        Position=UDim2.new(fraction, 0, 0.5, 0),
        Size=UDim2.fromOffset(16, 16),
        BackgroundColor3=Color3.new(1, 1, 1)
    }, track)
    round(knob, 20)

    local function setUI(n)
        n = math.clamp(math.floor(n + 0.5), minValue, maxValue)
        setValue(n)
        value.Text = tostring(n)
        local f = (n - minValue) / span
        tween(fill, 0.08, {Size=UDim2.new(f, 0, 1, 0)})
        tween(knob, 0.08, {Position=UDim2.new(f, 0, 0.5, 0)})
    end

    local function update(x)
        local width = math.max(track.AbsoluteSize.X, 1)
        local alpha = math.clamp((x - track.AbsolutePosition.X) / width, 0, 1)
        setUI(minValue + alpha * span)
    end

    track.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            activeSlider = update
            update(input.Position.X)
        end
    end)

    reset.MouseButton1Click:Connect(function()
        setUI(defaultValue)
        triggerAutoSave()
    end)

    return {
        Set = function(n)
            n = math.clamp(math.floor(n + 0.5), minValue, maxValue)
            value.Text = tostring(n)
            local f = (n - minValue) / span
            fill.Size = UDim2.new(f, 0, 1, 0)
            knob.Position = UDim2.new(f, 0, 0.5, 0)
        end
    }
end

local function makeToggle(parent, key, callback, initial)
    local row = create("Frame", {Size=UDim2.new(1, 0, 0, 40), BackgroundTransparency=1}, parent)
    keyedLabel(row, key, 40, false)
    local enabled = initial == true

    local button = create("TextButton", {
        AnchorPoint=Vector2.new(1, 0.5),
        Position=UDim2.new(1, 0, 0.5, 0),
        Size=UDim2.fromOffset(74, 28),
        BackgroundColor3=enabled and colors.accent or colors.card,
        Text=enabled and tr("on") or tr("off"),
        TextColor3=colors.text,
        Font=Enum.Font.GothamBold,
        TextSize=10,
        AutoButtonColor=false
    }, row)
    round(button, 8)

    local function refresh()
        tween(button, 0.18, {BackgroundColor3 = enabled and colors.accent or colors.card})
        button.Text = enabled and tr("on") or tr("off")
    end

    registerTheme(button, function() refresh() end)

    button.MouseButton1Click:Connect(function()
        local wanted = not enabled
        local ok, err = pcall(callback, wanted)
        if ok then
            enabled = wanted
            refresh()
        else
            warn("[ArtHUB] " .. tostring(err))
        end
    end)

    return {
        Set = function(value)
            enabled = value == true
            refresh()
        end
    }
end

-- === АВТО-РЕГИСТРАЦИЯ КОНФИГОВ ===
local configSchema = {}
local configBindings = {}

local function bindState(key, defaultValue, opts)
    opts = opts or {}
    if state[key] == nil then state[key] = defaultValue end
    configSchema[key] = {
        get = function() return opts.get and opts.get() or state[key] end,
        set = function(raw)
            local val = raw
            if type(defaultValue) == "number" and type(val) == "number" then
                if opts.clampMin and opts.clampMax then
                    val = math.clamp(val, opts.clampMin, opts.clampMax)
                end
            elseif type(defaultValue) == "boolean" and type(val) ~= "boolean" then
                val = defaultValue
            elseif type(defaultValue) == "string" and type(val) ~= "string" then
                val = defaultValue
            end
            if opts.validate and not opts.validate(val) then return false end
            state[key] = val
            if opts.apply then opts.apply(val) end
            if configBindings[key] and configBindings[key].setUI then
                configBindings[key].setUI(val)
            end
            return true
        end
    }
end

local function bindToggle(parent, key, opts)
    opts = opts or {}
    local def = opts.default == true
    bindState(key, def, {validate = function(v) return type(v) == "boolean" end, apply = opts.onChange})
    local ctrl = makeToggle(parent, key, function(enabled)
        state[key] = enabled
        if opts.onChange then opts.onChange(enabled) end
        if opts.autoSave ~= false then triggerAutoSave() end
    end, state[key])
    configBindings[key] = {setUI = function(v) ctrl.Set(v == true) end}
    return ctrl
end

local function bindSlider(parent, key, opts)
    opts = opts or {}
    local minV, maxV, def = opts.min or 0, opts.max or 500, opts.default or 0
    bindState(key, def, {clampMin=minV, clampMax=maxV, apply=opts.onChange})
    local ctrl = makeSlider(parent, key, function() return state[key] end, function(v)
        state[key] = math.clamp(v, minV, maxV)
        if opts.onChange then opts.onChange(state[key]) end
    end, def, maxV, minV)
    configBindings[key] = {setUI = function(v) ctrl.Set(math.clamp(v, minV, maxV)) end}
    return ctrl
end

-- === PLAYER ===
local movement = section(playerPage, "movement")
local function getHumanoid()
    local char = player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local char = player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

bindSlider(movement, "speed", {default=16, min=0, max=500, onChange=function(v)
    local h = getHumanoid()
    if h and not state.flying then h.WalkSpeed = v end
end})

bindSlider(movement, "jump", {default=50, min=0, max=500, onChange=function(v)
    local h = getHumanoid()
    if h and not state.flying then h.UseJumpPower = true; h.JumpPower = v end
end})

bindSlider(movement, "flyspeed", {default=80, min=0, max=500})

local abilities = section(playerPage, "abilities")
local flightConnection, flightObjects = nil, {}
local oldAutoRotate, oldAnimateDisabled, flightCharacter

local function stopFlight()
    state.flying = false
    if flightConnection then flightConnection:Disconnect(); flightConnection = nil end
    for _, obj in ipairs(flightObjects) do if obj and obj.Parent then obj:Destroy() end end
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
            h.WalkSpeed = state.speed
            h.UseJumpPower = true
            h.JumpPower = state.jump
        end
    end
    oldAutoRotate, oldAnimateDisabled, flightCharacter = nil, nil, nil
end

local function startFlight()
    local char = player.Character
    local h = getHumanoid()
    local root = getRoot()
    if not char or not h or not root or h.Health <= 0 then return false end
    stopFlight()
    state.flying = true
    flightCharacter = char
    oldAutoRotate = h.AutoRotate
    h.AutoRotate = false
    local animate = char:FindFirstChild("Animate")
    if animate then oldAnimateDisabled = animate.Disabled; animate.Disabled = true end
    local att = create("Attachment", {}, root)
    table.insert(flightObjects, att)
    local vel = create("LinearVelocity", {Attachment0=att, RelativeTo=Enum.ActuatorRelativeTo.World, VectorVelocity=Vector3.zero, MaxForce=1e8}, root)
    table.insert(flightObjects, vel)
    local ori = create("AlignOrientation", {Attachment0=att, Mode=Enum.OrientationAlignmentMode.OneAttachment, Responsiveness=38, MaxTorque=1e8, RigidityEnabled=false}, root)
    table.insert(flightObjects, ori)
    local currentVel = Vector3.zero
    flightConnection = RunService.Heartbeat:Connect(function(dt)
        if not state.flying or not root.Parent or not h.Parent or h.Health <= 0 or player.Character ~= char then
            stopFlight(); return
        end
        local cam = workspace.CurrentCamera
        if not cam then return end
        h:ChangeState(Enum.HumanoidStateType.Physics)
        local cf = cam.CFrame
        local look, right = cf.LookVector, cf.RightVector
        local move = h.MoveDirection
        local flatF = Vector3.new(look.X, 0, look.Z)
        local flatR = Vector3.new(right.X, 0, right.Z)
        flatF = flatF.Magnitude > 0.001 and flatF.Unit or Vector3.new(0, 0, -1)
        flatR = flatR.Magnitude > 0.001 and flatR.Unit or Vector3.new(1, 0, 0)
        local dir = look * move:Dot(flatF) + right * move:Dot(flatR)
        if dir.Magnitude > 1 then dir = dir.Unit end
        currentVel = currentVel:Lerp(dir * state.flySpeed, 1 - math.exp(-22 * math.max(dt, 0)))
        vel.VectorVelocity = currentVel
        ori.CFrame = CFrame.lookAt(Vector3.zero, look, cf.UpVector)
    end)
    return true
end

local flyToggle = makeToggle(abilities, "fly", function(enabled)
    if enabled then
        if not startFlight() then error("Character is not ready") end
    else
        stopFlight()
    end
end)

local noclipConnection, oldCollision = nil, {}
local function stopNoClip()
    if noclipConnection then noclipConnection:Disconnect(); noclipConnection = nil end
    for part, orig in pairs(oldCollision) do
        if part and part.Parent then part.CanCollide = orig end
    end
    table.clear(oldCollision)
    state.noclip = false
end
local function startNoClip()
    stopNoClip()
    state.noclip = true
    noclipConnection = RunService.Stepped:Connect(function()
        local char = player.Character
        if not char then return end
        for _, part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                if oldCollision[part] == nil then oldCollision[part] = part.CanCollide end
                part.CanCollide = false
            end
        end
    end)
end
local noclipToggle = makeToggle(abilities, "noclip", function(enabled)
    if enabled then startNoClip() else stopNoClip() end
end)

-- INFINITY JUMP + РЕЖИМЫ (TAP / HOLD)
local infJumpConn, infJumpHoldConn, lastJumpTime, jumpHeld = nil, nil, 0, false
local function stopInfJump()
    if infJumpConn then infJumpConn:Disconnect(); infJumpConn = nil end
    if infJumpHoldConn then infJumpHoldConn:Disconnect(); infJumpHoldConn = nil end
    jumpHeld = false
end
local function performJump()
    local h = getHumanoid()
    if h and h.Health > 0 then
        h:ChangeState(Enum.HumanoidStateType.Jumping)
    end
end
local function startInfJump()
    stopInfJump()
    infJumpConn = UserInputService.JumpRequest:Connect(function()
        if not state.infJump then return end
        local now = os.clock()
        if now - lastJumpTime < 0.12 then return end
        lastJumpTime = now
        jumpHeld = true
        performJump()
    end)
    infJumpHoldConn = RunService.Heartbeat:Connect(function()
        if not state.infJump or state.infJumpMode ~= "Hold" then return end
        local h = getHumanoid()
        local spaceDown = UserInputService:IsKeyDown(Enum.KeyCode.Space)
        local isJumping = (h and h.Jump) or spaceDown or jumpHeld
        if isJumping then
            local now = os.clock()
            if now - lastJumpTime >= 0.15 then
                lastJumpTime = now
                performJump()
            end
        end
    end)
    UserInputService.InputEnded:Connect(function(input)
        if input.KeyCode == Enum.KeyCode.Space or input.UserInputType == Enum.UserInputType.Touch then
            jumpHeld = false
        end
    end)
end

local infJumpToggle = bindToggle(abilities, "infJump", {
    default = false,
    onChange = function(enabled)
        if enabled then startInfJump() else stopInfJump() end
    end
})

local modeRow = create("Frame", {Size=UDim2.new(1, 0, 0, 36), BackgroundTransparency=1}, abilities)
keyedLabel(modeRow, "infJumpMode", 36, false)
local modeBtn = create("TextButton", {
    AnchorPoint=Vector2.new(1, 0.5), Position=UDim2.new(1, 0, 0.5, 0),
    Size=UDim2.fromOffset(104, 28), BackgroundColor3=colors.card,
    Text="", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=10, AutoButtonColor=false
}, modeRow)
round(modeBtn, 8)
registerTheme(modeBtn, function(c) tween(modeBtn, 0.18, {BackgroundColor3 = c.card}) end)

local function refreshJumpModeText()
    modeBtn.Text = state.infJumpMode == "Hold" and tr("modeHold") or tr("modeTap")
end
refreshJumpModeText()

bindState("infJumpMode", "Tap", {
    validate = function(v) return v == "Tap" or v == "Hold" end,
    apply = refreshJumpModeText
})
modeBtn.MouseButton1Click:Connect(function()
    state.infJumpMode = state.infJumpMode == "Tap" and "Hold" or "Tap"
    refreshJumpModeText()
    triggerAutoSave()
end)

-- ANTI-AFK
local antiAfkConn
local function stopAntiAfk()
    if antiAfkConn then antiAfkConn:Disconnect(); antiAfkConn = nil end
end
local function startAntiAfk()
    stopAntiAfk()
    antiAfkConn = player.Idled:Connect(function()
        if not state.antiAfk then return end
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
        end)
    end)
end
bindToggle(abilities, "antiAfk", {
    default = false,
    onChange = function(enabled)
        if enabled then startAntiAfk() else stopAntiAfk() end
    end
})

-- === VISUALS (ИСПРАВЛЕННЫЙ FREE CAM + FOV + SPECTATE) ===
local cameraSection = section(visualsPage, "camera")

local function applyFOV(v)
    local cam = workspace.CurrentCamera
    if cam then cam.FieldOfView = v end
end
bindSlider(cameraSection, "fov", {default=70, min=30, max=120, onChange=applyFOV})

local freeCamConn, freeCamToggle = nil, nil
local freeCamPos, freeCamYaw, freeCamPitch = nil, 0, 0
local spectateTarget, stopSpectate, refreshSpectateList = nil, nil, nil

local function stopFreeCam()
    state.freeCam = false
    if freeCamConn then freeCamConn:Disconnect(); freeCamConn = nil end
    freeCamPos = nil
    local cam = workspace.CurrentCamera
    if cam then
        cam.CameraType = Enum.CameraType.Custom
        local h = getHumanoid()
        if h then cam.CameraSubject = h end
        cam.FieldOfView = state.fov
    end
end

local function startFreeCam()
    local cam = workspace.CurrentCamera
    if not cam then return false end
    if stopSpectate then stopSpectate() end
    state.freeCam = true

    local cf = cam.CFrame
    freeCamPos = cf.Position
    freeCamYaw, freeCamPitch = cf:ToEulerAnglesYXZ()
    cam.CameraType = Enum.CameraType.Scriptable

    freeCamConn = RunService.RenderStepped:Connect(function(dt)
        if not state.freeCam then stopFreeCam(); return end
        local camera = workspace.CurrentCamera
        if not camera then return end
        camera.CameraType = Enum.CameraType.Scriptable
        camera.FieldOfView = state.fov

        -- Плавное вращение через текущий LookVector без переворота
        local curLook = camera.CFrame.LookVector
        local targetYaw = math.atan2(-curLook.X, -curLook.Z)
        local targetPitch = math.asin(math.clamp(curLook.Y, -0.92, 0.92))
        if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then
            freeCamYaw = targetYaw
            freeCamPitch = targetPitch
        else
            freeCamYaw = freeCamYaw + (targetYaw - freeCamYaw) * math.min(1, dt * 10)
            freeCamPitch = freeCamPitch + (targetPitch - freeCamPitch) * math.min(1, dt * 10)
        end

        local rotCF = CFrame.fromEulerAnglesYXZ(freeCamPitch, freeCamYaw, 0)
        local forward = Vector3.new(rotCF.LookVector.X, 0, rotCF.LookVector.Z)
        forward = forward.Magnitude > 0.001 and forward.Unit or Vector3.new(0, 0, -1)
        local right = Vector3.new(rotCF.RightVector.X, 0, rotCF.RightVector.Z)
        right = right.Magnitude > 0.001 and right.Unit or Vector3.new(1, 0, 0)

        local move = Vector3.zero
        local h = getHumanoid()
        if h then move = h.MoveDirection end

        local vert = 0
        if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then vert += 1 end
        if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then vert -= 1 end

        local speed = math.max(state.flySpeed, 36)
        local dir = forward * (-move.Z) + right * move.X + Vector3.new(0, vert, 0)
        if dir.Magnitude > 1 then dir = dir.Unit end

        freeCamPos = freeCamPos + dir * speed * math.max(dt, 0)
        local targetCF = CFrame.new(freeCamPos) * rotCF
        camera.CFrame = camera.CFrame:Lerp(targetCF, math.min(1, dt * 18))
    end)
    return true
end

freeCamToggle = bindToggle(cameraSection, "freeCam", {
    default = false,
    autoSave = false,
    onChange = function(enabled)
        if enabled then
            if not startFreeCam() then error("Camera is not ready") end
        else
            stopFreeCam()
        end
    end
})

local spectateSection = section(visualsPage, "spectate")
local spectateStatus = create("TextLabel", {
    Size=UDim2.new(1, 0, 0, 20), BackgroundTransparency=1,
    Text=tr("spectate"), TextColor3=colors.accent,
    Font=Enum.Font.GothamBold, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left
}, spectateSection)
registerTheme(spectateStatus, function(c) spectateStatus.TextColor3 = c.accent end)

local stopSpectateBtn = create("TextButton", {
    Size=UDim2.new(1, 0, 0, 34), BackgroundColor3=colors.card,
    Text=tr("stopSpectate"), TextColor3=colors.text,
    Font=Enum.Font.GothamBold, TextSize=11, AutoButtonColor=false
}, spectateSection)
round(stopSpectateBtn, 8)
registerTheme(stopSpectateBtn, function(c) tween(stopSpectateBtn, 0.18, {BackgroundColor3 = c.card}) end)
table.insert(textObjects, {object=stopSpectateBtn, key="stopSpectate"})

keyedLabel(spectateSection, "playerList", 18, true).TextColor3 = colors.muted

local playerListFrame = create("Frame", {
    Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1
}, spectateSection)
create("UIListLayout", {Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, playerListFrame)

stopSpectate = function()
    spectateTarget = nil
    spectateStatus.Text = tr("spectate")
    local cam = workspace.CurrentCamera
    if cam and not state.freeCam then
        cam.CameraType = Enum.CameraType.Custom
        local h = getHumanoid()
        if h then cam.CameraSubject = h end
    end
    if refreshSpectateList then refreshSpectateList() end
end

local function startSpectate(targetPlayer)
    if not targetPlayer or targetPlayer == player then return end
    if state.freeCam then freeCamToggle.Set(false); stopFreeCam() end
    spectateTarget = targetPlayer
    spectateStatus.Text = tr("spectating", targetPlayer.DisplayName or targetPlayer.Name)
    local cam = workspace.CurrentCamera
    local hum = targetPlayer.Character and targetPlayer.Character:FindFirstChildOfClass("Humanoid")
    if cam and hum then
        cam.CameraType = Enum.CameraType.Custom
        cam.CameraSubject = hum
    end
    if refreshSpectateList then refreshSpectateList() end
end

stopSpectateBtn.MouseButton1Click:Connect(stopSpectate)

refreshSpectateList = function()
    for _, child in ipairs(playerListFrame:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then child:Destroy() end
    end
    local list = {}
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= player then table.insert(list, p) end
    end
    table.sort(list, function(a, b) return a.Name:lower() < b.Name:lower() end)
    if #list == 0 then
        create("TextLabel", {
            Size=UDim2.new(1, 0, 0, 28), BackgroundTransparency=1,
            Text=tr("noPlayers"), TextColor3=colors.muted,
            Font=Enum.Font.Gotham, TextSize=12, TextXAlignment=Enum.TextXAlignment.Left
        }, playerListFrame)
        return
    end
    for i, p in ipairs(list) do
        local selected = spectateTarget == p
        local btn = create("TextButton", {
            Size=UDim2.new(1, 0, 0, 34),
            BackgroundColor3=selected and colors.accent or colors.card,
            Text=(p.DisplayName ~= p.Name) and (p.DisplayName .. " (@" .. p.Name .. ")") or p.Name,
            TextColor3=colors.text, Font=Enum.Font.GothamBold,
            TextSize=11, LayoutOrder=i, AutoButtonColor=false
        }, playerListFrame)
        round(btn, 8)
        btn.MouseButton1Click:Connect(function()
            if spectateTarget == p then stopSpectate() else startSpectate(p) end
        end)
    end
end

Players.PlayerAdded:Connect(refreshSpectateList)
Players.PlayerRemoving:Connect(function(p)
    if spectateTarget == p then stopSpectate() end
    refreshSpectateList()
end)

RunService.RenderStepped:Connect(function()
    local cam = workspace.CurrentCamera
    if not cam then return end
    if spectateTarget and not state.freeCam then
        local hum = spectateTarget.Character and spectateTarget.Character:FindFirstChildOfClass("Humanoid")
        if hum and cam.CameraSubject ~= hum then
            cam.CameraType = Enum.CameraType.Custom
            cam.CameraSubject = hum
        end
    elseif not state.freeCam and cam.FieldOfView ~= state.fov then
        cam.FieldOfView = state.fov
    end
end)

-- === ESP (КОМПАКТНАЯ HSV-ПАЛИТРА) ===
local espCard = section(espPage, "esp")
keyedLabel(espCard, "espDescription", 28, false)

local espHighlights = {}
local rainbowEnabled, rainbowConn = false, nil

local function isPlayerCharacter(model)
    return Players:GetPlayerFromCharacter(model) ~= nil
end
local function validESPModel(model)
    if not model or not model:IsA("Model") or model == player.Character then return false end
    if not model:FindFirstChildOfClass("Humanoid") then return false end
    return isPlayerCharacter(model) and state.espPlayers or state.espNPCs
end
local function updateHighlight(model)
    local h = espHighlights[model]
    if not h then return end
    h.Enabled = state.espEnabled
    h.FillColor = state.espColor
    h.OutlineColor = state.espOutlineColor
    h.FillTransparency = state.espFillTransparency
    h.OutlineTransparency = state.espOutlineTransparency
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
end
local function addESP(model)
    if not state.espEnabled or not validESPModel(model) or espHighlights[model] then return end
    local h = Instance.new("Highlight")
    h.Name = "ArtHUB_ESP"
    h.Adornee = model
    h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
    h.FillColor = state.espColor
    h.OutlineColor = state.espOutlineColor
    h.FillTransparency = state.espFillTransparency
    h.OutlineTransparency = state.espOutlineTransparency
    h.Parent = model
    espHighlights[model] = h
end
local function removeESP(model)
    local h = espHighlights[model]
    if h then h:Destroy(); espHighlights[model] = nil end
end
local function clearESP()
    for m, h in pairs(espHighlights) do if h then h:Destroy() end; espHighlights[m] = nil end
end
local function scanESP()
    for _, obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and validESPModel(obj) then addESP(obj) end
    end
end
local function refreshESP()
    if not state.espEnabled then clearESP(); return end
    for m in pairs(espHighlights) do
        if not m.Parent or not validESPModel(m) then removeESP(m) else updateHighlight(m) end
    end
    scanESP()
end

bindToggle(espCard, "espEnabled", {default=false, onChange=refreshESP})
bindToggle(espCard, "espPlayers", {default=true, onChange=refreshESP})
bindToggle(espCard, "espNPCs", {default=true, onChange=refreshESP})

bindState("espFillTransparency", 0.45, {clampMin=0, clampMax=1, apply=function()
    for m in pairs(espHighlights) do updateHighlight(m) end
end})
local espFillSlider = makeSlider(espCard, "espFill", function()
    return math.floor((1 - state.espFillTransparency) * 100)
end, function(v)
    state.espFillTransparency = 1 - v / 100
    for m in pairs(espHighlights) do updateHighlight(m) end
end, 55, 100)
configBindings.espFillTransparency = {setUI=function(v) espFillSlider.Set(math.floor((1 - v) * 100)) end}

bindState("espOutlineTransparency", 0, {clampMin=0, clampMax=1, apply=function()
    for m in pairs(espHighlights) do updateHighlight(m) end
end})
local espOutlineSlider = makeSlider(espCard, "espOutline", function()
    return math.floor((1 - state.espOutlineTransparency) * 100)
end, function(v)
    state.espOutlineTransparency = 1 - v / 100
    for m in pairs(espHighlights) do updateHighlight(m) end
end, 100, 100)
configBindings.espOutlineTransparency = {setUI=function(v) espOutlineSlider.Set(math.floor((1 - v) * 100)) end}

keyedLabel(espCard, "espPalette", 20, true).TextColor3 = colors.muted

local paletteBox = create("Frame", {
    Size=UDim2.new(1, 0, 0, 56), BackgroundColor3=colors.card, BorderSizePixel=0
}, espCard)
round(paletteBox, 10)
registerTheme(paletteBox, function(c) paletteBox.BackgroundColor3 = c.card end)

local swatch = create("Frame", {
    AnchorPoint=Vector2.new(0, 0.5), Position=UDim2.fromOffset(10, 0),
    Size=UDim2.fromOffset(36, 36), BackgroundColor3=state.espColor, BorderSizePixel=0
}, paletteBox)
round(swatch, 8)
stroke(swatch, Color3.new(1,1,1), 0.4, 1.2)

local hueBar = create("Frame", {
    Position=UDim2.fromOffset(56, 10), Size=UDim2.new(1, -68, 0, 14),
    BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0
}, paletteBox)
round(hueBar, 6)
create("UIGradient", {
    Color=ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromHSV(0,1,1)),
        ColorSequenceKeypoint.new(0.17, Color3.fromHSV(0.17,1,1)),
        ColorSequenceKeypoint.new(0.33, Color3.fromHSV(0.33,1,1)),
        ColorSequenceKeypoint.new(0.5, Color3.fromHSV(0.5,1,1)),
        ColorSequenceKeypoint.new(0.67, Color3.fromHSV(0.67,1,1)),
        ColorSequenceKeypoint.new(0.83, Color3.fromHSV(0.83,1,1)),
        ColorSequenceKeypoint.new(1, Color3.fromHSV(1,1,1))
    })
}, hueBar)
local hueKnob = create("Frame", {
    AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.new(state.espHue, 0, 0.5, 0),
    Size=UDim2.fromOffset(10, 18), BackgroundColor3=Color3.new(1,1,1)
}, hueBar)
round(hueKnob, 4)

local satBar = create("Frame", {
    Position=UDim2.fromOffset(56, 32), Size=UDim2.new(1, -68, 0, 14),
    BackgroundColor3=Color3.new(1,1,1), BorderSizePixel=0
}, paletteBox)
round(satBar, 6)
local satGrad = create("UIGradient", {
    Color=ColorSequence.new(Color3.new(1,1,1), Color3.fromHSV(state.espHue, 1, 1))
}, satBar)
local satKnob = create("Frame", {
    AnchorPoint=Vector2.new(0.5, 0.5), Position=UDim2.new(state.espSat, 0, 0.5, 0),
    Size=UDim2.fromOffset(10, 18), BackgroundColor3=Color3.new(1,1,1)
}, satBar)
round(satKnob, 4)

local function syncPaletteUI()
    state.espColor = Color3.fromHSV(state.espHue, state.espSat, state.espVal)
    swatch.BackgroundColor3 = state.espColor
    hueKnob.Position = UDim2.new(state.espHue, 0, 0.5, 0)
    satKnob.Position = UDim2.new(state.espSat, 0, 0.5, 0)
    satGrad.Color = ColorSequence.new(Color3.new(1,1,1), Color3.fromHSV(state.espHue, 1, 1))
    for m in pairs(espHighlights) do updateHighlight(m) end
end

hueBar.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        activeSlider = function(x)
            state.espHue = math.clamp((x - hueBar.AbsolutePosition.X) / math.max(hueBar.AbsoluteSize.X, 1), 0, 1)
            syncPaletteUI()
        end
        activeSlider(input.Position.X)
    end
end)

satBar.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
        activeSlider = function(x)
            state.espSat = math.clamp((x - satBar.AbsolutePosition.X) / math.max(satBar.AbsoluteSize.X, 1), 0, 1)
            syncPaletteUI()
        end
        activeSlider(input.Position.X)
    end
end)

bindState("espHue", 0.56, {clampMin=0, clampMax=1, apply=syncPaletteUI})
bindState("espSat", 0.85, {clampMin=0, clampMax=1, apply=syncPaletteUI})

local function setRainbowState(enabled)
    rainbowEnabled = enabled
    if rainbowConn then rainbowConn:Disconnect(); rainbowConn = nil end
    if enabled then
        rainbowConn = RunService.RenderStepped:Connect(function()
            state.espHue = (os.clock() * 0.14) % 1
            syncPaletteUI()
        end)
    end
end

local espRainbowToggle = makeToggle(espCard, "espRainbow", function(enabled)
    setRainbowState(enabled)
    triggerAutoSave()
end, false)
bindState("espRainbow", false, {get=function() return rainbowEnabled end, apply=function(v)
    espRainbowToggle.Set(v == true); setRainbowState(v == true)
end})

workspace.DescendantAdded:Connect(function(obj)
    if obj:IsA("Humanoid") then
        task.delay(0.2, function()
            local m = obj.Parent
            if m and m:IsA("Model") then addESP(m) end
        end)
    end
end)
workspace.DescendantRemoving:Connect(function(obj)
    if obj:IsA("Model") then removeESP(obj) end
end)

local function connectESPPlayer(p)
    if p == player then return end
    p.CharacterAdded:Connect(function(c) task.wait(0.35); addESP(c) end)
    p.CharacterRemoving:Connect(removeESP)
    if p.Character then addESP(p.Character) end
end
for _, p in ipairs(Players:GetPlayers()) do connectESPPlayer(p) end
Players.PlayerAdded:Connect(connectESPPlayer)
Players.PlayerRemoving:Connect(function(p) if p.Character then removeESP(p.Character) end end)

-- === SETTINGS ===
local appearance = section(settingsPage, "appearance")
keyedLabel(appearance, "theme", 20, true)
local themeGrid = create("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1}, appearance)
create("UIGridLayout", {CellSize=UDim2.new(0.25, -6, 0, 56), CellPadding=UDim2.fromOffset(8, 8), SortOrder=Enum.SortOrder.LayoutOrder}, themeGrid)

local themeButtons = {}
local function updateTheme()
    colors = getColors()
    for _, item in ipairs(themeBindings) do
        if item.obj and item.obj.Parent then
            pcall(item.fn, colors)
        end
    end
    refreshNavColors()
    for name, btn in pairs(themeButtons) do
        local selected = name == state.theme
        local s = btn:FindFirstChildOfClass("UIStroke")
        if s then
            tween(s, 0.18, {Color = selected and Color3.new(1,1,1) or Color3.fromHex(themes[name][4]), Transparency = selected and 0 or 0.55})
        end
    end
end

bindState("theme", "Midnight", {validate=function(v) return themes[v] ~= nil end, apply=updateTheme})

local themeNames = {}
for name in pairs(themes) do table.insert(themeNames, name) end
table.sort(themeNames)
for i, name in ipairs(themeNames) do
    local c = themes[name]
    local btn = create("TextButton", {
        Name=name, LayoutOrder=i, BackgroundColor3=Color3.fromHex(c[1]),
        Text="", AutoButtonColor=false
    }, themeGrid)
    round(btn, 10)
    stroke(btn, Color3.fromHex(c[4]), 0.55, 1.2)
    create("TextLabel", {
        Position=UDim2.fromOffset(8, 0), Size=UDim2.new(1, -16, 1, 0),
        BackgroundTransparency=1, Text=name, TextColor3=Color3.new(1,1,1),
        Font=Enum.Font.GothamBold, TextSize=10, TextXAlignment=Enum.TextXAlignment.Left
    }, btn)
    themeButtons[name] = btn
    btn.MouseButton1Click:Connect(function()
        state.theme = name
        updateTheme()
        triggerAutoSave()
    end)
end

local languageSection = section(settingsPage, "language")
local languageButton = create("TextButton", {
    Size=UDim2.new(1, 0, 0, 38), BackgroundColor3=colors.card,
    Text="Русский", TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=12, AutoButtonColor=false
}, languageSection)
round(languageButton, 8)
registerTheme(languageButton, function(c) tween(languageButton, 0.18, {BackgroundColor3 = c.card}) end)

local function refreshLanguage()
    for _, item in ipairs(textObjects) do
        if item.object and item.object.Parent then
            if item.object:IsA("TextBox") then
                item.object.PlaceholderText = tr(item.key)
            else
                item.object.Text = tr(item.key)
            end
        end
    end
    navLabels.Player.Text = tr("player")
    navLabels.Visuals.Text = tr("visuals")
    navLabels.ESP.Text = tr("esp")
    navLabels.Settings.Text = tr("settings")
    languageButton.Text = state.language == "Russian" and "Русский" or "English"
    refreshJumpModeText()
    refreshSpectateList()
end

bindState("language", "Russian", {validate=function(v) return v=="Russian" or v=="English" end, apply=refreshLanguage})
languageButton.MouseButton1Click:Connect(function()
    state.language = state.language == "Russian" and "English" or "Russian"
    refreshLanguage()
    triggerAutoSave()
end)

local scaleSection = section(settingsPage, "interface")
local function fitScale()
    local cam = workspace.CurrentCamera
    if not cam then return end
    local vp = cam.ViewportSize
    local maxScale = UserInputService.TouchEnabled and 0.78 or 1
    uiScale.Scale = math.clamp(math.min(state.scale, (vp.X - 40) / 820, (vp.Y - 60) / 530), 0.35, maxScale)
end
bindSlider(scaleSection, "interface", {default=80, min=40, max=100, onChange=function(v)
    state.scale = v / 100
    fitScale()
end})

-- === CONFIGS ===
local function captureConfig()
    local snap = {}
    for k, entry in pairs(configSchema) do
        if k ~= "freeCam" then
            snap[k] = entry.get()
        end
    end
    return snap
end

local configs = {Default = captureConfig()}
local selectedConfig = "Default"
local autoSaveEnabled, autoLoadEnabled = true, true

local function saveConfigsToDisk()
    if not hasFS then return end
    pcall(function()
        if type(isfolder)=="function" and type(makefolder)=="function" and not isfolder(CONFIG_FOLDER) then
            makefolder(CONFIG_FOLDER)
        end
        writefile(CONFIG_FILE, HttpService:JSONEncode({
            selectedConfig=selectedConfig, autoSaveEnabled=autoSaveEnabled,
            autoLoadEnabled=autoLoadEnabled, configs=configs
        }))
    end)
end

local function loadConfigsFromDisk()
    if not hasFS then return end
    pcall(function()
        if not isfile(CONFIG_FILE) then return end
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

triggerAutoSave = function()
    if autoSaveEnabled and configs[selectedConfig] then
        configs[selectedConfig] = captureConfig()
        saveConfigsToDisk()
    end
end

local configSection = section(settingsPage, "configs")
local configNameBox = create("TextBox", {
    Size=UDim2.new(1, 0, 0, 38), BackgroundColor3=colors.card,
    Text="", PlaceholderText=tr("configName"), PlaceholderColor3=colors.muted,
    TextColor3=colors.text, Font=Enum.Font.Gotham, TextSize=12, ClearTextOnFocus=false
}, configSection)
round(configNameBox, 8)
create("UIPadding", {PaddingLeft=UDim.new(0, 10), PaddingRight=UDim.new(0, 10)}, configNameBox)
registerTheme(configNameBox, function(c) configNameBox.BackgroundColor3 = c.card end)
table.insert(textObjects, {object=configNameBox, key="configName"})

local configList = create("Frame", {Size=UDim2.new(1, 0, 0, 0), AutomaticSize=Enum.AutomaticSize.Y, BackgroundTransparency=1}, configSection)
create("UIListLayout", {Padding=UDim.new(0, 6), SortOrder=Enum.SortOrder.LayoutOrder}, configList)

local function applyConfig(data, name, showNotif)
    if type(data) ~= "table" then return end
    if showNotif then notify(tr("notifLoadingConfig", name or selectedConfig), 1.4) end
    for k, entry in pairs(configSchema) do
        if k ~= "freeCam" and data[k] ~= nil then
            entry.set(data[k])
        end
    end
    syncPaletteUI()
    refreshESP()
    updateTheme()
    refreshLanguage()
    fitScale()
    if showNotif then
        task.delay(0.3, function() notify(tr("notifConfigLoaded", name or selectedConfig), 2.0) end)
    end
end

local function refreshConfigList()
    for _, child in ipairs(configList:GetChildren()) do
        if child:IsA("TextButton") then child:Destroy() end
    end
    local names = {}
    for k in pairs(configs) do table.insert(names, k) end
    table.sort(names)
    for i, name in ipairs(names) do
        local btn = create("TextButton", {
            Size=UDim2.new(1, 0, 0, 32),
            BackgroundColor3=name==selectedConfig and colors.accent or colors.card,
            Text=name, TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=11, LayoutOrder=i, AutoButtonColor=false
        }, configList)
        round(btn, 8)
        btn.MouseButton1Click:Connect(function()
            selectedConfig = name
            refreshConfigList()
            saveConfigsToDisk()
            applyConfig(configs[name], name, true)
        end)
    end
end

local function cfgBtn(key, cb)
    local btn = create("TextButton", {
        Size=UDim2.new(1, 0, 0, 36), BackgroundColor3=colors.card,
        Text=tr(key), TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=10, AutoButtonColor=false
    }, configSection)
    round(btn, 8)
    registerTheme(btn, function(c) tween(btn, 0.18, {BackgroundColor3 = c.card}) end)
    table.insert(textObjects, {object=btn, key=key})
    btn.MouseButton1Click:Connect(cb)
end

cfgBtn("createConfig", function()
    local name = configNameBox.Text:match("^%s*(.-)%s*$")
    if name == "" or #name > 32 then return end
    configs[name] = configs[name] or captureConfig()
    selectedConfig = name
    configNameBox.Text = ""
    refreshConfigList()
    saveConfigsToDisk()
    notify(tr("notifConfigCreated", name), 1.8)
end)
cfgBtn("manualSave", function()
    configs[selectedConfig] = captureConfig()
    saveConfigsToDisk()
    notify(tr("notifConfigSaved", selectedConfig), 1.8)
end)
cfgBtn("manualLoad", function()
    if configs[selectedConfig] then applyConfig(configs[selectedConfig], selectedConfig, true) end
end)
cfgBtn("deleteConfig", function()
    if selectedConfig == "Default" or not configs[selectedConfig] then return end
    local del = selectedConfig
    configs[selectedConfig] = nil
    selectedConfig = "Default"
    refreshConfigList()
    saveConfigsToDisk()
    notify(tr("notifConfigDeleted", del), 1.8)
end)

makeToggle(configSection, "saveConfig", function(e) autoSaveEnabled = e; saveConfigsToDisk() end, autoSaveEnabled)
makeToggle(configSection, "loadConfig", function(e) autoLoadEnabled = e; saveConfigsToDisk() end, autoLoadEnabled)

refreshConfigList()
if autoLoadEnabled then applyConfig(configs[selectedConfig], selectedConfig, true) end

-- === DRAG & LAUNCHER ===
do
    local dragging, dragStart, startPos = false, nil, nil
    header.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1 or input.UserInputType==Enum.UserInputType.Touch then
            dragging = true; dragStart = input.Position; startPos = main.Position
            input.Changed:Connect(function() if input.UserInputState==Enum.UserInputState.End then dragging = false end end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement or input.UserInputType==Enum.UserInputType.Touch) then
            local delta = input.Position - dragStart
            main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
        end
    end)
end

local launcher = create("TextButton", {
    Name="ArtHUB_Launcher", AnchorPoint=Vector2.new(0, 0.5),
    Position=UDim2.new(0, 16, 0.5, 0), Size=UDim2.fromOffset(132, 44),
    BackgroundColor3=colors.panel, Text="+  ArtHUB",
    TextColor3=colors.text, Font=Enum.Font.GothamBold, TextSize=14, Visible=false, AutoButtonColor=false
}, gui)
round(launcher, 12)
local launcherStroke = stroke(launcher, colors.accent, 0.4, 1.2)
registerTheme(launcher, function(c)
    tween(launcher, 0.18, {BackgroundColor3 = c.panel})
    launcherStroke.Color = c.accent
end)

minimize.MouseButton1Click:Connect(function()
    tween(main, 0.18, {Position=UDim2.new(main.Position.X.Scale, main.Position.X.Offset, main.Position.Y.Scale, main.Position.Y.Offset + 24)})
    task.delay(0.18, function() main.Visible = false; launcher.Visible = true end)
end)
launcher.MouseButton1Click:Connect(function()
    launcher.Visible = false; main.Visible = true; fitScale()
    main.Position = UDim2.new(0.5, 22, 0.5, 36)
    tween(main, 0.25, {Position=UDim2.new(0.5, 22, 0.5, 18)})
end)

player.CharacterAdded:Connect(function(char)
    stopFlight(); stopNoClip(); stopInfJump(); stopFreeCam()
    flyToggle.Set(false); noclipToggle.Set(false); infJumpToggle.Set(false); freeCamToggle.Set(false)
    task.defer(function()
        local h = char:WaitForChild("Humanoid", 10)
        if h then h.WalkSpeed = state.speed; h.UseJumpPower = true; h.JumpPower = state.jump end
        applyFOV(state.fov)
    end)
end)

switchPage("Player")
updateTheme()
refreshLanguage()
syncPaletteUI()
applyFOV(state.fov)
fitScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)
end

print("ArtHUB loaded successfully")