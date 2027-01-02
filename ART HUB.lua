--[[
    ART HUB
    Version 3.0
    Roblox Studio - LocalScript

    Mobile and PC interface
    Draggable window and floating button
    Independent position locks
    Smooth minimize and restore
    Dynamic menu size
]]

--==================================================
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--==================================================
-- CONFIG
--==================================================

local Config = {
    Width = 590,
    Height = 390,

    MinScale = 0.55,
    MaxScale = 1.15,
    DefaultScale = 1,

    Background = Color3.fromRGB(23, 23, 27),
    Sidebar = Color3.fromRGB(28, 28, 33),
    Card = Color3.fromRGB(39, 39, 45),
    CardHover = Color3.fromRGB(48, 48, 56),

    Accent = Color3.fromRGB(0, 145, 255),
    AccentDark = Color3.fromRGB(0, 110, 220),

    Text = Color3.fromRGB(242, 242, 247),
    Muted = Color3.fromRGB(145, 145, 155),
    Border = Color3.fromRGB(62, 62, 70),

    AnimationTime = 0.38,
    MinimizeTime = 0.32,
    RestoreTime = 0.42
}

--==================================================
-- STATE
--==================================================

local State = {
    Open = true,
    Busy = false,
    Destroyed = false,

    WindowPinned = false,
    ButtonPinned = false,

    Scale = Config.DefaultScale,

    WindowPosition = nil,
    ButtonPosition = nil
}

local Connections = {}

local function Track(connection)
    table.insert(Connections, connection)
    return connection
end

--==================================================
-- CLEANUP PREVIOUS INSTANCE
--==================================================

local old = PlayerGui:FindFirstChild("ArtInterface")

if old then
    old:Destroy()
end

--==================================================
-- HELPERS
--==================================================

local function Create(className, properties, parent)
    local object = Instance.new(className)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    object.Parent = parent

    return object
end

local function Corner(parent, radius)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8)
    }, parent)
end

local function Outline(parent, color, transparency)
    return Create("UIStroke", {
        Color = color or Config.Border,
        Thickness = 1,
        Transparency = transparency or 0
    }, parent)
end

local function Tween(object, duration, properties, style, direction)
    if State.Destroyed or not object or not object.Parent then
        return nil
    end

    local animation = TweenService:Create(
        object,
        TweenInfo.new(
            duration,
            style or Enum.EasingStyle.Quint,
            direction or Enum.EasingDirection.Out
        ),
        properties
    )

    animation:Play()

    return animation
end

local function Label(parent, text, size, color, font)
    return Create("TextLabel", {
        BackgroundTransparency = 1,
        Text = text,
        TextColor3 = color or Config.Text,
        TextSize = size or 12,
        Font = font or Enum.Font.Gotham,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Enum.TextYAlignment.Center,
        Size = UDim2.fromScale(1, 1)
    }, parent)
end

local function ClampPosition(object, position)
    local camera = workspace.CurrentCamera

    if not camera then
        return position
    end

    local viewport = camera.ViewportSize
    local absoluteSize = object.AbsoluteSize

    local x = math.clamp(
        position.X.Offset,
        0,
        math.max(0, viewport.X - absoluteSize.X)
    )

    local y = math.clamp(
        position.Y.Offset,
        0,
        math.max(0, viewport.Y - absoluteSize.Y)
    )

    return UDim2.fromOffset(x, y)
end

--==================================================
-- SCREEN GUI
--==================================================

local Screen = Create("ScreenGui", {
    Name = "ArtInterface",
    ResetOnSpawn = false,
    IgnoreGuiInset = true,
    DisplayOrder = 100,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling
}, PlayerGui)

--==================================================
-- MAIN WINDOW
--==================================================

local Main = Create("CanvasGroup", {
    Name = "MainWindow",
    AnchorPoint = Vector2.zero,

    Size = UDim2.fromOffset(
        Config.Width,
        Config.Height
    ),

    Position = UDim2.new(
        0.5,
        -Config.Width / 2,
        0.5,
        -Config.Height / 2
    ),

    BackgroundColor3 = Config.Background,
    BackgroundTransparency = 0,

    GroupTransparency = 0,
    ClipsDescendants = true,
    Active = true,
    ZIndex = 2
}, Screen)

Corner(Main, 14)
Outline(Main, Config.Border, 0.15)

local MainScale = Create("UIScale", {
    Scale = Config.DefaultScale
}, Main)

State.WindowPosition = Main.Position

--==================================================
-- SIDEBAR
--==================================================

local Sidebar = Create("Frame", {
    Name = "Sidebar",
    Size = UDim2.new(0, 145, 1, 0),
    BackgroundColor3 = Config.Sidebar,
    BorderSizePixel = 0,
    ZIndex = 3
}, Main)

-- Brand in upper-left corner

local Brand = Label(
    Sidebar,
    "Art",
    21,
    Config.Text,
    Enum.Font.GothamBold
)

Brand.Position = UDim2.fromOffset(18, 8)
Brand.Size = UDim2.new(1, -30, 0, 42)

Create("Frame", {
    Position = UDim2.fromOffset(12, 57),
    Size = UDim2.new(1, -24, 0, 1),
    BackgroundColor3 = Config.Border,
    BorderSizePixel = 0
}, Sidebar)

--==================================================
-- SETTING TAB
--==================================================

local Tab = Create("TextButton", {
    Name = "SettingTab",
    Position = UDim2.fromOffset(8, 72),
    Size = UDim2.new(1, -16, 0, 38),

    BackgroundColor3 = Config.Accent,
    Text = "",
    AutoButtonColor = false
}, Sidebar)

Corner(Tab, 8)

local TabText = Label(
    Tab,
    "⚙    Setting",
    12,
    Color3.new(1, 1, 1),
    Enum.Font.GothamSemibold
)

TabText.Position = UDim2.fromOffset(13, 0)

--==================================================
-- CONTENT
--==================================================

local Content = Create("Frame", {
    Name = "Content",
    Position = UDim2.fromOffset(145, 0),
    Size = UDim2.new(1, -145, 1, 0),
    BackgroundColor3 = Config.Background,
    BorderSizePixel = 0
}, Main)

--==================================================
-- TOP BAR
--==================================================

local Topbar = Create("Frame", {
    Name = "Topbar",
    Size = UDim2.new(1, 0, 0, 49),
    BackgroundTransparency = 1,
    Active = true
}, Content)

local PageTitle = Label(
    Topbar,
    "Setting",
    15,
    Config.Text,
    Enum.Font.GothamBold
)

PageTitle.Position = UDim2.fromOffset(18, 0)
PageTitle.Size = UDim2.new(1, -110, 1, 0)

--==================================================
-- PIN ICON
--==================================================

local function CreatePin(parent, position)
    local button = Create("TextButton", {
        Size = UDim2.fromOffset(32, 32),
        Position = position,
        BackgroundColor3 = Config.Card,
        Text = "",
        AutoButtonColor = false,
        Active = true,
        ZIndex = 12
    }, parent)

    Corner(button, 9)

    local outline = Outline(
        button,
        Color3.new(1, 1, 1),
        0.12
    )

    -- Pin head
    local head = Create("Frame", {
        Size = UDim2.fromOffset(9, 9),
        Position = UDim2.new(0.5, -4, 0, 5),
        BackgroundTransparency = 1,
        ZIndex = 13
    }, button)

    Corner(head, 20)

    Outline(head, Color3.new(1, 1, 1), 0)

    -- Pin stem
    local stem = Create("Frame", {
        Size = UDim2.fromOffset(3, 12),
        Position = UDim2.new(0.5, -1, 0, 13),
        Rotation = 25,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 13
    }, button)

    -- Pin point
    local point = Create("Frame", {
        Size = UDim2.fromOffset(5, 5),
        Position = UDim2.new(0.5, -2, 0, 23),
        Rotation = 45,
        BackgroundColor3 = Color3.new(1, 1, 1),
        BorderSizePixel = 0,
        ZIndex = 13
    }, button)

    return button
end

--==================================================
-- WINDOW PIN AND MINIMIZE
--==================================================

local WindowPin = CreatePin(
    Topbar,
    UDim2.new(1, -79, 0, 8)
)

local MinimizeButton = Create("TextButton", {
    Size = UDim2.fromOffset(32, 32),
    Position = UDim2.new(1, -39, 0, 8),
    BackgroundColor3 = Config.Card,
    Text = "−",
    TextColor3 = Config.Text,
    TextSize = 21,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false
}, Topbar)

Corner(MinimizeButton, 9)

--==================================================
-- SIZE SECTION
--==================================================

local Scroll = Create("ScrollingFrame", {
    Name = "SettingsScroll",
    Position = UDim2.fromOffset(14, 53),
    Size = UDim2.new(1, -28, 1, -66),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Config.Accent,
    CanvasSize = UDim2.new(0, 0, 0, 0),
    AutomaticCanvasSize = Enum.AutomaticSize.Y
}, Content)

local ScrollLayout = Create("UIListLayout", {
    Padding = UDim.new(0, 10),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Scroll)

local Section = Create("Frame", {
    Size = UDim2.new(1, -2, 0, 31),
    BackgroundTransparency = 1,
    LayoutOrder = 1
}, Scroll)

Label(
    Section,
    "SIZE",
    11,
    Config.Muted,
    Enum.Font.GothamBold
)

--==================================================
-- SIZE CARD
--==================================================

local SizeCard = Create("Frame", {
    Size = UDim2.new(1, -2, 0, 105),
    BackgroundColor3 = Config.Card,
    BorderSizePixel = 0,
    LayoutOrder = 2
}, Scroll)

Corner(SizeCard, 10)
Outline(SizeCard, Config.Border, 0.65)

local SizeTitle = Label(
    SizeCard,
    "Menu size",
    13,
    Config.Text,
    Enum.Font.GothamMedium
)

SizeTitle.Position = UDim2.fromOffset(14, 9)
SizeTitle.Size = UDim2.new(0.65, 0, 0, 22)

local SizeValue = Create("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.new(1, -65, 0, 9),
    Size = UDim2.fromOffset(50, 22),
    Text = "100%",
    TextColor3 = Config.Accent,
    TextSize = 12,
    Font = Enum.Font.GothamBold,
    TextXAlignment = Enum.TextXAlignment.Right
}, SizeCard)

local Slider = Create("Frame", {
    Position = UDim2.new(0, 15, 0, 58),
    Size = UDim2.new(1, -30, 0, 6),
    BackgroundColor3 = Color3.fromRGB(65, 65, 74),
    Active = true
}, SizeCard)

Corner(Slider, 8)

local SliderFill = Create("Frame", {
    Size = UDim2.new(0.5, 0, 1, 0),
    BackgroundColor3 = Config.Accent,
    BorderSizePixel = 0
}, Slider)

Corner(SliderFill, 8)

local SliderKnob = Create("Frame", {
    Size = UDim2.fromOffset(16, 16),
    Position = UDim2.new(0.5, -8, 0.5, -8),
    BackgroundColor3 = Color3.new(1, 1, 1),
    BorderSizePixel = 0
}, Slider)

Corner(SliderKnob, 20)
Outline(SliderKnob, Config.Accent, 0)

local MinLabel = Label(
    SizeCard,
    "55%",
    9,
    Config.Muted
)

MinLabel.Position = UDim2.new(0, 15, 0, 73)
MinLabel.Size = UDim2.fromOffset(40, 17)

local MaxLabel = Create("TextLabel", {
    BackgroundTransparency = 1,
    Position = UDim2.new(1, -55, 0, 73),
    Size = UDim2.fromOffset(40, 17),
    Text = "115%",
    TextColor3 = Config.Muted,
    TextSize = 9,
    Font = Enum.Font.Gotham,
    TextXAlignment = Enum.TextXAlignment.Right
}, SizeCard)

--==================================================
-- SIZE SLIDER
--==================================================

local sliderDragging = false
local sliderInput = nil

local function SetScaleFromX(x)
    local width = Slider.AbsoluteSize.X

    if width <= 0 then
        return
    end

    local percent = math.clamp(
        (x - Slider.AbsolutePosition.X) / width,
        0,
        1
    )

    local scale = Config.MinScale
        + percent * (Config.MaxScale - Config.MinScale)

    scale = math.floor(scale * 100 + 0.5) / 100

    State.Scale = scale

    SizeValue.Text = tostring(
        math.floor(scale * 100 + 0.5)
    ) .. "%"

    SliderFill.Size = UDim2.new(percent, 0, 1, 0)

    SliderKnob.Position = UDim2.new(
        percent,
        -8,
        0.5,
        -8
    )

    Tween(MainScale, 0.16, {
        Scale = scale
    }, Enum.EasingStyle.Quad)
end

Track(Slider.InputBegan:Connect(function(input)
    if input.UserInputType == Enum.UserInputType.MouseButton1
    or input.UserInputType == Enum.UserInputType.Touch then

        sliderDragging = true
        sliderInput = input

        SetScaleFromX(input.Position.X)
    end
end))

Track(UserInputService.InputChanged:Connect(function(input)
    if not sliderDragging then
        return
    end

    if sliderInput
    and sliderInput.UserInputType == Enum.UserInputType.Touch then

        if input == sliderInput then
            SetScaleFromX(input.Position.X)
        end

    elseif input.UserInputType == Enum.UserInputType.MouseMovement then
        SetScaleFromX(input.Position.X)
    end
end))

Track(UserInputService.InputEnded:Connect(function(input)
    if input == sliderInput
    or input.UserInputType == Enum.UserInputType.MouseButton1 then

        sliderDragging = false
        sliderInput = nil
    end
end))

--==================================================
-- FLOATING BUTTON
--==================================================

local Floating = Create("Frame", {
    Name = "ArtFloating",
    Size = UDim2.fromOffset(116, 48),
    Position = UDim2.new(1, -135, 0.5, -24),
    BackgroundColor3 = Config.Background,
    Visible = false,
    Active = true,
    ZIndex = 20
}, Screen)

Corner(Floating, 13)
Outline(Floating, Config.Border, 0.1)

-- Dedicated drag area. Buttons remain independently clickable.

local FloatingDragArea = Create("Frame", {
    Position = UDim2.fromOffset(5, 5),
    Size = UDim2.fromOffset(24, 38),
    BackgroundTransparency = 1,
    Active = true,
    ZIndex = 21
}, Floating)

local OpenButton = Create("TextButton", {
    Position = UDim2.fromOffset(30, 5),
    Size = UDim2.fromOffset(44, 38),
    BackgroundColor3 = Config.Card,
    Text = "Art",
    TextColor3 = Config.Text,
    TextSize = 14,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    ZIndex = 22
}, Floating)

Corner(OpenButton, 9)

local ButtonPin = CreatePin(
    Floating,
    UDim2.new(1, -37, 0, 8)
)

ButtonPin.ZIndex = 23

--==================================================
-- DRAG ENGINE
--==================================================

local function MakeDraggable(object, handle, pinCheck, onMoved)
    local dragging = false
    local dragInput = nil
    local startInputPosition = nil
    local startObjectPosition = nil

    Track(handle.InputBegan:Connect(function(input)
        if pinCheck() then
            return
        end

        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            dragInput = input

            startInputPosition = input.Position
            startObjectPosition = object.Position
        end
    end))

    Track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then
            return
        end

        if dragInput and dragInput.UserInputType ==
            Enum.UserInputType.Touch then

            if input ~= dragInput then
                return
            end

        elseif input.UserInputType ~=
            Enum.UserInputType.MouseMovement then

            return
        end

        local delta = input.Position - startInputPosition

        local nextPosition = UDim2.new(
            startObjectPosition.X.Scale,
            startObjectPosition.X.Offset + delta.X,
            startObjectPosition.Y.Scale,
            startObjectPosition.Y.Offset + delta.Y
        )

        object.Position = ClampPosition(
            object,
            nextPosition
        )

        if onMoved then
            onMoved(object.Position)
        end
    end))

    Track(UserInputService.InputEnded:Connect(function(input)
        if input == dragInput
        or input.UserInputType == Enum.UserInputType.MouseButton1 then

            dragging = false
            dragInput = nil
        end
    end))
end

-- Main window: drag by the empty title area only.

local WindowDragArea = Create("Frame", {
    Position = UDim2.fromOffset(110, 0),
    Size = UDim2.new(1, -200, 1, 0),
    BackgroundTransparency = 1,
    Active = true,
    ZIndex = 5
}, Topbar)

MakeDraggable(
    Main,
    WindowDragArea,
    function()
        return State.WindowPinned or State.Busy
    end,
    function(position)
        State.WindowPosition = position
    end
)

MakeDraggable(
    Floating,
    FloatingDragArea,
    function()
        return State.ButtonPinned or State.Busy
    end,
    function(position)
        State.ButtonPosition = position
    end
)

--==================================================
-- PIN VISUALS
--==================================================

local function UpdatePinVisual(button, enabled)
    local outline = button:FindFirstChildOfClass("UIStroke")

    Tween(button, 0.16, {
        BackgroundColor3 = enabled and Config.Accent or Config.Card
    })

    if outline then
        outline.Color = Color3.new(1, 1, 1)
        outline.Transparency = enabled and 0 or 0.12
    end
end

Track(WindowPin.Activated:Connect(function()
    State.WindowPinned = not State.WindowPinned

    UpdatePinVisual(
        WindowPin,
        State.WindowPinned
    )
end))

Track(ButtonPin.Activated:Connect(function()
    State.ButtonPinned = not State.ButtonPinned

    UpdatePinVisual(
        ButtonPin,
        State.ButtonPinned
    )
end))

--==================================================
-- BUTTON HOVER
--==================================================

local function Hover(button, normal, highlighted)
    Track(button.MouseEnter:Connect(function()
        Tween(button, 0.16, {
            BackgroundColor3 = highlighted
        })
    end))

    Track(button.MouseLeave:Connect(function()
        Tween(button, 0.16, {
            BackgroundColor3 = normal
        })
    end))
end

Hover(
    MinimizeButton,
    Config.Card,
    Config.CardHover
)

Hover(
    OpenButton,
    Config.Card,
    Config.CardHover
)

--==================================================
-- MINIMIZE ANIMATION
--==================================================

local function Minimize()
    if State.Busy or not State.Open then
        return
    end

    State.Busy = true

    -- Save exact window location.

    State.WindowPosition = Main.Position

    -- The floating button appears at its own current location.
    -- The window shrinks toward the floating button center.

    local buttonCenter = Floating.Position

    local targetPosition = UDim2.new(
        buttonCenter.X.Scale,
        buttonCenter.X.Offset,
        buttonCenter.Y.Scale,
        buttonCenter.Y.Offset
    )

    local targetSize = UDim2.fromOffset(12, 12)

    local startPosition = Main.Position
    local startSize = Main.Size

    local animation = Tween(
        Main,
        Config.MinimizeTime,
        {
            Position = targetPosition,
            Size = targetSize,
            GroupTransparency = 1
        },
        Enum.EasingStyle.Quint,
        Enum.EasingDirection.In
    )

    if animation then
        animation.Completed:Wait()
    end

    Main.Visible = false

    -- Button remains exactly where it was.

    Floating.Visible = true
    Floating.BackgroundTransparency = 1

    for _, child in ipairs(Floating:GetChildren()) do
        if child:IsA("GuiObject") then
            child.Visible = true

            if child:IsA("TextButton") then
                child.BackgroundTransparency = 1
                child.TextTransparency = 1
            end
        end
    end

    Tween(Floating, 0.24, {
        BackgroundTransparency = 0
    })

    for _, child in ipairs(Floating:GetChildren()) do
        if child:IsA("TextButton") then
            Tween(child, 0.24, {
                BackgroundTransparency = 0,
                TextTransparency = 0
            })
        end
    end

    State.Open = false
    State.Busy = false
end

--==================================================
-- RESTORE ANIMATION
--==================================================

local function Restore()
    if State.Busy or State.Open then
        return
    end

    State.Busy = true

    -- Current floating button location is the animation origin.

    local buttonPosition = Floating.Position

    local targetPosition = State.WindowPosition

    Floating.Visible = false

    -- Begin window animation from the exact button location.

    Main.Position = buttonPosition
    Main.Size = UDim2.fromOffset(12, 12)
    Main.GroupTransparency = 1
    Main.Visible = true

    local animation = Tween(
        Main,
        Config.RestoreTime,
        {
            Position = targetPosition,
            Size = UDim2.fromOffset(
                Config.Width,
                Config.Height
            ),
            GroupTransparency = 0
        },
        Enum.EasingStyle.Quint,
        Enum.EasingDirection.Out
    )

    if animation then
        animation.Completed:Wait()
    end

    State.Open = true
    State.Busy = false
end

--==================================================
-- EVENTS
--==================================================

Track(MinimizeButton.Activated:Connect(Minimize))

Track(OpenButton.Activated:Connect(Restore))

Track(Tab.Activated:Connect(function()
    PageTitle.Text = "Setting"
end))

--==================================================
-- RESPONSIVE SIZE
--==================================================

local function UpdateViewport()
    local camera = workspace.CurrentCamera

    if not camera then
        return
    end

    local viewport = camera.ViewportSize

    local maxWidth = math.max(280, viewport.X - 20)
    local maxHeight = math.max(240, viewport.Y - 30)

    local fitScale = math.min(
        maxWidth / Config.Width,
        maxHeight / Config.Height
    )

    fitScale = math.clamp(
        fitScale,
        Config.MinScale,
        Config.MaxScale
    )

    if State.Open then
        MainScale.Scale = math.min(
            State.Scale,
            fitScale
        )
    end
end

UpdateViewport()

local cameraConnection

local function ConnectCamera()
    if cameraConnection then
        cameraConnection:Disconnect()
    end

    local camera = workspace.CurrentCamera

    if camera then
        cameraConnection =
            camera:GetPropertyChangedSignal("ViewportSize"):Connect(
                UpdateViewport
            )
    end
end

ConnectCamera()

Track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    ConnectCamera()
    UpdateViewport()
end))

--==================================================
-- SAFE INITIAL POSITION
--==================================================

local camera = workspace.CurrentCamera

if camera then
    local viewport = camera.ViewportSize

    Floating.Position = UDim2.fromOffset(
        math.max(8, viewport.X - 135),
        math.floor(viewport.Y * 0.5 - 24)
    )
end

State.ButtonPosition = Floating.Position

--==================================================
-- CLEANUP
--==================================================

local function DestroyArt()
    if State.Destroyed then
        return
    end

    State.Destroyed = true

    for _, connection in ipairs(Connections) do
        if connection.Connected then
            connection:Disconnect()
        end
    end

    if cameraConnection then
        cameraConnection:Disconnect()
    end

    Screen:Destroy()
end

--==================================================
-- STARTUP
--==================================================

Main.GroupTransparency = 1
Main.Size = UDim2.fromOffset(30, 30)

local startup = Tween(
    Main,
    0.55,
    {
        Size = UDim2.fromOffset(
            Config.Width,
            Config.Height
        ),
        GroupTransparency = 0
    },
    Enum.EasingStyle.Quint,
    Enum.EasingDirection.Out
)

print("[ART] Interface loaded")
print("[ART] Mobile controls enabled")
print("[ART] Size controller enabled")
print("[ART] Pin controls enabled")
print("[ART] Version 3.0")