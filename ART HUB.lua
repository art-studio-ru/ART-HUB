--[[
    ART
    Settings Interface
    Version 1.0

    Features:
    - Dark interface
    - Blue accent theme
    - Single Setting tab
    - Animated toggles
    - Animated sliders
    - Smooth minimize animation
    - Floating restore button
    - Window dragging
    - Responsive sizing
    - Settings state preservation

    For your own Roblox experience.
    Standard Roblox LocalScript API.
]]

--==================================================
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--==================================================
-- CONFIGURATION
--==================================================

local Config = {
    Name = "Art",

    Version = "1.0",

    AnimationEnabled = true,

    AnimationSpeed = 1,

    Background = Color3.fromRGB(23, 23, 27),
    Sidebar = Color3.fromRGB(28, 28, 32),
    Card = Color3.fromRGB(37, 37, 43),
    CardHover = Color3.fromRGB(46, 46, 52),

    Accent = Color3.fromRGB(0, 145, 255),
    AccentDark = Color3.fromRGB(0, 110, 220),

    Text = Color3.fromRGB(240, 240, 245),
    Muted = Color3.fromRGB(145, 145, 155),

    Border = Color3.fromRGB(58, 58, 65),

    Width = 590,
    Height = 390,

    MinimizeTime = 0.30,
    RestoreTime = 0.38
}

--==================================================
-- STATE
--==================================================

local State = {
    Open = true,
    Animating = false,
    Destroyed = false,

    Toggles = {
        Interface = true,
        Animations = true,
        Sounds = false,
        Compact = false,
        Notifications = true
    },

    Values = {
        Transparency = 0,
        AnimationSpeed = 50
    }
}

local Connections = {}

local function Track(connection)
    table.insert(Connections, connection)
    return connection
end

--==================================================
-- CLEANUP
--==================================================

local OldGui = PlayerGui:FindFirstChild("ArtInterface")

if OldGui then
    OldGui:Destroy()
end

--==================================================
-- HELPER FUNCTIONS
--==================================================

local function Create(className, properties, parent)

    local object = Instance.new(className)

    for property, value in pairs(properties or {}) do
        object[property] = value
    end

    object.Parent = parent

    return object
end

local function Tween(object, duration, properties, style, direction)

    if not State.Toggles.Animations then
        for property, value in pairs(properties) do
            object[property] = value
        end

        return nil
    end

    duration = duration / math.max(
        Config.AnimationSpeed / 50,
        0.1
    )

    local info = TweenInfo.new(
        duration,
        style or Enum.EasingStyle.Quint,
        direction or Enum.EasingDirection.Out
    )

    local animation = TweenService:Create(
        object,
        info,
        properties
    )

    animation:Play()

    return animation
end

local function AddCorner(parent, radius)

    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8)
    }, parent)
end

local function AddStroke(parent, color, transparency)

    return Create("UIStroke", {
        Color = color or Config.Border,
        Thickness = 1,
        Transparency = transparency or 0
    }, parent)
end

local function AddPadding(parent, left, right, top, bottom)

    return Create("UIPadding", {
        PaddingLeft = UDim.new(0, left or 0),
        PaddingRight = UDim.new(0, right or 0),
        PaddingTop = UDim.new(0, top or 0),
        PaddingBottom = UDim.new(0, bottom or 0)
    }, parent)
end

local function CreateLabel(parent, text, size, color, font)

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

    GroupTransparency = 0,

    ClipsDescendants = true,

    ZIndex = 2

}, Screen)

AddCorner(Main, 12)
AddStroke(Main, Config.Border, 0.25)

local OriginalSize = Main.Size
local OriginalPosition = Main.Position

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

--==================================================
-- BRAND
--==================================================

local Brand = Create("TextLabel", {

    Name = "Brand",

    BackgroundTransparency = 1,

    Position = UDim2.fromOffset(17, 10),

    Size = UDim2.new(1, -30, 0, 38),

    Text = "Art",

    TextColor3 = Config.Text,

    Font = Enum.Font.GothamBold,

    TextSize = 19,

    TextXAlignment = Enum.TextXAlignment.Left,

    ZIndex = 4

}, Sidebar)

--==================================================
-- SIDEBAR DIVIDER
--==================================================

Create("Frame", {

    Position = UDim2.fromOffset(12, 55),

    Size = UDim2.new(1, -24, 0, 1),

    BackgroundColor3 = Config.Border,

    BorderSizePixel = 0

}, Sidebar)

--==================================================
-- SETTINGS TAB
--==================================================

local SettingsItem = Create("TextButton", {

    Name = "Setting",

    Position = UDim2.fromOffset(8, 70),

    Size = UDim2.new(1, -16, 0, 36),

    BackgroundColor3 = Config.Accent,

    Text = "",

    AutoButtonColor = false,

    ZIndex = 4

}, Sidebar)

AddCorner(SettingsItem, 7)

local SettingsIcon = Create("TextLabel", {

    BackgroundTransparency = 1,

    Position = UDim2.fromOffset(9, 0),

    Size = UDim2.fromOffset(24, 36),

    Text = "⚙",

    TextColor3 = Color3.new(1, 1, 1),

    TextSize = 16,

    Font = Enum.Font.GothamBold,

    ZIndex = 5

}, SettingsItem)

local SettingsText = Create("TextLabel", {

    BackgroundTransparency = 1,

    Position = UDim2.fromOffset(36, 0),

    Size = UDim2.new(1, -40, 1, 0),

    Text = "Setting",

    TextColor3 = Color3.new(1, 1, 1),

    TextSize = 12,

    Font = Enum.Font.GothamSemibold,

    TextXAlignment = Enum.TextXAlignment.Left,

    ZIndex = 5

}, SettingsItem)

--==================================================
-- SIDEBAR FOOTER
--==================================================

local Footer = Create("TextLabel", {

    BackgroundTransparency = 1,

    Position = UDim2.new(0, 12, 1, -27),

    Size = UDim2.new(1, -24, 0, 17),

    Text = "v" .. Config.Version,

    TextColor3 = Config.Muted,

    Font = Enum.Font.Gotham,

    TextSize = 9,

    TextXAlignment = Enum.TextXAlignment.Left

}, Sidebar)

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

    Size = UDim2.new(1, 0, 0, 48),

    BackgroundTransparency = 1

}, Content)

local PageTitle = Create("TextLabel", {

    BackgroundTransparency = 1,

    Position = UDim2.fromOffset(15, 0),

    Size = UDim2.new(1, -85, 1, 0),

    Text = "Setting",

    TextColor3 = Config.Text,

    Font = Enum.Font.GothamBold,

    TextSize = 14,

    TextXAlignment = Enum.TextXAlignment.Left

}, Topbar)

--==================================================
-- MINIMIZE BUTTON
--==================================================

local MinimizeButton = Create("TextButton", {

    Name = "Minimize",

    Size = UDim2.fromOffset(27, 27),

    Position = UDim2.new(1, -39, 0, 10),

    BackgroundColor3 = Config.Card,

    Text = "−",

    TextColor3 = Config.Text,

    TextSize = 20,

    Font = Enum.Font.GothamBold,

    AutoButtonColor = false

}, Topbar)

AddCorner(MinimizeButton, 7)

--==================================================
-- CONTENT SCROLL
--==================================================

local Scroll = Create("ScrollingFrame", {

    Name = "SettingsScroll",

    Position = UDim2.fromOffset(13, 49),

    Size = UDim2.new(1, -26, 1, -61),

    BackgroundTransparency = 1,

    BorderSizePixel = 0,

    ScrollBarThickness = 3,

    ScrollBarImageColor3 = Config.Accent,

    CanvasSize = UDim2.new(0, 0, 0, 0),

    AutomaticCanvasSize = Enum.AutomaticSize.Y

}, Content)

local Layout = Create("UIListLayout", {

    Padding = UDim.new(0, 8),

    SortOrder = Enum.SortOrder.LayoutOrder

}, Scroll)

--==================================================
-- SECTION
--==================================================

local function CreateSection(title, order)

    local Section = Create("Frame", {

        Size = UDim2.new(1, -2, 0, 27),

        BackgroundTransparency = 1,

        LayoutOrder = order

    }, Scroll)

    CreateLabel(
        Section,
        title,
        10,
        Config.Muted,
        Enum.Font.GothamBold
    )

    return Section
end

--==================================================
-- SETTING ROW
--==================================================

local function CreateRow(title, description, order)

    local height = description and 57 or 43

    local Row = Create("Frame", {

        Size = UDim2.new(1, -2, 0, height),

        BackgroundColor3 = Config.Card,

        BorderSizePixel = 0,

        LayoutOrder = order

    }, Scroll)

    AddCorner(Row, 7)

    local Name = Create("TextLabel", {

        BackgroundTransparency = 1,

        Position = UDim2.fromOffset(
            12,
            description and 7 or 0
        ),

        Size = UDim2.new(1, -75, 0, 22),

        Text = title,

        TextColor3 = Config.Text,

        TextSize = 12,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left

    }, Row)

    if description then

        Create("TextLabel", {

            BackgroundTransparency = 1,

            Position = UDim2.fromOffset(12, 29),

            Size = UDim2.new(1, -75, 0, 18),

            Text = description,

            TextColor3 = Config.Muted,

            TextSize = 9,

            Font = Enum.Font.Gotham,

            TextXAlignment = Enum.TextXAlignment.Left

        }, Row)

    end

    Track(Row.MouseEnter:Connect(function()

        Tween(Row, 0.12, {
            BackgroundColor3 = Config.CardHover
        })

    end))

    Track(Row.MouseLeave:Connect(function()

        Tween(Row, 0.12, {
            BackgroundColor3 = Config.Card
        })

    end))

    return Row
end

--==================================================
-- TOGGLE CREATOR
--==================================================

local function CreateToggle(title, description, key, order)

    local Row = CreateRow(
        title,
        description,
        order
    )

    local Switch = Create("TextButton", {

        Name = key .. "Switch",

        Size = UDim2.fromOffset(38, 21),

        Position = UDim2.new(1, -49, 0.5, -10),

        BackgroundColor3 = State.Toggles[key]
            and Config.Accent
            or Color3.fromRGB(75, 75, 81),

        Text = "",

        AutoButtonColor = false

    }, Row)

    AddCorner(Switch, 20)

    local Circle = Create("Frame", {

        Size = UDim2.fromOffset(15, 15),

        Position = State.Toggles[key]
            and UDim2.new(1, -18, 0.5, -7)
            or UDim2.fromOffset(3, 3),

        BackgroundColor3 = Color3.new(1, 1, 1)

    }, Switch)

    AddCorner(Circle, 20)

    local function Refresh(animate)

        local enabled = State.Toggles[key]

        local background = enabled
            and Config.Accent
            or Color3.fromRGB(75, 75, 81)

        local position = enabled
            and UDim2.new(1, -18, 0.5, -7)
            or UDim2.fromOffset(3, 3)

        if animate then

            Tween(Switch, 0.2, {
                BackgroundColor3 = background
            })

            Tween(Circle, 0.2, {
                Position = position
            })

        else

            Switch.BackgroundColor3 = background
            Circle.Position = position

        end
    end

    Track(Switch.MouseButton1Click:Connect(function()

        State.Toggles[key] = not State.Toggles[key]

        Refresh(true)

    end))

    return {

        Set = function(value)

            State.Toggles[key] = value

            Refresh(true)

        end,

        Get = function()

            return State.Toggles[key]

        end,

        Object = Switch

    }
end

--==================================================
-- SLIDER CREATOR
--==================================================

local function CreateSlider(title, key, order)

    local Row = Create("Frame", {

        Size = UDim2.new(1, -2, 0, 62),

        BackgroundColor3 = Config.Card,

        BorderSizePixel = 0,

        LayoutOrder = order

    }, Scroll)

    AddCorner(Row, 7)

    Create("TextLabel", {

        BackgroundTransparency = 1,

        Position = UDim2.fromOffset(12, 6),

        Size = UDim2.new(0.7, 0, 0, 20),

        Text = title,

        TextColor3 = Config.Text,

        TextSize = 12,

        Font = Enum.Font.GothamMedium,

        TextXAlignment = Enum.TextXAlignment.Left

    }, Row)

    local Value = Create("TextLabel", {

        BackgroundTransparency = 1,

        Position = UDim2.new(1, -43, 0, 6),

        Size = UDim2.fromOffset(31, 20),

        Text = tostring(State.Values[key]),

        TextColor3 = Config.Muted,

        TextSize = 11,

        Font = Enum.Font.GothamMedium

    }, Row)

    local TrackBar = Create("TextButton", {

        Position = UDim2.new(0, 12, 0, 39),

        Size = UDim2.new(1, -24, 0, 5),

        BackgroundColor3 = Color3.fromRGB(64, 64, 70),

        Text = "",

        AutoButtonColor = false

    }, Row)

    AddCorner(TrackBar, 5)

    local percent = State.Values[key] / 100

    local Fill = Create("Frame", {

        Size = UDim2.new(percent, 0, 1, 0),

        BackgroundColor3 = Config.Accent

    }, TrackBar)

    AddCorner(Fill, 5)

    local Knob = Create("Frame", {

        Size = UDim2.fromOffset(13, 13),

        Position = UDim2.new(percent, -6, 0.5, -6),

        BackgroundColor3 = Color3.new(1, 1, 1)

    }, TrackBar)

    AddCorner(Knob, 20)

    local dragging = false

    local function SetValue(x)

        local width = TrackBar.AbsoluteSize.X

        if width <= 0 then
            return
        end

        local relative = x - TrackBar.AbsolutePosition.X

        local value = math.clamp(
            relative / width,
            0,
            1
        )

        local number = math.floor(value * 100 + 0.5)

        State.Values[key] = number

        Value.Text = tostring(number)

        Fill.Size = UDim2.new(value, 0, 1, 0)

        Knob.Position = UDim2.new(
            value,
            -6,
            0.5,
            -6
        )

    end

    Track(TrackBar.InputBegan:Connect(function(input)

        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true

            SetValue(input.Position.X)

        end

    end))

    Track(UserInputService.InputChanged:Connect(function(input)

        if not dragging then
            return
        end

        if input.UserInputType == Enum.UserInputType.MouseMovement
        or input.UserInputType == Enum.UserInputType.Touch then

            SetValue(input.Position.X)

        end

    end))

    Track(UserInputService.InputEnded:Connect(function(input)

        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = false

        end

    end))

    return {

        Get = function()
            return State.Values[key]
        end,

        Set = function(number)
            SetValue(
                TrackBar.AbsolutePosition.X
                + TrackBar.AbsoluteSize.X
                * math.clamp(number, 0, 100) / 100
            )
        end

    }

end

--==================================================
-- SETTINGS PAGE
--==================================================

CreateSection("GENERAL", 1)

local InterfaceToggle = CreateToggle(
    "Interface",
    "Enable the custom interface",
    "Interface",
    2
)

local AnimationToggle = CreateToggle(
    "Animations",
    "Enable interface transitions",
    "Animations",
    3
)

local SoundToggle = CreateToggle(
    "Interface sounds",
    "Interface sound effects",
    "Sounds",
    4
)

CreateSection("APPEARANCE", 5)

local CompactToggle = CreateToggle(
    "Compact mode",
    "Compact interface appearance",
    "Compact",
    6
)

local TransparencySlider = CreateSlider(
    "Transparency",
    "Transparency",
    7
)

local SpeedSlider = CreateSlider(
    "Animation speed",
    "AnimationSpeed",
    8
)

CreateSection("SYSTEM", 9)

local NotificationsToggle = CreateToggle(
    "Notifications",
    "Display interface notifications",
    "Notifications",
    10
)

--==================================================
-- FLOATING RESTORE BUTTON
--==================================================

local RestoreButton = Create("TextButton", {

    Name = "ArtRestore",

    Size = UDim2.fromOffset(48, 48),

    Position = UDim2.new(
        1,
        -75,
        0.5,
        -24
    ),

    BackgroundColor3 = Config.Background,

    Text = "A",

    TextColor3 = Color3.new(1, 1, 1),

    TextSize = 19,

    Font = Enum.Font.GothamBold,

    Visible = false,

    BackgroundTransparency = 1,

    TextTransparency = 1,

    AutoButtonColor = false,

    ZIndex = 10

}, Screen)

AddCorner(RestoreButton, 15)
AddStroke(RestoreButton, Config.Accent, 0.2)

--==================================================
-- DRAG SYSTEM
--==================================================

local function MakeDraggable(object, handle)

    local dragging = false

    local dragStart = nil
    local startPosition = nil

    Track(handle.InputBegan:Connect(function(input)

        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true

            dragStart = input.Position

            startPosition = object.Position

        end

    end))

    Track(UserInputService.InputChanged:Connect(function(input)

        if not dragging then
            return
        end

        if input.UserInputType ~= Enum.UserInputType.MouseMovement
        and input.UserInputType ~= Enum.UserInputType.Touch then
            return
        end

        local delta = input.Position - dragStart

        object.Position = UDim2.new(

            startPosition.X.Scale,
            startPosition.X.Offset + delta.X,

            startPosition.Y.Scale,
            startPosition.Y.Offset + delta.Y

        )

    end))

    Track(UserInputService.InputEnded:Connect(function(input)

        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = false

        end

    end))

end

MakeDraggable(Main, Topbar)
MakeDraggable(RestoreButton, RestoreButton)

--==================================================
-- MINIMIZE ANIMATION
--==================================================

local function Minimize()

    if State.Animating or not State.Open then
        return
    end

    State.Animating = true
    State.Open = false

    local center = Main.AbsolutePosition
        + Main.AbsoluteSize / 2

    local target = UDim2.fromOffset(
        center.X - 24,
        center.Y - 24
    )

    local duration = Config.MinimizeTime

    -- Main window shrinks toward its center.

    local shrink = Tween(Main, duration, {

        Size = UDim2.fromOffset(48, 48),

        Position = target,

        GroupTransparency = 1

    }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

    if shrink then
        shrink.Completed:Wait()
    else
        task.wait(0.05)
    end

    Main.Visible = false

    -- Restore button appears at the same location.

    RestoreButton.Position = target

    RestoreButton.Size = UDim2.fromOffset(20, 20)

    RestoreButton.Visible = true

    Tween(RestoreButton, 0.22, {

        Size = UDim2.fromOffset(48, 48),

        BackgroundTransparency = 0,

        TextTransparency = 0

    }, Enum.EasingStyle.Back)

    task.wait(0.23)

    State.Animating = false

end

--==================================================
-- RESTORE ANIMATION
--==================================================

local function Restore()

    if State.Animating or State.Open then
        return
    end

    State.Animating = true
    State.Open = true

    local duration = Config.RestoreTime

    local currentPosition = RestoreButton.Position

    -- Floating button disappears.

    local shrink = Tween(RestoreButton, 0.18, {

        Size = UDim2.fromOffset(20, 20),

        BackgroundTransparency = 1,

        TextTransparency = 1

    }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

    if shrink then
        shrink.Completed:Wait()
    else
        task.wait(0.05)
    end

    RestoreButton.Visible = false

    -- Main window appears at the saved position.

    Main.Position = UDim2.new(
        currentPosition.X.Scale,
        currentPosition.X.Offset - Config.Width / 2 + 24,
        currentPosition.Y.Scale,
        currentPosition.Y.Offset - Config.Height / 2 + 24
    )

    Main.Size = UDim2.fromOffset(48, 48)

    Main.GroupTransparency = 1

    Main.Visible = true

    local expand = Tween(Main, duration, {

        Size = OriginalSize,

        GroupTransparency = 0

    }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    if expand then
        expand.Completed:Wait()
    else
        task.wait(0.05)
    end

    State.Animating = false

end

--==================================================
-- BUTTON EVENTS
--==================================================

Track(MinimizeButton.MouseButton1Click:Connect(Minimize))

Track(RestoreButton.MouseButton1Click:Connect(Restore))

--==================================================
-- HOVER EFFECTS
--==================================================

local function AddHover(button, normal, highlighted)

    Track(button.MouseEnter:Connect(function()

        Tween(button, 0.15, {
            BackgroundColor3 = highlighted
        })

    end))

    Track(button.MouseLeave:Connect(function()

        Tween(button, 0.15, {
            BackgroundColor3 = normal
        })

    end))

end

AddHover(
    MinimizeButton,
    Config.Card,
    Config.CardHover
)

AddHover(
    RestoreButton,
    Config.Background,
    Config.CardHover
)

--==================================================
-- RESPONSIVE SCALE
--==================================================

local function UpdateScale()

    local camera = workspace.CurrentCamera

    if not camera then
        return
    end

    local viewport = camera.ViewportSize

    local scale = math.clamp(
        math.min(
            viewport.X / Config.Width,
            viewport.Y / Config.Height
        ),
        0.65,
        1
    )

    local uiScale = Main:FindFirstChildOfClass("UIScale")

    if not uiScale then

        uiScale = Create("UIScale", {
            Scale = scale
        }, Main)

    else

        uiScale.Scale = scale

    end

end

UpdateScale()

local cameraConnection

local function ConnectCamera()

    if cameraConnection then
        cameraConnection:Disconnect()
    end

    local camera = workspace.CurrentCamera

    if camera then

        cameraConnection = camera:GetPropertyChangedSignal(
            "ViewportSize"
        ):Connect(UpdateScale)

    end

end

ConnectCamera()

Track(workspace:GetPropertyChangedSignal(
    "CurrentCamera"
):Connect(function()

    ConnectCamera()
    UpdateScale()

end))

--==================================================
-- INTERFACE TOGGLE
--==================================================

Track(InterfaceToggle.Object.MouseButton1Click:Connect(function()

    if not State.Toggles.Interface then

        Main.Visible = true

    else

        Main.Visible = false

    end

end))

--==================================================
-- ANIMATION SPEED
--==================================================

local function UpdateAnimationSpeed()

    Config.AnimationSpeed = State.Values.AnimationSpeed

end

UpdateAnimationSpeed()

--==================================================
-- INITIAL APPEARANCE
--==================================================

Main.Size = UDim2.fromOffset(560, 365)

Main.GroupTransparency = 1

Tween(Main, 0.4, {

    Size = OriginalSize,

    GroupTransparency = 0

}, Enum.EasingStyle.Back)

--==================================================
-- CLEANUP FUNCTION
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
-- FINAL
--==================================================

print("--------------------------------")
print(" ART INTERFACE")
print(" Version: " .. Config.Version)
print(" Tab: Setting")
print(" Status: Loaded")
print("--------------------------------")