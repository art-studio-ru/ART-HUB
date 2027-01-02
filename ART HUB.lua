--[[
    ART | Settings Interface
    Version 2.0
    Roblox Studio - LocalScript
    Mobile + PC support
]]

--==================================================
-- SERVICES
--==================================================

local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")

--==================================================
-- CONFIG
--==================================================

local Config = {
    Width = 590,
    Height = 390,

    Background = Color3.fromRGB(23, 23, 28),
    Sidebar = Color3.fromRGB(29, 29, 35),
    Card = Color3.fromRGB(38, 38, 45),
    CardHover = Color3.fromRGB(47, 47, 55),

    Accent = Color3.fromRGB(0, 145, 255),
    AccentDark = Color3.fromRGB(0, 105, 210),

    Text = Color3.fromRGB(242, 242, 247),
    Muted = Color3.fromRGB(145, 145, 158),
    Border = Color3.fromRGB(65, 65, 75),

    AnimationSpeed = 50,
    Animations = true
}

local State = {
    Open = true,
    Animating = false,

    WindowPinned = false,
    ButtonPinned = false,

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

--==================================================
-- CLEANUP OLD GUI
--==================================================

local OldGui = PlayerGui:FindFirstChild("ArtInterface")

if OldGui then
    OldGui:Destroy()
end

--==================================================
-- HELPERS
--==================================================

local Connections = {}

local function Track(connection)
    table.insert(Connections, connection)
    return connection
end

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

    local speed = math.max(Config.AnimationSpeed / 50, 0.1)

    local animation = TweenService:Create(
        object,
        TweenInfo.new(
            duration / speed,
            style or Enum.EasingStyle.Quint,
            direction or Enum.EasingDirection.Out
        ),
        properties
    )

    animation:Play()

    return animation
end

local function Corner(parent, radius)
    return Create("UICorner", {
        CornerRadius = UDim.new(0, radius or 8)
    }, parent)
end

local function Stroke(parent, color, transparency)
    return Create("UIStroke", {
        Color = color or Config.Border,
        Thickness = 1,
        Transparency = transparency or 0
    }, parent)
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

local function Notify(message)
    if not State.Toggles.Notifications then
        return
    end

    local notification = Create("TextLabel", {
        Name = "Notification",
        Size = UDim2.fromOffset(230, 38),
        Position = UDim2.new(1, -245, 1, -55),
        BackgroundColor3 = Config.Card,
        BackgroundTransparency = 0.05,
        Text = message,
        TextColor3 = Config.Text,
        Font = Enum.Font.GothamMedium,
        TextSize = 11,
        TextWrapped = true,
        ZIndex = 30
    }, Screen)

    Corner(notification, 9)
    Stroke(notification, Config.Border)

    notification.TextTransparency = 1
    notification.BackgroundTransparency = 1

    Tween(notification, 0.2, {
        TextTransparency = 0,
        BackgroundTransparency = 0.05
    })

    task.delay(2, function()
        if notification and notification.Parent then
            Tween(notification, 0.2, {
                TextTransparency = 1,
                BackgroundTransparency = 1
            })

            task.delay(0.25, function()
                if notification then
                    notification:Destroy()
                end
            end)
        end
    end)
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
    Size = UDim2.fromOffset(Config.Width, Config.Height),
    Position = UDim2.new(0.5, -Config.Width / 2, 0.5, -Config.Height / 2),
    BackgroundColor3 = Config.Background,
    GroupTransparency = 0,
    ClipsDescendants = true,
    Active = true,
    ZIndex = 2
}, Screen)

Corner(Main, 13)
Stroke(Main, Config.Border, 0.2)

local MainScale = Create("UIScale", {
    Scale = 1
}, Main)

local SavedWindowPosition = Main.Position
local SavedWindowSize = Main.Size

--==================================================
-- SIDEBAR
--==================================================

local Sidebar = Create("Frame", {
    Size = UDim2.new(0, 145, 1, 0),
    BackgroundColor3 = Config.Sidebar,
    BorderSizePixel = 0,
    ZIndex = 3
}, Main)

Label(Sidebar, "Art", 20, Config.Text, Enum.Font.GothamBold).Position =
    UDim2.fromOffset(17, 9)

Create("Frame", {
    Position = UDim2.fromOffset(12, 55),
    Size = UDim2.new(1, -24, 0, 1),
    BackgroundColor3 = Config.Border,
    BorderSizePixel = 0
}, Sidebar)

local SettingsItem = Create("TextButton", {
    Position = UDim2.fromOffset(8, 70),
    Size = UDim2.new(1, -16, 0, 37),
    BackgroundColor3 = Config.Accent,
    Text = "",
    AutoButtonColor = false,
    ZIndex = 4
}, Sidebar)

Corner(SettingsItem, 8)

Label(SettingsItem, "⚙     Setting", 12, Color3.new(1, 1, 1),
    Enum.Font.GothamSemibold).Position = UDim2.fromOffset(13, 0)

Label(Sidebar, "v2.0", 9, Config.Muted).Position =
    UDim2.new(0, 13, 1, -27)

--==================================================
-- CONTENT
--==================================================

local Content = Create("Frame", {
    Position = UDim2.fromOffset(145, 0),
    Size = UDim2.new(1, -145, 1, 0),
    BackgroundColor3 = Config.Background,
    BorderSizePixel = 0
}, Main)

--==================================================
-- TOP BAR
--==================================================

local Topbar = Create("Frame", {
    Size = UDim2.new(1, 0, 0, 48),
    BackgroundTransparency = 1,
    Active = true
}, Content)

local PageTitle = Label(Topbar, "Setting", 15, Config.Text,
    Enum.Font.GothamBold)

PageTitle.Position = UDim2.fromOffset(15, 0)
PageTitle.Size = UDim2.new(1, -130, 1, 0)

--==================================================
-- PIN BUTTON CREATOR
--==================================================

local function CreatePin(parent, position)
    local button = Create("TextButton", {
        Size = UDim2.fromOffset(29, 29),
        Position = position,
        BackgroundColor3 = Config.Card,
        Text = "⌖",
        TextColor3 = Color3.new(1, 1, 1),
        TextSize = 20,
        Font = Enum.Font.GothamBold,
        AutoButtonColor = false,
        ZIndex = 10
    }, parent)

    Corner(button, 8)
    Stroke(button, Color3.new(1, 1, 1), 0.15)

    return button
end

--==================================================
-- WINDOW PIN
--==================================================

local WindowPin = CreatePin(
    Topbar,
    UDim2.new(1, -77, 0, 9)
)

--==================================================
-- MINIMIZE BUTTON
--==================================================

local MinimizeButton = Create("TextButton", {
    Size = UDim2.fromOffset(29, 29),
    Position = UDim2.new(1, -39, 0, 9),
    BackgroundColor3 = Config.Card,
    Text = "−",
    TextColor3 = Config.Text,
    TextSize = 20,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    ZIndex = 10
}, Topbar)

Corner(MinimizeButton, 8)

--==================================================
-- SCROLL AREA
--==================================================

local Scroll = Create("ScrollingFrame", {
    Position = UDim2.fromOffset(13, 49),
    Size = UDim2.new(1, -26, 1, -61),
    BackgroundTransparency = 1,
    BorderSizePixel = 0,
    ScrollBarThickness = 3,
    ScrollBarImageColor3 = Config.Accent,
    CanvasSize = UDim2.new(),
    AutomaticCanvasSize = Enum.AutomaticSize.Y,
    ScrollingDirection = Enum.ScrollingDirection.Y
}, Content)

Create("UIListLayout", {
    Padding = UDim.new(0, 8),
    SortOrder = Enum.SortOrder.LayoutOrder
}, Scroll)

--==================================================
-- SECTION
--==================================================

local function CreateSection(title, order)
    local section = Create("Frame", {
        Size = UDim2.new(1, -2, 0, 25),
        BackgroundTransparency = 1,
        LayoutOrder = order
    }, Scroll)

    Label(section, title, 10, Config.Muted,
        Enum.Font.GothamBold)

    return section
end

--==================================================
-- SETTING ROW
--==================================================

local function CreateRow(title, description, order)
    local height = description and 57 or 43

    local row = Create("Frame", {
        Size = UDim2.new(1, -2, 0, height),
        BackgroundColor3 = Config.Card,
        BorderSizePixel = 0,
        LayoutOrder = order
    }, Scroll)

    Corner(row, 8)

    local name = Create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(12, description and 6 or 0),
        Size = UDim2.new(1, -75, 0, 22),
        Text = title,
        TextColor3 = Config.Text,
        TextSize = 12,
        Font = Enum.Font.GothamMedium,
        TextXAlignment = Enum.TextXAlignment.Left
    }, row)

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
        }, row)
    end

    Track(row.MouseEnter:Connect(function()
        Tween(row, 0.12, {
            BackgroundColor3 = Config.CardHover
        })
    end))

    Track(row.MouseLeave:Connect(function()
        Tween(row, 0.12, {
            BackgroundColor3 = Config.Card
        })
    end))

    return row
end

--==================================================
-- TOGGLE
--==================================================

local function CreateToggle(title, description, key, order, callback)
    local row = CreateRow(title, description, order)

    local switch = Create("TextButton", {
        Size = UDim2.fromOffset(39, 21),
        Position = UDim2.new(1, -50, 0.5, -10),
        BackgroundColor3 = Config.CardHover,
        Text = "",
        AutoButtonColor = false
    }, row)

    Corner(switch, 20)

    local circle = Create("Frame", {
        Size = UDim2.fromOffset(15, 15),
        Position = UDim2.fromOffset(3, 3),
        BackgroundColor3 = Color3.new(1, 1, 1)
    }, switch)

    Corner(circle, 20)

    local function Refresh(animate)
        local enabled = State.Toggles[key]

        local color = enabled and Config.Accent or
            Color3.fromRGB(75, 75, 83)

        local position = enabled and
            UDim2.new(1, -18, 0.5, -7) or
            UDim2.fromOffset(3, 3)

        if animate then
            Tween(switch, 0.18, {
                BackgroundColor3 = color
            })

            Tween(circle, 0.18, {
                Position = position
            })
        else
            switch.BackgroundColor3 = color
            circle.Position = position
        end
    end

    local function Set(value)
        State.Toggles[key] = value
        Refresh(true)

        if callback then
            callback(value)
        end
    end

    Track(switch.Activated:Connect(function()
        Set(not State.Toggles[key])
    end))

    Refresh(false)

    return {
        Set = Set,
        Get = function()
            return State.Toggles[key]
        end,
        Object = switch
    }
end

--==================================================
-- SLIDER
--==================================================

local function CreateSlider(title, key, order, callback)
    local row = Create("Frame", {
        Size = UDim2.new(1, -2, 0, 64),
        BackgroundColor3 = Config.Card,
        BorderSizePixel = 0,
        LayoutOrder = order
    }, Scroll)

    Corner(row, 8)

    local titleLabel = Label(row, title, 12, Config.Text,
        Enum.Font.GothamMedium)

    titleLabel.Position = UDim2.fromOffset(12, 5)
    titleLabel.Size = UDim2.new(0.7, 0, 0, 22)

    local valueLabel = Create("TextLabel", {
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -44, 0, 5),
        Size = UDim2.fromOffset(32, 22),
        Text = tostring(State.Values[key]),
        TextColor3 = Config.Muted,
        TextSize = 11,
        Font = Enum.Font.GothamMedium
    }, row)

    local bar = Create("Frame", {
        Position = UDim2.new(0, 12, 0, 42),
        Size = UDim2.new(1, -24, 0, 5),
        BackgroundColor3 = Color3.fromRGB(65, 65, 75),
        Active = true
    }, row)

    Corner(bar, 5)

    local fill = Create("Frame", {
        Size = UDim2.new(State.Values[key] / 100, 0, 1, 0),
        BackgroundColor3 = Config.Accent
    }, bar)

    Corner(fill, 5)

    local knob = Create("Frame", {
        Size = UDim2.fromOffset(13, 13),
        Position = UDim2.new(State.Values[key] / 100, -6, 0.5, -6),
        BackgroundColor3 = Color3.new(1, 1, 1),
        Active = false
    }, bar)

    Corner(knob, 20)

    local dragging = false
    local activeInput = nil

    local function SetValue(value)
        value = math.clamp(math.floor(value + 0.5), 0, 100)

        State.Values[key] = value

        local percent = value / 100

        valueLabel.Text = tostring(value)
        fill.Size = UDim2.new(percent, 0, 1, 0)
        knob.Position = UDim2.new(percent, -6, 0.5, -6)

        if callback then
            callback(value)
        end
    end

    local function UpdateFromX(x)
        local width = bar.AbsoluteSize.X

        if width <= 0 then
            return
        end

        local percent = math.clamp(
            (x - bar.AbsolutePosition.X) / width,
            0,
            1
        )

        SetValue(percent * 100)
    end

    Track(bar.InputBegan:Connect(function(input)
        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            activeInput = input

            UpdateFromX(input.Position.X)
        end
    end))

    Track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then
            return
        end

        if activeInput and activeInput.UserInputType ==
            Enum.UserInputType.Touch then

            if input == activeInput then
                UpdateFromX(input.Position.X)
            end

        elseif input.UserInputType ==
            Enum.UserInputType.MouseMovement then

            UpdateFromX(input.Position.X)
        end
    end))

    Track(UserInputService.InputEnded:Connect(function(input)
        if input == activeInput
        or input.UserInputType == Enum.UserInputType.MouseButton1 then

            dragging = false
            activeInput = nil
        end
    end))

    return {
        Get = function()
            return State.Values[key]
        end,

        Set = Set
    }
end

--==================================================
-- SETTINGS
--==================================================

CreateSection("GENERAL", 1)

local InterfaceToggle = CreateToggle(
    "Interface",
    "Enable or disable the settings controls",
    "Interface",
    2,
    function(enabled)
        Scroll.Visible = enabled
        PageTitle.Text = enabled and "Setting" or "Interface disabled"
        Notify(enabled and "Interface enabled" or "Interface disabled")
    end
)

local AnimationToggle = CreateToggle(
    "Animations",
    "Enable interface transitions",
    "Animations",
    3,
    function(enabled)
        Config.Animations = enabled
        Notify(enabled and "Animations enabled" or "Animations disabled")
    end
)

CreateToggle(
    "Interface sounds",
    "Sound effects setting",
    "Sounds",
    4,
    function(enabled)
        Notify(enabled and "Sounds enabled" or "Sounds disabled")
    end
)

CreateSection("APPEARANCE", 5)

CreateToggle(
    "Compact mode",
    "Use a more compact settings layout",
    "Compact",
    6,
    function(enabled)
        for _, child in ipairs(Scroll:GetChildren()) do
            if child:IsA("Frame") and child:FindFirstChildOfClass("UICorner") then
                if child:FindFirstChildWhichIsA("TextButton") then
                    child.Size = UDim2.new(1, -2, 0, enabled and 47 or 57)
                end
            end
        end

        Notify(enabled and "Compact mode enabled" or "Compact mode disabled")
    end
)

local TransparencySlider = CreateSlider(
    "Transparency",
    "Transparency",
    7,
    function(value)
        local transparency = value / 100

        Main.BackgroundTransparency = transparency * 0.45
        Content.BackgroundTransparency = transparency * 0.45
        Sidebar.BackgroundTransparency = transparency * 0.45
    end
)

local SpeedSlider = CreateSlider(
    "Animation speed",
    "AnimationSpeed",
    8,
    function(value)
        Config.AnimationSpeed = math.max(value, 10)
    end
)

CreateSection("SYSTEM", 9)

CreateToggle(
    "Notifications",
    "Display interface notifications",
    "Notifications",
    10
)

--==================================================
-- FLOATING BUTTON PANEL
--==================================================

local Floating = Create("Frame", {
    Name = "ArtFloating",
    Size = UDim2.fromOffset(116, 46),
    Position = UDim2.new(1, -135, 0.5, -23),
    BackgroundColor3 = Config.Background,
    BackgroundTransparency = 0,
    Visible = false,
    Active = true,
    ZIndex = 20
}, Screen)

Corner(Floating, 12)
Stroke(Floating, Config.Border, 0.1)

local OpenButton = Create("TextButton", {
    Position = UDim2.fromOffset(5, 5),
    Size = UDim2.fromOffset(67, 36),
    BackgroundColor3 = Config.Card,
    Text = "Art",
    TextColor3 = Config.Text,
    TextSize = 15,
    Font = Enum.Font.GothamBold,
    AutoButtonColor = false,
    ZIndex = 21
}, Floating)

Corner(OpenButton, 9)

local ButtonPin = CreatePin(
    Floating,
    UDim2.new(1, -39, 0, 8)
)

ButtonPin.Size = UDim2.fromOffset(29, 30)
ButtonPin.ZIndex = 22

--==================================================
-- DRAG SYSTEM - TOUCH AND MOUSE
--==================================================

local function MakeDraggable(object, handle, isPinned)
    local dragging = false
    local activeInput = nil

    local dragStart = nil
    local startPosition = nil

    Track(handle.InputBegan:Connect(function(input)
        if isPinned() then
            return
        end

        if input.UserInputType == Enum.UserInputType.MouseButton1
        or input.UserInputType == Enum.UserInputType.Touch then

            dragging = true
            activeInput = input

            dragStart = input.Position
            startPosition = object.Position

            if input.UserInputType == Enum.UserInputType.Touch then
                Track(input.Changed:Connect(function()
                    if input.UserInputState == Enum.UserInputState.End then
                        dragging = false
                        activeInput = nil
                    end
                end))
            end
        end
    end))

    Track(UserInputService.InputChanged:Connect(function(input)
        if not dragging then
            return
        end

        if activeInput and activeInput.UserInputType ==
            Enum.UserInputType.Touch then

            if input ~= activeInput then
                return
            end

        elseif input.UserInputType ~= Enum.UserInputType.MouseMovement then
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
        if input == activeInput
        or input.UserInputType == Enum.UserInputType.MouseButton1 then

            dragging = false
            activeInput = nil
        end
    end))
end

-- Use the title area as the window drag handle.
MakeDraggable(Main, PageTitle, function()
    return State.WindowPinned
end)

-- The floating panel can be dragged from its background.
MakeDraggable(Floating, Floating, function()
    return State.ButtonPinned
end)

--==================================================
-- PIN EVENTS
--==================================================

local function RefreshPin(button, pinned)
    Tween(button, 0.15, {
        BackgroundColor3 = pinned and Config.Accent or Config.Card,
        TextColor3 = Color3.new(1, 1, 1)
    })

    local outline = button:FindFirstChildOfClass("UIStroke")

    if outline then
        outline.Color = Color3.new(1, 1, 1)
        outline.Transparency = pinned and 0 or 0.15
    end
end

Track(WindowPin.Activated:Connect(function()
    State.WindowPinned = not State.WindowPinned

    RefreshPin(WindowPin, State.WindowPinned)

    Notify(State.WindowPinned and
        "Window position locked" or
        "Window position unlocked")
end))

Track(ButtonPin.Activated:Connect(function()
    State.ButtonPinned = not State.ButtonPinned

    RefreshPin(ButtonPin, State.ButtonPinned)

    Notify(State.ButtonPinned and
        "Button position locked" or
        "Button position unlocked")
end))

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
            (viewport.X - 20) / Config.Width,
            (viewport.Y - 30) / Config.Height
        ),
        0.55,
        1
    )

    MainScale.Scale = scale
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

Track(workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(function()
    ConnectCamera()
    UpdateScale()
end))

--==================================================
-- MINIMIZE
--==================================================

local function Minimize()
    if State.Animating or not State.Open then
        return
    end

    State.Animating = true

    SavedWindowPosition = Main.Position
    SavedWindowSize = Main.Size

    local center = Main.AbsolutePosition + Main.AbsoluteSize / 2

    local target = UDim2.fromOffset(
        center.X - 58,
        center.Y - 23
    )

    local animation = Tween(Main, 0.25, {
        Size = UDim2.fromOffset(116, 46),
        Position = target,
        GroupTransparency = 1
    }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

    if animation then
        animation.Completed:Wait()
    end

    Main.Visible = false

    Floating.Position = target
    Floating.Size = UDim2.fromOffset(116, 46)
    Floating.Visible = true

    Floating.BackgroundTransparency = 1

    for _, child in ipairs(Floating:GetChildren()) do
        if child:IsA("TextButton") then
            child.BackgroundTransparency = 1
            child.TextTransparency = 1
        end
    end

    Tween(Floating, 0.2, {
        BackgroundTransparency = 0
    })

    for _, child in ipairs(Floating:GetChildren()) do
        if child:IsA("TextButton") then
            Tween(child, 0.2, {
                BackgroundTransparency = 0,
                TextTransparency = 0
            })
        end
    end

    State.Open = false
    State.Animating = false
end

--==================================================
-- RESTORE
--==================================================

local function Restore()
    if State.Animating or State.Open then
        return
    end

    State.Animating = true

    local targetPosition = Floating.Position

    local animation = Tween(Floating, 0.15, {
        BackgroundTransparency = 1
    }, Enum.EasingStyle.Quint, Enum.EasingDirection.In)

    if animation then
        animation.Completed:Wait()
    end

    Floating.Visible = false

    -- Restore exact saved position.
    Main.Position = SavedWindowPosition
    Main.Size = UDim2.fromOffset(48, 48)
    Main.GroupTransparency = 1
    Main.Visible = true

    local expand = Tween(Main, 0.35, {
        Size = SavedWindowSize,
        GroupTransparency = 0
    }, Enum.EasingStyle.Back, Enum.EasingDirection.Out)

    if expand then
        expand.Completed:Wait()
    end

    State.Open = true
    State.Animating = false
end

--==================================================
-- BUTTON EVENTS
--==================================================

Track(MinimizeButton.Activated:Connect(Minimize))
Track(OpenButton.Activated:Connect(Restore))

Track(SettingsItem.Activated:Connect(function()
    Scroll.Visible = true
    PageTitle.Text = "Setting"
end))

--==================================================
-- HOVER EFFECTS
--==================================================

local function AddHover(button, normal, highlighted)
    Track(button.MouseEnter:Connect(function()
        Tween(button, 0.12, {
            BackgroundColor3 = highlighted
        })
    end))

    Track(button.MouseLeave:Connect(function()
        Tween(button, 0.12, {
            BackgroundColor3 = normal
        })
    end))
end

AddHover(MinimizeButton, Config.Card, Config.CardHover)
AddHover(OpenButton, Config.Card, Config.CardHover)

--==================================================
-- INITIAL ANIMATION
--==================================================

Main.Size = UDim2.fromOffset(48, 48)
Main.GroupTransparency = 1

Tween(Main, 0.4, {
    Size = UDim2.fromOffset(Config.Width, Config.Height),
    GroupTransparency = 0
}, Enum.EasingStyle.Back)

--==================================================
-- CLEANUP
--==================================================

local function DestroyArt()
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
-- READY
--==================================================

print("--------------------------------")
print(" ART INTERFACE")
print(" Version: 2.0")
print(" Mobile support: Enabled")
print(" Status: Loaded")
print("--------------------------------")