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

local function stroke(obj, color, transparency)
    return create("UIStroke", {
        Color = color, Transparency = transparency or 0.65, Thickness = 1
    }, obj)
end

local function tween(obj, duration, props, style, dir)
    local t = TweenService:Create(
        obj,
        TweenInfo.new(
            duration,
            style or Enum.EasingStyle.Quart,
            dir or Enum.EasingDirection.Out
        ),
        props
    )
    t:Play()
    return t
end

-- === ПРОВЕРКА ФАЙЛОВОЙ СИСТЕМЫ (ДЛЯ ARCEUS X NEO) ===
local CONFIG_FOLDER = "ArtHUB"
local CONFIG_FILE = CONFIG_FOLDER .. "/configs.json"
local hasFS = type(writefile) == "function"
    and type(readfile) == "function"
    and type(isfile) == "function"

local translations = {
    English = {
        player="PLAYER", visuals="VISUALS", esp="ESP", settings="SETTING",
        movement="MOVEMENT", abilities="ABILITIES",
        speed="WalkSpeed", jump="JumpPower", flyspeed="Fly Speed",
        fly="Fly", noclip="NoClip", infJump="Infinity Jump", antiAfk="Anti-AFK",
        camera="CAMERA", fov="Field of View", freeCam="Free Cam",
        spectate="Spectate", stopSpectate="Stop spectating",
        playerList="Players on server", noPlayers="No other players",
        spectating="Spectating: %s",
        appearance="APPEARANCE",
        theme="Choose your theme", language="Language",
        on="ON", off="OFF", reset="RESET", interface="Interface scale",
        espPlayers="Players", espNPCs="NPCs",
        espFill="Fill opacity", espOutline="Outline opacity",
        espColors="ESP colors", espRainbow="Rainbow chams",
        espDescription="Highlight players and NPCs in this experience.",
        configs="CONFIGS",
        configName="Config name",
        createConfig="CREATE CONFIG",
        manualSave="SAVE CONFIG",
        manualLoad="LOAD CONFIG",
        saveConfig="AUTOSAVE",
        loadConfig="AUTOLOAD",
        deleteConfig="DELETE CONFIG",
        selectConfig="Select config",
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
        infJump="Бесконечный прыжок", antiAfk="Анти-АФК",
        camera="КАМЕРА", fov="Угол обзора (FOV)", freeCam="Свободная камера",
        spectate="Наблюдение", stopSpectate="Вернуться к себе",
        playerList="Игроки на сервере", noPlayers="Других игроков нет",
        spectating="Наблюдаем за: %s",
        appearance="ОФОРМЛЕНИЕ", theme="Выбери тему",
        language="Язык", on="ВКЛ", off="ВЫКЛ", reset="СБРОС",
        interface="Размер интерфейса",
        espPlayers="Игроки", espNPCs="NPC",
        espFill="Непрозрачность заливки",
        espOutline="Непрозрачность контура",
        espColors="Цвета ESP", espRainbow="Радужные чамсы",
        espDescription="Подсветка игроков и NPC в этом плейсе.",
        configs="КОНФИГИ",
        configName="Название конфига",
        createConfig="СОЗДАТЬ КОНФИГ",
        manualSave="СОХРАНИТЬ КОНФИГ",
        manualLoad="ЗАГРУЗИТЬ КОНФИГ",
        saveConfig="АВТОСОХРАНЕНИЕ",
        loadConfig="АВТОЗАГРУЗКА",
        deleteConfig="УДАЛИТЬ КОНФИГ",
        selectConfig="Выбрать конфиг",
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
    infJump=false, antiAfk=false,
    fov=70, freeCam=false,
    espEnabled=false, espPlayers=true, espNPCs=true,
    espFillTransparency=0.45, espOutlineTransparency=0,
    espColor=Color3.fromRGB(0,170,255),
    espOutlineColor=Color3.fromRGB(255,255,255)
}

local function tr(key, ...)
    local text = translations[state.language][key] or key
    if select("#", ...) > 0 then
        return string.format(text, ...)
    end
    return text
end

local themes = {
    Crimson={"190D12","35131D","A92E42","FF526B"},
    Girly={"21101E","471A39","C33B86","FF83CB"},
    Nebula={"100D27","28205A","6944C9","B28BFF"},
    Celestial={"10172D","1C3763","397CC2","83C7FF"},
    Frosty={"101C29","1C3C55","5A9FCA","C5F1FF"},
    Cyberpunk={"160D24","35134A","C02CBA","FF55E9"},
    Aurora={"0B2020","124B49","1A9D83","6DFFD1"},
    Solar={"21150A","57300D","C47B16","FFD34E"},
    Abyss={"080F1D","101F38","1B416D","3D8DCA"},
    Starlight={"171925","34394D","85899B","E8EDFF"},
    Eclipse={"101014","22202A","4B4559","AAA0C5"},
    Sunset={"261018","57202C","C64D3E","FF9862"},
    Ocean={"0B1825","12364B","176D8A","48D9F0"},
    Lavender={"1C152B","38264F","7756A9","D0A8FF"},
    Toxic={"101C12","243B18","5B9B25","B5FF42"},
    Royal={"171027","30205A","6744A8","C09AFF"},
    Amber={"211509","4B2B0D","A95B17","FFAA35"},
    Gold={"19160B","39300F","A78A27","FFE58A"},
    Christmas={"0C1C17","153C2B","B72D3D","F5F0DC"},
    Graphite={"111315","24292C","505A60","B7C2C8"},
    Sakura={"21131E","48243A","A84B79","FFB3D4"},
    Emerald={"0C1C17","164332","217B54","6CF0A8"},
    Ruby={"210D19","48152D","A92755","FF5C91"},
    Sand={"211B12","443521","9A7546","E6C58A"},
    Midnight={"10121B","191C29","303A58","7897FF"}
}

local function getColors()
    local c = themes[state.theme] or themes.Midnight
    return {
        bg=Color3.fromHex(c[1]), panel=Color3.fromHex(c[2]),
        card=Color3.fromHex(c[3]), accent=Color3.fromHex(c[4]),
        text=Color3.fromRGB(245,246,255),
        muted=Color3.fromRGB(160,166,185)
    }
end

local colors = getColors()

local gui = create("ScreenGui", {
    Name="ArtHUB", ResetOnSpawn=false, IgnoreGuiInset=true,
    ZIndexBehavior=Enum.ZIndexBehavior.Sibling, DisplayOrder=50
}, playerGui)

local uiScale = create("UIScale", {Scale=state.scale}, gui)

-- === СИСТЕМА УВЕДОМЛЕНИЙ С АНИМАЦИЕЙ ===
local notifHolder = create("Frame", {
    Name = "Notifications",
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -20, 1, -20),
    Size = UDim2.new(0, 320, 1, -40),
    BackgroundTransparency = 1,
    ZIndex = 100
}, gui)

create("UIListLayout", {
    Padding = UDim.new(0, 10),
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    SortOrder = Enum.SortOrder.LayoutOrder
}, notifHolder)

local notifOrder = 0
local function notify(title, duration)
    duration = duration or 2.5
    notifOrder += 1

    local wrapper = create("Frame", {
        Size = UDim2.new(1, 0, 0, 56),
        BackgroundTransparency = 1,
        LayoutOrder = notifOrder,
        ZIndex = 100
    }, notifHolder)

    local card = create("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        Position = UDim2.new(1.15, 0, 0, 0),
        BackgroundColor3 = colors.panel,
        BorderSizePixel = 0,
        ClipsDescendants = true,
        ZIndex = 101
    }, wrapper)
    round(card, 13)
    local cardStroke = stroke(card, colors.accent, 0.25)

    local barBg = create("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, 0),
        Size = UDim2.new(1, 0, 0, 3),
        BackgroundColor3 = colors.card,
        BorderSizePixel = 0,
        ZIndex = 102
    }, card)

    local barFill = create("Frame", {
        Size = UDim2.new(1, 0, 1, 0),
        BackgroundColor3 = colors.accent,
        BorderSizePixel = 0,
        ZIndex = 103
    }, barBg)

    create("TextLabel", {
        Position = UDim2.fromOffset(14, 0),
        Size = UDim2.new(1, -28, 1, -3),
        BackgroundTransparency = 1,
        Text = tostring(title),
        TextColor3 = colors.text,
        Font = Enum.Font.GothamBold,
        TextSize = 12,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextTruncate = Enum.TextTruncate.AtEnd,
        ZIndex = 102
    }, card)

    tween(card, 0.28, {Position = UDim2.new(0, 0, 0, 0)})
    tween(barFill, duration, {Size = UDim2.new(0, 0, 1, 0)}, Enum.EasingStyle.Linear)

    task.delay(duration, function()
        if not wrapper or not wrapper.Parent then return end
        tween(cardStroke, 0.2, {Transparency = 1})
        local out = tween(card, 0.24, {Position = UDim2.new(1.15, 0, 0, 0)})
        out.Completed:Connect(function()
            if wrapper and wrapper.Parent then wrapper:Destroy() end
        end)
    end)
end

local main = create("Frame", {
    Name="Main", AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.fromScale(0.5,0.5), Size=UDim2.fromOffset(850,570),
    BackgroundColor3=colors.bg, BorderSizePixel=0
}, gui)
round(main,22)
local mainStroke = stroke(main,colors.accent,0.45)

local header = create("Frame", {
    Size=UDim2.new(1,0,0,75), BackgroundColor3=colors.panel,
    BorderSizePixel=0
}, main)
round(header,20)

create("TextLabel", {
    Position=UDim2.fromOffset(24,0), Size=UDim2.new(1,-100,1,0),
    BackgroundTransparency=1, Text="ArtHUB",
    TextColor3=colors.text, Font=Enum.Font.GothamBold,
    TextSize=27, TextXAlignment=Enum.TextXAlignment.Left
},header)

local minimize = create("TextButton", {
    AnchorPoint=Vector2.new(1,0.5), Position=UDim2.new(1,-18,0.5,0),
    Size=UDim2.fromOffset(42,42), BackgroundColor3=colors.card,
    Text="—", TextColor3=colors.text, Font=Enum.Font.GothamBold,
    TextSize=22, AutoButtonColor=false
},header)
round(minimize,12)

local body = create("Frame", {
    Position=UDim2.fromOffset(15,88), Size=UDim2.new(1,-30,1,-103),
    BackgroundTransparency=1
},main)

local sidebar = create("Frame", {
    Size=UDim2.new(0,190,1,0), BackgroundColor3=colors.panel,
    BorderSizePixel=0
},body)
round(sidebar,17)
create("UIListLayout", {Padding=UDim.new(0,10),SortOrder=Enum.SortOrder.LayoutOrder},sidebar)
create("UIPadding", {
    PaddingTop=UDim.new(0,16), PaddingLeft=UDim.new(0,10),
    PaddingRight=UDim.new(0,10)
},sidebar)

local content = create("Frame", {
    Position=UDim2.new(0,202,0,0), Size=UDim2.new(1,-202,1,0),
    BackgroundTransparency=1
},body)

local pages, navButtons, navLabels = {}, {}, {}

local function makePage(name)
    local page = create("ScrollingFrame", {
        Name=name, Size=UDim2.fromScale(1,1), BackgroundTransparency=1,
        BorderSizePixel=0, ScrollBarThickness=3,
        ScrollBarImageColor3=colors.accent,
        AutomaticCanvasSize=Enum.AutomaticSize.Y,
        CanvasSize=UDim2.new(), Visible=false
    },content)
    create("UIPadding", {
        PaddingRight=UDim.new(0,5), PaddingBottom=UDim.new(0,10)
    },page)
    create("UIListLayout", {
        Padding=UDim.new(0,12), SortOrder=Enum.SortOrder.LayoutOrder
    },page)
    pages[name]=page
    return page
end

local playerPage=makePage("Player")
local visualsPage=makePage("Visuals")
local espPage=makePage("ESP")
local settingsPage=makePage("Settings")

local function switchPage(name)
    for pageName,page in pairs(pages) do page.Visible=pageName==name end
    for pageName,button in pairs(navButtons) do
        local selected=pageName==name
        tween(button,0.2,{BackgroundColor3=selected and colors.accent or colors.card})
        navLabels[pageName].TextColor3=selected and Color3.new(1,1,1) or colors.muted
        local glow=button:FindFirstChild("ActiveGlow")
        if glow then
            tween(glow,0.2,{
                Color=colors.accent, Transparency=selected and 0.12 or 1,
                Thickness=selected and 2.5 or 1
            })
        end
    end
end

local function makeNav(name,key,order)
    local button=create("TextButton",{
        Name=name, Size=UDim2.new(1,0,0,52), BackgroundColor3=colors.card,
        Text="", AutoButtonColor=false, LayoutOrder=order
    },sidebar)
    round(button,12)
    create("UIStroke",{
        Name="ActiveGlow",Color=colors.accent,Thickness=2.5,Transparency=1
    },button)
    local label=create("TextLabel",{
        Position=UDim2.fromOffset(16,0), Size=UDim2.new(1,-32,1,0),
        BackgroundTransparency=1, Text=tr(key), TextColor3=colors.muted,
        Font=Enum.Font.GothamBold, TextSize=12,
        TextXAlignment=Enum.TextXAlignment.Left
    },button)
    navButtons[name]=button
    navLabels[name]=label
    button.MouseButton1Click:Connect(function() switchPage(name) end)
    button.MouseEnter:Connect(function()
        if not pages[name].Visible then tween(button,0.15,{BackgroundColor3=colors.panel}) end
    end)
    button.MouseLeave:Connect(function()
        if not pages[name].Visible then tween(button,0.15,{BackgroundColor3=colors.card}) end
    end)
end

makeNav("Player","player",1)
makeNav("Visuals","visuals",2)
makeNav("ESP","esp",3)
makeNav("Settings","settings",4)

local textObjects={}
local function keyedLabel(parent,key,height,bold)
    local label=create("TextLabel",{
        Size=UDim2.new(1,0,0,height or 24), BackgroundTransparency=1,
        Text=tr(key), TextColor3=colors.text,
        Font=bold and Enum.Font.GothamBold or Enum.Font.Gotham,
        TextSize=bold and 11 or 13, TextXAlignment=Enum.TextXAlignment.Left
    },parent)
    table.insert(textObjects,{object=label,key=key})
    return label
end

local function section(parent,key)
    local box=create("Frame",{
        Size=UDim2.new(1,0,0,50), AutomaticSize=Enum.AutomaticSize.Y,
        BackgroundColor3=colors.panel, BorderSizePixel=0
    },parent)
    round(box,15)
    create("UIPadding",{
        PaddingTop=UDim.new(0,14),PaddingBottom=UDim.new(0,14),
        PaddingLeft=UDim.new(0,15),PaddingRight=UDim.new(0,15)
    },box)
    create("UIListLayout",{
        Padding=UDim.new(0,12),SortOrder=Enum.SortOrder.LayoutOrder
    },box)
    local heading=keyedLabel(box,key,22,true)
    heading.TextColor3=colors.muted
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

local function makeSlider(parent,key,getValue,setValue,defaultValue,maxValue,minValue)
    minValue=minValue or 0
    maxValue=maxValue or 500
    local span=math.max(maxValue-minValue,1)
    local row=create("Frame",{Size=UDim2.new(1,0,0,73),BackgroundTransparency=1},parent)
    keyedLabel(row,key,22,false)
    local value=create("TextLabel",{
        Position=UDim2.new(1,-42,0,0),Size=UDim2.fromOffset(42,22),
        BackgroundTransparency=1,Text=tostring(getValue()),
        TextColor3=colors.text,Font=Enum.Font.GothamBold,
        TextSize=12,TextXAlignment=Enum.TextXAlignment.Right
    },row)
    local reset=create("TextButton",{
        Position=UDim2.new(1,-105,0,0),Size=UDim2.fromOffset(57,22),
        BackgroundColor3=colors.card,Text=tr("reset"),
        TextColor3=colors.muted,Font=Enum.Font.GothamBold,
        TextSize=9,AutoButtonColor=false
    },row)
    round(reset,7)
    table.insert(textObjects,{object=reset,key="reset"})
    local track=create("Frame",{
        Position=UDim2.fromOffset(0,43),Size=UDim2.new(1,0,0,8),
        BackgroundColor3=colors.card,BorderSizePixel=0
    },row)
    round(track,8)
    local fraction=math.clamp((getValue()-minValue)/span,0,1)
    local fill=create("Frame",{
        Name="AccentFill",Size=UDim2.new(fraction,0,1,0),
        BackgroundColor3=colors.accent,BorderSizePixel=0
    },track)
    round(fill,8)
    local knob=create("Frame",{
        AnchorPoint=Vector2.new(0.5,0.5),
        Position=UDim2.new(fraction,0,0.5,0),
        Size=UDim2.fromOffset(17,17),BackgroundColor3=Color3.new(1,1,1)
    },track)
    round(knob,20)
    local function setUI(n)
        n=math.clamp(math.floor(n+0.5),minValue,maxValue)
        setValue(n)
        value.Text=tostring(n)
        local f=(n-minValue)/span
        fill.Size=UDim2.new(f,0,1,0)
        knob.Position=UDim2.new(f,0,0.5,0)
    end
    local function update(x)
        local width=math.max(track.AbsoluteSize.X,1)
        local alpha=math.clamp((x-track.AbsolutePosition.X)/width,0,1)
        setUI(minValue+alpha*span)
    end
    track.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            activeSlider=update
            update(input.Position.X)
        end
    end)
    reset.MouseButton1Click:Connect(function()
        setUI(defaultValue)
        triggerAutoSave()
    end)
    return {
        Set = function(n)
            n=math.clamp(math.floor(n+0.5),minValue,maxValue)
            value.Text=tostring(n)
            local f=(n-minValue)/span
            fill.Size=UDim2.new(f,0,1,0)
            knob.Position=UDim2.new(f,0,0.5,0)
        end
    }
end

local function makeToggle(parent,key,callback,initial)
    local row=create("Frame",{Size=UDim2.new(1,0,0,42),BackgroundTransparency=1},parent)
    keyedLabel(row,key,42,false)
    local enabled=initial==true
    local button=create("TextButton",{
        AnchorPoint=Vector2.new(1,0.5),Position=UDim2.new(1,0,0.5,0),
        Size=UDim2.fromOffset(72,30),BackgroundColor3=enabled and colors.accent or colors.card,
        Text=enabled and tr("on") or tr("off"),TextColor3=colors.text,
        Font=Enum.Font.GothamBold,TextSize=10,AutoButtonColor=false
    },row)
    round(button,9)
    local function refresh()
        tween(button,0.16,{BackgroundColor3=enabled and colors.accent or colors.card})
        button.Text=enabled and tr("on") or tr("off")
    end
    button.MouseButton1Click:Connect(function()
        local wanted=not enabled
        local ok,err=pcall(callback,wanted)
        if ok then enabled=wanted else warn("[ArtHUB] "..tostring(err)) end
        refresh()
    end)
    return {Set=function(value) enabled=value; refresh() end}
end

-- ==========================================
-- АВТО-РЕГИСТРАЦИЯ ФУНКЦИЙ В КОНФИГАХ
-- ==========================================
local configSchema = {}
local configBindings = {}

local function serializeValue(v)
    if typeof(v) == "Color3" then
        return {
            __type = "Color3",
            r = math.floor(v.R * 255 + 0.5),
            g = math.floor(v.G * 255 + 0.5),
            b = math.floor(v.B * 255 + 0.5)
        }
    end
    if type(v) == "table" then
        local copy = {}
        for k, item in pairs(v) do
            copy[k] = serializeValue(item)
        end
        return copy
    end
    return v
end

local function deserializeValue(v, fallback)
    if type(v) == "table" and v.__type == "Color3" then
        return Color3.fromRGB(v.r or 255, v.g or 255, v.b or 255)
    end
    if type(fallback) == "number" and type(v) == "number" then
        return v
    end
    if type(fallback) == "boolean" and type(v) == "boolean" then
        return v
    end
    if type(fallback) == "string" and type(v) == "string" then
        return v
    end
    if type(fallback) == "table" and type(v) == "table" then
        return v
    end
    return fallback
end

local function bindState(key, defaultValue, opts)
    opts = opts or {}
    if state[key] == nil then
        state[key] = defaultValue
    end

    configSchema[key] = {
        get = function()
            if opts.get then
                return serializeValue(opts.get())
            end
            return serializeValue(state[key])
        end,
        set = function(rawValue)
            local val = deserializeValue(rawValue, defaultValue)
            if opts.validate and not opts.validate(val) then
                return false
            end
            if opts.clampMin and opts.clampMax and type(val) == "number" then
                val = math.clamp(val, opts.clampMin, opts.clampMax)
            end
            state[key] = val
            if opts.apply then
                opts.apply(val)
            end
            local binding = configBindings[key]
            if binding and binding.setUI then
                binding.setUI(val)
            end
            return true
        end
    }
end

local function bindToggle(parent, key, opts)
    opts = opts or {}
    local defaultVal = opts.default == true
    bindState(key, defaultVal, {
        validate = function(v) return type(v) == "boolean" end,
        apply = opts.onChange
    })

    local ctrl = makeToggle(parent, key, function(enabled)
        state[key] = enabled
        if opts.onChange then
            opts.onChange(enabled)
        end
        if opts.autoSave ~= false then
            triggerAutoSave()
        end
    end, state[key])

    configBindings[key] = {
        setUI = function(val)
            ctrl.Set(val == true)
        end
    }
    return ctrl
end

local function bindSlider(parent, key, opts)
    opts = opts or {}
    local minVal = opts.min or 0
    local maxVal = opts.max or 500
    local defaultVal = opts.default or minVal

    bindState(key, defaultVal, {
        clampMin = minVal,
        clampMax = maxVal,
        apply = opts.onChange
    })

    local ctrl = makeSlider(
        parent,
        key,
        function() return state[key] end,
        function(v)
            state[key] = math.clamp(v, minVal, maxVal)
            if opts.onChange then
                opts.onChange(state[key])
            end
        end,
        defaultVal,
        maxVal,
        minVal
    )

    configBindings[key] = {
        setUI = function(val)
            ctrl.Set(math.clamp(val, minVal, maxVal))
        end
    }
    return ctrl
end

-- PLAYER PAGE
local movement=section(playerPage,"movement")
local function getHumanoid()
    local char=player.Character
    return char and char:FindFirstChildOfClass("Humanoid")
end
local function getRoot()
    local char=player.Character
    return char and char:FindFirstChild("HumanoidRootPart")
end

bindSlider(movement, "speed", {
    default = 16, min = 0, max = 500,
    onChange = function(v)
        local h = getHumanoid()
        if h and not state.flying then h.WalkSpeed = v end
    end
})

bindSlider(movement, "jump", {
    default = 50, min = 0, max = 500,
    onChange = function(v)
        local h = getHumanoid()
        if h and not state.flying then h.UseJumpPower = true; h.JumpPower = v end
    end
})

bindSlider(movement, "flyspeed", {
    default = 80, min = 0, max = 500
})

local abilities=section(playerPage,"abilities")
local flightConnection, flightObjects = nil, {}
local oldAutoRotate, oldAnimateDisabled, flightCharacter

local function stopFlight()
    state.flying=false
    if flightConnection then flightConnection:Disconnect(); flightConnection=nil end
    for _,obj in ipairs(flightObjects) do if obj and obj.Parent then obj:Destroy() end end
    table.clear(flightObjects)
    local char=flightCharacter or player.Character
    local h=char and char:FindFirstChildOfClass("Humanoid")
    if h then
        h.AutoRotate=oldAutoRotate==nil and true or oldAutoRotate
        h.PlatformStand=false
        local animate=char:FindFirstChild("Animate")
        if animate and oldAnimateDisabled~=nil then animate.Disabled=oldAnimateDisabled end
        if h.Health>0 then
            h:ChangeState(Enum.HumanoidStateType.GettingUp)
            h.WalkSpeed=state.speed
            h.UseJumpPower=true
            h.JumpPower=state.jump
        end
    end
    oldAutoRotate=nil; oldAnimateDisabled=nil; flightCharacter=nil
end

local function startFlight()
    local char=player.Character
    local h=getHumanoid()
    local root=getRoot()
    if not char or not h or not root or h.Health<=0 then return false end
    stopFlight()
    state.flying=true
    flightCharacter=char
    oldAutoRotate=h.AutoRotate
    h.AutoRotate=false
    local animate=char:FindFirstChild("Animate")
    if animate then oldAnimateDisabled=animate.Disabled; animate.Disabled=true end
    local attachment=create("Attachment",{},root)
    table.insert(flightObjects,attachment)
    local velocity=create("LinearVelocity",{
        Attachment0=attachment,RelativeTo=Enum.ActuatorRelativeTo.World,
        VectorVelocity=Vector3.zero,MaxForce=100000000
    },root)
    table.insert(flightObjects,velocity)
    local orientation=create("AlignOrientation",{
        Attachment0=attachment,Mode=Enum.OrientationAlignmentMode.OneAttachment,
        Responsiveness=38,MaxTorque=100000000,RigidityEnabled=false
    },root)
    table.insert(flightObjects,orientation)
    local currentVelocity=Vector3.zero
    flightConnection=RunService.Heartbeat:Connect(function(dt)
        if not state.flying or not root.Parent or not h.Parent or h.Health<=0
            or player.Character~=char then stopFlight(); return end
        local camera=workspace.CurrentCamera
        if not camera then return end
        h:ChangeState(Enum.HumanoidStateType.Physics)
        local cf=camera.CFrame
        local look,right=cf.LookVector,cf.RightVector
        local move=h.MoveDirection
        local flatForward=Vector3.new(look.X,0,look.Z)
        local flatRight=Vector3.new(right.X,0,right.Z)
        flatForward=flatForward.Magnitude>0.001 and flatForward.Unit or Vector3.new(0,0,-1)
        flatRight=flatRight.Magnitude>0.001 and flatRight.Unit or Vector3.new(1,0,0)
        local direction=look*move:Dot(flatForward)+right*move:Dot(flatRight)
        if direction.Magnitude>1 then direction=direction.Unit end
        currentVelocity=currentVelocity:Lerp(direction*state.flySpeed,1-math.exp(-22*math.max(dt,0)))
        velocity.VectorVelocity=currentVelocity
        orientation.CFrame=CFrame.lookAt(Vector3.zero,look,cf.UpVector)
    end)
    return true
end

local flyToggle=makeToggle(abilities,"fly",function(enabled)
    if enabled then
        if not startFlight() then error("Character is not ready") end
    else stopFlight() end
end)

local noclipConnection, oldCollision = nil, {}
local function stopNoClip()
    if noclipConnection then noclipConnection:Disconnect(); noclipConnection=nil end
    for part,original in pairs(oldCollision) do
        if part and part.Parent then part.CanCollide=original end
    end
    table.clear(oldCollision)
    state.noclip=false
end
local function startNoClip()
    stopNoClip()
    state.noclip=true
    noclipConnection=RunService.Stepped:Connect(function()
        local char=player.Character
        if not char then return end
        for _,part in ipairs(char:GetDescendants()) do
            if part:IsA("BasePart") then
                if oldCollision[part]==nil then oldCollision[part]=part.CanCollide end
                part.CanCollide=false
            end
        end
    end)
end
local noclipToggle=makeToggle(abilities,"noclip",function(enabled)
    if enabled then startNoClip() else stopNoClip() end
end)

-- INFINITY JUMP
local infJumpConnection, lastJumpTime = nil, 0
local function stopInfJump()
    if infJumpConnection then infJumpConnection:Disconnect(); infJumpConnection=nil end
end
local function startInfJump()
    stopInfJump()
    infJumpConnection=UserInputService.JumpRequest:Connect(function()
        if not state.infJump then return end
        local now=os.clock()
        if now-lastJumpTime<0.14 then return end
        lastJumpTime=now
        local h=getHumanoid()
        if h and h.Health>0 then
            h:ChangeState(Enum.HumanoidStateType.Jumping)
        end
    end)
end
local infJumpToggle=bindToggle(abilities, "infJump", {
    default = false,
    onChange = function(enabled)
        if enabled then startInfJump() else stopInfJump() end
    end
})

-- ANTI-AFK
local antiAfkConnection
local function stopAntiAfk()
    if antiAfkConnection then antiAfkConnection:Disconnect(); antiAfkConnection=nil end
end
local function startAntiAfk()
    stopAntiAfk()
    antiAfkConnection=player.Idled:Connect(function()
        if not state.antiAfk then return end
        pcall(function()
            VirtualUser:CaptureController()
            VirtualUser:ClickButton2(Vector2.zero)
        end)
    end)
end
local antiAfkToggle=bindToggle(abilities, "antiAfk", {
    default = false,
    onChange = function(enabled)
        if enabled then startAntiAfk() else stopAntiAfk() end
    end
})

-- VISUALS PAGE
local cameraSection=section(visualsPage,"camera")

local function applyFOV(v)
    local camera=workspace.CurrentCamera
    if camera then camera.FieldOfView=v end
end

bindSlider(cameraSection, "fov", {
    default = 70, min = 30, max = 120,
    onChange = function(v) applyFOV(v) end
})

local freeCamConnection, freeCamPos, freeCamToggle = nil, nil, nil
local spectateTarget, stopSpectate, refreshSpectateList = nil, nil, nil

local function stopFreeCam()
    state.freeCam=false
    if freeCamConnection then freeCamConnection:Disconnect(); freeCamConnection=nil end
    freeCamPos=nil
    local camera=workspace.CurrentCamera
    if camera then
        camera.CameraType=Enum.CameraType.Custom
        local h=getHumanoid()
        if h then camera.CameraSubject=h end
        camera.FieldOfView=state.fov
    end
end

local function startFreeCam()
    local camera=workspace.CurrentCamera
    if not camera then return false end
    if stopSpectate then stopSpectate() end
    state.freeCam=true
    freeCamPos=camera.CFrame.Position
    camera.CameraType=Enum.CameraType.Scriptable

    freeCamConnection=RunService.RenderStepped:Connect(function(dt)
        if not state.freeCam then stopFreeCam(); return end
        local cam=workspace.CurrentCamera
        if not cam then return end
        cam.CameraType=Enum.CameraType.Scriptable
        cam.FieldOfView=state.fov

        local moveDir=Vector3.zero
        local h=getHumanoid()
        if h then moveDir=h.MoveDirection end

        local cf=cam.CFrame
        local vertical=0
        if UserInputService:IsKeyDown(Enum.KeyCode.E) or UserInputService:IsKeyDown(Enum.KeyCode.Space) then
            vertical+=1
        end
        if UserInputService:IsKeyDown(Enum.KeyCode.Q) or UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) then
            vertical-=1
        end

        local flatLook=Vector3.new(cf.LookVector.X,0,cf.LookVector.Z)
        local flatRight=Vector3.new(cf.RightVector.X,0,cf.RightVector.Z)
        flatLook=flatLook.Magnitude>0.001 and flatLook.Unit or Vector3.new(0,0,-1)
        flatRight=flatRight.Magnitude>0.001 and flatRight.Unit or Vector3.new(1,0,0)

        local speed=math.max(state.flySpeed, 40)
        local delta=(cf.LookVector*moveDir:Dot(flatLook) + cf.RightVector*moveDir:Dot(flatRight))
        if delta.Magnitude>0.01 or vertical~=0 then
            local dir=(delta+Vector3.new(0,vertical,0))
            if dir.Magnitude>1 then dir=dir.Unit end
            freeCamPos+=dir*speed*math.max(dt,0)
        end

        local yaw,pitch=cf:ToEulerAnglesYXZ()
        cam.CFrame=CFrame.fromEulerAnglesYXZ(pitch,yaw,0)+freeCamPos
    end)
    return true
end

freeCamToggle=bindToggle(cameraSection, "freeCam", {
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

local spectateSection=section(visualsPage,"spectate")
local spectateStatus=create("TextLabel",{
    Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,
    Text=tr("spectate"),TextColor3=colors.accent,
    Font=Enum.Font.GothamBold,TextSize=12,
    TextXAlignment=Enum.TextXAlignment.Left
},spectateSection)

local stopSpectateBtn=create("TextButton",{
    Size=UDim2.new(1,0,0,36),BackgroundColor3=colors.card,
    Text=tr("stopSpectate"),TextColor3=colors.text,
    Font=Enum.Font.GothamBold,TextSize=11,AutoButtonColor=false
},spectateSection)
round(stopSpectateBtn,9)
table.insert(textObjects,{object=stopSpectateBtn,key="stopSpectate"})

keyedLabel(spectateSection,"playerList",20,true).TextColor3=colors.muted

local playerListFrame=create("Frame",{
    Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
    BackgroundTransparency=1
},spectateSection)
create("UIListLayout",{
    Padding=UDim.new(0,6),SortOrder=Enum.SortOrder.LayoutOrder
},playerListFrame)

stopSpectate = function()
    spectateTarget=nil
    spectateStatus.Text=tr("spectate")
    local camera=workspace.CurrentCamera
    if camera and not state.freeCam then
        camera.CameraType=Enum.CameraType.Custom
        local h=getHumanoid()
        if h then camera.CameraSubject=h end
    end
    if refreshSpectateList then refreshSpectateList() end
end

local function startSpectate(targetPlayer)
    if not targetPlayer or targetPlayer==player then return end
    if state.freeCam then
        freeCamToggle.Set(false)
        stopFreeCam()
    end
    spectateTarget=targetPlayer
    spectateStatus.Text=tr("spectating", targetPlayer.DisplayName or targetPlayer.Name)
    local camera=workspace.CurrentCamera
    local char=targetPlayer.Character
    local hum=char and char:FindFirstChildOfClass("Humanoid")
    if camera and hum then
        camera.CameraType=Enum.CameraType.Custom
        camera.CameraSubject=hum
    end
    if refreshSpectateList then refreshSpectateList() end
end

stopSpectateBtn.MouseButton1Click:Connect(stopSpectate)

refreshSpectateList = function()
    for _,child in ipairs(playerListFrame:GetChildren()) do
        if child:IsA("TextButton") or child:IsA("TextLabel") then
            child:Destroy()
        end
    end

    local list={}
    for _,p in ipairs(Players:GetPlayers()) do
        if p~=player then table.insert(list,p) end
    end
    table.sort(list,function(a,b) return a.Name:lower()<b.Name:lower() end)

    if #list==0 then
        create("TextLabel",{
            Size=UDim2.new(1,0,0,30),BackgroundTransparency=1,
            Text=tr("noPlayers"),TextColor3=colors.muted,
            Font=Enum.Font.Gotham,TextSize=12,
            TextXAlignment=Enum.TextXAlignment.Left
        },playerListFrame)
        return
    end

    for i,p in ipairs(list) do
        local isSelected = spectateTarget==p
        local btn=create("TextButton",{
            Size=UDim2.new(1,0,0,34),
            BackgroundColor3=isSelected and colors.accent or colors.card,
            Text=(p.DisplayName~=p.Name) and (p.DisplayName.." (@"..p.Name..")") or p.Name,
            TextColor3=colors.text,Font=Enum.Font.GothamBold,
            TextSize=11,LayoutOrder=i,AutoButtonColor=false
        },playerListFrame)
        round(btn,8)
        btn.MouseButton1Click:Connect(function()
            if spectateTarget==p then
                stopSpectate()
            else
                startSpectate(p)
            end
        end)
    end
end

Players.PlayerAdded:Connect(refreshSpectateList)
Players.PlayerRemoving:Connect(function(p)
    if spectateTarget==p then stopSpectate() end
    refreshSpectateList()
end)

RunService.RenderStepped:Connect(function()
    local camera=workspace.CurrentCamera
    if not camera then return end
    if spectateTarget and not state.freeCam then
        local char=spectateTarget.Character
        local hum=char and char:FindFirstChildOfClass("Humanoid")
        if hum and camera.CameraSubject~=hum then
            camera.CameraType=Enum.CameraType.Custom
            camera.CameraSubject=hum
        end
    elseif not state.freeCam and camera.FieldOfView~=state.fov then
        camera.FieldOfView=state.fov
    end
end)

-- ESP PAGE
local espCard=section(espPage,"esp")
keyedLabel(espCard,"espDescription",34,false)

local espHighlights={}
local espColorOptions={
    {"Blue",Color3.fromRGB(0,170,255)},
    {"Red",Color3.fromRGB(255,65,85)},
    {"Purple",Color3.fromRGB(170,90,255)},
    {"Green",Color3.fromRGB(60,255,140)},
    {"Yellow",Color3.fromRGB(255,220,65)},
    {"White",Color3.fromRGB(255,255,255)}
}
local rainbowEnabled=false
local rainbowConnection

local function isPlayerCharacter(model)
    return Players:GetPlayerFromCharacter(model)~=nil
end

local function validESPModel(model)
    if not model or not model:IsA("Model") or model==player.Character then return false end
    if not model:FindFirstChildOfClass("Humanoid") then return false end
    if isPlayerCharacter(model) then return state.espPlayers end
    return state.espNPCs
end

local function updateHighlight(model)
    local h=espHighlights[model]
    if not h then return end
    h.Enabled=state.espEnabled
    h.FillColor=state.espColor
    h.OutlineColor=state.espOutlineColor
    h.FillTransparency=state.espFillTransparency
    h.OutlineTransparency=state.espOutlineTransparency
    h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
end

local function addESP(model)
    if not state.espEnabled or not validESPModel(model) or espHighlights[model] then return end
    local h=Instance.new("Highlight")
    h.Name="ArtHUB_ESP"
    h.Adornee=model
    h.DepthMode=Enum.HighlightDepthMode.AlwaysOnTop
    h.FillColor=state.espColor
    h.OutlineColor=state.espOutlineColor
    h.FillTransparency=state.espFillTransparency
    h.OutlineTransparency=state.espOutlineTransparency
    h.Parent=model
    espHighlights[model]=h
end

local function removeESP(model)
    local h=espHighlights[model]
    if h then h:Destroy(); espHighlights[model]=nil end
end

local function clearESP()
    for model,h in pairs(espHighlights) do
        if h then h:Destroy() end
        espHighlights[model]=nil
    end
end

local function scanESP()
    for _,obj in ipairs(workspace:GetDescendants()) do
        if obj:IsA("Model") and validESPModel(obj) then addESP(obj) end
    end
end

local function refreshESP()
    if not state.espEnabled then clearESP(); return end
    for model in pairs(espHighlights) do
        if not model.Parent or not validESPModel(model) then
            removeESP(model)
        else
            updateHighlight(model)
        end
    end
    scanESP()
end

bindToggle(espCard, "espEnabled", {
    default = false,
    onChange = function() refreshESP() end
})

bindToggle(espCard, "espPlayers", {
    default = true,
    onChange = function() refreshESP() end
})

bindToggle(espCard, "espNPCs", {
    default = true,
    onChange = function() refreshESP() end
})

bindState("espFillTransparency", 0.45, {
    clampMin = 0, clampMax = 1,
    apply = function()
        for model in pairs(espHighlights) do updateHighlight(model) end
    end
})
local espFillSlider = makeSlider(espCard,"espFill",function()
    return math.floor((1-state.espFillTransparency)*100)
end,function(v)
    state.espFillTransparency=1-v/100
    for model in pairs(espHighlights) do updateHighlight(model) end
end,55,100)
configBindings.espFillTransparency = {
    setUI = function(val)
        espFillSlider.Set(math.floor((1 - val) * 100))
    end
}

bindState("espOutlineTransparency", 0, {
    clampMin = 0, clampMax = 1,
    apply = function()
        for model in pairs(espHighlights) do updateHighlight(model) end
    end
})
local espOutlineSlider = makeSlider(espCard,"espOutline",function()
    return math.floor((1-state.espOutlineTransparency)*100)
end,function(v)
    state.espOutlineTransparency=1-v/100
    for model in pairs(espHighlights) do updateHighlight(model) end
end,100,100)
configBindings.espOutlineTransparency = {
    setUI = function(val)
        espOutlineSlider.Set(math.floor((1 - val) * 100))
    end
}

keyedLabel(espCard,"espColors",22,true).TextColor3=colors.muted
local colorGrid=create("Frame",{
    Size=UDim2.new(1,0,0,38),BackgroundTransparency=1
},espCard)
create("UIGridLayout",{
    CellSize=UDim2.fromOffset(34,34),CellPadding=UDim2.fromOffset(9,4),
    FillDirection=Enum.FillDirection.Horizontal,SortOrder=Enum.SortOrder.LayoutOrder
},colorGrid)

local function refreshESPColorStrokes()
    for _,child in ipairs(colorGrid:GetChildren()) do
        if child:IsA("TextButton") then
            local s=child:FindFirstChildOfClass("UIStroke")
            if s then
                local match = math.abs(child.BackgroundColor3.R - state.espColor.R) < 0.02
                    and math.abs(child.BackgroundColor3.G - state.espColor.G) < 0.02
                    and math.abs(child.BackgroundColor3.B - state.espColor.B) < 0.02
                s.Transparency = match and 0 or 0.7
                s.Thickness = match and 2.5 or 1
            end
        end
    end
end

bindState("espColor", Color3.fromRGB(0, 170, 255), {
    apply = function()
        for model in pairs(espHighlights) do updateHighlight(model) end
        refreshESPColorStrokes()
    end
})

for index,option in ipairs(espColorOptions) do
    local name,color=option[1],option[2]
    local button=create("TextButton",{
        Name=name,LayoutOrder=index,BackgroundColor3=color,Text="",AutoButtonColor=false
    },colorGrid)
    round(button,10)
    stroke(button,Color3.new(1,1,1),0.7)
    button.MouseButton1Click:Connect(function()
        state.espColor=color
        for model in pairs(espHighlights) do updateHighlight(model) end
        refreshESPColorStrokes()
        triggerAutoSave()
    end)
end

local function setRainbowState(enabled)
    rainbowEnabled=enabled
    if rainbowConnection then rainbowConnection:Disconnect(); rainbowConnection=nil end
    if enabled then
        rainbowConnection=RunService.RenderStepped:Connect(function()
            state.espColor=Color3.fromHSV((os.clock()*0.15)%1,0.85,1)
            for model in pairs(espHighlights) do updateHighlight(model) end
        end)
    end
end

local espRainbowToggle = makeToggle(espCard,"espRainbow",function(enabled)
    setRainbowState(enabled)
    triggerAutoSave()
end,false)

bindState("espRainbow", false, {
    get = function() return rainbowEnabled end,
    apply = function(enabled)
        espRainbowToggle.Set(enabled == true)
        setRainbowState(enabled == true)
    end
})

workspace.DescendantAdded:Connect(function(object)
    if object:IsA("Humanoid") then
        task.delay(0.2,function()
            local model=object.Parent
            if model and model:IsA("Model") then addESP(model) end
        end)
    end
end)

workspace.DescendantRemoving:Connect(function(object)
    if object:IsA("Model") then removeESP(object) end
end)

local function connectESPPlayer(targetPlayer)
    if targetPlayer==player then return end
    targetPlayer.CharacterAdded:Connect(function(character)
        task.wait(0.35)
        addESP(character)
    end)
    targetPlayer.CharacterRemoving:Connect(removeESP)
    if targetPlayer.Character then addESP(targetPlayer.Character) end
end

for _,targetPlayer in ipairs(Players:GetPlayers()) do connectESPPlayer(targetPlayer) end
Players.PlayerAdded:Connect(connectESPPlayer)
Players.PlayerRemoving:Connect(function(targetPlayer)
    if targetPlayer.Character then removeESP(targetPlayer.Character) end
end)

-- SETTINGS PAGE
local appearance=section(settingsPage,"appearance")
keyedLabel(appearance,"theme",22,true)
local themeGrid=create("Frame",{
    Size=UDim2.new(1,0,0,0),AutomaticSize=Enum.AutomaticSize.Y,
    BackgroundTransparency=1
},appearance)
create("UIGridLayout",{
    CellSize=UDim2.new(0.25,-6,0,66),CellPadding=UDim2.fromOffset(8,8),
    SortOrder=Enum.SortOrder.LayoutOrder
},themeGrid)

local themeButtons={}
local snowLayer=create("Frame",{
    Name="ChristmasSnow",Size=UDim2.fromScale(1,1),
    BackgroundTransparency=1,ClipsDescendants=true,Visible=false,ZIndex=5
},main)
local snowflakes={}
for i=1,42 do
    local size=math.random(3,8)
    local p=create("Frame",{
        Name="SnowParticle",Size=UDim2.fromOffset(size,size),
        BackgroundColor3=Color3.new(1,1,1),
        BackgroundTransparency=0.12+math.random()*0.4,
        BorderSizePixel=0,Position=UDim2.fromScale(math.random(),math.random()),ZIndex=5
    },snowLayer)
    round(p,20)
    table.insert(snowflakes,{
        object=p,x=math.random(),y=math.random(),
        speed=0.045+math.random()*0.09,drift=(math.random()-0.5)*0.035
    })
end
local snowConnection
local function updateSnow()
    local christmas=state.theme=="Christmas"
    snowLayer.Visible=christmas
    if christmas and not snowConnection then
        snowConnection=RunService.RenderStepped:Connect(function(dt)
            if not snowLayer.Visible then return end
            for _,f in ipairs(snowflakes) do
                f.y=f.y+f.speed*dt
                f.x=f.x+f.drift*dt
                if f.y>1.03 then f.y=-0.03; f.x=math.random() end
                if f.x>1.03 then f.x=-0.03 elseif f.x< -0.03 then f.x=1.03 end
                f.object.Position=UDim2.fromScale(f.x,f.y)
            end
        end)
    elseif not christmas and snowConnection then
        snowConnection:Disconnect()
        snowConnection=nil
    end
end

local function updateTheme()
    colors=getColors()
    tween(main,0.22,{BackgroundColor3=colors.bg})
    tween(header,0.22,{BackgroundColor3=colors.panel})
    tween(sidebar,0.22,{BackgroundColor3=colors.panel})
    tween(mainStroke,0.22,{Color=colors.accent})
    for name,button in pairs(navButtons) do
        local selected=pages[name].Visible
        tween(button,0.2,{BackgroundColor3=selected and colors.accent or colors.card})
        navLabels[name].TextColor3=selected and Color3.new(1,1,1) or colors.muted
        local glow=button:FindFirstChild("ActiveGlow")
        if glow then
            tween(glow,0.2,{
                Color=colors.accent,Transparency=selected and 0.12 or 1,
                Thickness=selected and 2.5 or 1
            })
        end
    end
    for name,button in pairs(themeButtons) do
        local selected=name==state.theme
        local s=button:FindFirstChildOfClass("UIStroke")
        if s then
            tween(s,0.2,{
                Color=selected and Color3.new(1,1,1) or Color3.fromHex(themes[name][4]),
                Transparency=selected and 0 or 0.55,Thickness=selected and 2 or 1
            })
        end
        local dot=button:FindFirstChild("SelectedDot")
        if dot then dot.Visible=selected end
    end
    for _,obj in ipairs(gui:GetDescendants()) do
        if obj:IsA("ScrollingFrame") then
            obj.ScrollBarImageColor3=colors.accent
        elseif obj:IsA("Frame") and obj.Name=="AccentFill" then
            obj.BackgroundColor3=colors.accent
        end
    end
    updateSnow()
end

bindState("theme", "Midnight", {
    validate = function(v) return type(v) == "string" and themes[v] ~= nil end,
    apply = function() updateTheme() end
})

local themeNames={}
for name in pairs(themes) do table.insert(themeNames,name) end
table.sort(themeNames)
for index,name in ipairs(themeNames) do
    local c=themes[name]
    local button=create("TextButton",{
        Name=name,LayoutOrder=index,BackgroundColor3=Color3.fromHex(c[1]),
        Text="",AutoButtonColor=false
    },themeGrid)
    round(button,11)
    stroke(button,Color3.fromHex(c[4]),0.55)
    local preview=create("Frame",{
        Position=UDim2.fromOffset(7,8),Size=UDim2.new(1,-14,0,25),
        BackgroundColor3=Color3.fromHex(c[2]),BorderSizePixel=0
    },button)
    round(preview,7)
    create("UIGradient",{
        Color=ColorSequence.new({
            ColorSequenceKeypoint.new(0,Color3.fromHex(c[2])),
            ColorSequenceKeypoint.new(0.48,Color3.fromHex(c[3])),
            ColorSequenceKeypoint.new(1,Color3.fromHex(c[4]))
        })
    },preview)
    create("TextLabel",{
        Position=UDim2.new(0,8,0,39),Size=UDim2.new(1,-16,0,18),
        BackgroundTransparency=1,Text=name,TextColor3=Color3.fromRGB(238,240,250),
        Font=Enum.Font.GothamBold,TextSize=10,
        TextXAlignment=Enum.TextXAlignment.Left,TextTruncate=Enum.TextTruncate.AtEnd
    },button)
    local dot=create("Frame",{
        Name="SelectedDot",AnchorPoint=Vector2.new(1,0),
        Position=UDim2.new(1,-7,0,7),Size=UDim2.fromOffset(7,7),
        BackgroundColor3=Color3.new(1,1,1),BorderSizePixel=0,
        Visible=name==state.theme
    },button)
    round(dot,20)
    themeButtons[name]=button
    button.MouseButton1Click:Connect(function()
        state.theme=name
        updateTheme()
        triggerAutoSave()
    end)
    button.MouseEnter:Connect(function() tween(button,0.14,{BackgroundColor3=Color3.fromHex(c[2])}) end)
    button.MouseLeave:Connect(function() tween(button,0.14,{BackgroundColor3=Color3.fromHex(c[1])}) end)
end

local languageSection=section(settingsPage,"language")
local languageButton=create("TextButton",{
    Size=UDim2.new(1,0,0,42),BackgroundColor3=colors.card,
    Text="Русский     ▾",TextColor3=colors.text,
    Font=Enum.Font.GothamBold,TextSize=12,AutoButtonColor=false
},languageSection)
round(languageButton,10)

local function refreshLanguage()
    for _,item in ipairs(textObjects) do
        if item.object and item.object.Parent then
            if item.object:IsA("TextBox") then
                item.object.PlaceholderText=tr(item.key)
            else
                item.object.Text=tr(item.key)
            end
        end
    end
    navLabels.Player.Text=tr("player")
    navLabels.Visuals.Text=tr("visuals")
    navLabels.ESP.Text=tr("esp")
    navLabels.Settings.Text=tr("settings")
    languageButton.Text=state.language=="Russian" and "Русский     ▾" or "English     ▾"
    refreshSpectateList()
end

bindState("language", "Russian", {
    validate = function(v) return v == "Russian" or v == "English" end,
    apply = function() refreshLanguage() end
})

languageButton.MouseButton1Click:Connect(function()
    state.language=state.language=="Russian" and "English" or "Russian"
    refreshLanguage()
    triggerAutoSave()
end)

local scaleSection=section(settingsPage,"interface")
local scaleText=create("TextLabel",{
    Size=UDim2.new(1,0,0,22),BackgroundTransparency=1,
    Text=tostring(math.floor(state.scale*100)).."%",
    TextColor3=colors.text,Font=Enum.Font.GothamBold,
    TextSize=13,TextXAlignment=Enum.TextXAlignment.Left
},scaleSection)
local scaleTrack=create("Frame",{
    Size=UDim2.new(1,0,0,8),BackgroundColor3=colors.card,BorderSizePixel=0
},scaleSection)
round(scaleTrack,8)
local scaleFill=create("Frame",{
    Name="AccentFill",Size=UDim2.new((state.scale-0.4)/0.6,0,1,0),
    BackgroundColor3=colors.accent,BorderSizePixel=0
},scaleTrack)
round(scaleFill,8)
local scaleKnob=create("Frame",{
    AnchorPoint=Vector2.new(0.5,0.5),
    Position=UDim2.new((state.scale-0.4)/0.6,0,0.5,0),
    Size=UDim2.fromOffset(17,17),BackgroundColor3=Color3.new(1,1,1)
},scaleTrack)
round(scaleKnob,20)

local function fitScale()
    local camera=workspace.CurrentCamera
    if not camera then return end
    local viewport=camera.ViewportSize
    local maxScale=UserInputService.TouchEnabled and 0.8 or 1
    uiScale.Scale=math.clamp(
        math.min(state.scale,(viewport.X-20)/850,(viewport.Y-20)/570),
        0.35,maxScale
    )
end

bindState("scale", 0.8, {
    clampMin = 0.4, clampMax = 1,
    apply = function(v)
        local alpha = (v - 0.4) / 0.6
        scaleText.Text = tostring(math.floor(v * 100)) .. "%"
        scaleFill.Size = UDim2.new(alpha, 0, 1, 0)
        scaleKnob.Position = UDim2.new(alpha, 0, 0.5, 0)
        fitScale()
    end
})

local function changeScale(x)
    local width=math.max(scaleTrack.AbsoluteSize.X,1)
    local alpha=math.clamp((x-scaleTrack.AbsolutePosition.X)/width,0,1)
    state.scale=0.4+alpha*0.6
    scaleText.Text=tostring(math.floor(state.scale*100)).."%"
    scaleFill.Size=UDim2.new(alpha,0,1,0)
    scaleKnob.Position=UDim2.new(alpha,0,0.5,0)
    fitScale()
end
scaleTrack.InputBegan:Connect(function(input)
    if input.UserInputType==Enum.UserInputType.MouseButton1
        or input.UserInputType==Enum.UserInputType.Touch then
        activeSlider=changeScale
        changeScale(input.Position.X)
    end
end)

-- ==========================================
-- CONFIGS (С СОХРАНЕНИЕМ МЕЖДУ СЕССИЯМИ)
-- ==========================================
local function captureConfig()
    local snapshot = {}
    for key, entry in pairs(configSchema) do
        snapshot[key] = entry.get()
    end
    return snapshot
end

local configs = {
    Default = captureConfig()
}
local selectedConfig = "Default"
local autoSaveEnabled = true
local autoLoadEnabled = true

local function saveConfigsToDisk()
    if not hasFS then return end
    pcall(function()
        if type(isfolder) == "function" and type(makefolder) == "function" then
            if not isfolder(CONFIG_FOLDER) then
                makefolder(CONFIG_FOLDER)
            end
        end
        local payload = {
            selectedConfig = selectedConfig,
            autoSaveEnabled = autoSaveEnabled,
            autoLoadEnabled = autoLoadEnabled,
            configs = configs
        }
        writefile(CONFIG_FILE, HttpService:JSONEncode(payload))
    end)
end

local function loadConfigsFromDisk()
    if not hasFS then return end
    pcall(function()
        if not isfile(CONFIG_FILE) then return end
        local raw = readfile(CONFIG_FILE)
        local data = HttpService:JSONDecode(raw)
        if type(data) ~= "table" then return end

        if type(data.configs) == "table" then
            configs = data.configs
        end
        if not configs.Default then
            configs.Default = captureConfig()
        end
        if type(data.selectedConfig) == "string" and configs[data.selectedConfig] then
            selectedConfig = data.selectedConfig
        else
            selectedConfig = "Default"
        end
        if type(data.autoSaveEnabled) == "boolean" then
            autoSaveEnabled = data.autoSaveEnabled
        end
        if type(data.autoLoadEnabled) == "boolean" then
            autoLoadEnabled = data.autoLoadEnabled
        end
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
    Size = UDim2.new(1, 0, 0, 40),
    BackgroundColor3 = colors.card,
    Text = "",
    PlaceholderText = tr("configName"),
    PlaceholderColor3 = colors.muted,
    TextColor3 = colors.text,
    Font = Enum.Font.Gotham,
    TextSize = 12,
    ClearTextOnFocus = false
}, configSection)
round(configNameBox, 9)
table.insert(textObjects, {object = configNameBox, key = "configName"})

local selectedLabel = create("TextLabel", {
    Size = UDim2.new(1, 0, 0, 25),
    BackgroundTransparency = 1,
    Text = selectedConfig,
    TextColor3 = colors.accent,
    Font = Enum.Font.GothamBold,
    TextSize = 12,
    TextXAlignment = Enum.TextXAlignment.Left
}, configSection)

local configList = create("Frame", {
    Size = UDim2.new(1, 0, 0, 0),
    AutomaticSize = Enum.AutomaticSize.Y,
    BackgroundTransparency = 1
}, configSection)

create("UIListLayout", {
    Padding = UDim.new(0, 6),
    SortOrder = Enum.SortOrder.LayoutOrder
}, configList)

local function applyConfig(data, configName, showNotification)
    if type(data) ~= "table" then return end
    local labelName = configName or selectedConfig

    if showNotification then
        notify(tr("notifLoadingConfig", labelName), 1.6)
    end

    local totalKeys = 0
    local appliedKeys = 0

    for key, entry in pairs(configSchema) do
        totalKeys += 1
        if data[key] ~= nil then
            local ok = entry.set(data[key])
            if ok ~= false then
                appliedKeys += 1
            end
        end
    end

    refreshESPColorStrokes()
    refreshESP()
    updateTheme()
    refreshLanguage()
    fitScale()

    if showNotification then
        task.delay(0.35, function()
            local suffix = string.format(" (%d/%d)", appliedKeys, totalKeys)
            notify(tr("notifConfigLoaded", labelName) .. suffix, 2.2)
        end)
    end
end

local function refreshConfigList()
    for _, child in ipairs(configList:GetChildren()) do
        if child:IsA("TextButton") then
            child:Destroy()
        end
    end

    local names = {}
    for name in pairs(configs) do
        table.insert(names, name)
    end
    table.sort(names)

    for index, name in ipairs(names) do
        local button = create("TextButton", {
            Size = UDim2.new(1, 0, 0, 34),
            BackgroundColor3 = name == selectedConfig and colors.accent or colors.card,
            Text = name,
            TextColor3 = colors.text,
            Font = Enum.Font.GothamBold,
            TextSize = 11,
            LayoutOrder = index,
            AutoButtonColor = false
        }, configList)
        round(button, 8)

        button.MouseButton1Click:Connect(function()
            selectedConfig = name
            selectedLabel.Text = name
            refreshConfigList()
            saveConfigsToDisk()
            applyConfig(configs[name], name, true)
        end)
    end
end

local function configButton(key, callback)
    local button = create("TextButton", {
        Size = UDim2.new(1, 0, 0, 40),
        BackgroundColor3 = colors.card,
        Text = tr(key),
        TextColor3 = colors.text,
        Font = Enum.Font.GothamBold,
        TextSize = 10,
        AutoButtonColor = false
    }, configSection)
    round(button, 9)
    table.insert(textObjects, {object = button, key = key})
    button.MouseButton1Click:Connect(callback)
    return button
end

configButton("createConfig", function()
    local name = configNameBox.Text:match("^%s*(.-)%s*$")
    if name == "" or #name > 32 then return end
    if configs[name] then
        selectedConfig = name
        selectedLabel.Text = name
        refreshConfigList()
        saveConfigsToDisk()
        applyConfig(configs[name], name, true)
        return
    end
    configs[name] = captureConfig()
    selectedConfig = name
    selectedLabel.Text = name
    configNameBox.Text = ""
    refreshConfigList()
    saveConfigsToDisk()
    notify(tr("notifConfigCreated", name), 2.0)
end)

configButton("manualSave", function()
    if not configs[selectedConfig] then return end
    configs[selectedConfig] = captureConfig()
    saveConfigsToDisk()
    notify(tr("notifConfigSaved", selectedConfig), 2.0)
end)

configButton("manualLoad", function()
    if not configs[selectedConfig] then return end
    applyConfig(configs[selectedConfig], selectedConfig, true)
end)

configButton("deleteConfig", function()
    if selectedConfig == "Default" then return end
    if not configs[selectedConfig] then return end
    local deletedName = selectedConfig
    configs[selectedConfig] = nil
    selectedConfig = "Default"
    selectedLabel.Text = selectedConfig
    refreshConfigList()
    saveConfigsToDisk()
    notify(tr("notifConfigDeleted", deletedName), 2.0)
end)

makeToggle(configSection, "saveConfig", function(enabled)
    autoSaveEnabled = enabled
    saveConfigsToDisk()
end, autoSaveEnabled)

makeToggle(configSection, "loadConfig", function(enabled)
    autoLoadEnabled = enabled
    saveConfigsToDisk()
end, autoLoadEnabled)

refreshConfigList()
if autoLoadEnabled then
    applyConfig(configs[selectedConfig], selectedConfig, true)
end

-- DRAG WINDOW
do
    local dragging=false
    local dragStart,startPos
    header.InputBegan:Connect(function(input)
        if input.UserInputType==Enum.UserInputType.MouseButton1
            or input.UserInputType==Enum.UserInputType.Touch then
            dragging=true
            dragStart=input.Position
            startPos=main.Position
            input.Changed:Connect(function()
                if input.UserInputState==Enum.UserInputState.End then dragging=false end
            end)
        end
    end)
    UserInputService.InputChanged:Connect(function(input)
        if dragging and (input.UserInputType==Enum.UserInputType.MouseMovement
            or input.UserInputType==Enum.UserInputType.Touch) then
            local delta=input.Position-dragStart
            main.Position=UDim2.new(
                startPos.X.Scale,startPos.X.Offset+delta.X,
                startPos.Y.Scale,startPos.Y.Offset+delta.Y
            )
        end
    end)
end

local launcher=create("TextButton",{
    Name="ArtHUB_Launcher",AnchorPoint=Vector2.new(0,0.5),
    Position=UDim2.new(0,18,0.5,0),Size=UDim2.fromOffset(135,48),
    BackgroundColor3=colors.panel,Text="+  ArtHUB",
    TextColor3=colors.text,Font=Enum.Font.GothamBold,
    TextSize=15,Visible=false,AutoButtonColor=false
},gui)
round(launcher,14)
stroke(launcher,colors.accent,0.35)

local function openMenu()
    launcher.Visible=false
    main.Visible=true
    fitScale()
    main.Position=UDim2.fromScale(0.5,0.53)
    tween(main,0.22,{Position=UDim2.fromScale(0.5,0.5)})
end
local function closeMenu()
    tween(main,0.15,{Position=UDim2.fromScale(0.5,0.53)})
    task.delay(0.15,function()
        main.Visible=false
        launcher.Visible=true
    end)
end
minimize.MouseButton1Click:Connect(closeMenu)
launcher.MouseButton1Click:Connect(openMenu)

player.CharacterAdded:Connect(function(char)
    stopFlight()
    stopNoClip()
    stopInfJump()
    stopFreeCam()
    flyToggle.Set(false)
    noclipToggle.Set(false)
    infJumpToggle.Set(false)
    freeCamToggle.Set(false)
    task.defer(function()
        local h=char:WaitForChild("Humanoid",10)
        if h then
            h.WalkSpeed=state.speed
            h.UseJumpPower=true
            h.JumpPower=state.jump
        end
        applyFOV(state.fov)
    end)
end)

switchPage("Player")
updateTheme()
refreshLanguage()
refreshSpectateList()
applyFOV(state.fov)
fitScale()
if workspace.CurrentCamera then
    workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(fitScale)
end

main.Visible=true
launcher.Visible=false
main.Position=UDim2.fromScale(0.5,0.53)
tween(main,0.3,{Position=UDim2.fromScale(0.5,0.5)})

print("ArtHUB loaded successfully")
