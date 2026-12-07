--[[
    Ui3
    Obsidian's layout and API, dressed in Syde's colors and style.

    Supported so far:
        Library:CreateWindow / Library:Notify
        Window:AddTab
        Tab:AddGroupbox / AddLeftGroupbox / AddRightGroupbox / AddBigGroupbox
        Groupbox:AddToggle / AddCheckbox / AddButton / AddLabel / AddDivider
                 AddSlider / AddDropdown / AddInput
        Big groupbox only: AddProgressBar / AddStatCards / AddLog
        Toggle + Label addons: AddColorPicker / AddKeyPicker
        Built-in settings panel (gear icon): menu keybind, accent, configs, unload
]]

local cloneref = (cloneref or clonereference or function(Object)
    return Object
end)

local Players = cloneref(game:GetService("Players"))
local RunService = cloneref(game:GetService("RunService"))
local TweenService = cloneref(game:GetService("TweenService"))
local UserInputService = cloneref(game:GetService("UserInputService"))
local GuiService = cloneref(game:GetService("GuiService"))
local HttpService = cloneref(game:GetService("HttpService"))
local CoreGui = cloneref(game:GetService("CoreGui"))

local LocalPlayer = Players.LocalPlayer

local getgenv = getgenv or function()
    return shared
end
local protectgui = protectgui or (syn and syn.protect_gui) or function() end
local gethui = gethui or function()
    return CoreGui
end

local Toggles = {}
local Options = {}

local Library = {
    Toggles = Toggles,
    Options = Options,

    -- Strong keys on purpose: a weak table lets Roblox collect the Lua handle of an
    -- instance we no longer reference (e.g. icons), which silently drops it from theming.
    Registry = {},
    Updaters = {},
    Signals = {},
    UnloadCallbacks = {},
    ScrollFrames = {},
    Tabs = {},

    ActiveTab = nil,
    OpenedPopup = nil,

    -- Set while the pointer is dragging something (slider, color map, window...).
    -- Everything else ignores hovers and clicks until it's released.
    Dragging = nil,
    LastDragEnd = 0,
    LastKeyPick = 0,

    -- Config system
    ConfigFolder = "Ui3",
    IgnoreIndexes = {},
    PendingConfig = {},

    Toggled = false,
    Unloaded = false,
    ForceCheckbox = false,

    ToggleKeybind = Enum.KeyCode.RightControl,
    CornerRadius = 8,

    -- Background transparency by role, so the theme shows through. Groupboxes are a little
    -- see-through; elements on them are more solid. See Library:SetTransparency.
    Transparency = {
        Groupbox = 0.25,
        Element = 0.12,
    },
    -- What SetTransparency asked for; glass themes override it while they're active.
    BaseTransparency = {
        Groupbox = 0.25,
        Element = 0.12,
    },
    TransparencyRegistry = {},
    RoleCleanup = {},

    -- DPI scaling (like Obsidian): every top level piece of UI has a UIScale in Library.Scales.
    DPIScale = 1,
    Scales = {},
    IsMobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled,

    --// Syde palette, pushed darker \\--
    Scheme = {
        BackgroundColor = Color3.fromRGB(9, 9, 9),
        ContainerColor = Color3.fromRGB(11, 11, 11),
        MainColor = Color3.fromRGB(14, 14, 14),
        SecondaryColor = Color3.fromRGB(19, 19, 19),
        -- Fixed monochrome accent. Accent fills show it at ~80% (grey) with a light sweeping
        -- across them; strokes, text and icons use it as is (soft white). See ThemeAnimation.
        AccentColor = Color3.fromRGB(225, 225, 225),
        OutlineColor = Color3.fromRGB(28, 28, 28),
        FontColor = Color3.fromRGB(255, 255, 255),
        Font = Font.new("rbxasset://fonts/families/GothamSSm.json", Enum.FontWeight.Medium),

        ShadowColor = Color3.fromRGB(0, 0, 0), -- window shadow; themes turn it into a colored glow
        RedColor = Color3.fromRGB(255, 101, 104),
        DarkColor = Color3.fromRGB(0, 0, 0),
        WhiteColor = Color3.fromRGB(255, 255, 255),

        -- Surface tints. Normally the same as Main / Secondary / Outline; glass themes make
        -- groupboxes and elements a light frost and give borders a white rim.
        GroupboxColor = Color3.fromRGB(14, 14, 14),
        ElementColor = Color3.fromRGB(19, 19, 19),
        RimColor = Color3.fromRGB(28, 28, 28),
    },

    --// Syde-style easing: long, smooth, exponential \\--
    TweenInfo = TweenInfo.new(0.45, Enum.EasingStyle.Exponential, Enum.EasingDirection.Out),
    FastTweenInfo = TweenInfo.new(0.2, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
    DragTweenInfo = TweenInfo.new(0.08, Enum.EasingStyle.Quart, Enum.EasingDirection.Out),
}

local Assets = {
    Shadow = "rbxassetid://5554236805",
    SaturationMap = "rbxassetid://4155801252",
    Checkers = "rbxassetid://139785960036434",
}

--// Lucide icons (same module Obsidian uses; sprites are 24x24, so never draw them larger) \\--
-- The old mstudio45 copy is gone (404); deividcomsono's is the maintained one.
local Icons
for _, Url in {
    "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/refs/heads/main/source.lua",
    "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/main/source.lua",
} do
    local Ok, Result = pcall(function()
        return loadstring(game:HttpGet(Url))()
    end)
    if Ok and typeof(Result) == "table" and Result.GetAsset then
        Icons = Result
        break
    end
end
if not Icons then
    warn("[Ui3] couldn't load the icon pack; only the built-in icons will show")
end

-- Built-in icons, so the library's own buttons always have icons even if the icon pack can't
-- be downloaded. { sprite sheet, width, height, x, y } from lucide-roblox-direct.
local BuiltinIcons = {
    ["bell"] = { "rbxassetid://136111683851629", 24, 24, 100, 325 },
    ["bell-off"] = { "rbxassetid://136111683851629", 24, 24, 175, 250 },
    ["bell-ring"] = { "rbxassetid://136111683851629", 24, 24, 125, 300 },
    ["check"] = { "rbxassetid://136111683851629", 24, 24, 175, 450 },
    ["chevron-down"] = { "rbxassetid://136111683851629", 24, 24, 625, 25 },
    ["eye-off"] = { "rbxassetid://136111683851629", 24, 24, 200, 650 },
    ["layout-grid"] = { "rbxassetid://136111683851629", 24, 24, 900, 175 },
    ["layout-template"] = { "rbxassetid://136111683851629", 24, 24, 800, 275 },
    ["lock"] = { "rbxassetid://136111683851629", 24, 24, 300, 800 },
    ["lock-open"] = { "rbxassetid://136111683851629", 24, 24, 325, 775 },
    ["minus"] = { "rbxassetid://136111683851629", 24, 24, 450, 725 },
    ["monitor"] = { "rbxassetid://136111683851629", 24, 24, 825, 375 },
    ["move-diagonal-2"] = { "rbxassetid://136111683851629", 24, 24, 300, 900 },
    ["plus"] = { "rbxassetid://136111683851629", 24, 24, 500, 825 },
    ["search"] = { "rbxassetid://136111683851629", 24, 24, 650, 825 },
    ["settings"] = { "rbxassetid://136111683851629", 24, 24, 825, 675 },
    ["toggle-left"] = { "rbxassetid://135883070486325", 24, 24, 100, 200 },
    ["toggle-right"] = { "rbxassetid://135883070486325", 24, 24, 75, 225 },
    ["x"] = { "rbxassetid://135883070486325", 24, 24, 450, 100 },
    ["sliders-horizontal"] = { "rbxassetid://136111683851629", 24, 24, 800, 775 },
    ["folder"] = { "rbxassetid://136111683851629", 24, 24, 800, 150 },
    ["palette"] = { "rbxassetid://136111683851629", 24, 24, 425, 825 },
    ["power"] = { "rbxassetid://136111683851629", 24, 24, 925, 425 },
}

function Library:GetIcon(Icon)
    if Icon == nil then
        return nil
    end

    if tonumber(Icon) then
        return { Url = "rbxassetid://" .. tostring(Icon), Custom = true }
    end

    if typeof(Icon) == "string" and Icon:match("^rbxasset") then
        return { Url = Icon, Custom = true }
    end

    if Icons then
        local Success, Result = pcall(Icons.GetAsset, Icon)
        if Success and Result then
            return Result
        end
    end

    local Builtin = BuiltinIcons[Icon]
    if Builtin then
        return {
            Url = Builtin[1],
            ImageRectSize = Vector2.new(Builtin[2], Builtin[3]),
            ImageRectOffset = Vector2.new(Builtin[4], Builtin[5]),
        }
    end
    return nil
end

local function ApplyIcon(Image, Icon)
    Image.Image = Icon.Url or ""
    Image.ImageRectOffset = Icon.ImageRectOffset or Vector2.zero
    Image.ImageRectSize = Icon.ImageRectSize or Vector2.zero
end

--// Instance creation + theme registry \\--
local ThemeProps = {
    BackgroundColor3 = true,
    BorderColor3 = true,
    TextColor3 = true,
    TextStrokeColor3 = true,
    PlaceholderColor3 = true,
    ImageColor3 = true,
    ScrollBarImageColor3 = true,
    Color = true,
    FontFace = true,
}

local Defaults = {
    Frame = { BorderSizePixel = 0 },
    ScrollingFrame = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        ScrollBarThickness = 0,
    },
    ImageLabel = { BackgroundTransparency = 1, BorderSizePixel = 0 },
    ImageButton = { AutoButtonColor = false, BackgroundTransparency = 1, BorderSizePixel = 0 },
    TextLabel = {
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        FontFace = "Font",
        RichText = true,
        TextColor3 = "FontColor",
        TextSize = 14,
    },
    TextButton = {
        AutoButtonColor = false,
        BorderSizePixel = 0,
        FontFace = "Font",
        Text = "",
        TextColor3 = "FontColor",
        TextSize = 14,
    },
    TextBox = {
        BorderSizePixel = 0,
        ClearTextOnFocus = false,
        FontFace = "Font",
        PlaceholderColor3 = function()
            return Library.Scheme.FontColor:Lerp(Library.Scheme.BackgroundColor, 0.6)
        end,
        TextColor3 = "FontColor",
        TextSize = 14,
    },
}

local function Resolve(Value)
    if typeof(Value) == "function" then
        return Value()
    end
    return Library.Scheme[Value]
end

-- Groupboxes / elements (objects with a transparency role) and borders read their own tint
-- keys, so glass themes can frost them without touching popups, rows and lines.
local function ResolveFor(Object, Property, Value)
    if typeof(Value) == "string" then
        if Property == "BackgroundColor3" then
            local Role = Library.TransparencyRegistry[Object]
            if Role == "Groupbox" and Value == "MainColor" then
                Value = "GroupboxColor"
            elseif Role == "Element" and Value == "SecondaryColor" then
                Value = "ElementColor"
            end
        elseif Property == "Color" and Value == "OutlineColor" and Object.ClassName == "UIStroke" then
            Value = "RimColor"
        end
    end
    return Resolve(Value)
end

local function IsThemed(Property, Value)
    return ThemeProps[Property]
        and (typeof(Value) == "function" or (typeof(Value) == "string" and Library.Scheme[Value] ~= nil))
end

local function Register(Object, Property, Value)
    if not Library.Registry[Object] then
        Library.Registry[Object] = {}
        Object.Destroying:Connect(function()
            Library.Registry[Object] = nil
        end)
    end
    Library.Registry[Object][Property] = Value
end

-- Objects tagged with a role take their BackgroundTransparency from Library.Transparency.
local function SetTransparencyRole(Object, Role)
    if not Library.RoleCleanup[Object] then
        Library.RoleCleanup[Object] = true
        Object.Destroying:Connect(function()
            Library.TransparencyRegistry[Object] = nil
            Library.RoleCleanup[Object] = nil
        end)
    end
    Library.TransparencyRegistry[Object] = Role
    Object.BackgroundTransparency = Library.Transparency[Role] or 0
end

local function New(ClassName, Properties)
    local Object = Instance.new(ClassName)

    local Merged = {}
    for Key, Value in Defaults[ClassName] or {} do
        Merged[Key] = Value
    end
    for Key, Value in Properties or {} do
        Merged[Key] = Value
    end

    local Parent = Merged.Parent
    Merged.Parent = nil
    local TransparencyRole = Merged.TransparencyRole
    Merged.TransparencyRole = nil
    if TransparencyRole then
        -- Known before colors resolve, so the role's tint applies.
        Library.TransparencyRegistry[Object] = TransparencyRole
    end

    for Key, Value in Merged do
        if IsThemed(Key, Value) then
            Register(Object, Key, Value)
            Object[Key] = ResolveFor(Object, Key, Value)
        else
            Object[Key] = Value
        end
    end

    if TransparencyRole then
        SetTransparencyRole(Object, TransparencyRole)
    end

    if Parent then
        Object.Parent = Parent
    end

    return Object
end

-- Rebinds a themed property (e.g. switch a stroke from "OutlineColor" to "AccentColor") and tweens to it.
local function SetThemed(Object, Property, Value, Info)
    Register(Object, Property, Value)

    if Info == false then
        Object[Property] = ResolveFor(Object, Property, Value)
    else
        TweenService:Create(Object, Info or Library.TweenInfo, { [Property] = ResolveFor(Object, Property, Value) }):Play()
    end
end

local function Tween(Object, Info, Goal)
    local T = TweenService:Create(Object, Info or Library.TweenInfo, Goal)
    T:Play()
    return T
end

local function Corner(Parent, Radius)
    return New("UICorner", {
        CornerRadius = typeof(Radius) == "UDim" and Radius or UDim.new(0, Radius or Library.CornerRadius),
        Parent = Parent,
    })
end

local GlassRim -- defined with the glass gradients below

local function Stroke(Parent, ColorKey, Transparency)
    local Object = New("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = ColorKey or "OutlineColor",
        Transparency = Transparency or 0,
        Parent = Parent,
    })
    GlassRim(Object)
    return Object
end

local function Padding(Parent, Top, Bottom, Left, Right)
    return New("UIPadding", {
        PaddingTop = UDim.new(0, Top or 0),
        PaddingBottom = UDim.new(0, Bottom or Top or 0),
        PaddingLeft = UDim.new(0, Left or Top or 0),
        PaddingRight = UDim.new(0, Right or Left or Top or 0),
        Parent = Parent,
    })
end

local function List(Parent, Gap, Properties)
    local Props = {
        Padding = UDim.new(0, Gap or 0),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Parent,
    }
    for Key, Value in Properties or {} do
        Props[Key] = Value
    end
    return New("UIListLayout", Props)
end

-- Accent fills get a gradient with one bright band in the middle. The theme animation slides
-- that band across them (see ThemeAnimation). The rest of the gradient dims the fill to ~80%,
-- so on dark fills (a switch that's off) the band is invisible and only accent fills shine.
local ShineBase = Color3.fromRGB(205, 205, 205)
local ShineSequence = ColorSequence.new({
    ColorSequenceKeypoint.new(0, ShineBase),
    ColorSequenceKeypoint.new(0.36, ShineBase),
    ColorSequenceKeypoint.new(0.5, Color3.new(1, 1, 1)),
    ColorSequenceKeypoint.new(0.64, ShineBase),
    ColorSequenceKeypoint.new(1, ShineBase),
})

Library.ShineGradients = {}
Library.GlassGradients = {}

-- Glass themes: a surface is lit from the top (whiter, more solid) and clearer at the bottom.
local GlassColor = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(196, 200, 208))
local GlassFade = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(1, 0.35),
})

local function GlassGradient(Parent)
    local Gradient = New("UIGradient", {
        Color = GlassColor,
        Enabled = Library.CurrentTheme ~= nil and Library.CurrentTheme.Glass ~= nil,
        Rotation = 90,
        Transparency = GlassFade,
        Parent = Parent,
    })
    table.insert(Library.GlassGradients, Gradient)
    return Gradient
end

-- Glass themes: borders catch the light at the top left, fade along the sides and pick up a
-- softer reflection at the bottom right, like the rim of a pane of glass.
local RimFade = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(0.22, 0.45),
    NumberSequenceKeypoint.new(0.5, 0.86),
    NumberSequenceKeypoint.new(0.78, 0.6),
    NumberSequenceKeypoint.new(1, 0.3),
})

-- Glass = { Rim = "Strong" }: brighter rims that stay visible all the way round.
local RimFadeStrong = NumberSequence.new({
    NumberSequenceKeypoint.new(0, 0),
    NumberSequenceKeypoint.new(0.25, 0.25),
    NumberSequenceKeypoint.new(0.5, 0.62),
    NumberSequenceKeypoint.new(0.75, 0.35),
    NumberSequenceKeypoint.new(1, 0.1),
})
Library.GlassRims = {}

local function RimSequence(Theme)
    return if Theme and Theme.Glass and Theme.Glass.Rim == "Strong" then RimFadeStrong else RimFade
end

GlassRim = function(StrokeObject)
    local Gradient = New("UIGradient", {
        Enabled = Library.CurrentTheme ~= nil and Library.CurrentTheme.Glass ~= nil,
        Rotation = 45,
        Transparency = RimSequence(Library.CurrentTheme),
        Parent = StrokeObject,
    })
    table.insert(Library.GlassGradients, Gradient)
    table.insert(Library.GlassRims, Gradient)
    return Gradient
end

-- Glass = { Shine = true }: a thin bright line just inside the top edge, where light catches
-- the edge of the pane. It fades out towards the rounded corners.
Library.GlassShines = {}
local function GlassShine(Parent, Inset)
    Inset = Inset or Library.CornerRadius
    local Line = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 0.2,
        Position = UDim2.fromOffset(Inset, 1),
        Size = UDim2.new(1, -Inset * 2, 0, 1),
        Visible = Library.CurrentTheme ~= nil and Library.CurrentTheme.Glass ~= nil and Library.CurrentTheme.Glass.Shine == true,
        ZIndex = 3,
        Parent = Parent,
    })
    New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.3, 0.35),
            NumberSequenceKeypoint.new(0.5, 0.15),
            NumberSequenceKeypoint.new(0.7, 0.35),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = Line,
    })
    table.insert(Library.GlassShines, Line)
    return Line
end

local function Sheen(Parent)
    local Gradient = New("UIGradient", {
        Color = ShineSequence,
        Offset = Vector2.new(-2, 0), -- parked off to the left until the light passes
        Rotation = 20,
        Parent = Parent,
    })
    table.insert(Library.ShineGradients, Gradient)
    return Gradient
end

-- Text shown in RichText labels must not be parsed as markup.
local function EscapeRich(Text)
    return (tostring(Text):gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;"))
end

local function MakeLine(Props)
    Props.BackgroundColor3 = "OutlineColor"
    return New("Frame", Props)
end

local function SemiBold()
    return Font.new(Library.Scheme.Font.Family, Enum.FontWeight.SemiBold)
end

local function Bold()
    return Font.new(Library.Scheme.Font.Family, Enum.FontWeight.Bold)
end

function Library:GiveSignal(Signal)
    table.insert(Library.Signals, Signal)
    return Signal
end

function Library:SafeCallback(Func, ...)
    if typeof(Func) ~= "function" then
        return
    end

    local Success, Error = pcall(Func, ...)
    if not Success then
        warn("[Ui3] Callback error: " .. tostring(Error))
    end
end

function Library:Validate(Info, Template)
    Info = typeof(Info) == "table" and Info or {}
    for Key, Value in Template do
        if Info[Key] == nil then
            Info[Key] = Value
        end
    end
    return Info
end

function Library:UpdateColorsUsingRegistry()
    for Object, Properties in Library.Registry do
        for Property, Value in Properties do
            Object[Property] = ResolveFor(Object, Property, Value)
        end
    end

    for _, Updater in Library.Updaters do
        Updater()
    end
end

-- The accent is part of the theme and can't be changed; kept so old scripts don't error.
function Library:SetAccent()
    warn("[Ui3] The accent comes from the theme. Use Library:SetTheme(Name) instead.")
end

--// Theme animation settings \\--
Library.ThemeAnimation = {
    Enabled = true,

    -- A light sweeps left to right across the screen, shining over every accent fill it passes.
    Shine = true,
    ShinePeriod = 4.5, -- seconds between sweeps
    ShineDuration = 2.2, -- seconds one sweep takes to cross the screen

    -- A light travels around the window's border.
    BorderLight = true,
    BorderPeriod = 6, -- seconds per lap

    -- Nebula themes: drifting gas clouds and twinkling stars.
    Nebula = true,
}
-- Old name, so scripts that paused the previous animation still work.
Library.AccentAnimation = Library.ThemeAnimation

--// Themes \\--
-- The nebula themes recreate the animated buttons from iamdookie1/website5: four colors
-- (deep, vivid, light, background), a glow, and their own drift / twinkle timings.
local function Hex(Value)
    return Color3.fromHex(Value)
end

Library.Themes = {
    {
        Name = "Monochrome",
        Scheme = {
            BackgroundColor = Color3.fromRGB(9, 9, 9),
            ContainerColor = Color3.fromRGB(11, 11, 11),
            MainColor = Color3.fromRGB(14, 14, 14),
            SecondaryColor = Color3.fromRGB(19, 19, 19),
            OutlineColor = Color3.fromRGB(28, 28, 28),
            AccentColor = Color3.fromRGB(225, 225, 225),
            ShadowColor = Color3.fromRGB(0, 0, 0),
        },
        -- A black and white nebula: smoke-grey clouds, soft white highlights.
        Colors = { Hex("#2b2b2b"), Hex("#8c8c8c"), Hex("#ececec"), Hex("#0b0b0b") },
        Glow = Color3.fromRGB(200, 200, 200),
        Duration = 16, Delay = -3, Twinkle = 3, TwinkleDelay = 0,
    },
    {
        Name = "Liquid",
        -- Frosted glass: see-through grey surfaces with light rims, a slow silver liquid sheen
        -- and a band of light that glides across the window now and then.
        -- Smoky glass for the window and anything that must stay readable (popups, rows),
        -- white frost for groupboxes / elements, white rims lit from the top left.
        Scheme = {
            BackgroundColor = Color3.fromRGB(16, 18, 24),
            ContainerColor = Color3.fromRGB(24, 27, 34),
            MainColor = Color3.fromRGB(34, 37, 45),
            SecondaryColor = Color3.fromRGB(54, 58, 68),
            OutlineColor = Color3.fromRGB(66, 71, 82),
            AccentColor = Color3.fromRGB(246, 248, 252),
            ShadowColor = Color3.fromRGB(0, 0, 0),
            GroupboxColor = Color3.fromRGB(255, 255, 255),
            ElementColor = Color3.fromRGB(255, 255, 255),
            RimColor = Color3.fromRGB(255, 255, 255),
        },
        Colors = { Hex("#3a3f48"), Hex("#9aa3b2"), Hex("#f4f7fb"), Hex("#1b1d22") },
        Glow = Color3.fromRGB(215, 220, 230),
        Stars = false,
        -- Background transparency while this theme is on (0 solid, 1 invisible); Nebula is how
        -- faint the liquid sheen is on the window, Glare the seconds between light sweeps.
        Glass = {
            Window = 0.42, Container = 0.6, Groupbox = 0.92, Element = 0.88, Button = 0.45, Nebula = 0.75, Glare = 7,
            -- While the Glass blur toggle is on: clearer, so the blur shows through.
            Blurred = { Window = 0.6, Container = 0.76, Nebula = 0.84 },
        },
        Duration = 18, Delay = -6, Twinkle = 4, TwinkleDelay = 0,
    },
    {
        Name = "Glassy",
        -- Liquid glass v2: always blurs the game behind the window, so the panes can be much
        -- clearer. Cool blue-white frost, bright rims all the way round, a light line along
        -- every top edge and a soft highlight in the window's top left corner.
        Scheme = {
            BackgroundColor = Color3.fromRGB(10, 14, 24),
            ContainerColor = Color3.fromRGB(16, 21, 34),
            MainColor = Color3.fromRGB(24, 30, 46),
            SecondaryColor = Color3.fromRGB(42, 50, 70),
            OutlineColor = Color3.fromRGB(70, 80, 104),
            AccentColor = Color3.fromRGB(255, 255, 255),
            ShadowColor = Color3.fromRGB(0, 0, 0),
            GroupboxColor = Color3.fromRGB(228, 238, 255),
            ElementColor = Color3.fromRGB(236, 243, 255),
            RimColor = Color3.fromRGB(255, 255, 255),
        },
        Colors = { Hex("#2a3550"), Hex("#8fb4ff"), Hex("#ffffff"), Hex("#0c1220") },
        Glow = Color3.fromRGB(170, 200, 255),
        Stars = false,
        -- AutoBlur: the glass blur is always on with this theme. BlurInset < 1 lets the blur
        -- reach closer to the window's edges.
        Glass = {
            Window = 0.6, Container = 0.78, Groupbox = 0.88, Element = 0.82, Button = 0.55,
            Nebula = 0.86, Glare = 5, Rim = "Strong", Shine = true, Highlight = true,
            AutoBlur = true, BlurIntensity = 1, BlurInset = 0.45,
            -- Used instead when the blur can't render (graphics quality below 8): frostier.
            NoBlur = { Window = 0.36, Container = 0.55, Groupbox = 0.9, Element = 0.86, Button = 0.4, Nebula = 0.72 },
        },
        Duration = 20, Delay = -2, Twinkle = 4, TwinkleDelay = 0,
    },
    {
        Name = "Violet",
        Colors = { Hex("#3b0f8f"), Hex("#7a3cff"), Hex("#e0a8ff"), Hex("#12052e") },
        Glow = Color3.fromRGB(150, 90, 255),
        Duration = 14, Delay = 0, Twinkle = 3, TwinkleDelay = 0,
    },
    {
        Name = "Ocean",
        Colors = { Hex("#0a2a8f"), Hex("#1f7bff"), Hex("#8fe3ff"), Hex("#030b26") },
        Glow = Color3.fromRGB(60, 150, 255),
        Duration = 17, Delay = -4, Twinkle = 2.3, TwinkleDelay = -1,
    },
    {
        Name = "Magenta",
        Colors = { Hex("#7a0a5c"), Hex("#ff2fa8"), Hex("#ffb3e1"), Hex("#22041a") },
        Glow = Color3.fromRGB(255, 60, 170),
        Duration = 12, Delay = -7, Twinkle = 3.7, TwinkleDelay = 0,
    },
    {
        Name = "Emerald",
        Colors = { Hex("#04594a"), Hex("#12d18e"), Hex("#b4ffd9"), Hex("#021a14") },
        Glow = Color3.fromRGB(30, 220, 150),
        Duration = 19, Delay = -2, Twinkle = 2.3, TwinkleDelay = -1,
    },
    {
        Name = "Ember",
        Colors = { Hex("#8a1c05"), Hex("#ff5a1f"), Hex("#ffd08a"), Hex("#240702") },
        Glow = Color3.fromRGB(255, 110, 40),
        Duration = 15, Delay = -9, Twinkle = 3, TwinkleDelay = 0,
    },
    {
        Name = "Aurora",
        Colors = { Hex("#0b4f6c"), Hex("#f2b632"), Hex("#6ff7ff"), Hex("#04121c") },
        Glow = Color3.fromRGB(120, 220, 230),
        Accent = Hex("#6ff7ff"), -- the gold/cyan mix is muddy, cyan reads better
        Duration = 13, Delay = -5, Twinkle = 3.7, TwinkleDelay = -1,
    },
}
Library.CurrentTheme = Library.Themes[1]
Library.ThemeHooks = {}

function Library:GetTheme(Name)
    for _, Theme in Library.Themes do
        if Theme.Name:lower() == tostring(Name):lower() then
            return Theme
        end
    end
    return nil
end

function Library:GetThemes()
    local Names = {}
    for _, Theme in Library.Themes do
        table.insert(Names, Theme.Name)
    end
    return Names
end

-- Turns a theme's four nebula colors into a full UI scheme.
local function ThemeScheme(Theme)
    local Scheme
    if Theme.Scheme then
        Scheme = table.clone(Theme.Scheme)
    else
        local Black = Color3.new(0, 0, 0)
        local C1, C2, C3, C4 = Theme.Colors[1], Theme.Colors[2], Theme.Colors[3], Theme.Colors[4]
        Scheme = {
            BackgroundColor = C4:Lerp(Black, 0.45),
            ContainerColor = C4:Lerp(Black, 0.3),
            MainColor = C4:Lerp(Black, 0.12):Lerp(C1, 0.08),
            SecondaryColor = C4:Lerp(C1, 0.2),
            OutlineColor = C4:Lerp(C2, 0.22),
            AccentColor = Theme.Accent or C2:Lerp(C3, 0.35),
            ShadowColor = Theme.Glow or C2,
        }
    end
    Scheme.GroupboxColor = Scheme.GroupboxColor or Scheme.MainColor
    Scheme.ElementColor = Scheme.ElementColor or Scheme.SecondaryColor
    Scheme.RimColor = Scheme.RimColor or Scheme.OutlineColor
    return Scheme
end

-- Theme = { Name, Colors = { deep, vivid, light, background }, Glow?, Accent?, Duration?, Delay?, Twinkle?, TwinkleDelay? }
function Library:AddTheme(Theme)
    assert(typeof(Theme) == "table" and typeof(Theme.Name) == "string", "AddTheme needs a Name")
    assert(Theme.Scheme or (typeof(Theme.Colors) == "table" and #Theme.Colors == 4), "AddTheme needs 4 Colors")
    Theme.Duration = Theme.Duration or 15
    Theme.Delay = Theme.Delay or 0
    Theme.Twinkle = Theme.Twinkle or 3
    Theme.TwinkleDelay = Theme.TwinkleDelay or 0

    for Index, Existing in Library.Themes do
        if Existing.Name == Theme.Name then
            Library.Themes[Index] = Theme
            return Theme
        end
    end
    table.insert(Library.Themes, Theme)
    return Theme
end

-- Glass blur only renders at graphics quality 8 and up (Roblox draws the Glass material
-- plainly below that). Automatic quality can't be read, so it counts as yes on computers and
-- no on phones, where automatic quality is usually low.
local UserGameSettings
pcall(function()
    UserGameSettings = UserSettings():GetService("UserGameSettings")
end)

function Library:GetGraphicsQuality()
    if not UserGameSettings then
        return nil
    end
    local Ok, Level = pcall(function()
        return UserGameSettings.SavedQualityLevel.Value
    end)
    return if Ok then Level else nil -- 0 = Automatic, otherwise 1 to 10
end

function Library:CanBlur()
    local Level = Library:GetGraphicsQuality()
    if Level == nil or Level == 0 then
        return not Library.IsMobile
    end
    return Level >= 8
end

-- A blur theme's glass, with its NoBlur values swapped in when the blur can't render, so it
-- turns into frosted glass instead of plain see-through panes.
-- Glass.Blurred is swapped in while the optional blur is on and can render, so the glass gets
-- clearer and the blur actually shows through.
local function GlassFor(Theme)
    local Glass = Theme and Theme.Glass
    if not Glass then
        return nil
    end
    local Swap
    if Glass.NoBlur and not Library:CanBlur() then
        Swap = Glass.NoBlur
    elseif Glass.Blurred and Library.BlurEnabled and Library:CanBlur() then
        Swap = Glass.Blurred
    end
    if not Swap then
        return Glass
    end
    local Merged = table.clone(Glass)
    for Key, Value in Swap do
        Merged[Key] = Value
    end
    return Merged
end
Library.GlassFor = GlassFor

local ThemeTransition = nil

-- Instant applies straight away (used before the window is visible); otherwise the colors
-- cross-fade over ~0.35s.
function Library:SetTheme(Name, Instant)
    local Theme = Library:GetTheme(Name)
    if not Theme then
        warn("[Ui3] Unknown theme '" .. tostring(Name) .. "'")
        return false
    end

    Instant = Instant or not Library.Toggled
    Library.CurrentTheme = Theme

    local Target = ThemeScheme(Theme)
    if Instant then
        ThemeTransition = nil
        for Key, Value in Target do
            Library.Scheme[Key] = Value
        end
        Library:UpdateColorsUsingRegistry()
    else
        local From = {}
        for Key in Target do
            From[Key] = Library.Scheme[Key]
        end
        ThemeTransition = { From = From, To = Target, Start = os.clock(), Duration = 0.35 }
    end

    -- Glass themes bring their own transparency; other themes use what SetTransparency set.
    local Glass = GlassFor(Theme)
    for Role, Base in Library.BaseTransparency do
        Library.Transparency[Role] = if Glass and Glass[Role] then Glass[Role] else Base
    end
    for Object, Role in Library.TransparencyRegistry do
        local Target = Library.Transparency[Role] or 0
        if Instant then
            Object.BackgroundTransparency = Target
        else
            Tween(Object, Library.TweenInfo, { BackgroundTransparency = Target })
        end
    end
    -- Drop destroyed pieces, update the rest.
    local function EachAlive(List, Apply)
        local Index = 1
        while Index <= #List do
            local Object = List[Index]
            if Object.Parent == nil then
                table.remove(List, Index)
            else
                Apply(Object)
                Index += 1
            end
        end
    end
    local Rim = RimSequence(Theme)
    EachAlive(Library.GlassGradients, function(Gradient)
        Gradient.Enabled = Glass ~= nil
    end)
    EachAlive(Library.GlassRims, function(Gradient)
        Gradient.Transparency = Rim
    end)
    EachAlive(Library.GlassShines, function(Line)
        Line.Visible = Glass ~= nil and Glass.Shine == true
    end)

    for _, Hook in Library.ThemeHooks do
        Library:SafeCallback(Hook, Theme, Instant)
    end
    for _, Skin in Library.Nebulas do
        if Skin.Settings.FollowTheme then
            Skin:ApplyTheme(Theme, Instant)
        end
    end
    return true
end

--// Nebula renderer \\--
-- Recreates the website's nebula buttons. Roblox has no blur and no radial gradients, so each
-- gas cloud is a separable Gaussian: a CanvasGroup faded left-to-right holding a frame faded
-- top-to-bottom. The product of the two fades is a round, edgeless soft blob, which is what a
-- blurred CSS radial-gradient looks like. As in the CSS, all clouds sit on one layer that is
-- 220% of the button and drifts (moves, rotates, scales) as a whole.

local CloudFade
do
    local Points = {}
    for Index = 0, 10 do
        local X = Index / 10
        local Distance = (X - 0.5) / 0.21
        local Value = if Index == 0 or Index == 10 then 1 else 1 - math.exp(-Distance * Distance)
        table.insert(Points, NumberSequenceKeypoint.new(X, Value))
    end
    CloudFade = NumberSequence.new(Points)
end

-- From the CSS ::before layer: radial-gradient(ellipse RX RY at X Y, color, transparent 70%).
-- Positions are fractions of the layer; each cloud is 2*RX by 2*RY. First entry is drawn on top.
local NebulaClouds = {
    { Color = 3, X = 0.30, Y = 0.40, W = 0.70, H = 0.50 },
    { Color = 2, X = 0.70, Y = 0.60, W = 0.80, H = 0.60 },
    { Color = 1, X = 0.50, Y = 0.30, W = 0.60, H = 0.70 },
    { Color = 2, X = 0.25, Y = 0.75, W = 0.90, H = 0.50 },
    { Color = 3, X = 0.80, Y = 0.25, W = 0.50, H = 0.40 },
}

-- @keyframes drift: translate (fraction of the layer), rotate (degrees), scale.
local DriftKeys = {
    { 0, 0, 0, 1 },
    { -0.08, 0.06, 8, 1.1 },
    { 0.06, -0.05, -6, 1.05 },
}

-- The ::after star field (not part of the drifting layer).
local PreviewStars = {
    { 0.12, 0.22, 1 }, { 0.34, 0.70, 1 }, { 0.58, 0.18, 2 }, { 0.76, 0.62, 1 },
    { 0.88, 0.30, 1 }, { 0.22, 0.85, 2 }, { 0.66, 0.88, 1 }, { 0.46, 0.45, 1 },
}

-- A wider, deterministic star field for the window background.
local WindowStars = {}
do
    local Seed = 1337
    local function Random()
        Seed = (Seed * 1103515245 + 12345) % 2147483648
        return Seed / 2147483648
    end
    for _ = 1, 28 do
        table.insert(WindowStars, { Random(), Random(), Random() > 0.75 and 2 or 1 })
    end
end

local function Smooth(T)
    return T * T * (3 - 2 * T)
end

-- 0 -> 1 -> 0 over 2 * Duration, like CSS "animation-direction: alternate".
local function PingPong(Now, Duration, Delay)
    local T = (Now - Delay) % (Duration * 2)
    return if T < Duration then T / Duration else 2 - T / Duration
end

-- CSS filter: saturate(1.3)
local function Saturate(Color, Amount)
    local H, S, V = Color:ToHSV()
    return Color3.fromHSV(H, math.min(1, S * Amount), V)
end

Library.Nebulas = {}

--[[
    CreateNebulaSkin(Parent, Settings) draws a nebula filling Parent.
        Theme             theme to draw (default: current theme)
        Preview           use Theme.PreviewColors when present (theme cards)
        FollowTheme       recolor / show / hide automatically when the theme changes
        Wanted            owner-controlled visibility (e.g. "this tab is selected"); default true
        Corner            corner radius
        Background        fill with the theme's background color (default true)
        LayerScale        size of the drifting cloud layer relative to Parent (default 2.2, like the CSS)
        Stars             star list { x, y, size }
        Highlight         1px inner top highlight (CSS inset box-shadow)
        Border            soft white 1px border (CSS rgba(255,255,255,.18))
        Glow              glow spread in px (CSS box-shadow 0 0 18px var(--glow))
        GlowTransparency  glow strength (default 0.55)
        VisibleTransparency  GroupTransparency when shown (default 0)
        ZIndex            base ZIndex
        IsActive          function: only animate while this returns true
        OnVisibility      function(Shown) called when the skin appears / disappears
]]
local function CreateNebulaSkin(Parent, Settings)
    local BaseZ = Settings.ZIndex or 1
    local LayerScale = Settings.LayerScale or 2.2

    local Skin = {
        Settings = Settings,
        IsActive = Settings.IsActive,
        Wanted = Settings.Wanted ~= false,
        Shown = nil,
        Theme = nil,
        Clouds = {},
        Stars = {},
    }

    local Glow
    if Settings.Glow then
        Glow = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = Assets.Shadow,
            ImageTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = Rect.new(23, 23, 277, 277),
            Size = UDim2.new(1, Settings.Glow * 2, 1, Settings.Glow * 2),
            ZIndex = BaseZ,
            Parent = Parent,
        })
    end

    local Canvas = New("CanvasGroup", {
        BackgroundColor3 = Color3.new(0, 0, 0),
        BackgroundTransparency = if Settings.Background == false then 1 else 0,
        GroupTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = BaseZ,
        Parent = Parent,
    })
    if Settings.Corner then
        Skin.CornerObject = Corner(Canvas, Settings.Corner)
    end

    local Layer = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        Size = UDim2.fromScale(LayerScale, LayerScale),
        Parent = Canvas,
    })

    -- Style = "Tint" (buttons, the selected tab): no clouds or stars. A soft gradient made
    -- from the theme's colors fills the button instead, so it matches the theme without
    -- being a copy of it.
    local Tint = Settings.Style == "Tint"
    local Wash, WashGradient
    if Tint then
        Wash = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromScale(1, 1),
            ZIndex = 5,
            Parent = Canvas,
        })
        WashGradient = New("UIGradient", { Rotation = 12, Parent = Wash })
        Skin.Wash = Wash
    end

    for Index, Spec in (if Tint then {} else NebulaClouds) do
        local Cloud = New("CanvasGroup", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(Spec.X, Spec.Y),
            Size = UDim2.fromScale(Spec.W, Spec.H),
            ZIndex = #NebulaClouds - Index + 1,
            Parent = Layer,
        })
        New("UIGradient", { Transparency = CloudFade, Parent = Cloud })

        local Fill = New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            Size = UDim2.fromScale(1, 1),
            Parent = Cloud,
        })
        New("UIGradient", { Rotation = 90, Transparency = CloudFade, Parent = Fill })

        table.insert(Skin.Clouds, { Fill = Fill, Spec = Spec })
    end

    for Index, Star in (if Tint then {} else Settings.Stars or {}) do
        local Dot = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.4,
            Position = UDim2.fromScale(Star[1], Star[2]),
            Size = UDim2.fromOffset(Star[3], Star[3]),
            ZIndex = 10,
            Parent = Canvas,
        })
        if Star[3] > 1 then
            Corner(Dot, UDim.new(1, 0))
        end
        table.insert(Skin.Stars, { Dot = Dot, Phase = Index * 0.37 })
    end

    if Settings.Highlight then
        New("Frame", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0.85,
            Size = UDim2.new(1, 0, 0, 1),
            ZIndex = 11,
            Parent = Canvas,
        })
    end

    -- Hover brightening (CSS :hover brightness(1.2)).
    local Shade = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 12,
        Parent = Canvas,
    })

    local BorderStroke
    if Settings.Border then
        local Border = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = BaseZ + 1,
            Parent = Parent,
        })
        if Settings.Corner then
            Corner(Border, Settings.Corner)
        end
        BorderStroke = New("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = Color3.new(1, 1, 1),
            Transparency = 0.82,
            Parent = Border,
        })
    end

    Skin.Canvas = Canvas
    Skin.Layer = Layer
    Skin.Glow = Glow
    Skin.Shade = Shade
    Skin.BorderStroke = BorderStroke

    function Skin:SetTheme(Theme)
        Skin.Theme = Theme
        local Colors = if Settings.Preview then (Theme.PreviewColors or Theme.Colors) else Theme.Colors
        if not Colors then
            return
        end
        Canvas.BackgroundColor3 = Colors[4]
        if Tint then
            -- Deep base, then a gradient from the theme's dark tone to a softened vivid tone.
            -- Glass themes keep it pale and see-through so it reads as tinted glass.
            local Glass = Theme.Glass
            Canvas.BackgroundColor3 = Colors[4]:Lerp(Colors[1], 0.35)
            local From = Colors[1]:Lerp(Colors[4], 0.15)
            local Mid = Colors[1]:Lerp(Colors[2], 0.45)
            local To = Colors[2]:Lerp(Colors[3], 0.18)
            WashGradient.Color = ColorSequence.new({
                ColorSequenceKeypoint.new(0, From),
                ColorSequenceKeypoint.new(0.55, Mid),
                ColorSequenceKeypoint.new(1, To),
            })
            WashGradient.Transparency = if Glass
                then NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.82),
                    NumberSequenceKeypoint.new(1, 0.6),
                })
                else NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0.45),
                    NumberSequenceKeypoint.new(1, 0.22),
                })
        end
        if Settings.Background ~= false then
            local Glass = GlassFor(Theme)
            Canvas.BackgroundTransparency = if Glass and not Settings.Preview then Glass.Button or 0 else 0
        end
        for _, Star in Skin.Stars do
            Star.Dot.Visible = Theme.Stars ~= false
        end
        for _, Cloud in Skin.Clouds do
            Cloud.Fill.BackgroundColor3 = Saturate(Colors[Cloud.Spec.Color], 1.3)
        end
        if Glow then
            Glow.ImageColor3 = Theme.Glow or Colors[2]
        end
    end

    function Skin:Refresh(Instant)
        local Theme = Skin.Theme
        local HasColors = false
        if Theme then
            HasColors = Theme.Colors ~= nil or (Settings.Preview == true and Theme.PreviewColors ~= nil)
        end
        local Show = Skin.Wanted == true and HasColors
        if Show == Skin.Shown and not Instant and not Settings.Backdrop then
            return
        end
        Skin.Shown = Show

        local Visible = Settings.VisibleTransparency or 0
        local Glass = GlassFor(Theme)
        if Settings.Backdrop and Glass and Glass.Nebula then
            Visible = Glass.Nebula
        end
        local GroupTarget = if Show then Visible else 1
        local GlowTarget = if Show then (Settings.GlowTransparency or 0.55) else 1

        if Settings.OnVisibility then
            Settings.OnVisibility(Show)
        end
        if BorderStroke then
            BorderStroke.Enabled = Show
        end

        if Instant then
            Canvas.Visible = Show
            Canvas.GroupTransparency = GroupTarget
            if Glow then
                Glow.Visible = Show
                Glow.ImageTransparency = GlowTarget
            end
            return
        end

        if Show then
            Canvas.Visible = true
            if Glow then
                Glow.Visible = true
            end
        end
        local Fade = Tween(Canvas, Library.TweenInfo, { GroupTransparency = GroupTarget })
        if Glow then
            Tween(Glow, Library.TweenInfo, { ImageTransparency = GlowTarget })
        end
        if not Show then
            -- Hidden canvases stop rendering entirely.
            Fade.Completed:Connect(function()
                if not Skin.Shown then
                    Canvas.Visible = false
                    if Glow then
                        Glow.Visible = false
                    end
                end
            end)
        end
    end

    function Skin:SetWanted(Wanted, Instant)
        Skin.Wanted = Wanted
        Skin:Refresh(Instant)
    end

    function Skin:SetHover(Hovered)
        Tween(Shade, Library.FastTweenInfo, { BackgroundTransparency = Hovered and 0.9 or 1 })
        if Glow and Skin.Shown then
            local Base = Settings.GlowTransparency or 0.55
            Tween(Glow, Library.FastTweenInfo, { ImageTransparency = Hovered and math.max(0, Base - 0.3) or Base })
        end
        if BorderStroke then
            Tween(BorderStroke, Library.FastTweenInfo, { Transparency = Hovered and 0.6 or 0.82 })
        end
    end

    -- Called by Library:SetTheme for FollowTheme skins: fade out, swap colors, fade back in.
    function Skin:ApplyTheme(Theme, Instant)
        if Skin.Shown and not Instant and Theme.Colors and Skin.Theme ~= Theme then
            Skin.Shown = false
            local Out = Tween(Canvas, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { GroupTransparency = 1 })
            Out.Completed:Connect(function()
                if Library.CurrentTheme == Theme then
                    Skin:SetTheme(Theme)
                    Skin:Refresh(false)
                end
            end)
            return
        end
        Skin:SetTheme(Theme)
        Skin:Refresh(Instant)
    end

    function Skin:Step(Now)
        local Theme = Skin.Theme
        if not Theme then
            return
        end

        local U = PingPong(Now, Theme.Duration or 14, Theme.Delay or 0)
        if Tint then
            -- A slow shimmer: the gradient slides a little back and forth.
            WashGradient.Offset = Vector2.new((Smooth(U) - 0.5) * 0.5, 0)
            return
        end
        local A, B, S
        if U < 0.5 then
            A, B, S = DriftKeys[1], DriftKeys[2], Smooth(U / 0.5)
        else
            A, B, S = DriftKeys[2], DriftKeys[3], Smooth((U - 0.5) / 0.5)
        end
        local Scale = A[4] + (B[4] - A[4]) * S

        Layer.Position = UDim2.fromScale(
            0.5 + (A[1] + (B[1] - A[1]) * S) * LayerScale,
            0.5 + (A[2] + (B[2] - A[2]) * S) * LayerScale
        )
        Layer.Rotation = A[3] + (B[3] - A[3]) * S
        Layer.Size = UDim2.fromScale(LayerScale * Scale, LayerScale * Scale)

        -- @keyframes twinkle: opacity 0.35 -> 1, with a small per-star offset.
        local Twinkle = Theme.Twinkle or 3
        for _, Star in Skin.Stars do
            local V = Smooth(PingPong(Now + Star.Phase, Twinkle, Theme.TwinkleDelay or 0))
            Star.Dot.BackgroundTransparency = 1 - (0.35 + 0.65 * V)
        end
    end

    Skin:SetTheme(Settings.Theme or Library.CurrentTheme)
    Skin:Refresh(true)
    table.insert(Library.Nebulas, Skin)
    return Skin
end

-- Drives theme cross-fades and every visible nebula at 30 updates per second.
do
    local LastStep = 0
    Library:GiveSignal(RunService.Heartbeat:Connect(function()
        if Library.Unloaded then
            return
        end
        local Now = os.clock()
        if Now - LastStep < 1 / 30 then
            return
        end
        LastStep = Now

        if ThemeTransition then
            local Alpha = math.clamp((Now - ThemeTransition.Start) / ThemeTransition.Duration, 0, 1)
            local Eased = Smooth(Alpha)
            for Key, To in ThemeTransition.To do
                Library.Scheme[Key] = ThemeTransition.From[Key]:Lerp(To, Eased)
            end
            Library:UpdateColorsUsingRegistry()
            if Alpha >= 1 then
                ThemeTransition = nil
            end
        end

        local Animation = Library.ThemeAnimation
        if not (Animation.Enabled and Animation.Nebula) then
            return
        end

        local Index = 1
        local Nebulas = Library.Nebulas
        while Index <= #Nebulas do
            local Skin = Nebulas[Index]
            if Skin.Canvas.Parent == nil then
                table.remove(Nebulas, Index)
            else
                if Skin.Shown and (Skin.IsActive == nil or Skin.IsActive()) then
                    Skin:Step(Now)
                end
                Index += 1
            end
        end
    end))
end

-- Library:SetTransparency({ Groupbox = 0.25, Element = 0.12 }) — 0 is solid, 1 is invisible.
function Library:SetTransparency(Values)
    for Role, Value in Values do
        if Library.Transparency[Role] ~= nil and tonumber(Value) then
            Library.Transparency[Role] = math.clamp(tonumber(Value), 0, 1)
            Library.BaseTransparency[Role] = Library.Transparency[Role]
        end
    end
    for Object, Role in Library.TransparencyRegistry do
        Object.BackgroundTransparency = Library.Transparency[Role] or 0
    end
    for _, Updater in Library.Updaters do
        Updater()
    end
end

function Library:SetFont(FontFace)
    if typeof(FontFace) == "EnumItem" then
        FontFace = Font.fromEnum(FontFace)
    end
    Library.Scheme.Font = FontFace
    Library:UpdateColorsUsingRegistry()
end

function Library:OnUnload(Callback)
    table.insert(Library.UnloadCallbacks, Callback)
end

-- False while something is being dragged (and for a moment after), so releasing a
-- drag over a button or toggle never clicks it.
function Library:CanInteract()
    return Library.Dragging == nil and (os.clock() - Library.LastDragEnd) > 0.12
end

local function IsClick(Input)
    return Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch
end

local function IsMove(Input)
    return Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch
end

local function IsInside(Object, Position)
    local Pos, Size = Object.AbsolutePosition, Object.AbsoluteSize
    return Position.X >= Pos.X and Position.X <= Pos.X + Size.X and Position.Y >= Pos.Y and Position.Y <= Pos.Y + Size.Y
end

local function IsArray(Table)
    local Count = 0
    for Key in Table do
        if typeof(Key) ~= "number" then
            return false
        end
        Count += 1
    end
    return Count == #Table
end

-- Mouse position in the same space as AbsolutePosition (our ScreenGui respects the inset).
local function GetMousePosition()
    return UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
end

local function RegisterScroll(Frame)
    table.insert(Library.ScrollFrames, Frame)
    return Frame
end

local function NewScale(Parent)
    local Scale = New("UIScale", { Scale = Library.DPIScale, Parent = Parent })
    table.insert(Library.Scales, Scale)
    return Scale
end

-- Accepts "Auto", 100, "100%" or "100". "Auto" picks the scale from the screen size and keeps
-- following it when the screen / Roblox window is resized.
function Library:SetDPIScale(Percent)
    if typeof(Percent) == "string" and Percent:lower() == "auto" then
        Library.AutoScale = true
        Percent = Library.GetAutoScalePercent and Library.GetAutoScalePercent() or 100
    else
        Library.AutoScale = false
        if typeof(Percent) == "string" then
            Percent = tonumber((Percent:gsub("%%", "")))
        end
    end
    Percent = math.clamp(tonumber(Percent) or 100, 25, 300)
    Library.DPIScale = Percent / 100

    for _, Scale in Library.Scales do
        Scale.Scale = Library.DPIScale
    end

    if Library.OpenedPopup then
        Library.OpenedPopup.Reposition()
    end
    if Library.Window and Library.Window.FitToScreen then
        Library.Window.FitToScreen()
    end
end

--// ScreenGui \\--
local ScreenGui = New("ScreenGui", {
    Name = "Ui3",
    DisplayOrder = 999,
    IgnoreGuiInset = false,
    ResetOnSpawn = false,
    ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
})
pcall(protectgui, ScreenGui)
if not pcall(function()
    ScreenGui.Parent = gethui()
end) or not ScreenGui.Parent then
    ScreenGui.Parent = LocalPlayer:WaitForChild("PlayerGui")
end
Library.ScreenGui = ScreenGui

local function GetScreenSize()
    local Size = ScreenGui.AbsoluteSize
    if Size.X < 2 or Size.Y < 2 then
        Size = workspace.CurrentCamera.ViewportSize
    end
    return Size
end

--// Auto scale: from the screen size, not the device type \\--
-- 100% at ~1000px of screen height (1080p), bigger on 1440p / 4K, smaller on small screens,
-- and never so big that the window wouldn't fit. Steps of 5% so it doesn't jitter.
Library.AutoScale = true
Library.AutoScaleLimits = { Min = 0.7, Max = 2, ReferenceHeight = 1000 }

function Library.GetAutoScalePercent()
    local Limits = Library.AutoScaleLimits
    local Screen = GetScreenSize()
    local Camera = workspace.CurrentCamera
    local Viewport = Camera and Camera.ViewportSize or Screen

    local Scale = Viewport.Y / Limits.ReferenceHeight
    local Design = Library.DesignSize
    if Design then
        Scale = math.min(Scale, (Screen.X - 24) / Design.X, (Screen.Y - 24) / Design.Y)
    end
    Scale = math.clamp(Scale, Limits.Min, Limits.Max)
    return math.floor(Scale * 20 + 0.5) * 5
end

-- Small screens (phones) get a smaller color picker.
local function IsSmallScreen()
    return GetScreenSize().Y < 520
end

Library:GiveSignal(ScreenGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
    if Library.AutoScale and not Library.Unloaded then
        local Percent = Library.GetAutoScalePercent()
        if Percent ~= math.floor(Library.DPIScale * 100 + 0.5) then
            Library:SetDPIScale("Auto")
        end
    end
end))

--// Theme animation: shine sweep + border light \\--
do
    local Parked = false

    local function StepShine(Now)
        local Animation = Library.ThemeAnimation
        local Progress = (Now % Animation.ShinePeriod) / Animation.ShineDuration

        -- Between sweeps every band waits off to the side; park them once, then do nothing.
        if Progress > 1 then
            if not Parked then
                Parked = true
                for _, Gradient in Library.ShineGradients do
                    Gradient.Offset = Vector2.new(-2, 0)
                end
            end
            return
        end
        Parked = false

        -- One light position in screen pixels; each fill places its band relative to itself,
        -- so it reads as a single light passing over the whole UI.
        local Screen = GetScreenSize().X
        local SweepX = -200 + (Screen + 400) * Progress

        local Index = 1
        local Gradients = Library.ShineGradients
        while Index <= #Gradients do
            local Gradient = Gradients[Index]
            local Parent = Gradient.Parent
            if Parent == nil then
                -- Destroyed with its element (dropdown rows, notifications...).
                table.remove(Gradients, Index)
            else
                local Width = math.max(Parent.AbsoluteSize.X, 1)
                Gradient.Offset = Vector2.new((SweepX - Parent.AbsolutePosition.X) / Width - 0.5, 0)
                Index += 1
            end
        end
    end

    Library:GiveSignal(RunService.Heartbeat:Connect(function()
        local Animation = Library.ThemeAnimation
        if Library.Unloaded or not Animation.Enabled then
            return
        end

        local Now = os.clock()

        if Animation.Shine then
            StepShine(Now)
        elseif not Parked then
            Parked = true
            for _, Gradient in Library.ShineGradients do
                Gradient.Offset = Vector2.new(-2, 0)
            end
        end

        local Border = Library.Window and Library.Window.BorderGradient
        if Border then
            Border.Parent.Enabled = Animation.BorderLight
            if Animation.BorderLight and Library.Toggled then
                Border.Rotation = (Now / Animation.BorderPeriod * 360) % 360
            end
        end
    end))
end

--// Tooltips \\--
local TooltipLabel = New("TextLabel", {
    AutomaticSize = Enum.AutomaticSize.XY,
    BackgroundColor3 = "MainColor",
    BackgroundTransparency = 0,
    Text = "",
    TextSize = 13,
    TextWrapped = true,
    TextXAlignment = Enum.TextXAlignment.Left,
    Visible = false,
    ZIndex = 100,
    Parent = ScreenGui,
})
Corner(TooltipLabel, 6)
Stroke(TooltipLabel)
Padding(TooltipLabel, 5, 5, 8, 8)
New("UISizeConstraint", { MaxSize = Vector2.new(260, math.huge), Parent = TooltipLabel })
NewScale(TooltipLabel)

local HoveredTooltip = nil

local function HideTooltip()
    HoveredTooltip = nil
    TooltipLabel.Visible = false
end

-- Hover effects go through here so nothing lights up while something else is being dragged.
local function OnHover(Object, Enter, Leave)
    Object.MouseEnter:Connect(function()
        if Library.Dragging then
            return
        end
        Enter()
    end)
    Object.MouseLeave:Connect(Leave)
end

function Library:AddTooltip(Text, DisabledText, HoverInstance)
    local Tooltip = {
        Text = Text,
        DisabledText = DisabledText,
        Disabled = false,
    }

    local function Current()
        if Tooltip.Disabled then
            return Tooltip.DisabledText
        end
        return Tooltip.Text
    end

    OnHover(HoverInstance, function()
        local Str = Current()
        if typeof(Str) ~= "string" or Str == "" then
            return
        end
        HoveredTooltip = Tooltip
        TooltipLabel.Text = Str
        TooltipLabel.Visible = true
    end, function()
        if HoveredTooltip == Tooltip then
            HideTooltip()
        end
    end)

    return Tooltip
end

Library:GiveSignal(RunService.RenderStepped:Connect(function()
    if not TooltipLabel.Visible then
        return
    end
    if not Library.Toggled or Library.Dragging then
        HideTooltip()
        return
    end
    local Mouse = GetMousePosition()
    TooltipLabel.Position = UDim2.fromOffset(math.floor(Mouse.X + 14), math.floor(Mouse.Y + 14))
end))

--// Dragging \\--
local function SetScrolling(Enabled)
    for _, Frame in Library.ScrollFrames do
        Frame.ScrollingEnabled = Enabled
    end
end

-- Generic press-and-drag helper (mouse + touch). While a drag is live, Library.Dragging
-- is set, every scrolling frame is frozen, and other elements ignore hover/click.
-- CanStart (optional) can refuse a drag, e.g. while something is locked.
local function TrackDrag(Handle, OnStart, OnMove, OnEnd, CanStart)
    local Pressed = false
    local Moved = false
    local StartPosition

    Handle.InputBegan:Connect(function(Input)
        if not IsClick(Input) or Library.Dragging or Pressed then
            return
        end
        if CanStart and not CanStart() then
            return
        end

        Pressed = true
        Moved = false
        StartPosition = Input.Position
        SetScrolling(false)

        if OnStart then
            OnStart(Input.Position)
        end

        local Ended
        Ended = Input.Changed:Connect(function()
            if Input.UserInputState ~= Enum.UserInputState.End then
                return
            end
            Ended:Disconnect()
            Pressed = false

            if Moved then
                Library.LastDragEnd = os.clock()
            end
            if Library.Dragging == Handle then
                Library.Dragging = nil
            end
            SetScrolling(true)

            if OnEnd then
                OnEnd()
            end
        end)
    end)

    Library:GiveSignal(UserInputService.InputChanged:Connect(function(Input)
        if not Pressed or not IsMove(Input) then
            return
        end

        if not Moved then
            local Delta = Input.Position - StartPosition
            if math.abs(Delta.X) + math.abs(Delta.Y) >= 3 then
                Moved = true
                Library.Dragging = Handle
                HideTooltip()
            end
        end

        OnMove(Input.Position)
    end))
end

--// Popups (color pickers, dropdowns, key modes): live in the ScreenGui so groupboxes never clip them \\--
local function CloseOpenedPopup()
    if Library.OpenedPopup then
        Library.OpenedPopup:Close()
    end
end

function Library:CreatePopup(Holder, Settings)
    Settings = Settings or {}

    local Popup = {
        Holder = Holder,
        IsOpen = false,
        OnOpen = nil,
        OnClose = nil,
    }

    local Shadow = New("ImageLabel", {
        Image = Assets.Shadow,
        ImageColor3 = "DarkColor",
        ImageTransparency = 0.3,
        ScaleType = Enum.ScaleType.Slice,
        SliceCenter = Rect.new(23, 23, 277, 277),
        Visible = false,
        ZIndex = 49,
        Parent = ScreenGui,
    })

    local Frame = New("Frame", {
        AutomaticSize = Settings.AutoHeight and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
        BackgroundColor3 = "MainColor",
        ClipsDescendants = not Settings.AutoHeight,
        Size = UDim2.fromOffset(Settings.Width or 200, 0),
        Visible = false,
        ZIndex = 50,
        Parent = ScreenGui,
    })
    Corner(Frame, 8)
    Stroke(Frame)
    local Scale = NewScale(Frame)

    Popup.Frame = Frame

    local Follow

    local function Reposition()
        if not Holder.Parent or not Library.Toggled then
            Popup:Close()
            return
        end

        local Screen = GetScreenSize()
        -- GetWidth returns on-screen pixels; the frame's own size is in unscaled units.
        local Width = Settings.GetWidth and math.floor(Settings.GetWidth() / Library.DPIScale + 0.5)
            or Frame.Size.X.Offset
        if Width ~= Frame.Size.X.Offset then
            Frame.Size = UDim2.fromOffset(Width, Frame.Size.Y.Offset)
        end

        -- On-screen size once the open animation finishes.
        local Size = Frame.AbsoluteSize / math.max(Scale.Scale, 0.01) * Library.DPIScale
        local HolderPos, HolderSize = Holder.AbsolutePosition, Holder.AbsoluteSize

        local X = if Settings.Align == "Right" then HolderPos.X + HolderSize.X - Size.X else HolderPos.X
        local Y = HolderPos.Y + HolderSize.Y + 6
        X = math.clamp(X, 6, math.max(6, Screen.X - Size.X - 6))
        if Y + Size.Y > Screen.Y - 6 then
            Y = HolderPos.Y - Size.Y - 6
        end
        X, Y = math.floor(X + 0.5), math.floor(Y + 0.5)

        Frame.Position = UDim2.fromOffset(X, Y)
        Shadow.Position = UDim2.fromOffset(X - 22, Y - 22)
        Shadow.Size = UDim2.fromOffset(Size.X + 44, Size.Y + 44)
    end
    Popup.Reposition = Reposition

    function Popup:Open()
        if Popup.IsOpen then
            return
        end
        CloseOpenedPopup()
        Library.OpenedPopup = Popup
        Popup.IsOpen = true

        Frame.Visible = true
        Shadow.Visible = true
        Scale.Scale = Library.DPIScale * 0.95
        Tween(Scale, Library.TweenInfo, { Scale = Library.DPIScale })

        if Popup.OnOpen then
            Popup.OnOpen()
        end
        Reposition()
        if Popup.IsOpen then
            Follow = RunService.RenderStepped:Connect(Reposition)
        end
    end

    function Popup:Close()
        if not Popup.IsOpen then
            return
        end
        Popup.IsOpen = false

        if Follow then
            Follow:Disconnect()
            Follow = nil
        end
        Frame.Visible = false
        Shadow.Visible = false
        if Library.OpenedPopup == Popup then
            Library.OpenedPopup = nil
        end

        if Popup.OnClose then
            Popup.OnClose()
        end
    end

    function Popup:Toggle()
        if Popup.IsOpen then
            Popup:Close()
        else
            Popup:Open()
        end
    end

    return Popup
end

--// Notifications \\--
-- Same card language as groupboxes: icon + title header, optional description, and a slim
-- accent timer track like the slider's. They slide in from the right and follow the DPI scale.
local NotifyHolder = New("Frame", {
    AnchorPoint = Vector2.new(1, 1),
    BackgroundTransparency = 1,
    Position = UDim2.new(1, -14, 1, -14),
    Size = UDim2.new(0, 250, 1, -28),
    ZIndex = 200,
    Parent = ScreenGui,
})
List(NotifyHolder, 8, {
    HorizontalAlignment = Enum.HorizontalAlignment.Right,
    VerticalAlignment = Enum.VerticalAlignment.Bottom,
})
NewScale(NotifyHolder)

local NotifyCount = 0
local SlideOffset = 290

function Library:Notify(Info, Time)
    if typeof(Info) ~= "table" then
        Info = { Title = tostring(Info), Time = Time }
    end
    local Duration = tonumber(Info.Time or Time) or 4

    NotifyCount += 1

    -- Holder keeps the list slot; Slider is what moves in and out.
    local Holder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = NotifyCount,
        Size = UDim2.fromScale(1, 0),
        ZIndex = 200,
        Parent = NotifyHolder,
    })

    local Slider = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(SlideOffset, 0),
        Size = UDim2.fromScale(1, 0),
        ZIndex = 200,
        Parent = Holder,
    })

    local Shadow = New("ImageLabel", {
        Image = Assets.Shadow,
        ImageColor3 = "DarkColor",
        ImageTransparency = 0.35,
        Position = UDim2.fromOffset(-18, -18),
        ScaleType = Enum.ScaleType.Slice,
        Size = UDim2.fromOffset(286, 80),
        SliceCenter = Rect.new(23, 23, 277, 277),
        ZIndex = 200,
        Parent = Slider,
    })

    local Card = New("TextButton", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "MainColor",
        Size = UDim2.fromScale(1, 0),
        ZIndex = 201,
        Parent = Slider,
    })
    Corner(Card, Library.CornerRadius)
    Stroke(Card)
    Padding(Card, 8, 9, 10, 10)
    List(Card, 6)

    -- Shadow follows the card's real height (unscaled units).
    local function SizeShadow()
        local Height = Card.AbsoluteSize.Y / math.max(Library.DPIScale, 0.01)
        Shadow.Size = UDim2.fromOffset(250 + 36, math.floor(Height + 36))
    end
    Card:GetPropertyChangedSignal("AbsoluteSize"):Connect(SizeShadow)

    --// Header: icon, title, close \--
    local Header = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 16),
        ZIndex = 202,
        Parent = Card,
    })

    local IconData = Library:GetIcon(Info.Icon or "bell")
    local TitleX = 0
    if IconData then
        local Icon = New("ImageLabel", {
            ImageColor3 = IconData.Custom and "WhiteColor" or "AccentColor",
            Size = UDim2.fromOffset(16, 16),
            ZIndex = 202,
            Parent = Header,
        })
        ApplyIcon(Icon, IconData)
        TitleX = 22
    end

    local Title = New("TextLabel", {
        FontFace = SemiBold,
        Position = UDim2.fromOffset(TitleX, 0),
        Size = UDim2.new(1, -TitleX - 20, 1, 0),
        Text = Info.Title or "Notification",
        TextSize = 13,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 202,
        Parent = Header,
    })

    local Close = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(16, 16),
        ZIndex = 203,
        Parent = Header,
    })
    local CloseIcon = Library:GetIcon("x")
    local CloseGlyph
    if CloseIcon then
        CloseGlyph = New("ImageLabel", {
            ImageColor3 = "FontColor",
            ImageTransparency = 0.6,
            Position = UDim2.fromOffset(1, 1),
            Size = UDim2.fromOffset(14, 14),
            ZIndex = 203,
            Parent = Close,
        })
        ApplyIcon(CloseGlyph, CloseIcon)
    else
        Close.Text = "x"
        Close.TextTransparency = 0.6
    end

    --// Body \--
    local Description
    if Info.Description and Info.Description ~= "" then
        Description = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            Size = UDim2.fromScale(1, 0),
            Text = Info.Description,
            TextSize = 12,
            TextTransparency = 0.4,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 202,
            Parent = Card,
        })
    end

    --// Timer: slider-style track \--
    local Track = New("Frame", {
        BackgroundColor3 = "SecondaryColor",
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 3),
        ZIndex = 202,
        Parent = Card,
    })
    Corner(Track, UDim.new(1, 0))

    local Fill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(1, 1),
        ZIndex = 203,
        Parent = Track,
    })
    Corner(Fill, UDim.new(1, 0))
    Sheen(Fill)

    local Notification = { Destroyed = false }

    function Notification:Destroy()
        if Notification.Destroyed then
            return
        end
        Notification.Destroyed = true
        local Out = Tween(Slider, Library.TweenInfo, { Position = UDim2.fromOffset(SlideOffset, 0) })
        Out.Completed:Connect(function()
            Holder:Destroy()
        end)
    end

    function Notification:SetTitle(Text)
        Title.Text = Text
    end

    function Notification:SetDescription(Text)
        if Description then
            Description.Text = Text
        end
    end

    OnHover(Close, function()
        if CloseGlyph then
            Tween(CloseGlyph, Library.FastTweenInfo, { ImageTransparency = 0.1 })
        end
    end, function()
        if CloseGlyph then
            Tween(CloseGlyph, Library.FastTweenInfo, { ImageTransparency = 0.6 })
        end
    end)
    Close.MouseButton1Click:Connect(function()
        Notification:Destroy()
    end)
    Card.MouseButton1Click:Connect(function()
        Notification:Destroy()
    end)

    SizeShadow()
    Tween(Slider, Library.TweenInfo, { Position = UDim2.fromOffset(0, 0) })
    Tween(Fill, TweenInfo.new(Duration, Enum.EasingStyle.Linear), { Size = UDim2.fromScale(0, 1) })
    task.delay(Duration, function()
        Notification:Destroy()
    end)

    return Notification
end

--// Global input \\--
Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input, Processed)
    if IsClick(Input) and Library.OpenedPopup then
        local Popup = Library.OpenedPopup
        local Position = Vector2.new(Input.Position.X, Input.Position.Y)
        if not IsInside(Popup.Frame, Position) and not IsInside(Popup.Holder, Position) then
            Popup:Close()
        end
    end

    if Processed or Library.PickingKey or os.clock() - Library.LastKeyPick < 0.05 then
        return
    end

    if Library.ToggleKeybind and Input.KeyCode == Library.ToggleKeybind and Library.Window then
        Library:Toggle()
    end
end))

--// Element templates \\--
local Templates = {
    Window = {
        Title = "Ui3",
        Footer = "",
        Size = UDim2.fromOffset(720, 560),
        Center = true,
        AutoShow = true,
        Resizable = true,
        SidebarWidth = 190,
        CornerRadius = 10,
        ToggleKeybind = Enum.KeyCode.RightControl,
        ShowSettings = true,
        ShowControls = true, -- minimize + close buttons
        ShowProfile = true, -- avatar card in the Modern layout
        Layout = "Modern", -- Modern, Classic, Compact
        Blur = false, -- glass blur behind the window (glass themes; players can toggle it in settings)
    },
    Groupbox = {
        Side = "Left",
        Name = "Groupbox",
    },
    Toggle = {
        Text = "Toggle",
        Default = false,
        Disabled = false,
        Visible = true,
        Risky = false,
        Callback = function() end,
    },
    ColorPicker = {
        Default = Color3.new(1, 1, 1),
        Callback = function() end,
    },
    KeyPicker = {
        Default = "None",
        Mode = "Toggle",
        Text = "Keybind",
        SyncToggleState = false,
        NoMode = false,
        Callback = function() end,
    },
    Slider = {
        Text = "Slider",
        Default = 0,
        Min = 0,
        Max = 100,
        Rounding = 0,
        Prefix = "",
        Suffix = "",
        Compact = false,
        HideMax = false,
        Disabled = false,
        Visible = true,
        Callback = function() end,
    },
    Dropdown = {
        Values = {},
        DisabledValues = {},
        Multi = false,
        AllowNull = false,
        Searchable = false,
        MaxVisibleDropdownItems = 8,
        Style = "List", -- "List" or "Chips" (a grid of pills in the popup)
        Columns = 3, -- Chips style: pills per row
        Disabled = false,
        Visible = true,
        Callback = function() end,
    },
    Input = {
        Text = "Input",
        Default = "",
        Placeholder = "",
        Numeric = false,
        Finished = false,
        ClearTextOnFocus = false,
        Disabled = false,
        Visible = true,
        Callback = function() end,
    },
    ProgressBar = {
        Text = "Progress",
        Default = 0,
        Max = 100,
        Rounding = 0,
        Suffix = "",
        Percent = true,
    },
    StatCards = {
        Cards = {},
    },
    Log = {
        Text = nil,
        Height = 150,
        MaxLines = 200,
        Timestamps = true,
    },
    SearchBox = {
        Placeholder = "Search...",
        Default = "",
        Icon = "search",
        Callback = function() end,
    },
    ItemGrid = {
        Items = {},
        Multi = false,
        AllowNull = true,
        CellHeight = 176,
        MinCellWidth = 128,
        Spin = "Hover", -- 3D items: "Hover", true (always) or false
        EmptyText = "No items found",
        Callback = function() end,
    },
}

-- Registers an element and applies any value waiting for it from the autoload config,
-- so autoload works no matter when (or how late) the element is created.
local function RegisterElement(Idx, Element, IsToggle)
    if Idx == nil then
        return
    end

    if IsToggle then
        Toggles[Idx] = Element
    else
        Options[Idx] = Element
    end

    local Pending = Library.PendingConfig[Idx]
    if Pending then
        Library.PendingConfig[Idx] = nil
        Library:ApplyConfigEntry(Pending)
    end
end

--// Elements shared by every container \\--
local Funcs = {}

function Funcs:AddColorPicker(Idx, Info)
    Info = Library:Validate(Info, Templates.ColorPicker)

    local ParentObj = self
    local AddonHolder = ParentObj.TextLabel
    assert(AddonHolder, "AddColorPicker must be called on a toggle or a label")

    local ColorPicker = {
        Value = Info.Default,
        Transparency = Info.Transparency or 0,
        Title = Info.Title,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Type = "ColorPicker",
    }
    ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = ColorPicker.Value:ToHSV()

    --// Swatch: checkers underneath, color on top \\--
    local Holder = New("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.fromOffset(18, 18),
        Parent = AddonHolder,
    })

    local Checkers = New("ImageLabel", {
        Image = Assets.Checkers,
        ScaleType = Enum.ScaleType.Tile,
        Size = UDim2.fromScale(1, 1),
        TileSize = UDim2.fromOffset(9, 9),
        Visible = Info.Transparency ~= nil,
        Parent = Holder,
    })
    Corner(Checkers, 5)

    local Swatch = New("Frame", {
        BackgroundColor3 = ColorPicker.Value,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 2,
        Parent = Holder,
    })
    Corner(Swatch, 5)
    local SwatchStroke = New("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = ColorPicker.Value:Lerp(Color3.new(0, 0, 0), 0.45),
        Parent = Swatch,
    })

    --// Popup \\--
    local MapSize = if IsSmallScreen() then 150 else 180
    local BarWidth = 12
    local MenuWidth = MapSize + (BarWidth + 8) * (Info.Transparency and 2 or 1) + 20

    local Popup = Library:CreatePopup(Holder, { Width = MenuWidth, Align = "Right", AutoHeight = true })
    local Menu = Popup.Frame
    Padding(Menu, 10)
    List(Menu, 8)

    if typeof(ColorPicker.Title) == "string" then
        New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 14),
            Text = ColorPicker.Title,
            TextSize = 14,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 51,
            Parent = Menu,
        })
    end

    local Row = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, MapSize),
        ZIndex = 51,
        Parent = Menu,
    })
    List(Row, 8, { FillDirection = Enum.FillDirection.Horizontal })

    local SatVibMap = New("ImageButton", {
        BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1),
        BackgroundTransparency = 0,
        Image = Assets.SaturationMap,
        Size = UDim2.fromOffset(MapSize, MapSize),
        ZIndex = 51,
        Parent = Row,
    })
    Corner(SatVibMap, 6)

    local SatVibCursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        Size = UDim2.fromOffset(10, 10),
        ZIndex = 52,
        Parent = SatVibMap,
    })
    Corner(SatVibCursor, UDim.new(1, 0))
    New("UIStroke", { Color = "DarkColor", Thickness = 1.5, Parent = SatVibCursor })

    local HueSequence = {}
    for Hue = 0, 1, 0.1 do
        table.insert(HueSequence, ColorSequenceKeypoint.new(Hue, Color3.fromHSV(Hue, 1, 1)))
    end

    local HueBar = New("TextButton", {
        BackgroundColor3 = "WhiteColor",
        Size = UDim2.fromOffset(BarWidth, MapSize),
        ZIndex = 51,
        Parent = Row,
    })
    Corner(HueBar, UDim.new(1, 0))
    New("UIGradient", { Color = ColorSequence.new(HueSequence), Rotation = 90, Parent = HueBar })

    local HueCursor = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        Size = UDim2.new(1, 4, 0, 4),
        ZIndex = 52,
        Parent = HueBar,
    })
    Corner(HueCursor, UDim.new(1, 0))
    New("UIStroke", { Color = "DarkColor", Parent = HueCursor })

    local AlphaBar, AlphaColor, AlphaCursor
    if Info.Transparency then
        AlphaBar = New("ImageButton", {
            Image = Assets.Checkers,
            ScaleType = Enum.ScaleType.Tile,
            Size = UDim2.fromOffset(BarWidth, MapSize),
            TileSize = UDim2.fromOffset(8, 8),
            ZIndex = 51,
            Parent = Row,
        })
        Corner(AlphaBar, UDim.new(1, 0))

        AlphaColor = New("Frame", {
            BackgroundColor3 = ColorPicker.Value,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 51,
            Parent = AlphaBar,
        })
        Corner(AlphaColor, UDim.new(1, 0))
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0),
                NumberSequenceKeypoint.new(1, 1),
            }),
            Parent = AlphaColor,
        })

        AlphaCursor = New("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "WhiteColor",
            Size = UDim2.new(1, 4, 0, 4),
            ZIndex = 52,
            Parent = AlphaBar,
        })
        Corner(AlphaCursor, UDim.new(1, 0))
        New("UIStroke", { Color = "DarkColor", Parent = AlphaCursor })
    end

    local InputRow = New("Frame", {
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.new(1, 0, 0, 26),
        ZIndex = 51,
        Parent = Menu,
    })
    List(InputRow, 8, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalFlex = Enum.UIFlexAlignment.Fill,
    })

    local function MakeBox(Placeholder)
        local Box = New("TextBox", {
            BackgroundColor3 = "SecondaryColor",
            PlaceholderText = Placeholder,
            Size = UDim2.fromScale(1, 1),
            Text = "",
            TextSize = 13,
            ZIndex = 51,
            Parent = InputRow,
        })
        Corner(Box, 6)
        local BoxStroke = Stroke(Box)
        Box.Focused:Connect(function()
            SetThemed(BoxStroke, "Color", "AccentColor")
        end)
        Box.FocusLost:Connect(function()
            SetThemed(BoxStroke, "Color", "OutlineColor")
        end)
        return Box
    end

    local HexBox = MakeBox("#FFFFFF")
    local RgbBox = MakeBox("255, 255, 255")

    --// Logic \\--
    function ColorPicker:Display()
        ColorPicker.Value = Color3.fromHSV(ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib)

        Swatch.BackgroundColor3 = ColorPicker.Value
        Swatch.BackgroundTransparency = ColorPicker.Transparency
        SwatchStroke.Color = ColorPicker.Value:Lerp(Color3.new(0, 0, 0), 0.45)

        SatVibMap.BackgroundColor3 = Color3.fromHSV(ColorPicker.Hue, 1, 1)
        SatVibCursor.Position = UDim2.fromScale(ColorPicker.Sat, 1 - ColorPicker.Vib)
        HueCursor.Position = UDim2.fromScale(0.5, ColorPicker.Hue)

        if AlphaColor then
            AlphaColor.BackgroundColor3 = ColorPicker.Value
            AlphaCursor.Position = UDim2.fromScale(0.5, ColorPicker.Transparency)
        end

        if not HexBox:IsFocused() then
            HexBox.Text = "#" .. ColorPicker.Value:ToHex():upper()
        end
        if not RgbBox:IsFocused() then
            RgbBox.Text = string.format(
                "%d, %d, %d",
                math.floor(ColorPicker.Value.R * 255 + 0.5),
                math.floor(ColorPicker.Value.G * 255 + 0.5),
                math.floor(ColorPicker.Value.B * 255 + 0.5)
            )
        end
    end

    function ColorPicker:Update()
        ColorPicker:Display()
        Library:SafeCallback(ColorPicker.Callback, ColorPicker.Value, ColorPicker.Transparency)
        Library:SafeCallback(ColorPicker.Changed, ColorPicker.Value, ColorPicker.Transparency)
    end

    function ColorPicker:OnChanged(Func)
        ColorPicker.Changed = Func
    end

    function ColorPicker:SetHSVFromRGB(Color)
        ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = Color:ToHSV()
    end

    function ColorPicker:SetValueRGB(Color, Transparency)
        ColorPicker:SetHSVFromRGB(Color)
        ColorPicker.Transparency = Transparency or ColorPicker.Transparency
        ColorPicker:Update()
    end

    function ColorPicker:SetValue(HSV, Transparency)
        if typeof(HSV) == "Color3" then
            ColorPicker:SetValueRGB(HSV, Transparency)
            return
        end
        ColorPicker.Hue, ColorPicker.Sat, ColorPicker.Vib = HSV[1], HSV[2], HSV[3]
        ColorPicker.Transparency = Transparency or ColorPicker.Transparency
        ColorPicker:Update()
    end

    local function SetSatVib(Position)
        local Pos, Size = SatVibMap.AbsolutePosition, SatVibMap.AbsoluteSize
        ColorPicker.Sat = math.clamp((Position.X - Pos.X) / Size.X, 0, 1)
        ColorPicker.Vib = 1 - math.clamp((Position.Y - Pos.Y) / Size.Y, 0, 1)
        ColorPicker:Update()
    end
    TrackDrag(SatVibMap, SetSatVib, SetSatVib)

    local function SetHue(Position)
        ColorPicker.Hue = math.clamp((Position.Y - HueBar.AbsolutePosition.Y) / HueBar.AbsoluteSize.Y, 0, 1)
        ColorPicker:Update()
    end
    TrackDrag(HueBar, SetHue, SetHue)

    if AlphaBar then
        local function SetAlpha(Position)
            ColorPicker.Transparency =
                math.clamp((Position.Y - AlphaBar.AbsolutePosition.Y) / AlphaBar.AbsoluteSize.Y, 0, 1)
            ColorPicker:Update()
        end
        TrackDrag(AlphaBar, SetAlpha, SetAlpha)
    end

    HexBox.FocusLost:Connect(function()
        local Success, Color = pcall(Color3.fromHex, HexBox.Text)
        if Success and typeof(Color) == "Color3" then
            ColorPicker:SetValueRGB(Color)
        else
            ColorPicker:Display()
        end
    end)

    RgbBox.FocusLost:Connect(function()
        local R, G, B = RgbBox.Text:match("(%d+)%D+(%d+)%D+(%d+)")
        if R and G and B then
            ColorPicker:SetValueRGB(
                Color3.fromRGB(math.clamp(tonumber(R), 0, 255), math.clamp(tonumber(G), 0, 255), math.clamp(tonumber(B), 0, 255))
            )
        else
            ColorPicker:Display()
        end
    end)

    ColorPicker.Popup = Popup

    Holder.MouseButton1Click:Connect(function()
        if not Library:CanInteract() then
            return
        end
        Popup:Toggle()
    end)

    ColorPicker:Display()

    if ParentObj.Addons then
        table.insert(ParentObj.Addons, ColorPicker)
    end
    RegisterElement(Idx, ColorPicker)

    return self
end

local function KeyFromInput(Input)
    local Type = Input.UserInputType
    if Type == Enum.UserInputType.MouseButton1 then
        return "MB1"
    elseif Type == Enum.UserInputType.MouseButton2 then
        return "MB2"
    elseif Type == Enum.UserInputType.MouseButton3 then
        return "MB3"
    elseif Type == Enum.UserInputType.Keyboard then
        return Input.KeyCode.Name
    end
    return nil
end

function Funcs:AddKeyPicker(Idx, Info)
    Info = Library:Validate(Info, Templates.KeyPicker)

    local ParentObj = self
    local AddonHolder = ParentObj.TextLabel
    assert(AddonHolder, "AddKeyPicker must be called on a toggle or a label")

    local KeyPicker = {
        Value = Info.Default,
        Mode = Info.Mode,
        Text = Info.Text,
        Toggled = false,
        Holding = false,
        Picking = false,
        SyncToggleState = Info.SyncToggleState,

        Callback = Info.Callback,
        ChangedCallback = Info.ChangedCallback,
        Changed = nil,
        Clicked = nil,
        Type = "KeyPicker",
    }

    if KeyPicker.SyncToggleState and ParentObj.Type == "Toggle" then
        KeyPicker.Toggled = ParentObj.Value
    end

    local Button = New("TextButton", {
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundColor3 = "SecondaryColor",
        TransparencyRole = "Element",
        Size = UDim2.fromOffset(0, 18),
        Text = "",
        TextSize = 12,
        TextTransparency = 0.25,
        Parent = AddonHolder,
    })
    Corner(Button, 5)
    Padding(Button, 0, 0, 7, 7)
    local ButtonStroke = Stroke(Button)

    function KeyPicker:Display()
        Button.Text = KeyPicker.Picking and "..." or tostring(KeyPicker.Value)
    end

    function KeyPicker:GetState()
        if KeyPicker.Mode == "Always" then
            return true
        elseif KeyPicker.Mode == "Hold" then
            return KeyPicker.Holding
        end
        return KeyPicker.Toggled
    end

    function KeyPicker:OnChanged(Func)
        KeyPicker.Changed = Func
    end

    function KeyPicker:OnClick(Func)
        KeyPicker.Clicked = Func
    end

    function KeyPicker:SetValue(Data)
        local Key, Mode
        if typeof(Data) == "table" then
            Key, Mode = Data[1], Data[2]
        else
            Key = Data
        end

        local OldKey = KeyPicker.Value
        KeyPicker.Value = Key or KeyPicker.Value
        if Mode == "Toggle" or Mode == "Hold" or Mode == "Always" then
            KeyPicker.Mode = Mode
        end
        KeyPicker:Display()

        if KeyPicker.Value ~= OldKey then
            Library:SafeCallback(KeyPicker.ChangedCallback, KeyPicker.Value)
            Library:SafeCallback(KeyPicker.Changed, KeyPicker.Value)
        end
    end

    local function SetPicking(Picking)
        KeyPicker.Picking = Picking
        if Picking then
            Library.PickingKey = KeyPicker
        elseif Library.PickingKey == KeyPicker then
            Library.PickingKey = nil
        end
        SetThemed(ButtonStroke, "Color", Picking and "AccentColor" or "OutlineColor", Library.FastTweenInfo)
        KeyPicker:Display()
    end

    -- Mode menu (right click)
    local ModePopup
    if not Info.NoMode then
        ModePopup = Library:CreatePopup(Button, { Width = 96, Align = "Right", AutoHeight = true })
        Padding(ModePopup.Frame, 4)
        List(ModePopup.Frame, 2)

        local ModeButtons = {}
        local function RefreshModes()
            for Mode, ModeButton in ModeButtons do
                SetThemed(ModeButton, "TextColor3", KeyPicker.Mode == Mode and "AccentColor" or "FontColor", false)
                ModeButton.TextTransparency = KeyPicker.Mode == Mode and 0 or 0.4
            end
        end

        for Order, Mode in { "Toggle", "Hold", "Always" } do
            local ModeButton = New("TextButton", {
                BackgroundColor3 = "SecondaryColor",
                BackgroundTransparency = 1,
                LayoutOrder = Order,
                Size = UDim2.new(1, 0, 0, 24),
                Text = Mode,
                TextSize = 13,
                ZIndex = 52,
                Parent = ModePopup.Frame,
            })
            Corner(ModeButton, 5)
            OnHover(ModeButton, function()
                Tween(ModeButton, Library.FastTweenInfo, { BackgroundTransparency = 0 })
            end, function()
                Tween(ModeButton, Library.FastTweenInfo, { BackgroundTransparency = 1 })
            end)
            ModeButton.MouseButton1Click:Connect(function()
                KeyPicker.Mode = Mode
                KeyPicker.Holding = false
                RefreshModes()
                ModePopup:Close()
            end)
            ModeButtons[Mode] = ModeButton
        end

        ModePopup.OnOpen = RefreshModes
    end

    Button.MouseButton1Click:Connect(function()
        if not Library:CanInteract() then
            return
        end
        SetPicking(true)
    end)

    Button.MouseButton2Click:Connect(function()
        if ModePopup and Library:CanInteract() then
            ModePopup:Toggle()
        end
    end)

    local function SetState(State)
        Library:SafeCallback(KeyPicker.Callback, State)
    end

    Library:GiveSignal(UserInputService.InputBegan:Connect(function(Input, Processed)
        if KeyPicker.Picking then
            local Key = KeyFromInput(Input)
            if not Key then
                return
            end
            if Key == "Escape" or Key == "Backspace" then
                Key = "None"
            end

            Library.LastKeyPick = os.clock()
            SetPicking(false)
            KeyPicker:SetValue({ Key })
            return
        end

        if KeyPicker.Value == "None" or Library.Unloaded then
            return
        end
        -- Another picker is listening for a new key, or one just finished: this press isn't a trigger.
        if Library.PickingKey or os.clock() - Library.LastKeyPick < 0.05 then
            return
        end
        if Processed and Input.UserInputType == Enum.UserInputType.Keyboard then
            return
        end
        if KeyFromInput(Input) ~= KeyPicker.Value then
            return
        end

        Library:SafeCallback(KeyPicker.Clicked)

        if KeyPicker.Mode == "Toggle" then
            KeyPicker.Toggled = not KeyPicker.Toggled
            if KeyPicker.SyncToggleState and ParentObj.Type == "Toggle" then
                ParentObj:SetValue(KeyPicker.Toggled)
            end
            SetState(KeyPicker.Toggled)
        elseif KeyPicker.Mode == "Hold" then
            KeyPicker.Holding = true
            SetState(true)
        end
    end))

    Library:GiveSignal(UserInputService.InputEnded:Connect(function(Input)
        if KeyPicker.Mode == "Hold" and KeyPicker.Holding and KeyFromInput(Input) == KeyPicker.Value then
            KeyPicker.Holding = false
            SetState(false)
        end
    end))

    KeyPicker:Display()

    if ParentObj.Addons then
        table.insert(ParentObj.Addons, KeyPicker)
    end
    RegisterElement(Idx, KeyPicker)

    return self
end

function Funcs:AddLabel(...)
    local Data = {}
    local First, Second = select(1, ...), select(2, ...)

    if typeof(First) == "table" or typeof(Second) == "table" then
        local Params = typeof(First) == "table" and First or Second
        Data.Text = Params.Text or ""
        Data.DoesWrap = Params.DoesWrap or false
        Data.Visible = Params.Visible ~= false
        Data.Idx = typeof(Second) == "table" and First or nil
    else
        Data.Text = First or ""
        Data.DoesWrap = Second or false
        Data.Visible = true
    end

    local Groupbox = self
    local Label = {
        Text = Data.Text,
        Visible = Data.Visible,
        Addons = {},
        Type = "Label",
    }

    local TextLabel = New("TextLabel", {
        AutomaticSize = Data.DoesWrap and Enum.AutomaticSize.Y or Enum.AutomaticSize.None,
        Size = UDim2.new(1, 0, 0, 18),
        Text = Label.Text,
        TextTransparency = 0.35,
        TextWrapped = Data.DoesWrap,
        TextXAlignment = Enum.TextXAlignment.Left,
        TextYAlignment = Data.DoesWrap and Enum.TextYAlignment.Top or Enum.TextYAlignment.Center,
        Visible = Label.Visible,
        Parent = Groupbox.Container,
    })
    List(TextLabel, 6, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    Label.TextLabel = TextLabel

    function Label:SetText(Text)
        Label.Text = Text
        TextLabel.Text = Text
    end

    function Label:SetVisible(Visible)
        Label.Visible = Visible
        TextLabel.Visible = Visible
    end

    setmetatable(Label, { __index = Funcs })

    if Data.Idx then
        Options[Data.Idx] = Label
    end

    return Label
end

function Funcs:AddDivider(Text)
    if typeof(Text) == "table" then
        Text = Text.Text
    end

    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, Text and 14 or 6),
        Parent = self.Container,
    })

    if Text then
        List(Holder, 8, {
            FillDirection = Enum.FillDirection.Horizontal,
            HorizontalFlex = Enum.UIFlexAlignment.Fill,
            VerticalAlignment = Enum.VerticalAlignment.Center,
        })
        MakeLine({ Size = UDim2.new(1, 0, 0, 1), Parent = Holder })
        local Label = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            LayoutOrder = 1,
            Size = UDim2.fromOffset(0, 14),
            Text = Text,
            TextSize = 13,
            TextTransparency = 0.5,
            Parent = Holder,
        })
        New("UIFlexItem", { FlexMode = Enum.UIFlexMode.None, Parent = Label })
        MakeLine({ LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 1), Parent = Holder })
    else
        MakeLine({ Position = UDim2.fromOffset(0, 2), Size = UDim2.new(1, 0, 0, 1), Parent = Holder })
    end

    return Holder
end

-- Toggles and checkboxes share everything except the visual on the right/left.
local function BuildToggle(Groupbox, Idx, Info, Variant)
    Info = Library:Validate(Info, Templates.Toggle)

    local Toggle = {
        Text = Info.Text,
        Value = Info.Default,
        Callback = Info.Callback,
        Changed = Info.Changed,

        Risky = Info.Risky,
        Disabled = Info.Disabled,
        Visible = Info.Visible,

        Addons = {},
        Variant = Variant,
        Type = "Toggle",
    }

    local IsCheckbox = Variant == "Checkbox"

    local Button = New("TextButton", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 20),
        Visible = Toggle.Visible,
        Parent = Groupbox.Container,
    })

    local Label = New("TextLabel", {
        Position = UDim2.fromOffset(IsCheckbox and 28 or 0, 0),
        Size = UDim2.new(1, IsCheckbox and -28 or -44, 1, 0),
        Text = Toggle.Text,
        TextColor3 = Toggle.Risky and "RedColor" or "FontColor",
        TextTransparency = 0.4,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Button,
    })
    List(Label, 6, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local Box, BoxStroke, Ball, Check
    if IsCheckbox then
        -- Syde-style checkbox: accent fill + check mark.
        Box = New("Frame", {
            BackgroundColor3 = "SecondaryColor",
            Position = UDim2.fromOffset(0, 1),
            Size = UDim2.fromOffset(18, 18),
            Parent = Button,
        })
        Corner(Box, 5)
        BoxStroke = Stroke(Box)
        Sheen(Box)

        local CheckIcon = Library:GetIcon("check")
        if CheckIcon then
            Check = New("ImageLabel", {
                ImageColor3 = "BackgroundColor",
                ImageTransparency = 1,
                Position = UDim2.fromOffset(2, 2),
                Size = UDim2.fromOffset(14, 14),
                Parent = Box,
            })
            ApplyIcon(Check, CheckIcon)
        else
            Check = New("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                Text = "✓",
                TextColor3 = "BackgroundColor",
                TextSize = 14,
                TextTransparency = 1,
                Parent = Box,
            })
        end
    else
        -- Obsidian switch with a Syde accent fill.
        Box = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = "SecondaryColor",
            Position = UDim2.new(1, 0, 0, 1),
            Size = UDim2.fromOffset(34, 18),
            Parent = Button,
        })
        Corner(Box, UDim.new(1, 0))
        Padding(Box, 3)
        BoxStroke = Stroke(Box)
        Sheen(Box)

        Ball = New("Frame", {
            BackgroundColor3 = "FontColor",
            BackgroundTransparency = 0.5,
            Size = UDim2.fromOffset(12, 12),
            Parent = Box,
        })
        Corner(Ball, UDim.new(1, 0))
    end

    Toggle.TextLabel = Label
    Toggle.Container = Groupbox.Container

    if Info.Tooltip or Info.DisabledTooltip then
        Toggle.TooltipTable = Library:AddTooltip(Info.Tooltip, Info.DisabledTooltip, Button)
    end

    function Toggle:Display(Instant)
        local TweenData = if Instant then false else Library.TweenInfo
        local On = Toggle.Value

        SetThemed(Box, "BackgroundColor3", On and "AccentColor" or "SecondaryColor", TweenData)
        SetThemed(BoxStroke, "Color", On and "AccentColor" or "OutlineColor", TweenData)

        local Goals = {}
        if Ball then
            local Offset = On and 1 or 0
            -- Dark knob on the light accent track, light knob on the dark off track.
            SetThemed(Ball, "BackgroundColor3", On and "BackgroundColor" or "FontColor", TweenData)
            Goals[Ball] = {
                AnchorPoint = Vector2.new(Offset, 0),
                Position = UDim2.fromScale(Offset, 0),
                BackgroundTransparency = On and 0 or 0.5,
            }
        else
            Goals[Check] = Check:IsA("ImageLabel") and { ImageTransparency = On and 0 or 1 }
                or { TextTransparency = On and 0 or 1 }
        end
        Goals[Label] = { TextTransparency = Toggle.Disabled and 0.8 or (On and 0 or 0.4) }

        for Object, Goal in Goals do
            if Instant then
                for Key, Value in Goal do
                    Object[Key] = Value
                end
            else
                Tween(Object, Object == Label and Library.FastTweenInfo or Library.TweenInfo, Goal)
            end
        end

        -- Off: see-through like other elements. On: solid so the accent pops.
        local Fill = if On then 0 else Library.Transparency.Element
        Box.BackgroundTransparency = if Toggle.Disabled then math.max(0.6, Fill) else Fill
        BoxStroke.Transparency = Toggle.Disabled and 0.6 or 0
    end

    function Toggle:OnChanged(Func)
        Toggle.Changed = Func
    end

    function Toggle:SetValue(Value)
        Toggle.Value = not not Value
        Toggle:Display()

        for _, Addon in Toggle.Addons do
            if Addon.Type == "KeyPicker" and Addon.SyncToggleState then
                Addon.Toggled = Toggle.Value
            end
        end

        Library:SafeCallback(Toggle.Callback, Toggle.Value)
        Library:SafeCallback(Toggle.Changed, Toggle.Value)
    end

    function Toggle:SetText(Text)
        Toggle.Text = Text
        Label.Text = Text
    end

    function Toggle:SetDisabled(Disabled)
        Toggle.Disabled = Disabled
        Button.Active = not Disabled
        if Toggle.TooltipTable then
            Toggle.TooltipTable.Disabled = Disabled
        end
        Toggle:Display()
    end

    function Toggle:SetVisible(Visible)
        Toggle.Visible = Visible
        Button.Visible = Visible
    end

    OnHover(Button, function()
        if not Toggle.Disabled and not Toggle.Value then
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0.15 })
        end
    end, function()
        if not Toggle.Disabled and not Toggle.Value then
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0.4 })
        end
    end)

    Button.MouseButton1Click:Connect(function()
        if Toggle.Disabled or not Library:CanInteract() then
            return
        end
        Toggle:SetValue(not Toggle.Value)
    end)

    table.insert(Library.Updaters, function()
        Toggle:Display(true)
    end)

    Button.Active = not Toggle.Disabled
    if Toggle.TooltipTable then
        Toggle.TooltipTable.Disabled = Toggle.Disabled
    end
    Toggle:Display(true)

    setmetatable(Toggle, { __index = Funcs })

    RegisterElement(Idx, Toggle, true)
    return Toggle
end

function Funcs:AddToggle(Idx, Info)
    return BuildToggle(self, Idx, Info, Library.ForceCheckbox and "Checkbox" or "Switch")
end

function Funcs:AddCheckbox(Idx, Info)
    return BuildToggle(self, Idx, Info, "Checkbox")
end

function Funcs:AddButton(...)
    local function GetInfo(...)
        local Data = {}
        local First, Second = select(1, ...), select(2, ...)

        if typeof(First) == "table" or typeof(Second) == "table" then
            local Params = typeof(First) == "table" and First or Second
            Data.Text = Params.Text or ""
            Data.Func = Params.Func or Params.Callback or function() end
            Data.DoubleClick = Params.DoubleClick or false
            Data.Tooltip = Params.Tooltip
            Data.DisabledTooltip = Params.DisabledTooltip
            Data.Risky = Params.Risky or false
            Data.Disabled = Params.Disabled or false
            Data.Visible = Params.Visible ~= false
            Data.Idx = typeof(Second) == "table" and First or nil
        else
            Data.Text = First or ""
            Data.Func = Second or function() end
            Data.DoubleClick = false
            Data.Risky = false
            Data.Disabled = false
            Data.Visible = true
        end

        return Data
    end

    local function CreateButton(Data, Holder)
        local Button = {
            Text = Data.Text,
            Func = Data.Func,
            DoubleClick = Data.DoubleClick,
            Risky = Data.Risky,
            Disabled = Data.Disabled,
            Visible = Data.Visible,
            Armed = false,
            Type = "Button",
        }

        local Base = New("TextButton", {
            BackgroundColor3 = "SecondaryColor",
            TransparencyRole = "Element",
            ClipsDescendants = true,
            Size = UDim2.fromScale(1, 1),
            Visible = Button.Visible,
            Parent = Holder,
        })
        Corner(Base, 8)
        local BaseStroke = Stroke(Base)

        local Label = New("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = Button.Text,
            TextColor3 = Button.Risky and "RedColor" or "FontColor",
            TextTransparency = 0.4,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 3,
            Parent = Base,
        })

        Button.Base = Base
        Button.Label = Label

        -- Resting text transparency: brighter over a nebula so it stays readable.
        local function RestText()
            if Button.Disabled then
                return 0.8
            end
            return if Button.Nebula then 0.1 else 0.4
        end

        -- Themed buttons: a gradient made from the theme's colors (see Style = "Tint").
        local Groupbox = self
        Button.Skin = CreateNebulaSkin(Base, {
            Corner = 8,
            FollowTheme = true,
            Glow = 7,
            GlowTransparency = 0.8,
            Highlight = true,
            Style = "Tint",
            ZIndex = 1,
            IsActive = function()
                if not (Library.Toggled and Base.Visible) then
                    return false
                end
                if Groupbox.Tab then
                    return Library.ActiveTab == Groupbox.Tab
                end
                return Library.Window ~= nil and Library.Window:IsSettingsOpen()
            end,
            OnVisibility = function(Shown)
                Button.Nebula = Shown
                -- The glow needs to spill outside the button; the nebula canvas clips ripples itself.
                Base.ClipsDescendants = not Shown
                Label.TextTransparency = RestText()
                Label.TextStrokeTransparency = if Shown then 0.8 else 1
            end,
        })

        if Data.Tooltip or Data.DisabledTooltip then
            Button.TooltipTable = Library:AddTooltip(Data.Tooltip, Data.DisabledTooltip, Base)
        end

        local function ResetText()
            Button.Armed = false
            Label.Text = Button.Text
            SetThemed(Label, "TextColor3", Button.Risky and "RedColor" or "FontColor", false)
        end

        function Button:SetText(Text)
            Button.Text = Text
            if not Button.Armed then
                Label.Text = Text
            end
        end

        function Button:SetDisabled(Disabled)
            Button.Disabled = Disabled
            Base.Active = not Disabled
            Label.TextTransparency = RestText()
            BaseStroke.Transparency = Disabled and 0.5 or 0
            if Button.TooltipTable then
                Button.TooltipTable.Disabled = Disabled
            end
            if Disabled and Button.Armed then
                ResetText()
            end
        end

        function Button:SetVisible(Visible)
            Button.Visible = Visible
            Base.Visible = Visible
        end

        OnHover(Base, function()
            if Button.Disabled then
                return
            end
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0 })
            SetThemed(Base, "BackgroundColor3", function()
                return Library.Scheme.SecondaryColor:Lerp(Library.Scheme.FontColor, 0.04)
            end, Library.FastTweenInfo)
            if Button.Nebula then
                Button.Skin:SetHover(true)
            end
        end, function()
            if Button.Disabled then
                return
            end
            Tween(Label, Library.FastTweenInfo, { TextTransparency = RestText() })
            SetThemed(Base, "BackgroundColor3", "SecondaryColor", Library.FastTweenInfo)
            Button.Skin:SetHover(false)
        end)

        -- Syde-style press: accent ripple + stroke flash. Not themed: it only lives for 0.6s.
        local function Ripple(Position)
            local Circle = Instance.new("Frame")
            Circle.AnchorPoint = Vector2.new(0.5, 0.5)
            Circle.BackgroundColor3 = Library.Scheme.AccentColor
            Circle.BackgroundTransparency = 0.8
            Circle.BorderSizePixel = 0
            Circle.Position = UDim2.fromOffset(
                (Position.X - Base.AbsolutePosition.X) / Library.DPIScale,
                (Position.Y - Base.AbsolutePosition.Y) / Library.DPIScale
            )
            Circle.Size = UDim2.fromOffset(0, 0)
            Circle.ZIndex = if Button.Nebula then 13 else 2
            Corner(Circle, UDim.new(1, 0))
            Circle.Parent = if Button.Nebula then Button.Skin.Canvas else Base

            local Diameter = math.max(Base.AbsoluteSize.X, Base.AbsoluteSize.Y) / Library.DPIScale * 2.2
            Tween(Circle, TweenInfo.new(0.6, Enum.EasingStyle.Exponential), {
                Size = UDim2.fromOffset(Diameter, Diameter),
                BackgroundTransparency = 1,
            })
            task.delay(0.6, function()
                Circle:Destroy()
            end)
        end

        local function Flash()
            SetThemed(BaseStroke, "Color", "AccentColor", Library.FastTweenInfo)
            task.delay(0.35, function()
                SetThemed(BaseStroke, "Color", "OutlineColor", Library.TweenInfo)
            end)
        end

        Base.InputBegan:Connect(function(Input)
            if IsClick(Input) and not Button.Disabled and Library:CanInteract() then
                Ripple(Input.Position)
            end
        end)

        local ArmId = 0
        Base.MouseButton1Click:Connect(function()
            if Button.Disabled or not Library:CanInteract() then
                return
            end

            if Button.DoubleClick then
                if Button.Armed then
                    ResetText()
                    Flash()
                    Library:SafeCallback(Button.Func)
                    return
                end

                Button.Armed = true
                ArmId += 1
                local MyId = ArmId
                Label.Text = "Are you sure?"
                SetThemed(Label, "TextColor3", "AccentColor", false)

                task.delay(1.5, function()
                    if Button.Armed and ArmId == MyId then
                        ResetText()
                    end
                end)
                return
            end

            Flash()
            Library:SafeCallback(Button.Func)
        end)

        Button:SetDisabled(Button.Disabled)
        return Button
    end

    local Data = GetInfo(...)
    local Groupbox = self

    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 32),
        Parent = Groupbox.Container,
    })
    List(Holder, 8, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalFlex = Enum.UIFlexAlignment.Fill,
    })

    local Button = CreateButton(Data, Holder)
    Button.Holder = Holder

    -- Sub buttons sit next to the main one, like Obsidian.
    function Button:AddButton(...)
        local SubData = GetInfo(...)
        local SubButton = CreateButton(SubData, Holder)
        Button.SubButton = SubButton
        if SubData.Idx then
            Options[SubData.Idx] = SubButton
        end
        return SubButton
    end

    if Data.Idx then
        Options[Data.Idx] = Button
    end

    return Button
end

function Funcs:AddInput(Idx, Info)
    Info = Library:Validate(Info, Templates.Input)

    local Groupbox = self

    local Input = {
        Text = Info.Text,
        Value = "",
        Numeric = Info.Numeric,
        Finished = Info.Finished,
        MaxLength = Info.MaxLength,

        Callback = Info.Callback,
        Changed = Info.Changed,

        Disabled = Info.Disabled,
        Visible = Info.Visible,
        Type = "Input",
    }

    local Holder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = Input.Visible,
        Parent = Groupbox.Container,
    })
    List(Holder, 5)

    local Label = New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        Text = Input.Text or "",
        TextTransparency = 0.4,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = Input.Text ~= nil and Input.Text ~= "",
        Parent = Holder,
    })

    local Box = New("TextBox", {
        BackgroundColor3 = "SecondaryColor",
        TransparencyRole = "Element",
        ClearTextOnFocus = Info.ClearTextOnFocus,
        LayoutOrder = 1,
        PlaceholderText = Info.Placeholder,
        Size = UDim2.new(1, 0, 0, 34),
        Text = "",
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })
    Corner(Box, 8)
    Padding(Box, 0, 0, 12, 12)
    local BoxStroke = Stroke(Box)

    Input.TextLabel = Label
    Input.TextBox = Box

    if Info.Tooltip or Info.DisabledTooltip then
        Input.TooltipTable = Library:AddTooltip(Info.Tooltip, Info.DisabledTooltip, Box)
    end

    local function Clean(Text)
        Text = tostring(Text or "")
        if Input.Numeric then
            Text = Text:gsub("[^%d%.%-]", "")
        end
        if Input.MaxLength and #Text > Input.MaxLength then
            Text = Text:sub(1, Input.MaxLength)
        end
        return Text
    end

    function Input:OnChanged(Func)
        Input.Changed = Func
    end

    function Input:SetValue(Text)
        Text = Clean(Text)
        if Box.Text ~= Text then
            Box.Text = Text
        end
        if Text == Input.Value then
            return
        end
        Input.Value = Text
        Library:SafeCallback(Input.Callback, Input.Value)
        Library:SafeCallback(Input.Changed, Input.Value)
    end

    function Input:SetText(Text)
        Input.Text = Text
        Label.Text = Text or ""
        Label.Visible = Text ~= nil and Text ~= ""
    end

    function Input:SetDisabled(Disabled)
        Input.Disabled = Disabled
        Box.TextEditable = not Disabled
        Box.TextTransparency = Disabled and 0.7 or 0
        Label.TextTransparency = Disabled and 0.8 or 0.4
        BoxStroke.Transparency = Disabled and 0.5 or 0
        if Input.TooltipTable then
            Input.TooltipTable.Disabled = Disabled
        end
    end

    function Input:SetVisible(Visible)
        Input.Visible = Visible
        Holder.Visible = Visible
    end

    Box:GetPropertyChangedSignal("Text"):Connect(function()
        local Cleaned = Clean(Box.Text)
        if Cleaned ~= Box.Text then
            Box.Text = Cleaned
            return
        end
        if not Input.Finished then
            Input:SetValue(Cleaned)
        end
    end)

    Box.Focused:Connect(function()
        SetThemed(BoxStroke, "Color", "AccentColor", Library.FastTweenInfo)
    end)
    Box.FocusLost:Connect(function(EnterPressed)
        SetThemed(BoxStroke, "Color", "OutlineColor", Library.FastTweenInfo)
        if Input.Finished then
            if EnterPressed then
                Input:SetValue(Box.Text)
            else
                Box.Text = Input.Value
            end
        end
    end)

    -- Set the default without firing callbacks, like every other element.
    Input.Value = Clean(Info.Default)
    Box.Text = Input.Value
    Input:SetDisabled(Input.Disabled)

    setmetatable(Input, { __index = Funcs })

    RegisterElement(Idx, Input)
    return Input
end

function Funcs:AddSlider(Idx, Info)
    Info = Library:Validate(Info, Templates.Slider)
    assert(Info.Max > Info.Min, "Slider Max must be greater than Min")

    local Groupbox = self

    local Slider = {
        Text = Info.Text,
        Value = Info.Default,
        Min = Info.Min,
        Max = Info.Max,
        Rounding = Info.Rounding,
        Prefix = Info.Prefix,
        Suffix = Info.Suffix,
        Compact = Info.Compact,
        HideMax = Info.HideMax,

        Callback = Info.Callback,
        Changed = Info.Changed,

        Disabled = Info.Disabled,
        Visible = Info.Visible,
        Type = "Slider",
    }

    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        Visible = Slider.Visible,
        Parent = Groupbox.Container,
    })

    local Label = New("TextLabel", {
        Size = UDim2.new(1, -90, 0, 16),
        Text = Slider.Text,
        TextTransparency = 0.4,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })

    -- Click the value to type an exact number.
    local ValueBox = New("TextBox", {
        AnchorPoint = Vector2.new(1, 0),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(90, 16),
        Text = "",
        TextSize = 13,
        TextTransparency = 0.4,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = Holder,
    })

    local Bar = New("TextButton", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 16),
        Parent = Holder,
    })

    local Track = New("Frame", {
        BackgroundColor3 = "SecondaryColor",
        TransparencyRole = "Element",
        Position = UDim2.fromOffset(0, 5),
        Size = UDim2.new(1, 0, 0, 6),
        Parent = Bar,
    })
    Corner(Track, UDim.new(1, 0))
    local TrackStroke = Stroke(Track)

    local Fill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(0, 1),
        Parent = Track,
    })
    Corner(Fill, UDim.new(1, 0))
    Sheen(Fill)

    local Knob = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundColor3 = "WhiteColor",
        Position = UDim2.fromScale(0, 0.5),
        Size = UDim2.fromOffset(12, 12),
        ZIndex = 2,
        Parent = Track,
    })
    Corner(Knob, UDim.new(1, 0))
    local KnobStroke = New("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = "AccentColor",
        Thickness = 2,
        Parent = Knob,
    })

    Slider.TextLabel = Label

    if Info.Tooltip or Info.DisabledTooltip then
        Slider.TooltipTable = Library:AddTooltip(Info.Tooltip, Info.DisabledTooltip, Holder)
    end

    local function Round(Value)
        local Mult = 10 ^ Slider.Rounding
        return math.floor(Value * Mult + 0.5) / Mult
    end

    local function FormatNumber(Value)
        return string.format("%." .. math.max(0, Slider.Rounding) .. "f", Value)
    end

    local function GetDisplayText()
        if Info.FormatDisplayValue then
            local Custom = Info.FormatDisplayValue(Slider, Slider.Value)
            if Custom ~= nil then
                return tostring(Custom)
            end
        end

        local Value = Slider.Prefix .. FormatNumber(Slider.Value) .. Slider.Suffix
        if Slider.HideMax or Slider.Compact then
            return Value
        end
        return Value .. " / " .. Slider.Prefix .. FormatNumber(Slider.Max) .. Slider.Suffix
    end

    local Dragging = false

    function Slider:Display(Instant)
        local Text = GetDisplayText()
        if Slider.Compact then
            Label.Text = Slider.Text .. ": " .. Text
            ValueBox.Visible = false
            Label.Size = UDim2.new(1, 0, 0, 16)
        else
            Label.Text = Slider.Text
            ValueBox.Visible = true
            Label.Size = UDim2.new(1, -90, 0, 16)
            if not ValueBox:IsFocused() then
                ValueBox.Text = Text
            end
        end

        local Alpha = (Slider.Value - Slider.Min) / (Slider.Max - Slider.Min)
        local TweenData = if Instant then nil elseif Dragging then Library.DragTweenInfo else Library.TweenInfo
        if TweenData then
            Tween(Fill, TweenData, { Size = UDim2.fromScale(Alpha, 1) })
            Tween(Knob, TweenData, { Position = UDim2.fromScale(Alpha, 0.5) })
        else
            Fill.Size = UDim2.fromScale(Alpha, 1)
            Knob.Position = UDim2.fromScale(Alpha, 0.5)
        end
    end

    function Slider:OnChanged(Func)
        Slider.Changed = Func
    end

    function Slider:RunChanged()
        Library:SafeCallback(Slider.Callback, Slider.Value)
        Library:SafeCallback(Slider.Changed, Slider.Value)
    end

    function Slider:SetValue(Value)
        local Num = tonumber(Value)
        if not Num then
            Slider:Display(true)
            return
        end

        Num = math.clamp(Round(Num), Slider.Min, Slider.Max)
        if Num == Slider.Value then
            Slider:Display(true)
            return
        end

        Slider.Value = Num
        Slider:Display()
        Slider:RunChanged()
    end

    function Slider:SetMin(Value)
        assert(Value < Slider.Max, "Min value cannot be greater than the current max value.")
        Slider.Min = Value
        if Slider.Value < Value then
            Slider:SetValue(Value)
        else
            Slider:Display()
        end
    end

    function Slider:SetMax(Value)
        assert(Value > Slider.Min, "Max value cannot be less than the current min value.")
        Slider.Max = Value
        if Slider.Value > Value then
            Slider:SetValue(Value)
        else
            Slider:Display()
        end
    end

    function Slider:SetText(Text)
        Slider.Text = Text
        Slider:Display(true)
    end

    function Slider:SetPrefix(Prefix)
        Slider.Prefix = Prefix
        Slider:Display(true)
    end

    function Slider:SetSuffix(Suffix)
        Slider.Suffix = Suffix
        Slider:Display(true)
    end

    function Slider:SetDisabled(Disabled)
        Slider.Disabled = Disabled
        Bar.Active = not Disabled
        ValueBox.TextEditable = not Disabled
        Label.TextTransparency = Disabled and 0.8 or 0.4
        ValueBox.TextTransparency = Disabled and 0.8 or 0.4
        Fill.BackgroundTransparency = Disabled and 0.6 or 0
        Knob.BackgroundTransparency = Disabled and 0.6 or 0
        KnobStroke.Transparency = Disabled and 0.6 or 0
        TrackStroke.Transparency = Disabled and 0.5 or 0
        if Slider.TooltipTable then
            Slider.TooltipTable.Disabled = Disabled
        end
    end

    function Slider:SetVisible(Visible)
        Slider.Visible = Visible
        Holder.Visible = Visible
    end

    local function SetFromPosition(Position)
        if Slider.Disabled then
            return
        end
        local Alpha = math.clamp((Position.X - Track.AbsolutePosition.X) / Track.AbsoluteSize.X, 0, 1)
        Slider:SetValue(Slider.Min + (Slider.Max - Slider.Min) * Alpha)
    end

    TrackDrag(Bar, function(Position)
        if Slider.Disabled then
            return
        end
        Dragging = true
        Tween(Knob, Library.FastTweenInfo, { Size = UDim2.fromOffset(14, 14) })
        Tween(Label, Library.FastTweenInfo, { TextTransparency = 0 })
        SetFromPosition(Position)
    end, SetFromPosition, function()
        Dragging = false
        Tween(Knob, Library.FastTweenInfo, { Size = UDim2.fromOffset(12, 12) })
        if not Slider.Disabled then
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0.4 })
        end
    end)

    OnHover(Holder, function()
        if not Slider.Disabled then
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0.1 })
            Tween(ValueBox, Library.FastTweenInfo, { TextTransparency = 0.1 })
        end
    end, function()
        if not Slider.Disabled and not Dragging then
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0.4 })
            Tween(ValueBox, Library.FastTweenInfo, { TextTransparency = 0.4 })
        end
    end)

    ValueBox.Focused:Connect(function()
        ValueBox.Text = FormatNumber(Slider.Value)
    end)
    ValueBox.FocusLost:Connect(function()
        local Num = tonumber((ValueBox.Text:gsub("[^%d%.%-]", "")))
        if Num and not Slider.Disabled then
            Slider:SetValue(Num)
        end
        Slider:Display(true)
    end)

    Slider.Value = math.clamp(Round(tonumber(Slider.Value) or Slider.Min), Slider.Min, Slider.Max)
    Slider:SetDisabled(Slider.Disabled)
    Slider:Display(true)

    setmetatable(Slider, { __index = Funcs })

    RegisterElement(Idx, Slider)
    return Slider
end

local function GetPlayerNames(ExcludeLocalPlayer)
    local Names = {}
    for _, Player in Players:GetPlayers() do
        if not (ExcludeLocalPlayer and Player == LocalPlayer) then
            table.insert(Names, Player.Name)
        end
    end
    table.sort(Names, function(A, B)
        return A:lower() < B:lower()
    end)
    return Names
end

local function GetTeamNames()
    local Names = {}
    local Teams = game:FindFirstChildOfClass("Teams")
    if Teams then
        for _, Team in Teams:GetTeams() do
            table.insert(Names, Team.Name)
        end
    end
    table.sort(Names)
    return Names
end

function Funcs:AddDropdown(Idx, Info)
    Info = Library:Validate(Info, Templates.Dropdown)

    if Info.SpecialType == "Player" then
        Info.Values = GetPlayerNames(Info.ExcludeLocalPlayer)
        Info.AllowNull = true
    elseif Info.SpecialType == "Team" then
        Info.Values = GetTeamNames()
        Info.AllowNull = true
    end

    local Groupbox = self
    local ChipStyle = Info.Style == "Chips"
    local Columns = math.max(1, math.floor(Info.Columns))
    local RowHeight = 26
    local RowGap = 2
    local ChipHeight = 30
    local ChipGap = 6

    local Dropdown = {
        Text = Info.Text,
        Values = Info.Values,
        DisabledValues = Info.DisabledValues,
        Value = Info.Multi and {} or nil,
        Multi = Info.Multi,
        AllowNull = Info.AllowNull,
        SpecialType = Info.SpecialType,

        Callback = Info.Callback,
        Changed = Info.Changed,

        Disabled = Info.Disabled,
        Visible = Info.Visible,
        Type = "Dropdown",
    }

    local Holder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Visible = Dropdown.Visible,
        Parent = Groupbox.Container,
    })
    List(Holder, 5)

    -- Inline: no label above, the box reads "Text: Value" (like "Type: Back").
    local Inline = Info.Inline == true

    local Label = New("TextLabel", {
        Size = UDim2.new(1, 0, 0, 16),
        Text = Dropdown.Text or "",
        TextTransparency = 0.4,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = Dropdown.Text ~= nil and not Inline,
        Parent = Holder,
    })

    local Box = New("TextButton", {
        BackgroundColor3 = "SecondaryColor",
        TransparencyRole = "Element",
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 34),
        Parent = Holder,
    })
    Corner(Box, 8)
    local BoxStroke = Stroke(Box)

    local DisplayLabel = New("TextLabel", {
        Position = UDim2.fromOffset(12, 0),
        Size = UDim2.new(1, -42, 1, 0),
        Text = "",
        TextTransparency = 0.2,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Box,
    })

    local Arrow
    local ChevronIcon = Library:GetIcon("chevron-down")
    if ChevronIcon then
        Arrow = New("ImageLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            ImageColor3 = "FontColor",
            ImageTransparency = 0.4,
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            Parent = Box,
        })
        ApplyIcon(Arrow, ChevronIcon)
    else
        Arrow = New("TextLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            Text = "v",
            TextTransparency = 0.4,
            Parent = Box,
        })
    end
    local ArrowIsImage = ChevronIcon ~= nil

    Dropdown.TextLabel = Label

    if Info.Tooltip or Info.DisabledTooltip then
        Dropdown.TooltipTable = Library:AddTooltip(Info.Tooltip, Info.DisabledTooltip, Box)
    end

    --// Popup list \\--
    local Popup = Library:CreatePopup(Box, {
        Align = "Left",
        GetWidth = function()
            local Width = math.floor(Box.AbsoluteSize.X + 0.5)
            -- Pills need room for their text; don't squeeze them into a narrow box.
            return if ChipStyle then math.max(Width, Columns * 84) else Width
        end,
    })
    local Menu = Popup.Frame
    Padding(Menu, 4)
    List(Menu, 4)
    Dropdown.Popup = Popup

    local SearchBox
    if Info.Searchable then
        SearchBox = New("TextBox", {
            BackgroundColor3 = "SecondaryColor",
            PlaceholderText = "Search...",
            Size = UDim2.new(1, 0, 0, RowHeight),
            Text = "",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 51,
            Parent = Menu,
        })
        Corner(SearchBox, 5)
        Padding(SearchBox, 0, 0, 8, 8)
        local SearchStroke = Stroke(SearchBox)
        SearchBox.Focused:Connect(function()
            SetThemed(SearchStroke, "Color", "AccentColor")
        end)
        SearchBox.FocusLost:Connect(function()
            SetThemed(SearchStroke, "Color", "OutlineColor")
        end)
    end

    local ListFrame = RegisterScroll(New("ScrollingFrame", {
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.fromScale(0, 0),
        LayoutOrder = 1,
        ScrollBarImageColor3 = "AccentColor",
        ScrollBarImageTransparency = 0.3,
        ScrollBarThickness = 2,
        Size = UDim2.new(1, 0, 0, RowHeight),
        ZIndex = 51,
        Parent = Menu,
    }))
    if ChipStyle then
        Padding(ListFrame, 2)
        New("UIGridLayout", {
            CellPadding = UDim2.fromOffset(ChipGap, ChipGap),
            CellSize = UDim2.new(1 / Columns, -ChipGap * (Columns - 1) / Columns, 0, ChipHeight),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = ListFrame,
        })
    else
        List(ListFrame, RowGap)
    end

    local EmptyLabel = New("TextLabel", {
        LayoutOrder = 999999,
        Size = UDim2.new(1, 0, 0, RowHeight),
        Text = "No values",
        TextSize = 13,
        TextTransparency = 0.6,
        Visible = false,
        ZIndex = 52,
        Parent = ListFrame,
    })

    local Rows = {}

    local function IsDictionary()
        return not IsArray(Dropdown.Values)
    end

    local function ValueExists(Value)
        if Value == nil then
            return false
        end
        if IsDictionary() then
            return Dropdown.Values[Value] ~= nil
        end
        return table.find(Dropdown.Values, Value) ~= nil
    end

    local function GetLabel(Value)
        local Raw = if IsDictionary() then Dropdown.Values[Value] else Value
        if Info.FormatDisplayValue then
            local Formatted = Info.FormatDisplayValue(Raw)
            if Formatted ~= nil then
                return tostring(Formatted)
            end
        end
        return tostring(Raw)
    end

    local function IsValueDisabled(Value)
        if table.find(Dropdown.DisabledValues, Value) then
            return true
        end
        if IsDictionary() and table.find(Dropdown.DisabledValues, Dropdown.Values[Value]) then
            return true
        end
        return false
    end

    local function IsSelected(Value)
        if Dropdown.Multi then
            return Dropdown.Value[Value] == true
        end
        return Dropdown.Value == Value
    end

    -- Values in display order (dictionaries are sorted by label so the order is stable).
    local function OrderedValues()
        local Ordered = {}
        if IsDictionary() then
            for Key in Dropdown.Values do
                table.insert(Ordered, Key)
            end
            table.sort(Ordered, function(A, B)
                return GetLabel(A):lower() < GetLabel(B):lower()
            end)
        else
            for _, Value in Dropdown.Values do
                table.insert(Ordered, Value)
            end
        end
        return Ordered
    end

    local function Resize()
        local VisibleCount = 0
        for _, Row in Rows do
            if Row.Button.Visible then
                VisibleCount += 1
            end
        end
        EmptyLabel.Visible = VisibleCount == 0

        local ListHeight
        if ChipStyle then
            local Lines = math.clamp(math.ceil(VisibleCount / Columns), 1, math.max(1, math.ceil(Info.MaxVisibleDropdownItems / Columns)))
            ListHeight = Lines * ChipHeight + (Lines - 1) * ChipGap + 4
        else
            local Shown = math.clamp(VisibleCount, 1, Info.MaxVisibleDropdownItems)
            ListHeight = Shown * RowHeight + (Shown - 1) * RowGap
        end
        ListFrame.Size = UDim2.new(1, 0, 0, ListHeight)

        local Height = ListHeight + 8 + (SearchBox and RowHeight + 4 or 0)
        Menu.Size = UDim2.new(0, Menu.Size.X.Offset, 0, Height)
    end

    local function ApplySearch()
        local Query = SearchBox and SearchBox.Text:lower() or ""
        for _, Row in Rows do
            Row.Button.Visible = Query == "" or Row.Label:lower():find(Query, 1, true) ~= nil
        end
        Resize()
    end

    function Dropdown:Display()
        local Parts = {}
        for _, Value in OrderedValues() do
            if IsSelected(Value) then
                table.insert(Parts, GetLabel(Value))
            end
        end

        local Text = table.concat(Parts, ", ")
        local Shown = EscapeRich(Text == "" and "None" or Text)
        if Inline and Dropdown.Text then
            DisplayLabel.Text = '<font transparency="0.4">' .. EscapeRich(Dropdown.Text) .. ":</font> " .. Shown
            DisplayLabel.TextTransparency = Dropdown.Disabled and 0.8 or 0.1
        else
            DisplayLabel.Text = Shown
            DisplayLabel.TextTransparency = Dropdown.Disabled and 0.8 or (Text == "" and 0.6 or 0.2)
        end
    end

    local function UpdateRows()
        for _, Row in Rows do
            Row.Update()
        end
    end

    function Dropdown:RunChanged()
        Library:SafeCallback(Dropdown.Callback, Dropdown.Value)
        Library:SafeCallback(Dropdown.Changed, Dropdown.Value)
    end

    local function Pick(Value)
        if Dropdown.Disabled or IsValueDisabled(Value) or not Library:CanInteract() then
            return
        end

        if Dropdown.Multi then
            Dropdown.Value[Value] = (not Dropdown.Value[Value]) or nil
        else
            if Dropdown.Value == Value then
                if not Dropdown.AllowNull then
                    Popup:Close()
                    return
                end
                Dropdown.Value = nil
            else
                Dropdown.Value = Value
            end
        end

        Dropdown:Display()
        UpdateRows()
        Dropdown:RunChanged()

        if not Dropdown.Multi then
            Popup:Close()
        end
    end

    -- Chips style: a pill; the selected ones are filled with the accent.
    local function BuildChip(Row, Order)
        local Value = Row.Value
        local Chip = New("TextButton", {
            BackgroundColor3 = "SecondaryColor",
            LayoutOrder = Order,
            ZIndex = 52,
            Parent = ListFrame,
        })
        Corner(Chip, 8)
        local ChipStroke = Stroke(Chip)

        local Text = New("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = Row.Label,
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 53,
            Parent = Chip,
        })
        Padding(Text, 0, 0, 6, 6)

        Row.Button = Chip

        function Row.Update(Instant)
            local Selected = IsSelected(Value)
            local TweenData = if Instant then false else Library.FastTweenInfo
            SetThemed(Chip, "BackgroundColor3", Selected and "AccentColor" or "SecondaryColor", TweenData)
            SetThemed(ChipStroke, "Color", Selected and "AccentColor" or "OutlineColor", TweenData)
            SetThemed(Text, "TextColor3", Selected and "BackgroundColor" or "FontColor", TweenData)
            Text.TextTransparency = if IsValueDisabled(Value) then 0.75 elseif Selected then 0 else 0.3
        end

        OnHover(Chip, function()
            if not IsSelected(Value) and not IsValueDisabled(Value) then
                Tween(Text, Library.FastTweenInfo, { TextTransparency = 0 })
            end
        end, function()
            Row.Update()
        end)

        Chip.MouseButton1Click:Connect(function()
            Pick(Value)
        end)

        Row.Update(true)
        table.insert(Rows, Row)
    end

    local function BuildRows()
        for _, Row in Rows do
            Row.Button:Destroy()
        end
        table.clear(Rows)

        for Order, Value in OrderedValues() do
            local Row = {
                Value = Value,
                Label = GetLabel(Value),
            }

            if ChipStyle then
                BuildChip(Row, Order)
                continue
            end

            local Button = New("TextButton", {
                BackgroundColor3 = "SecondaryColor",
                BackgroundTransparency = 1,
                LayoutOrder = Order,
                Size = UDim2.new(1, 0, 0, RowHeight),
                ZIndex = 52,
                Parent = ListFrame,
            })
            Corner(Button, 5)

            local Bar = New("Frame", {
                BackgroundColor3 = "AccentColor",
                BackgroundTransparency = 1,
                Position = UDim2.fromOffset(0, 7),
                Size = UDim2.fromOffset(2, 12),
                ZIndex = 53,
                Parent = Button,
            })
            Corner(Bar, UDim.new(1, 0))

            local Text = New("TextLabel", {
                Position = UDim2.fromOffset(10, 0),
                Size = UDim2.new(1, Dropdown.Multi and -36 or -16, 1, 0),
                Text = Row.Label,
                TextSize = 13,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 53,
                Parent = Button,
            })

            local Check, CheckStroke
            if Dropdown.Multi then
                Check = New("Frame", {
                    AnchorPoint = Vector2.new(1, 0),
                    BackgroundColor3 = "SecondaryColor",
                    Position = UDim2.new(1, -8, 0, 6),
                    Size = UDim2.fromOffset(14, 14),
                    ZIndex = 53,
                    Parent = Button,
                })
                Corner(Check, 4)
                CheckStroke = Stroke(Check)
                Sheen(Check)
            end

            Row.Button = Button

            function Row.Update()
                local Selected = IsSelected(Value)
                local ValueDisabled = IsValueDisabled(Value)

                SetThemed(Text, "TextColor3", Selected and "AccentColor" or "FontColor", Library.FastTweenInfo)
                Tween(Text, Library.FastTweenInfo, {
                    TextTransparency = ValueDisabled and 0.75 or (Selected and 0 or 0.35),
                })
                Tween(Bar, Library.FastTweenInfo, { BackgroundTransparency = Selected and 0 or 1 })

                if Check then
                    SetThemed(Check, "BackgroundColor3", Selected and "AccentColor" or "SecondaryColor", Library.FastTweenInfo)
                    SetThemed(CheckStroke, "Color", Selected and "AccentColor" or "OutlineColor", Library.FastTweenInfo)
                end
            end

            OnHover(Button, function()
                if not IsValueDisabled(Value) then
                    Tween(Button, Library.FastTweenInfo, { BackgroundTransparency = 0 })
                end
            end, function()
                Tween(Button, Library.FastTweenInfo, { BackgroundTransparency = 1 })
            end)

            Button.MouseButton1Click:Connect(function()
                Pick(Value)
            end)

            Row.Update()
            table.insert(Rows, Row)
        end

        ApplySearch()
    end

    function Dropdown:GetActiveValues(ReturnCount)
        local Active = {}
        if Dropdown.Multi then
            for Value in Dropdown.Value do
                table.insert(Active, Value)
            end
        elseif Dropdown.Value ~= nil then
            table.insert(Active, Dropdown.Value)
        end
        return ReturnCount == true and #Active or Active
    end

    function Dropdown:OnChanged(Func)
        Dropdown.Changed = Func
    end

    function Dropdown:SetValue(Value)
        if Dropdown.Multi then
            local Set = {}
            if typeof(Value) == "string" or typeof(Value) == "number" then
                if ValueExists(Value) then
                    Set[Value] = true
                end
            elseif typeof(Value) == "table" then
                for Key, Active in Value do
                    if typeof(Active) == "boolean" then
                        if Active and ValueExists(Key) then
                            Set[Key] = true
                        end
                    elseif ValueExists(Active) then
                        Set[Active] = true
                    end
                end
            end
            Dropdown.Value = Set
        else
            if ValueExists(Value) then
                Dropdown.Value = Value
            elseif Value == nil then
                Dropdown.Value = nil
            end
        end

        Dropdown:Display()
        UpdateRows()
        Dropdown:RunChanged()
    end

    local function PruneSelection()
        local Changed = false
        if Dropdown.Multi then
            for Value in Dropdown.Value do
                if not ValueExists(Value) then
                    Dropdown.Value[Value] = nil
                    Changed = true
                end
            end
        elseif Dropdown.Value ~= nil and not ValueExists(Dropdown.Value) then
            Dropdown.Value = nil
            Changed = true
        end
        return Changed
    end

    function Dropdown:SetValues(Values)
        Dropdown.Values = Values or {}
        local Changed = PruneSelection()
        BuildRows()
        Dropdown:Display()
        if Changed then
            Dropdown:RunChanged()
        end
    end

    function Dropdown:AddValues(Values)
        if typeof(Values) == "string" then
            Values = { Values }
        end
        if typeof(Values) ~= "table" then
            return
        end

        if IsDictionary() and not IsArray(Values) then
            for Key, Value in Values do
                Dropdown.Values[Key] = Value
            end
        else
            for _, Value in Values do
                if not table.find(Dropdown.Values, Value) then
                    table.insert(Dropdown.Values, Value)
                end
            end
        end

        BuildRows()
        Dropdown:Display()
    end

    function Dropdown:SetDisabledValues(DisabledValues)
        Dropdown.DisabledValues = DisabledValues or {}
        UpdateRows()
    end

    function Dropdown:AddDisabledValues(DisabledValues)
        for _, Value in DisabledValues do
            table.insert(Dropdown.DisabledValues, Value)
        end
        UpdateRows()
    end

    function Dropdown:SetText(Text)
        Dropdown.Text = Text
        Label.Text = Text or ""
        Label.Visible = Text ~= nil and not Inline
        Dropdown:Display()
    end

    function Dropdown:SetDisabled(Disabled)
        Dropdown.Disabled = Disabled
        Box.Active = not Disabled
        Label.TextTransparency = Disabled and 0.8 or 0.4
        BoxStroke.Transparency = Disabled and 0.5 or 0
        if ArrowIsImage then
            Arrow.ImageTransparency = Disabled and 0.8 or 0.4
        else
            Arrow.TextTransparency = Disabled and 0.8 or 0.4
        end
        if Dropdown.TooltipTable then
            Dropdown.TooltipTable.Disabled = Disabled
        end
        if Disabled then
            Popup:Close()
        end
        Dropdown:Display()
    end

    function Dropdown:SetVisible(Visible)
        Dropdown.Visible = Visible
        Holder.Visible = Visible
        if not Visible then
            Popup:Close()
        end
    end

    Popup.OnOpen = function()
        SetThemed(BoxStroke, "Color", "AccentColor", Library.FastTweenInfo)
        Tween(Arrow, Library.TweenInfo, { Rotation = 180 })
        Resize()
    end
    Popup.OnClose = function()
        SetThemed(BoxStroke, "Color", "OutlineColor", Library.FastTweenInfo)
        Tween(Arrow, Library.TweenInfo, { Rotation = 0 })
        if SearchBox and SearchBox.Text ~= "" then
            SearchBox.Text = ""
        end
    end

    if SearchBox then
        SearchBox:GetPropertyChangedSignal("Text"):Connect(ApplySearch)
    end

    OnHover(Box, function()
        if not Dropdown.Disabled then
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0.1 })
        end
    end, function()
        if not Dropdown.Disabled then
            Tween(Label, Library.FastTweenInfo, { TextTransparency = 0.4 })
        end
    end)

    Box.MouseButton1Click:Connect(function()
        if Dropdown.Disabled or not Library:CanInteract() then
            return
        end
        Popup:Toggle()
    end)

    --// Default value \\--
    local function ResolveDefault(Default)
        if typeof(Default) == "number" and not IsDictionary() and Dropdown.Values[Default] ~= nil then
            return Dropdown.Values[Default]
        end
        return Default
    end

    if Info.Default ~= nil then
        if Dropdown.Multi then
            local DefaultList = typeof(Info.Default) == "table" and Info.Default or { Info.Default }
            for Key, Value in DefaultList do
                if typeof(Value) == "boolean" then
                    if Value and ValueExists(Key) then
                        Dropdown.Value[Key] = true
                    end
                else
                    local Resolved = ResolveDefault(Value)
                    if ValueExists(Resolved) then
                        Dropdown.Value[Resolved] = true
                    end
                end
            end
        else
            local Resolved = ResolveDefault(Info.Default)
            if ValueExists(Resolved) then
                Dropdown.Value = Resolved
            end
        end
    end

    BuildRows()
    Dropdown:SetDisabled(Dropdown.Disabled)

    --// Live player / team lists \\--
    if Dropdown.SpecialType == "Player" then
        local function Refresh()
            Dropdown:SetValues(GetPlayerNames(Info.ExcludeLocalPlayer))
        end
        Library:GiveSignal(Players.PlayerAdded:Connect(Refresh))
        Library:GiveSignal(Players.PlayerRemoving:Connect(function()
            task.defer(Refresh)
        end))
    elseif Dropdown.SpecialType == "Team" then
        local Teams = game:FindFirstChildOfClass("Teams")
        if Teams then
            local function Refresh()
                task.defer(function()
                    Dropdown:SetValues(GetTeamNames())
                end)
            end
            Library:GiveSignal(Teams.ChildAdded:Connect(Refresh))
            Library:GiveSignal(Teams.ChildRemoved:Connect(Refresh))
        end
    end

    setmetatable(Dropdown, { __index = Funcs })

    RegisterElement(Idx, Dropdown)
    return Dropdown
end

--// Big groupbox only elements \\--
local function RequireBig(Groupbox, Name)
    assert(Groupbox.IsBig, Name .. " can only be added to a big groupbox (Tab:AddBigGroupbox)")
end

function Funcs:AddProgressBar(Idx, Info)
    RequireBig(self, "AddProgressBar")
    Info = Library:Validate(Info, Templates.ProgressBar)

    local ProgressBar = {
        Text = Info.Text,
        Value = 0,
        Max = Info.Max,
        Rounding = Info.Rounding,
        Suffix = Info.Suffix,
        Percent = Info.Percent,
        Changed = nil,
        Type = "ProgressBar",
    }

    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        Parent = self.Container,
    })

    local Label = New("TextLabel", {
        Size = UDim2.new(1, -110, 0, 16),
        Text = ProgressBar.Text,
        TextTransparency = 0.3,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })

    local ValueLabel = New("TextLabel", {
        AnchorPoint = Vector2.new(1, 0),
        FontFace = SemiBold,
        Position = UDim2.fromScale(1, 0),
        Size = UDim2.fromOffset(110, 16),
        Text = "",
        TextColor3 = "AccentColor",
        TextSize = 13,
        TextXAlignment = Enum.TextXAlignment.Right,
        Parent = Holder,
    })

    local Track = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundColor3 = "SecondaryColor",
        TransparencyRole = "Element",
        ClipsDescendants = true,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 12),
        Parent = Holder,
    })
    Corner(Track, UDim.new(1, 0))
    Stroke(Track)

    local Fill = New("Frame", {
        BackgroundColor3 = "AccentColor",
        Size = UDim2.fromScale(0, 1),
        Parent = Track,
    })
    Corner(Fill, UDim.new(1, 0))
    Sheen(Fill)

    ProgressBar.TextLabel = Label

    local function Round(Value)
        local Mult = 10 ^ ProgressBar.Rounding
        return math.floor(Value * Mult + 0.5) / Mult
    end

    function ProgressBar:Display(Instant)
        local Alpha = ProgressBar.Max > 0 and math.clamp(ProgressBar.Value / ProgressBar.Max, 0, 1) or 0
        if ProgressBar.Percent then
            ValueLabel.Text = string.format("%d%%", math.floor(Alpha * 100 + 0.5))
        else
            local Format = "%." .. ProgressBar.Rounding .. "f"
            ValueLabel.Text = string.format(Format, ProgressBar.Value)
                .. " / "
                .. string.format(Format, ProgressBar.Max)
                .. ProgressBar.Suffix
        end

        if Instant then
            Fill.Size = UDim2.fromScale(Alpha, 1)
        else
            Tween(Fill, Library.TweenInfo, { Size = UDim2.fromScale(Alpha, 1) })
        end
    end

    function ProgressBar:SetValue(Value)
        ProgressBar.Value = math.clamp(Round(tonumber(Value) or 0), 0, ProgressBar.Max)
        ProgressBar:Display()
        Library:SafeCallback(ProgressBar.Changed, ProgressBar.Value)
    end

    function ProgressBar:SetMax(Max)
        ProgressBar.Max = math.max(Max, 0)
        ProgressBar.Value = math.min(ProgressBar.Value, ProgressBar.Max)
        ProgressBar:Display()
    end

    function ProgressBar:SetText(Text)
        ProgressBar.Text = Text
        Label.Text = Text
    end

    function ProgressBar:OnChanged(Func)
        ProgressBar.Changed = Func
    end

    ProgressBar.Value = math.clamp(Round(Info.Default), 0, ProgressBar.Max)
    ProgressBar:Display(true)

    if Idx then
        Options[Idx] = ProgressBar
    end
    return ProgressBar
end

function Funcs:AddStatCards(Idx, Info)
    RequireBig(self, "AddStatCards")
    Info = Library:Validate(Info, Templates.StatCards)

    local StatCards = {
        Cards = {},
        Type = "StatCards",
    }

    local Holder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 58),
        Parent = self.Container,
    })
    List(Holder, 8, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalFlex = Enum.UIFlexAlignment.Fill,
    })

    function StatCards:AddCard(Card)
        local Frame = New("Frame", {
            BackgroundColor3 = "SecondaryColor",
            TransparencyRole = "Element",
            LayoutOrder = #StatCards.Cards + 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Holder,
        })
        Corner(Frame, 6)
        Stroke(Frame)
        Padding(Frame, 9, 9, 10, 10)

        local IconData = Library:GetIcon(Card.Icon)
        if IconData then
            local Icon = New("ImageLabel", {
                AnchorPoint = Vector2.new(1, 0),
                ImageColor3 = IconData.Custom and "WhiteColor" or "AccentColor",
                ImageTransparency = 0.2,
                Position = UDim2.fromScale(1, 0),
                Size = UDim2.fromOffset(16, 16),
                Parent = Frame,
            })
            ApplyIcon(Icon, IconData)
        end

        New("TextLabel", {
            Size = UDim2.new(1, IconData and -20 or 0, 0, 14),
            Text = Card.Title or "",
            TextSize = 12,
            TextTransparency = 0.5,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Frame,
        })

        local ValueLabel = New("TextLabel", {
            AnchorPoint = Vector2.new(0, 1),
            FontFace = Bold,
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 20),
            Text = tostring(Card.Value or ""),
            TextSize = 18,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Frame,
        })

        local Entry = { Title = Card.Title, Value = Card.Value, Label = ValueLabel, Frame = Frame }
        table.insert(StatCards.Cards, Entry)
        return Entry
    end

    function StatCards:SetValue(Title, Value)
        for _, Entry in StatCards.Cards do
            if Entry.Title == Title then
                Entry.Value = Value
                Entry.Label.Text = tostring(Value)
                return true
            end
        end
        return false
    end

    function StatCards:GetValue(Title)
        for _, Entry in StatCards.Cards do
            if Entry.Title == Title then
                return Entry.Value
            end
        end
        return nil
    end

    for _, Card in Info.Cards do
        StatCards:AddCard(Card)
    end

    if Idx then
        Options[Idx] = StatCards
    end
    return StatCards
end

function Funcs:AddLog(Idx, Info)
    RequireBig(self, "AddLog")
    Info = Library:Validate(Info, Templates.Log)

    local Log = {
        Lines = {},
        MaxLines = Info.MaxLines,
        Timestamps = Info.Timestamps,
        Type = "Log",
    }

    local Holder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = self.Container,
    })
    List(Holder, 5)

    if Info.Text then
        New("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            Text = Info.Text,
            TextTransparency = 0.4,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })
    end

    local Console = RegisterScroll(New("ScrollingFrame", {
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "SecondaryColor",
        TransparencyRole = "Element",
        BackgroundTransparency = 0,
        CanvasSize = UDim2.fromScale(0, 0),
        LayoutOrder = 1,
        ScrollBarImageColor3 = "AccentColor",
        ScrollBarImageTransparency = 0.4,
        ScrollBarThickness = 2,
        Size = UDim2.new(1, 0, 0, Info.Height),
        Parent = Holder,
    }))
    Corner(Console, 6)
    Stroke(Console)
    Padding(Console, 8, 8, 10, 10)
    List(Console, 2)

    local LineCount = 0

    local function ScrollToBottom()
        task.defer(function()
            Console.CanvasPosition = Vector2.new(0, math.max(0, Console.AbsoluteCanvasSize.Y - Console.AbsoluteWindowSize.Y))
        end)
    end

    function Log:Log(Text, Color)
        LineCount += 1
        local Stamp = ""
        if Log.Timestamps then
            Stamp = '<font transparency="0.5">[' .. os.date("%H:%M:%S") .. "]</font> "
        end

        local Line = New("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            FontFace = Font.new("rbxasset://fonts/families/RobotoMono.json"),
            LayoutOrder = LineCount,
            Size = UDim2.fromScale(1, 0),
            Text = Stamp .. tostring(Text),
            TextColor3 = Color or "FontColor",
            TextSize = 13,
            TextTransparency = Color and 0 or 0.15,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Console,
        })
        table.insert(Log.Lines, Line)

        while #Log.Lines > Log.MaxLines do
            table.remove(Log.Lines, 1):Destroy()
        end

        ScrollToBottom()
        return Line
    end
    Log.Print = Log.Log

    function Log:Clear()
        for _, Line in Log.Lines do
            Line:Destroy()
        end
        table.clear(Log.Lines)
    end

    if Idx then
        Options[Idx] = Log
    end
    return Log
end

--// Showcase elements: rows, search, chips, headers, item cards \\--

-- Groupbox:AddRow(): elements added to the row sit side by side and share the width equally.
function Funcs:AddRow(Gap)
    local Frame = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = self.Container,
    })
    List(Frame, Gap or 8, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalFlex = Enum.UIFlexAlignment.Fill,
    })

    local Row = {
        Container = Frame,
        Holder = Frame,
        Tab = self.Tab,
        IsBig = self.IsBig,
        Type = "Row",
    }

    function Row:SetVisible(Visible)
        Frame.Visible = Visible
    end

    setmetatable(Row, { __index = Funcs })
    return Row
end

-- A bold section title with an optional dim subtitle ("Items" / "30 items, click one to pick it").
function Funcs:AddHeader(Text, Subtitle)
    if typeof(Text) == "table" then
        Subtitle = Text.Subtitle
        Text = Text.Text
    end

    local Holder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = self.Container,
    })
    List(Holder, 2)

    local Title = New("TextLabel", {
        FontFace = Bold,
        Size = UDim2.new(1, 0, 0, 22),
        Text = Text or "",
        TextSize = 18,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })

    local Sub = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
        Size = UDim2.fromScale(1, 0),
        Text = Subtitle or "",
        TextSize = 13,
        TextTransparency = 0.5,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = Subtitle ~= nil and Subtitle ~= "",
        Parent = Holder,
    })

    local Header = { Type = "Header" }

    function Header:SetText(NewText)
        Title.Text = NewText
    end

    function Header:SetSubtitle(NewText)
        Sub.Text = NewText or ""
        Sub.Visible = NewText ~= nil and NewText ~= ""
    end

    function Header:SetVisible(Visible)
        Holder.Visible = Visible
    end

    return Header
end

-- A big search bar with an icon and a clear button. Not saved in configs.
function Funcs:AddSearchBox(Idx, Info)
    if typeof(Idx) == "table" then
        Info, Idx = Idx, nil
    end
    Info = Library:Validate(Info, Templates.SearchBox)

    local Search = {
        Value = "",
        Callback = Info.Callback,
        Changed = Info.Changed,
        Type = "SearchBox",
    }

    local Holder = New("Frame", {
        BackgroundColor3 = "SecondaryColor",
        TransparencyRole = "Element",
        Size = UDim2.new(1, 0, 0, 38),
        Parent = self.Container,
    })
    Corner(Holder, 10)
    local HolderStroke = Stroke(Holder)

    local IconData = Library:GetIcon(Info.Icon)
    local IconImage
    if IconData then
        IconImage = New("ImageLabel", {
            AnchorPoint = Vector2.new(0, 0.5),
            ImageColor3 = "FontColor",
            ImageTransparency = 0.5,
            Position = UDim2.new(0, 13, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            Parent = Holder,
        })
        ApplyIcon(IconImage, IconData)
    end

    local TextX = if IconData then 38 else 14
    local Box = New("TextBox", {
        BackgroundTransparency = 1,
        PlaceholderText = Info.Placeholder,
        Position = UDim2.fromOffset(TextX, 0),
        Size = UDim2.new(1, -TextX - 34, 1, 0),
        Text = "",
        TextSize = 14,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Holder,
    })

    local Clear = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -9, 0.5, 0),
        Size = UDim2.fromOffset(20, 20),
        Visible = false,
        Parent = Holder,
    })
    local ClearIcon = Library:GetIcon("x")
    if ClearIcon then
        local Glyph = New("ImageLabel", {
            ImageColor3 = "FontColor",
            ImageTransparency = 0.5,
            Position = UDim2.fromOffset(3, 3),
            Size = UDim2.fromOffset(14, 14),
            Parent = Clear,
        })
        ApplyIcon(Glyph, ClearIcon)
    else
        Clear.Text = "x"
        Clear.TextTransparency = 0.5
    end

    Search.TextBox = Box

    function Search:OnChanged(Func)
        Search.Changed = Func
    end

    function Search:SetValue(Text)
        Text = tostring(Text or "")
        if Box.Text ~= Text then
            Box.Text = Text
        end
        if Search.Value == Text then
            return
        end
        Search.Value = Text
        Clear.Visible = Text ~= ""
        Library:SafeCallback(Search.Callback, Text)
        Library:SafeCallback(Search.Changed, Text)
    end

    function Search:SetPlaceholder(Text)
        Box.PlaceholderText = Text
    end

    function Search:SetVisible(Visible)
        Holder.Visible = Visible
    end

    Box:GetPropertyChangedSignal("Text"):Connect(function()
        Search:SetValue(Box.Text)
    end)

    Box.Focused:Connect(function()
        SetThemed(HolderStroke, "Color", "AccentColor", Library.FastTweenInfo)
        if IconImage then
            Tween(IconImage, Library.FastTweenInfo, { ImageTransparency = 0.1 })
        end
    end)
    Box.FocusLost:Connect(function()
        SetThemed(HolderStroke, "Color", "OutlineColor", Library.FastTweenInfo)
        if IconImage then
            Tween(IconImage, Library.FastTweenInfo, { ImageTransparency = 0.5 })
        end
    end)

    Clear.MouseButton1Click:Connect(function()
        Search:SetValue("")
    end)

    Search.Value = tostring(Info.Default or "")
    Box.Text = Search.Value
    Clear.Visible = Search.Value ~= ""

    setmetatable(Search, { __index = Funcs })

    if Idx then
        Options[Idx] = Search
    end
    return Search
end

-- Rarity colors used by item cards (override per grid with Info.Rarities).
Library.Rarities = {
    Common = Color3.fromRGB(165, 170, 182),
    Uncommon = Color3.fromRGB(95, 205, 125),
    Rare = Color3.fromRGB(85, 140, 255),
    Epic = Color3.fromRGB(170, 95, 255),
    Legendary = Color3.fromRGB(235, 85, 85),
    Mythic = Color3.fromRGB(255, 170, 60),
    Ancient = Color3.fromRGB(150, 105, 255),
    Godly = Color3.fromRGB(225, 95, 210),
}

local ThumbnailTypes = {
    Asset = true, Avatar = true, AvatarHeadShot = true, BadgeIcon = true, BundleThumbnail = true,
    GameIcon = true, GamePass = true, GroupIcon = true, Outfit = true,
}

local function ItemImage(Item)
    if Item.AssetId then
        -- Catalog / game thumbnails: Thumbnail picks the type (Asset, BundleThumbnail, GamePass...).
        local Kind = if ThumbnailTypes[Item.Thumbnail] then Item.Thumbnail else "Asset"
        return "rbxthumb://type=" .. Kind .. "&id=" .. tostring(Item.AssetId) .. "&w=150&h=150"
    end
    if Item.Image then
        if tonumber(Item.Image) then
            return "rbxassetid://" .. tostring(Item.Image)
        end
        return tostring(Item.Image)
    end
    return ""
end

-- Copies an in-game object for a viewport: scripts are stripped so nothing runs inside the UI.
local function CloneForViewport(Source)
    local Ok, Copy = pcall(function()
        local Archivable = Source.Archivable
        Source.Archivable = true
        local Result = Source:Clone()
        Source.Archivable = Archivable
        return Result
    end)
    if not Ok or not Copy then
        return nil
    end
    for _, Descendant in Copy:GetDescendants() do
        if Descendant:IsA("LuaSourceContainer") then
            Descendant:Destroy()
        end
    end
    -- Tools, accessories and loose parts go in a model so they get one bounding box.
    if Copy:IsA("Model") then
        return Copy
    end
    local Holder = Instance.new("Model")
    Copy.Parent = Holder
    return Holder
end

-- A 3D picture of an in-game Model / Part / Tool / Accessory, framed to fit.
-- Returns the ViewportFrame and a function that turns the model (degrees).
local function ItemViewport(Item, Props)
    local Copy = CloneForViewport(Item.Model or Item.Viewport)
    if not Copy then
        return nil
    end

    local Viewport = New("ViewportFrame", Props)
    Viewport.Ambient = Item.Ambient or Color3.fromRGB(200, 200, 200)
    Viewport.LightColor = Color3.fromRGB(255, 255, 255)
    Viewport.LightDirection = Vector3.new(-1, -1, -1)

    local Camera = Instance.new("Camera")
    Camera.FieldOfView = Item.FieldOfView or 40
    Camera.Parent = Viewport
    Viewport.CurrentCamera = Camera
    Copy.Parent = Viewport

    local Center, Size = Copy:GetBoundingBox()
    local Radius = math.max(Size.Magnitude / 2, 0.1)
    local Distance = Radius / math.sin(math.rad(Camera.FieldOfView / 2)) * (Item.Zoom or 1)
    local Pitch = math.rad(-(Item.Pitch or 15))
    local BaseYaw = Item.Yaw or 35

    local function Turn(Yaw)
        local Rotation = CFrame.Angles(0, math.rad(BaseYaw + Yaw), 0) * CFrame.Angles(Pitch, 0, 0)
        Camera.CFrame = CFrame.new(Center.Position) * Rotation * CFrame.new(0, 0, Distance)
    end
    Turn(0)
    return Viewport, Turn
end

-- A grid of item cards: picture, name and rarity, tinted with the rarity color.
-- Items: { Name, Rarity?, Value?, Color?, and one picture source:
--   Model = an in-game Model / Part / Tool / Accessory (shown in a 3D viewport),
--   Image = asset id / url, or AssetId = a thumbnail (Thumbnail = "Asset", "BundleThumbnail", ...) }
function Funcs:AddItemGrid(Idx, Info)
    Info = Library:Validate(Info, Templates.ItemGrid)

    local Rarities = {}
    for Name, Color in Library.Rarities do
        Rarities[Name] = Color
    end
    for Name, Color in Info.Rarities or {} do
        Rarities[Name] = Color
    end

    local Grid = {
        Items = {},
        Value = if Info.Multi then {} else nil,
        Multi = Info.Multi,
        AllowNull = Info.AllowNull,
        Rarities = Rarities,
        Filter = "",
        RarityFilter = nil,
        FilterFunction = Info.Filter,
        Callback = Info.Callback,
        Changed = Info.Changed,
        Cards = {},
        Type = "ItemGrid",
    }

    local Holder = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = self.Container,
    })
    List(Holder, 0)

    local GridFrame = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = Holder,
    })
    local GridLayout = New("UIGridLayout", {
        CellPadding = UDim2.fromOffset(10, 10),
        CellSize = UDim2.fromOffset(Info.MinCellWidth, Info.CellHeight),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = GridFrame,
    })

    local EmptyLabel = New("TextLabel", {
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 60),
        Text = Info.EmptyText,
        TextSize = 13,
        TextTransparency = 0.55,
        Visible = false,
        Parent = Holder,
    })

    -- As many columns as fit, all the same width.
    local function Relayout()
        local Width = GridFrame.AbsoluteSize.X / math.max(Library.DPIScale, 0.01)
        if Width < 1 then
            return
        end
        local Columns = math.max(1, math.floor((Width + 10) / (Info.MinCellWidth + 10)))
        GridLayout.CellSize = UDim2.new(1 / Columns, -10 * (Columns - 1) / Columns, 0, Info.CellHeight)
    end
    GridFrame:GetPropertyChangedSignal("AbsoluteSize"):Connect(Relayout)

    local function ValueOf(Item)
        if Item.Value ~= nil then
            return Item.Value
        end
        return Item.Name
    end

    local function IsSelected(Value)
        if Grid.Multi then
            return Grid.Value[Value] == true
        end
        return Grid.Value == Value
    end

    local function Matches(Item)
        if Grid.RarityFilter and Item.Rarity ~= Grid.RarityFilter then
            return false
        end
        if Grid.Filter ~= "" and not tostring(Item.Name):lower():find(Grid.Filter, 1, true) then
            return false
        end
        if Grid.FilterFunction and not Grid.FilterFunction(Item) then
            return false
        end
        return true
    end

    function Grid:Display()
        local Visible = 0
        for _, Card in Grid.Cards do
            local Show = Matches(Card.Item)
            Card.Frame.Visible = Show
            if Show then
                Visible += 1
            end

            local On = IsSelected(Card.Value)
            SetThemed(Card.Stroke, "Color", On and "AccentColor" or "OutlineColor", Library.FastTweenInfo)
            Tween(Card.Stroke, Library.FastTweenInfo, { Thickness = On and 1.6 or 1 })
            Card.Frame.BackgroundTransparency = Library.Transparency.Element
        end
        Grid.VisibleCount = Visible
        EmptyLabel.Visible = Visible == 0
    end

    function Grid:RunChanged()
        Library:SafeCallback(Grid.Callback, Grid.Value)
        Library:SafeCallback(Grid.Changed, Grid.Value)
    end

    local function BuildCard(Item, Order)
        local Color = Item.Color or Rarities[Item.Rarity] or Rarities.Common
        local Value = ValueOf(Item)

        local Frame = New("TextButton", {
            BackgroundColor3 = "SecondaryColor",
            ClipsDescendants = true,
            LayoutOrder = Order,
            TransparencyRole = "Element",
            Parent = GridFrame,
        })
        Corner(Frame, 12)
        local CardStroke = Stroke(Frame)

        -- Rarity glow rising from the bottom of the card.
        local Tint = New("Frame", {
            BackgroundColor3 = Color,
            BackgroundTransparency = 0.35,
            Size = UDim2.fromScale(1, 1),
            Parent = Frame,
        })
        Corner(Tint, 12)
        New("UIGradient", {
            Rotation = 90,
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 1),
                NumberSequenceKeypoint.new(0.45, 0.96),
                NumberSequenceKeypoint.new(1, 0.72),
            }),
            Parent = Tint,
        })

        local PictureProps = {
            AnchorPoint = Vector2.new(0.5, 0),
            BackgroundTransparency = 1,
            Position = UDim2.new(0.5, 0, 0, 14),
            Size = UDim2.new(1, -28, 1, -72),
            ZIndex = 2,
            Parent = Frame,
        }
        local Picture, Turn
        if Item.Model or Item.Viewport then
            Picture, Turn = ItemViewport(Item, PictureProps)
        end
        if not Picture then
            PictureProps.Image = ItemImage(Item)
            PictureProps.ImageColor3 = Item.ImageColor or Color3.new(1, 1, 1)
            PictureProps.ScaleType = Enum.ScaleType.Fit
            if Item.ImageRectSize then
                PictureProps.ImageRectOffset = Item.ImageRectOffset or Vector2.zero
                PictureProps.ImageRectSize = Item.ImageRectSize
            end
            Picture = New("ImageLabel", PictureProps)
        end
        local PictureScale = New("UIScale", { Parent = Picture })

        -- 3D items turn slowly: always with Spin = true, otherwise while hovered.
        local SpinMode = if Item.Spin ~= nil then Item.Spin else Info.Spin
        local Spinning, SpinConnection, Yaw = false, nil, 0
        local function SetSpinning(Value)
            if not Turn or Value == Spinning then
                return
            end
            Spinning = Value
            if SpinConnection then
                SpinConnection:Disconnect()
                SpinConnection = nil
            end
            if Value then
                SpinConnection = RunService.RenderStepped:Connect(function(Delta)
                    Yaw = (Yaw + Delta * 40) % 360
                    Turn(Yaw)
                end)
            end
        end
        Frame.Destroying:Connect(function()
            SetSpinning(false)
        end)
        SetSpinning(SpinMode == true)

        New("TextLabel", {
            AnchorPoint = Vector2.new(0, 1),
            FontFace = SemiBold,
            Position = UDim2.new(0, 10, 1, -27),
            Size = UDim2.new(1, -20, 0, 18),
            Text = tostring(Item.Name or "Item"),
            TextSize = 14,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 2,
            Parent = Frame,
        })

        New("TextLabel", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.new(0, 10, 1, -11),
            Size = UDim2.new(1, -20, 0, 14),
            Text = tostring(Item.Rarity or ""),
            TextColor3 = Color,
            TextSize = 12,
            TextTruncate = Enum.TextTruncate.AtEnd,
            ZIndex = 2,
            Parent = Frame,
        })

        OnHover(Frame, function()
            Tween(PictureScale, Library.FastTweenInfo, { Scale = 1.07 })
            Tween(Tint, Library.FastTweenInfo, { BackgroundTransparency = 0 })
            if SpinMode == "Hover" then
                SetSpinning(true)
            end
        end, function()
            Tween(PictureScale, Library.FastTweenInfo, { Scale = 1 })
            Tween(Tint, Library.FastTweenInfo, { BackgroundTransparency = 0.35 })
            if SpinMode == "Hover" then
                SetSpinning(false)
            end
        end)

        Frame.MouseButton1Click:Connect(function()
            if not Library:CanInteract() then
                return
            end
            if Grid.Multi then
                Grid.Value[Value] = (not Grid.Value[Value]) or nil
            elseif Grid.Value == Value then
                if not Grid.AllowNull then
                    return
                end
                Grid.Value = nil
            else
                Grid.Value = Value
            end
            Grid:Display()
            Grid:RunChanged()
        end)

        table.insert(Grid.Cards, { Frame = Frame, Stroke = CardStroke, Item = Item, Value = Value })
    end

    function Grid:SetItems(Items)
        for _, Card in Grid.Cards do
            Card.Frame:Destroy()
        end
        table.clear(Grid.Cards)
        Grid.Items = Items or {}
        for Order, Item in Grid.Items do
            BuildCard(Item, Order)
        end
        Grid:Display()
    end

    function Grid:AddItems(Items)
        for _, Item in Items do
            table.insert(Grid.Items, Item)
            BuildCard(Item, #Grid.Items)
        end
        Grid:Display()
    end

    -- Case-insensitive name search ("" shows everything).
    function Grid:SetFilter(Text)
        Grid.Filter = tostring(Text or ""):lower()
        Grid:Display()
    end

    -- nil or "All" shows every rarity.
    function Grid:SetRarityFilter(Rarity)
        Grid.RarityFilter = if Rarity == nil or Rarity == "All" then nil else Rarity
        Grid:Display()
    end

    function Grid:GetVisibleCount()
        return Grid.VisibleCount or 0
    end

    function Grid:GetActiveValues()
        local Active = {}
        if Grid.Multi then
            for Value in Grid.Value do
                table.insert(Active, Value)
            end
        elseif Grid.Value ~= nil then
            table.insert(Active, Grid.Value)
        end
        return Active
    end

    function Grid:SetValue(Value)
        if Grid.Multi then
            local Set = {}
            for Key, Entry in (if typeof(Value) == "table" then Value else { Value }) do
                if typeof(Entry) == "boolean" then
                    if Entry then
                        Set[Key] = true
                    end
                elseif Entry ~= nil then
                    Set[Entry] = true
                end
            end
            Grid.Value = Set
        else
            Grid.Value = Value
        end
        Grid:Display()
        Grid:RunChanged()
    end

    function Grid:OnChanged(Func)
        Grid.Changed = Func
    end

    function Grid:SetVisible(Visible)
        Holder.Visible = Visible
    end

    if Info.Default ~= nil then
        if Grid.Multi then
            for _, Entry in (if typeof(Info.Default) == "table" then Info.Default else { Info.Default }) do
                Grid.Value[Entry] = true
            end
        else
            Grid.Value = Info.Default
        end
    end

    Grid:SetItems(Info.Items)
    Relayout()
    table.insert(Library.Updaters, function()
        Grid:Display()
    end)

    setmetatable(Grid, { __index = Funcs })
    RegisterElement(Idx, Grid)
    return Grid
end

--// Shared element API \\--
-- Every element (and groupbox) falls back to these through its metatable, so they all get
-- the same basics on top of their own methods.

-- Drops elements whose frames live under Root from Options / Toggles (used by Destroy).
local function ForgetElementsUnder(Root)
    for _, Registry in { Options, Toggles } do
        for Idx, Element in Registry do
            local Holder = typeof(Element) == "table" and rawget(Element, "Holder")
            if Holder and (Holder == Root or Holder:IsDescendantOf(Root)) then
                Registry[Idx] = nil
            end
        end
    end
end

function Funcs:SetVisible(Visible)
    self.Visible = Visible ~= false
    if self.Holder then
        self.Holder.Visible = self.Visible
    end
end

function Funcs:IsVisible()
    if self.Holder then
        return self.Holder.Visible
    end
    return self.Visible ~= false
end

function Funcs:GetValue()
    return self.Value
end

-- Text shown on hover; DisabledText shows instead while it's disabled or locked.
function Funcs:SetTooltip(Text, DisabledText)
    if not self.TooltipTable then
        if not self.Holder then
            return
        end
        self.TooltipTable = Library:AddTooltip(nil, nil, self.Holder)
        self.TooltipTable.Disabled = self.Disabled == true
    end
    self.TooltipTable.Text = Text
    if DisabledText ~= nil then
        self.TooltipTable.DisabledText = DisabledText
    end
end

-- Locks an element that can be disabled (toggles, buttons, sliders, dropdowns, inputs), with
-- an optional reason shown on hover.
function Funcs:SetLocked(Locked, Reason)
    self.Locked = Locked ~= false
    if self.SetDisabled then
        self:SetDisabled(self.Locked)
    end
    if Reason then
        self:SetTooltip(self.TooltipTable and self.TooltipTable.Text or nil, "Locked: " .. tostring(Reason))
    end
    if self.TooltipTable then
        self.TooltipTable.Disabled = self.Locked or self.Disabled == true
    end
end

function Funcs:IsLocked()
    return self.Locked == true
end

function Funcs:Destroy()
    if self.Popup and self.Popup.Close then
        self.Popup:Close()
    end
    for _, Registry in { Options, Toggles } do
        for Idx, Element in Registry do
            if Element == self then
                Registry[Idx] = nil
            end
        end
    end
    if self.Holder then
        ForgetElementsUnder(self.Holder)
        self.Holder:Destroy()
    end
    self.Destroyed = true
end

-- Remember each element's root frame (the new child of the container it was added to), so
-- the shared methods above know what to show, hide and destroy.
for Name, Add in table.clone(Funcs) do
    if Name:sub(1, 3) == "Add" and typeof(Add) == "function" then
        Funcs[Name] = function(self, ...)
            local Container = rawget(self, "Container")
            local Before
            if typeof(Container) == "Instance" then
                Before = {}
                for _, Child in Container:GetChildren() do
                    Before[Child] = true
                end
            end

            local Element = Add(self, ...)

            if Before and typeof(Element) == "table" and rawget(Element, "Holder") == nil then
                for _, Child in Container:GetChildren() do
                    if not Before[Child] and Child:IsA("GuiObject") then
                        Element.Holder = Child
                        break
                    end
                end
            end
            return Element
        end
    end
end

--// Groupboxes \\--
local function CreateGroupbox(Parent, Info, LayoutOrder, Tab, IsBig)
    local Box = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundColor3 = "MainColor",
        TransparencyRole = "Groupbox",
        LayoutOrder = LayoutOrder or 0,
        Size = UDim2.fromScale(1, 0),
        Parent = Parent,
    })
    Corner(Box, Library.CornerRadius)
    Stroke(Box)
    GlassGradient(Box)
    GlassShine(Box)

    -- The content stacks in Body; the lock cover sits over it, outside the list layout.
    local Body = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = Box,
    })
    List(Body, 0)

    local Header = New("TextButton", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 36),
        Parent = Body,
    })
    Padding(Header, 9, 9, 12, 12)

    local HeaderIcon = New("ImageLabel", {
        Size = UDim2.fromOffset(18, 18),
        Visible = false,
        Parent = Header,
    })

    local Texts = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = Header,
    })
    List(Texts, 2)

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        FontFace = SemiBold,
        Size = UDim2.new(1, 0, 0, 18),
        Text = Info.Name or "Groupbox",
        TextSize = 15,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Texts,
    })

    local DescriptionLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.Y,
        LayoutOrder = 1,
        Size = UDim2.fromScale(1, 0),
        Text = Info.Description or "",
        TextSize = 13,
        TextTransparency = 0.5,
        TextWrapped = true,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = Info.Description ~= nil and Info.Description ~= "",
        Parent = Texts,
    })

    -- Collapsible groupboxes get a chevron; clicking the header folds them.
    local Chevron = New("ImageLabel", {
        AnchorPoint = Vector2.new(1, 0),
        ImageColor3 = "FontColor",
        ImageTransparency = 0.5,
        Position = UDim2.new(1, 0, 0, 1),
        Size = UDim2.fromOffset(16, 16),
        Visible = false,
        Parent = Header,
    })
    local ChevronIcon = Library:GetIcon("chevron-down")
    if ChevronIcon then
        ApplyIcon(Chevron, ChevronIcon)
    end

    local HeaderLine = MakeLine({ LayoutOrder = 1, Size = UDim2.new(1, 0, 0, 1), Parent = Body })

    local BoxContainer = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        LayoutOrder = 2,
        Size = UDim2.fromScale(1, 0),
        Parent = Body,
    })
    List(BoxContainer, 9)
    Padding(BoxContainer, 10, 12, 12, 12)

    -- Lock cover: blocks every click on the groupbox and says why.
    local LockCover = New("TextButton", {
        BackgroundColor3 = "DarkColor",
        BackgroundTransparency = 0.45,
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 20,
        Parent = Box,
    })
    Corner(LockCover, Library.CornerRadius)
    local LockStack = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0.5, 0.5),
        ZIndex = 21,
        Parent = LockCover,
    })
    local LockList = List(LockStack, 6)
    LockList.HorizontalAlignment = Enum.HorizontalAlignment.Center
    local LockIconData = Library:GetIcon("lock")
    if LockIconData then
        local LockImage = New("ImageLabel", {
            ImageColor3 = "FontColor",
            Size = UDim2.fromOffset(20, 20),
            ZIndex = 21,
            Parent = LockStack,
        })
        ApplyIcon(LockImage, LockIconData)
    end
    local LockLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.XY,
        LayoutOrder = 1,
        Text = "Locked",
        TextSize = 13,
        TextTransparency = 0.15,
        ZIndex = 21,
        Parent = LockStack,
    })

    local Groupbox = {
        Name = Info.Name,
        Description = Info.Description,
        Holder = Box,
        Container = BoxContainer,
        Tab = Tab,
        IsBig = IsBig == true,
        Collapsed = false,
        Collapsible = Info.Collapsible == true,
        Icon = Info.IconName or Info.Icon,
        Locked = false,
        Type = "Groupbox",
    }

    function Groupbox:SetIcon(Icon)
        Groupbox.Icon = Icon
        local Data = Library:GetIcon(Icon)
        HeaderIcon.Visible = Data ~= nil
        if Data then
            SetThemed(HeaderIcon, "ImageColor3", Data.Custom and "WhiteColor" or "AccentColor", false)
            ApplyIcon(HeaderIcon, Data)
        end
        local Right = if Groupbox.Collapsible then 22 else 0
        Texts.Position = UDim2.fromOffset(Data and 26 or 0, 0)
        Texts.Size = UDim2.new(1, (Data and -26 or 0) - Right, 0, 0)
    end

    function Groupbox:SetName(Name)
        Groupbox.Name = Name
        TitleLabel.Text = tostring(Name or "")
    end
    Groupbox.SetTitle = Groupbox.SetName
    Groupbox.SetText = Groupbox.SetName

    function Groupbox:SetDescription(Text)
        Groupbox.Description = Text
        DescriptionLabel.Text = tostring(Text or "")
        DescriptionLabel.Visible = Text ~= nil and Text ~= ""
    end

    function Groupbox:SetVisible(Visible)
        Groupbox.Visible = Visible ~= false
        Box.Visible = Groupbox.Visible
    end

    function Groupbox:SetCollapsed(Collapsed)
        Groupbox.Collapsed = Collapsed == true
        BoxContainer.Visible = not Groupbox.Collapsed
        HeaderLine.Visible = not Groupbox.Collapsed
        Tween(Chevron, Library.TweenInfo, { Rotation = Groupbox.Collapsed and -90 or 0 })
    end

    function Groupbox:SetCollapsible(Collapsible)
        Groupbox.Collapsible = Collapsible == true
        Chevron.Visible = Groupbox.Collapsible and ChevronIcon ~= nil
        if not Groupbox.Collapsible and Groupbox.Collapsed then
            Groupbox:SetCollapsed(false)
        end
        Groupbox:SetIcon(Groupbox.Icon)
    end

    -- Locked groupboxes show a cover with an optional reason and ignore clicks.
    function Groupbox:SetLocked(Locked, Reason)
        Groupbox.Locked = Locked ~= false
        LockLabel.Text = if Reason then "Locked: " .. tostring(Reason) else "Locked"
        LockCover.Visible = Groupbox.Locked
        if Groupbox.Locked then
            CloseOpenedPopup()
        end
    end

    function Groupbox:Destroy()
        if Tab then
            local Index = table.find(Tab.Groupboxes, Groupbox)
            if Index then
                table.remove(Tab.Groupboxes, Index)
            end
        end
        ForgetElementsUnder(Box)
        Box:Destroy()
        Groupbox.Destroyed = true
    end

    Header.MouseButton1Click:Connect(function()
        if Groupbox.Collapsible and Library:CanInteract() then
            Groupbox:SetCollapsed(not Groupbox.Collapsed)
        end
    end)

    Groupbox:SetCollapsible(Groupbox.Collapsible)
    if Info.Collapsed then
        Groupbox:SetCollapsed(true)
    end
    if Info.Locked then
        Groupbox:SetLocked(true, Info.LockedReason)
    end

    setmetatable(Groupbox, { __index = Funcs })
    return Groupbox
end

--// Config system \\--
local function HasFileSystem()
    return typeof(writefile) == "function"
        and typeof(readfile) == "function"
        and typeof(isfile) == "function"
        and typeof(isfolder) == "function"
        and typeof(makefolder) == "function"
        and typeof(listfiles) == "function"
end
Library.HasFileSystem = HasFileSystem

local function SanitizeName(Name)
    Name = tostring(Name or "")
    Name = Name:gsub("[^%w%s%-_%.]", ""):gsub("^%s+", ""):gsub("%s+$", "")
    return Name
end

local function EnsureFolders()
    local Path = ""
    for _, Part in string.split(Library.ConfigFolder, "/") do
        Path = Path == "" and Part or (Path .. "/" .. Part)
        if not isfolder(Path) then
            makefolder(Path)
        end
    end
    local Configs = Library.ConfigFolder .. "/configs"
    if not isfolder(Configs) then
        makefolder(Configs)
    end
end

local function ConfigPath(Name)
    return Library.ConfigFolder .. "/configs/" .. Name .. ".json"
end

local function AutoloadPath()
    return Library.ConfigFolder .. "/autoload.txt"
end

function Library:SetIgnoreIndexes(Indexes)
    for _, Idx in Indexes do
        Library.IgnoreIndexes[Idx] = true
    end
end

function Library:SetConfigFolder(Folder)
    Library.ConfigFolder = tostring(Folder)
end

function Library:GetConfigData()
    local Objects = {}

    for Idx, Toggle in Toggles do
        if not Library.IgnoreIndexes[Idx] then
            table.insert(Objects, { type = "Toggle", idx = Idx, value = Toggle.Value })
        end
    end

    for Idx, Option in Options do
        if Library.IgnoreIndexes[Idx] then
            continue
        end

        if Option.Type == "Slider" then
            table.insert(Objects, { type = "Slider", idx = Idx, value = Option.Value })
        elseif Option.Type == "Dropdown" then
            local Value = Option.Value
            if Option.Multi then
                Value = Option:GetActiveValues()
            end
            table.insert(Objects, { type = "Dropdown", idx = Idx, value = Value, multi = Option.Multi })
        elseif Option.Type == "ColorPicker" then
            table.insert(Objects, {
                type = "ColorPicker",
                idx = Idx,
                value = Option.Value:ToHex(),
                transparency = Option.Transparency,
            })
        elseif Option.Type == "KeyPicker" then
            table.insert(Objects, { type = "KeyPicker", idx = Idx, key = Option.Value, mode = Option.Mode })
        elseif Option.Type == "Input" then
            table.insert(Objects, { type = "Input", idx = Idx, text = Option.Value })
        elseif Option.Type == "ThemePicker" then
            table.insert(Objects, { type = "ThemePicker", idx = Idx, value = Option.Value })
        elseif Option.Type == "ItemGrid" then
            local Value = Option.Value
            if Option.Multi then
                Value = Option:GetActiveValues()
            end
            table.insert(Objects, { type = Option.Type, idx = Idx, value = Value, multi = Option.Multi })
        end
    end

    return { version = 1, objects = Objects }
end

function Library:ApplyConfigEntry(Entry)
    if typeof(Entry) ~= "table" or Entry.idx == nil then
        return false
    end

    local Object = if Entry.type == "Toggle" then Toggles[Entry.idx] else Options[Entry.idx]
    if not Object or Object.Type ~= Entry.type then
        return false
    end

    local Success, Error = pcall(function()
        if Entry.type == "Toggle" then
            Object:SetValue(Entry.value == true)
        elseif Entry.type == "Slider" then
            Object:SetValue(tonumber(Entry.value))
        elseif Entry.type == "Dropdown" then
            Object:SetValue(Entry.value)
        elseif Entry.type == "ColorPicker" then
            Object:SetValueRGB(Color3.fromHex(Entry.value), tonumber(Entry.transparency))
        elseif Entry.type == "KeyPicker" then
            Object:SetValue({ Entry.key, Entry.mode })
        elseif Entry.type == "Input" then
            Object:SetValue(Entry.text)
        elseif Entry.type == "ThemePicker" then
            Object:SetValue(Entry.value)
        elseif Entry.type == "ItemGrid" then
            Object:SetValue(Entry.value)
        end
    end)

    if not Success then
        warn("[Ui3] Failed to load '" .. tostring(Entry.idx) .. "': " .. tostring(Error))
    end
    return Success
end

function Library:SaveConfig(Name)
    if not HasFileSystem() then
        return false, "your executor doesn't support saving files"
    end
    Name = SanitizeName(Name)
    if Name == "" then
        return false, "invalid config name"
    end

    local Success, Encoded = pcall(function()
        return HttpService:JSONEncode(Library:GetConfigData())
    end)
    if not Success then
        return false, "failed to encode config"
    end

    local Wrote, Error = pcall(function()
        EnsureFolders()
        writefile(ConfigPath(Name), Encoded)
    end)
    if not Wrote then
        return false, tostring(Error)
    end
    return true
end

-- KeepPending: values for elements that don't exist yet are applied the moment they're created.
function Library:LoadConfig(Name, KeepPending)
    if not HasFileSystem() then
        return false, "your executor doesn't support files"
    end
    Name = SanitizeName(Name)
    local Path = ConfigPath(Name)
    if Name == "" or not isfile(Path) then
        return false, "config does not exist"
    end

    local Success, Decoded = pcall(function()
        return HttpService:JSONDecode(readfile(Path))
    end)
    if not Success or typeof(Decoded) ~= "table" or typeof(Decoded.objects) ~= "table" then
        return false, "config is corrupted"
    end

    for _, Entry in Decoded.objects do
        if typeof(Entry) ~= "table" or Entry.idx == nil then
            continue
        end
        local Exists = if Entry.type == "Toggle" then Toggles[Entry.idx] else Options[Entry.idx]
        if Exists then
            Library:ApplyConfigEntry(Entry)
        elseif KeepPending then
            Library.PendingConfig[Entry.idx] = Entry
        end
    end

    return true
end

function Library:DeleteConfig(Name)
    if not HasFileSystem() or typeof(delfile) ~= "function" then
        return false, "your executor doesn't support deleting files"
    end
    Name = SanitizeName(Name)
    local Path = ConfigPath(Name)
    if Name == "" or not isfile(Path) then
        return false, "config does not exist"
    end

    local Success, Error = pcall(delfile, Path)
    if not Success then
        return false, tostring(Error)
    end
    if Library:GetAutoloadConfig() == Name then
        Library:ClearAutoloadConfig()
    end
    return true
end

function Library:GetConfigs()
    if not HasFileSystem() then
        return {}
    end
    local Names = {}
    pcall(function()
        EnsureFolders()
        for _, File in listfiles(Library.ConfigFolder .. "/configs") do
            local Name = tostring(File):match("([^/\\]+)%.json$")
            if Name then
                table.insert(Names, Name)
            end
        end
    end)
    table.sort(Names, function(A, B)
        return A:lower() < B:lower()
    end)
    return Names
end

function Library:SetAutoloadConfig(Name)
    if not HasFileSystem() then
        return false, "your executor doesn't support files"
    end
    Name = SanitizeName(Name)
    if Name == "" or not isfile(ConfigPath(Name)) then
        return false, "config does not exist"
    end
    local Success, Error = pcall(function()
        EnsureFolders()
        writefile(AutoloadPath(), Name)
    end)
    if not Success then
        return false, tostring(Error)
    end
    return true
end

function Library:GetAutoloadConfig()
    if not HasFileSystem() then
        return nil
    end
    local Success, Name = pcall(function()
        if isfile(AutoloadPath()) then
            return SanitizeName(readfile(AutoloadPath()))
        end
        return nil
    end)
    if Success and Name and Name ~= "" then
        return Name
    end
    return nil
end

function Library:ClearAutoloadConfig()
    if not HasFileSystem() then
        return false
    end
    pcall(function()
        if typeof(delfile) == "function" and isfile(AutoloadPath()) then
            delfile(AutoloadPath())
        else
            writefile(AutoloadPath(), "")
        end
    end)
    return true
end

function Library:LoadAutoloadConfig()
    local Name = Library:GetAutoloadConfig()
    if not Name then
        return false, "no autoload config"
    end
    local Success, Error = Library:LoadConfig(Name, true)
    if Success then
        Library.LoadedAutoload = Name
    end
    return Success, Error
end

--// Window \\--
function Library:Toggle(Value)
    local Window = Library.Window
    if not Window or Library.Unloaded then
        return
    end

    if Value == nil then
        Value = not Library.Toggled
    end
    Library.Toggled = Value

    if Value then
        Window.Root.Visible = true
        Window.Scale.Scale = Library.DPIScale * 0.96
        Tween(Window.Scale, Library.TweenInfo, { Scale = Library.DPIScale })
    else
        CloseOpenedPopup()
        HideTooltip()
        local T = Tween(
            Window.Scale,
            TweenInfo.new(0.18, Enum.EasingStyle.Quart, Enum.EasingDirection.In),
            { Scale = Library.DPIScale * 0.96 }
        )
        T.Completed:Connect(function()
            if not Library.Toggled then
                Window.Root.Visible = false
            end
        end)
    end
end

function Library:Unload()
    if Library.Unloaded then
        return
    end
    CloseOpenedPopup()
    Library.Unloaded = true
    Library.Toggled = false

    for _, Signal in Library.Signals do
        pcall(function()
            Signal:Disconnect()
        end)
    end

    for _, Callback in Library.UnloadCallbacks do
        Library:SafeCallback(Callback)
    end

    table.clear(Toggles)
    table.clear(Options)
    table.clear(Library.Registry)
    table.clear(Library.Updaters)
    table.clear(Library.ScrollFrames)
    table.clear(Library.TransparencyRegistry)
    table.clear(Library.PendingConfig)
    table.clear(Library.Nebulas)
    table.clear(Library.ThemeHooks)
    ScreenGui:Destroy()
end

--// Glass blur \\--
-- Roblox can't blur behind UI, so this uses the depth of field trick: a nearly invisible glass
-- pane sits right in front of the camera, sized to the window's rectangle on screen, and a
-- DepthOfFieldEffect blurs the game seen through it. Only the area behind the window is
-- blurred; the rest of the screen stays sharp. It runs only while the menu is open on a glass
-- theme (like Liquid). Glass renders at graphics quality 8 and up, so lower settings show no blur.
Library.BlurEnabled = false
do
    local Lighting = cloneref(game:GetService("Lighting"))
    local Effect, Pane, Mesh, RenderConnection
    local Paused = {} -- the game's own depth of field effects, turned off while the blur runs
    local Active = false

    local function PointToWorld(Camera, Point)
        local Ray = Camera:ScreenPointToRay(Point.X, Point.Y)
        return Ray.Origin + Ray.Direction * 0.001
    end

    local function Render()
        local Camera = workspace.CurrentCamera
        local Window = Library.Window
        if not Camera or not Pane or not Window then
            return
        end
        if Pane.Parent ~= workspace then
            Pane.Parent = workspace
        end

        -- Pull the edges in a little: the blur bleeds outwards and the window has round corners.
        local Main = Window.Main
        local Glass = Library.CurrentTheme.Glass
        if Effect then
            Effect.NearIntensity = (Glass and Glass.BlurIntensity) or 1
        end
        local Inset = (8 + Camera.ViewportSize.Y / 2560 * 48) * ((Glass and Glass.BlurInset) or 1)
        local Size = Main.AbsoluteSize - Vector2.new(Inset, Inset)
        if Size.X <= 0 or Size.Y <= 0 then
            Mesh.Scale = Vector3.new(0, 0, 0)
            return
        end
        local TopLeft = Main.AbsolutePosition + Vector2.new(Inset / 2, Inset / 2)
        local A = PointToWorld(Camera, TopLeft)
        local B = PointToWorld(Camera, TopLeft + Vector2.new(Size.X, 0))
        local C = PointToWorld(Camera, TopLeft + Size)

        local View = Camera.CFrame
        Pane.CFrame = CFrame.fromMatrix((A + C) / 2, View.XVector, View.YVector, View.ZVector)
        Mesh.Scale = Vector3.new((B - A).Magnitude, (B - C).Magnitude, 0)
    end

    local function PauseGameEffects()
        local Camera = workspace.CurrentCamera
        for _, Holder in { Lighting, Camera } do
            if Holder then
                for _, Child in Holder:GetChildren() do
                    if Child:IsA("DepthOfFieldEffect") and Child ~= Effect and Child.Enabled then
                        Paused[Child] = true
                        Child.Enabled = false
                    end
                end
            end
        end
    end

    local function Start()
        Effect = Instance.new("DepthOfFieldEffect")
        Effect.FarIntensity = 0
        Effect.InFocusRadius = 0.1
        Effect.NearIntensity = 1
        PauseGameEffects()
        Effect.Parent = Lighting

        Pane = Instance.new("Part")
        Pane.Name = "Ui3Glass"
        Pane.Anchored = true
        Pane.CanCollide = false
        Pane.CanQuery = false
        Pane.CanTouch = false
        Pane.CastShadow = false
        Pane.Color = Color3.new(0, 0, 0)
        Pane.Material = Enum.Material.Glass
        Pane.Size = Vector3.new(1, 1, 0)
        Pane.Transparency = 0.98
        Mesh = Instance.new("SpecialMesh")
        Mesh.MeshType = Enum.MeshType.Brick
        Mesh.Offset = Vector3.new(0, 0, -0.000001)
        Mesh.Parent = Pane
        Pane.Locked = true
        -- In workspace, not the camera: that's where the trick is known to work.
        Pane.Parent = workspace

        Render()
        RenderConnection = RunService.RenderStepped:Connect(Render)
    end

    local function Stop()
        if RenderConnection then
            RenderConnection:Disconnect()
            RenderConnection = nil
        end
        if Pane then
            Pane:Destroy()
            Pane, Mesh = nil, nil
        end
        if Effect then
            Effect:Destroy()
            Effect = nil
        end
        for Child in Paused do
            pcall(function()
                Child.Enabled = true
            end)
        end
        table.clear(Paused)
    end

    -- Runs when wanted, on a glass theme, while the menu is open (and not unloaded).
    local function Sync()
        local Glass = Library.CurrentTheme.Glass
        local Should = (Library.BlurEnabled or (Glass ~= nil and Glass.AutoBlur == true))
            and not Library.Unloaded
            and Library.Toggled
            and Library.Window ~= nil
            and Library.CurrentTheme.Glass ~= nil
        if Should == Active then
            return
        end
        Active = Should
        if Should and not Library:CanBlur() and not Library.BlurHintShown then
            Library.BlurHintShown = true
            local Level = Library:GetGraphicsQuality()
            Library:Notify({
                Title = "Blur needs better graphics",
                Description = "Glass blur shows at graphics quality 8+"
                    .. (if Level and Level > 0 then " (yours is " .. Level .. ")" else " (yours is Automatic)")
                    .. ". Roblox menu > Settings > Graphics: Manual, 8 or higher.",
                Icon = "monitor",
                Time = 7,
            })
        end
        if Should then
            local Ok, Err = pcall(Start)
            if not Ok then
                warn("[Ui3] Glass blur failed: " .. tostring(Err))
                Stop()
            end
        else
            Stop()
        end
    end
    Library.SyncBlur = Sync

    -- Changing graphics quality can turn the blur on or off, so redo the glass for it.
    if UserGameSettings then
        pcall(function()
            Library:GiveSignal(UserGameSettings:GetPropertyChangedSignal("SavedQualityLevel"):Connect(function()
                local Theme = Library.CurrentTheme
                if Theme.Glass and (Theme.Glass.NoBlur or Theme.Glass.Blurred) then
                    Library:SetTheme(Theme.Name)
                end
            end))
        end)
    end

    Library:GiveSignal(RunService.Heartbeat:Connect(Sync))
    Library:OnUnload(function()
        Active = false
        Stop()
    end)
end

function Library:SetBlur(Value)
    local Changed = Library.BlurEnabled ~= (Value == true)
    Library.BlurEnabled = Value == true
    Library.SyncBlur()
    -- Themes with Blurred values change their glass with the blur.
    local Theme = Library.CurrentTheme
    if Changed and Theme.Glass and Theme.Glass.Blurred then
        Library:SetTheme(Theme.Name)
    end
end

local function Even(Number)
    Number = math.floor(Number + 0.5)
    return Number - Number % 2
end

function Library:CreateWindow(WindowInfo)
    WindowInfo = Library:Validate(WindowInfo, Templates.Window)

    Library.CornerRadius = WindowInfo.CornerRadius
    Library.ToggleKeybind = WindowInfo.ToggleKeybind
    if WindowInfo.Font then
        Library:SetFont(WindowInfo.Font)
    end

    -- Each script gets its own config folder (override with ConfigFolder).
    Library.ConfigFolder = WindowInfo.ConfigFolder
        or ("Ui3/" .. (SanitizeName(WindowInfo.Title) ~= "" and SanitizeName(WindowInfo.Title) or "Default"))

    -- Read the autoload config now: every element created from here on picks up its saved value.
    if WindowInfo.AutoLoad ~= false then
        Library:LoadAutoloadConfig()
    end

    -- "100%" means this design size; Auto scale (the default) fits it to the screen.
    Library.DesignSize = Vector2.new(WindowInfo.Size.X.Offset, WindowInfo.Size.Y.Offset)
    Library:SetDPIScale(WindowInfo.DPIScale or "Auto")
    if WindowInfo.Theme then
        Library:SetTheme(WindowInfo.Theme, true)
    end

    local SidebarWidth = WindowInfo.SidebarWidth
    local Screen = GetScreenSize()

    -- Sizes are in unscaled units; on screen they're multiplied by the DPI scale.
    -- Even sizes + a centre anchor at whole pixels keeps every edge (and all text) on the pixel grid.
    local Width = Even(math.min(WindowInfo.Size.X.Offset, (Screen.X - 32) / Library.DPIScale))
    local Height = Even(math.min(WindowInfo.Size.Y.Offset, (Screen.Y - 32) / Library.DPIScale))

    local Window = {
        Tabs = {},
        Sections = {},
    }

    local StartPosition
    if WindowInfo.Position and not WindowInfo.Center then
        local Pos = WindowInfo.Position
        StartPosition = UDim2.new(Pos.X.Scale, Pos.X.Offset + Width / 2, Pos.Y.Scale, Pos.Y.Offset + Height / 2)
    else
        StartPosition = UDim2.fromOffset(math.floor(Screen.X / 2), math.floor(Screen.Y / 2))
    end

    --// Layouts \\--
    -- Every layout positions the same pieces differently; ApplyLayout (at the end) does the work.
    local Layouts = {
        -- Big rounded window, title + subtitle, profile card, content on a floating panel.
        Modern = {
            TopHeight = 64, Sidebar = SidebarWidth, TabMode = "List", TabHeight = 40,
            Footer = false, Lines = false, TabInfo = false, Title = "Left", Subtitle = true,
            Profile = WindowInfo.ShowProfile, Panel = true, Corner = math.max(WindowInfo.CornerRadius, 16), PagePadding = 14,
        },
        -- The original Obsidian look: top bar, sidebar, divider lines, footer.
        Classic = {
            TopHeight = 48, Sidebar = SidebarWidth, TabMode = "List", TabHeight = 36,
            Footer = true, Lines = true, TabInfo = true, Title = "Center", Subtitle = false,
            Profile = false, Panel = false, Corner = WindowInfo.CornerRadius, PagePadding = 10,
        },
        -- Icon-only sidebar for the most content space (tab names show as tooltips).
        Compact = {
            TopHeight = 48, Sidebar = 60, TabMode = "Icons", TabHeight = 40,
            Footer = true, Lines = true, TabInfo = true, Title = "Icon", Subtitle = false,
            Profile = false, Panel = false, Corner = WindowInfo.CornerRadius, PagePadding = 10,
        },
    }
    Library.LayoutNames = { "Modern", "Classic", "Compact" }

    local LayoutName = if Layouts[WindowInfo.Layout] then WindowInfo.Layout else "Modern"
    local Layout = Layouts[LayoutName]
    Window.Layout = LayoutName
    local ApplyLayout -- defined once every piece exists
    local ApplyBodyVisibility

    -- Content edges for the current layout: top, bottom and left.
    local function Geometry()
        local TopEdge = Layout.TopHeight + (if Layout.Lines then 1 else 0)
        local BottomEdge = if Layout.Footer then 21 else 0
        local LeftEdge = Layout.Sidebar + (if Layout.Lines then 1 else 0)
        return TopEdge, BottomEdge, LeftEdge
    end

    --// Root holds the shadow + main frame so both move together \\--
    local Root = New("Frame", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        Position = StartPosition,
        Size = UDim2.fromOffset(Width, Height),
        Visible = false,
        Parent = ScreenGui,
    })
    local Scale = NewScale(Root)

    local WindowShadow = New("ImageLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Image = Assets.Shadow,
        ImageColor3 = "ShadowColor",
        ImageTransparency = 0.25,
        Position = UDim2.fromScale(0.5, 0.5),
        ScaleType = Enum.ScaleType.Slice,
        Size = UDim2.new(1, 60, 1, 60),
        SliceCenter = Rect.new(23, 23, 277, 277),
        ZIndex = 0,
        Parent = Root,
    })

    local Main = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        ClipsDescendants = true,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 1,
        Parent = Root,
    })
    local MainCorner = Corner(Main, WindowInfo.CornerRadius)
    Stroke(Main)

    -- Nebula backdrop: a faint, slowly drifting copy of the theme's nebula behind everything.
    -- Its CanvasGroup clips the clouds to the rounded corners.
    local WindowNebula = CreateNebulaSkin(Main, {
        Background = false,
        Backdrop = true,
        Corner = WindowInfo.CornerRadius,
        FollowTheme = true,
        LayerScale = 1.5,
        Stars = WindowStars,
        VisibleTransparency = 0.6,
        ZIndex = 0,
        IsActive = function()
            return Library.Toggled
        end,
    })
    local NebulaLayer = WindowNebula.Canvas
    GlassGradient(Main)
    GlassShine(Main, 18)

    -- Glass = { Highlight = true }: a soft light in the top left, like a window catching a
    -- lamp. Same separable Gaussian as the nebula clouds, so it has no edges.
    local Highlight = New("CanvasGroup", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        BackgroundTransparency = 1,
        GroupTransparency = 0.88,
        Position = UDim2.fromScale(0.22, 0.04),
        Size = UDim2.fromScale(0.85, 0.6),
        Visible = false,
        ZIndex = 0,
        Parent = Main,
    })
    New("UIGradient", { Transparency = CloudFade, Parent = Highlight })
    local HighlightFill = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromScale(1, 1),
        Parent = Highlight,
    })
    New("UIGradient", { Rotation = 90, Transparency = CloudFade, Parent = HighlightFill })

    -- Glass themes: a soft band of light glides across the window now and then.
    local Glare = New("Frame", {
        BackgroundColor3 = Color3.new(1, 1, 1),
        Size = UDim2.fromScale(1, 1),
        Visible = false,
        ZIndex = 0,
        Parent = Main,
    })
    local GlareCorner = Corner(Glare, WindowInfo.CornerRadius)
    local GlareGradient = New("UIGradient", {
        Offset = Vector2.new(-1, 0),
        Rotation = 25,
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.36, 1),
            NumberSequenceKeypoint.new(0.47, 0.88),
            NumberSequenceKeypoint.new(0.5, 0.84),
            NumberSequenceKeypoint.new(0.53, 0.88),
            NumberSequenceKeypoint.new(0.64, 1),
            NumberSequenceKeypoint.new(1, 1),
        }),
        Parent = Glare,
    })
    local GlareSweep = 2.4 -- seconds one sweep takes
    Library:GiveSignal(RunService.Heartbeat:Connect(function()
        if not Glare.Visible or not Library.Toggled then
            return
        end
        local Glass = Library.CurrentTheme.Glass
        local Progress = (os.clock() % math.max((Glass and Glass.Glare) or 7, GlareSweep)) / GlareSweep
        if Library.ThemeAnimation.Enabled == false or Progress > 1 then
            Progress = 0
        end
        Progress = Progress * Progress * (3 - 2 * Progress)
        GlareGradient.Offset = Vector2.new(-1 + 2 * Progress, 0)
    end))

    -- Border light: a second, see-through outline on top of the window border. A rotating
    -- gradient makes one stretch of it bright, so a light travels around the frame.
    local BorderLight = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 1),
        ZIndex = 2,
        Parent = Root,
    })
    local BorderCorner = Corner(BorderLight, WindowInfo.CornerRadius)
    local BorderStroke = New("UIStroke", {
        ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
        Color = "AccentColor",
        Thickness = 1.2,
        Parent = BorderLight,
    })
    local BorderGradient = New("UIGradient", {
        Transparency = NumberSequence.new({
            NumberSequenceKeypoint.new(0, 1),
            NumberSequenceKeypoint.new(0.72, 1),
            NumberSequenceKeypoint.new(0.94, 0.05),
            NumberSequenceKeypoint.new(1, 0.25),
        }),
        Parent = BorderStroke,
    })

    -- A visible Modal button frees the mouse in first person while the UI is open.
    New("TextButton", {
        BackgroundTransparency = 1,
        Modal = true,
        Size = UDim2.fromOffset(0, 0),
        Parent = Main,
    })

    --// Top bar \\--
    local TopBar = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 48),
        Parent = Main,
    })
    local TopLine = MakeLine({ Size = UDim2.new(1, 0, 0, 1), Parent = Main })

    local TitleHolder = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(0, 1),
        Parent = TopBar,
    })
    local TitleList = List(TitleHolder, 10, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Center,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local WindowIcon = Library:GetIcon(WindowInfo.Icon)
    local IconImage
    if WindowIcon then
        IconImage = New("ImageLabel", {
            ImageColor3 = WindowIcon.Custom and "WhiteColor" or "AccentColor",
            Size = UDim2.fromOffset(24, 24),
            Parent = TitleHolder,
        })
        ApplyIcon(IconImage, WindowIcon)
    end

    -- Compact layout without an icon shows the title's first letter instead.
    local Monogram = New("TextLabel", {
        FontFace = Bold,
        Size = UDim2.fromOffset(24, 24),
        Text = WindowInfo.Title:sub(1, 1):upper(),
        TextSize = 19,
        Visible = false,
        Parent = TitleHolder,
    })

    local TitleStack = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.XY,
        BackgroundTransparency = 1,
        LayoutOrder = 1,
        Size = UDim2.fromOffset(0, 0),
        Parent = TitleHolder,
    })
    List(TitleStack, 1)

    local TitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        FontFace = Bold,
        Size = UDim2.fromOffset(0, 22),
        Text = WindowInfo.Title,
        TextSize = 19,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = TitleStack,
    })

    local SubtitleLabel = New("TextLabel", {
        AutomaticSize = Enum.AutomaticSize.X,
        LayoutOrder = 1,
        Size = UDim2.fromOffset(0, 15),
        Text = WindowInfo.Subtitle or WindowInfo.Footer or "",
        TextSize = 13,
        TextTransparency = 0.5,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = false,
        Parent = TitleStack,
    })

    -- Current tab info (where Obsidian puts its tab title/description).
    local TabInfo = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(0, 1),
        Parent = TopBar,
    })
    Padding(TabInfo, 0, 0, 14, 0)
    List(TabInfo, 2, { VerticalAlignment = Enum.VerticalAlignment.Center })

    local TabInfoTitle = New("TextLabel", {
        FontFace = SemiBold,
        Size = UDim2.new(1, 0, 0, 16),
        Text = "",
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = TabInfo,
    })
    local TabInfoDescription = New("TextLabel", {
        LayoutOrder = 1,
        Size = UDim2.new(1, 0, 0, 14),
        Text = "",
        TextSize = 13,
        TextTransparency = 0.5,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Visible = false,
        Parent = TabInfo,
    })

    --// Window controls (top right): layout, settings, minimize, close \\--
    local Controls = New("Frame", {
        AnchorPoint = Vector2.new(1, 0.5),
        AutomaticSize = Enum.AutomaticSize.X,
        BackgroundTransparency = 1,
        Position = UDim2.new(1, -12, 0.5, 0),
        Size = UDim2.fromOffset(0, 30),
        ZIndex = 3,
        Parent = TopBar,
    })
    List(Controls, 4, {
        FillDirection = Enum.FillDirection.Horizontal,
        HorizontalAlignment = Enum.HorizontalAlignment.Right,
        VerticalAlignment = Enum.VerticalAlignment.Center,
    })

    local function ControlButton(IconName, Fallback, Order)
        local Button = New("ImageButton", {
            BackgroundColor3 = "SecondaryColor",
            BackgroundTransparency = 1,
            LayoutOrder = Order,
            Size = UDim2.fromOffset(30, 30),
            ZIndex = 3,
            Parent = Controls,
        })
        Corner(Button, 8)
        local ButtonStroke = Stroke(Button, "OutlineColor", 1)

        local IconData = Library:GetIcon(IconName)
        local Glyph
        if IconData then
            Glyph = New("ImageLabel", {
                ImageColor3 = "FontColor",
                ImageTransparency = 0.4,
                Position = UDim2.fromOffset(6, 6),
                Size = UDim2.fromOffset(18, 18),
                ZIndex = 3,
                Parent = Button,
            })
            ApplyIcon(Glyph, IconData)
        else
            Glyph = New("TextLabel", {
                Size = UDim2.fromScale(1, 1),
                Text = Fallback,
                TextSize = 17,
                TextTransparency = 0.4,
                ZIndex = 3,
                Parent = Button,
            })
        end
        local Property = if IconData then "ImageTransparency" else "TextTransparency"

        local Control = { Button = Button, Stroke = ButtonStroke, Glyph = Glyph, Active = false }

        function Control:SetActive(Active)
            Control.Active = Active
            Tween(Button, Library.FastTweenInfo, { BackgroundTransparency = Active and 0 or 1 })
            Tween(ButtonStroke, Library.FastTweenInfo, { Transparency = Active and 0 or 1 })
            Tween(Glyph, Library.FastTweenInfo, { [Property] = Active and 0 or 0.4 })
        end

        OnHover(Button, function()
            Tween(Glyph, Library.FastTweenInfo, { [Property] = 0 })
            if not Control.Active then
                Tween(Button, Library.FastTweenInfo, { BackgroundTransparency = 0.5 })
            end
        end, function()
            if not Control.Active then
                Tween(Glyph, Library.FastTweenInfo, { [Property] = 0.4 })
                Tween(Button, Library.FastTweenInfo, { BackgroundTransparency = 1 })
            end
        end)

        return Control
    end

    local LayoutControl = ControlButton("layout-template", "#", 1)
    local SettingsControl = ControlButton("settings", "*", 2)
    local MinimizeControl = ControlButton("minus", "-", 3)
    local CloseControl = ControlButton("x", "x", 4)
    LayoutControl.Button.Visible = WindowInfo.ShowSettings
    SettingsControl.Button.Visible = WindowInfo.ShowSettings
    MinimizeControl.Button.Visible = WindowInfo.ShowControls
    CloseControl.Button.Visible = WindowInfo.ShowControls

    Window.Controls = {
        Layout = LayoutControl.Button,
        Settings = SettingsControl.Button,
        Minimize = MinimizeControl.Button,
        Close = CloseControl.Button,
    }

    local function ControlsWidth()
        local Count = 0
        for _, Control in { LayoutControl, SettingsControl, MinimizeControl, CloseControl } do
            if Control.Button.Visible then
                Count += 1
            end
        end
        return 16 + Count * 34
    end

    --// Sidebar (tab list) \\--
    local SideLine = MakeLine({ Size = UDim2.new(0, 1, 1, 0), Parent = Main })

    local Sidebar = RegisterScroll(New("ScrollingFrame", {
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.fromScale(0, 0),
        Parent = Main,
    }))
    local SidebarList = List(Sidebar, 4)
    local SidebarPadding = Padding(Sidebar, 8, 8, 10, 10)

    local SidebarOrder = 0
    local function NextSidebarOrder()
        SidebarOrder += 1
        return SidebarOrder
    end

    --// Profile card (Modern layout) \\--
    local Profile = New("Frame", {
        BackgroundTransparency = 1,
        Visible = false,
        Parent = Main,
    })
    local Avatar = New("ImageLabel", {
        BackgroundColor3 = "SecondaryColor",
        BackgroundTransparency = 0,
        Image = "rbxthumb://type=AvatarHeadShot&id=" .. tostring(LocalPlayer.UserId or 0) .. "&w=150&h=150",
        Position = UDim2.new(0, 16, 0.5, -18),
        Size = UDim2.fromOffset(36, 36),
        Parent = Profile,
    })
    Corner(Avatar, UDim.new(1, 0))
    Stroke(Avatar)
    New("TextLabel", {
        FontFace = SemiBold,
        Position = UDim2.new(0, 62, 0.5, -17),
        Size = UDim2.new(1, -74, 0, 18),
        Text = LocalPlayer.DisplayName or LocalPlayer.Name,
        TextSize = 15,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Profile,
    })
    New("TextLabel", {
        Position = UDim2.new(0, 62, 0.5, 2),
        Size = UDim2.new(1, -74, 0, 14),
        Text = "@" .. tostring(LocalPlayer.Name),
        TextSize = 12,
        TextTransparency = 0.5,
        TextTruncate = Enum.TextTruncate.AtEnd,
        TextXAlignment = Enum.TextXAlignment.Left,
        Parent = Profile,
    })

    --// Content container \\--
    local Container = New("Frame", {
        BackgroundColor3 = "ContainerColor",
        ClipsDescendants = true,
        Parent = Main,
    })
    local ContainerCorner = Corner(Container, 0)
    local ContainerStroke = Stroke(Container)
    GlassGradient(Container)

    -- Nebula themes: clouds drift behind the window (content area see-through) and the
    -- shadow becomes a colored glow. (The window nebula follows the theme by itself.)
    -- Glass themes: the window itself is see-through and the glare sweeps across it.
    local function ApplyWindowTheme(Theme, Instant)
        local HasNebula = Theme.Colors ~= nil
        local Glass = GlassFor(Theme)
        local ContainerTarget = if Glass then Glass.Container or 0.5 elseif HasNebula then 0.6 else 0
        local MainTarget = if Glass then Glass.Window or 0.3 else 0
        local ShadowTarget = if Glass then 0.55 elseif HasNebula then 0.45 else 0.25
        Glare.Visible = Glass ~= nil
        GlareGradient.Offset = Vector2.new(-1, 0)
        Highlight.Visible = Glass ~= nil and Glass.Highlight == true

        if Instant then
            Container.BackgroundTransparency = ContainerTarget
            Main.BackgroundTransparency = MainTarget
            WindowShadow.ImageTransparency = ShadowTarget
            return
        end
        Tween(Container, Library.TweenInfo, { BackgroundTransparency = ContainerTarget })
        Tween(Main, Library.TweenInfo, { BackgroundTransparency = MainTarget })
        Tween(WindowShadow, Library.TweenInfo, { ImageTransparency = ShadowTarget })
    end
    table.insert(Library.ThemeHooks, ApplyWindowTheme)
    ApplyWindowTheme(Library.CurrentTheme, true)

    --// Bottom bar \\--
    local BottomLine = MakeLine({
        AnchorPoint = Vector2.new(0, 1),
        Position = UDim2.new(0, 0, 1, -20),
        Size = UDim2.new(1, 0, 0, 1),
        Parent = Main,
    })

    local BottomBar = New("Frame", {
        AnchorPoint = Vector2.new(0, 1),
        BackgroundTransparency = 1,
        Position = UDim2.fromScale(0, 1),
        Size = UDim2.new(1, 0, 0, 20),
        Parent = Main,
    })

    local FooterLabel = New("TextLabel", {
        Size = UDim2.fromScale(1, 1),
        Text = WindowInfo.Footer,
        TextSize = 13,
        TextTransparency = 0.5,
        Parent = BottomBar,
    })

    --// Dragging (smoothed, Syde-style) \\--
    do
        local StartInput, StartPos
        TrackDrag(TopBar, function(Position)
            StartInput = Position
            StartPos = Root.Position
        end, function(Position)
            local Delta = Position - StartInput
            Tween(Root, Library.DragTweenInfo, {
                Position = UDim2.new(
                    StartPos.X.Scale,
                    math.floor(StartPos.X.Offset + Delta.X),
                    StartPos.Y.Scale,
                    math.floor(StartPos.Y.Offset + Delta.Y)
                ),
            })
        end)
    end

    --// Resizing \\--
    local MinWidth = SidebarWidth + 320
    local Grip
    if WindowInfo.Resizable then
        Grip = New("TextButton", {
            AnchorPoint = Vector2.new(1, 1),
            BackgroundTransparency = 1,
            Position = UDim2.new(1, -2, 1, -2),
            Size = UDim2.fromOffset(16, 16),
            ZIndex = 5,
            Parent = Main,
        })
        local ResizeIcon = Library:GetIcon("move-diagonal-2")
        if ResizeIcon then
            local GripIcon = New("ImageLabel", {
                ImageColor3 = "FontColor",
                ImageTransparency = 0.6,
                Size = UDim2.fromScale(1, 1),
                ZIndex = 5,
                Parent = Grip,
            })
            ApplyIcon(GripIcon, ResizeIcon)
        end

        local StartInput, StartSize, StartPos
        TrackDrag(Grip, function(Position)
            StartInput = Position
            StartSize = Vector2.new(Root.Size.X.Offset, Root.Size.Y.Offset)
            StartPos = Root.Position
        end, function(Position)
            local Dpi = Library.DPIScale
            local Delta = Position - StartInput
            local Bounds = GetScreenSize()
            local NewX = Even(math.clamp(StartSize.X + Delta.X / Dpi, MinWidth, math.max(MinWidth, Bounds.X / Dpi)))
            local NewY = Even(math.clamp(StartSize.Y + Delta.Y / Dpi, 300, math.max(300, Bounds.Y / Dpi)))

            -- Root is anchored at its centre; shift it by half the (on-screen) growth so the top-left stays put.
            Root.Size = UDim2.fromOffset(NewX, NewY)
            Root.Position = StartPos
                + UDim2.fromOffset(math.floor((NewX - StartSize.X) * Dpi / 2), math.floor((NewY - StartSize.Y) * Dpi / 2))
        end)
    end

    -- Keep the window on screen when the DPI scale grows.
    function Window.FitToScreen()
        local Bounds = GetScreenSize()
        local Dpi = Library.DPIScale
        local MaxX = math.max(MinWidth, (Bounds.X - 16) / Dpi)
        local MaxY = math.max(300, (Bounds.Y - 16) / Dpi)
        if Root.Size.X.Offset > MaxX or Root.Size.Y.Offset > MaxY then
            Root.Size = UDim2.fromOffset(Even(math.min(Root.Size.X.Offset, MaxX)), Even(math.min(Root.Size.Y.Offset, MaxY)))
        end
    end

    Window.Root = Root
    Window.Main = Main
    Window.BorderGradient = BorderGradient
    Window.NebulaLayer = NebulaLayer
    Window.Scale = Scale
    Window.Container = Container
    Window.Sidebar = Sidebar
    Window.Profile = Profile
    Window.BottomBar = BottomBar
    Library.Window = Window

    function Window:SetTitle(Text)
        TitleLabel.Text = Text
        Monogram.Text = tostring(Text):sub(1, 1):upper()
    end
    Window.ChangeTitle = Window.SetTitle

    function Window:SetSubtitle(Text)
        SubtitleLabel.Text = Text or ""
        if ApplyLayout then
            ApplyLayout()
        end
    end

    function Window:SetFooter(Text)
        FooterLabel.Text = Text
        if not WindowInfo.Subtitle then
            Window:SetSubtitle(Text)
        end
    end

    -- Width available to a tab page's content (container minus its padding on both sides).
    local function ContentWidth()
        local _, _, LeftEdge = Geometry()
        return Root.Size.X.Offset - LeftEdge - Layout.PagePadding * 2
    end

    -- A small heading in the sidebar between tabs ("Demo").
    function Window:AddSection(Text)
        local Label = New("TextLabel", {
            LayoutOrder = NextSidebarOrder(),
            Size = UDim2.new(1, 0, 0, 26),
            Text = Text,
            TextSize = 13,
            TextTransparency = 0.55,
            TextXAlignment = Enum.TextXAlignment.Left,
            TextYAlignment = Enum.TextYAlignment.Bottom,
            Parent = Sidebar,
        })
        Padding(Label, 0, 4, 8, 0)

        local Section = { Label = Label }

        function Section:ApplyLayout()
            Label.Visible = Layout.TabMode == "List" and Section.Visible ~= false
        end

        function Section:SetText(NewText)
            Label.Text = NewText
        end
        Section.SetName = Section.SetText

        function Section:SetVisible(Visible)
            Section.Visible = Visible ~= false
            Section:ApplyLayout()
        end

        function Section:Destroy()
            local Index = table.find(Window.Sections, Section)
            if Index then
                table.remove(Window.Sections, Index)
            end
            Label:Destroy()
        end

        Section:ApplyLayout()
        table.insert(Window.Sections, Section)
        return Section
    end

    --// Tabs \\--
    function Window:AddTab(...)
        local Name, Icon, Description
        local Data = {}
        if select("#", ...) == 1 and typeof((...)) == "table" then
            Data = ...
            Name, Icon, Description = Data.Name or "Tab", Data.Icon, Data.Description
        else
            Name, Icon, Description = ...
        end

        local Tab = {
            Name = Name,
            Description = Description,
            Groupboxes = {},
            Window = Window,
            Locked = false,
            Visible = true,
        }

        local TabButton = New("TextButton", {
            BackgroundColor3 = "SecondaryColor",
            BackgroundTransparency = 1,
            LayoutOrder = NextSidebarOrder(),
            Size = UDim2.new(1, 0, 0, 36),
            Parent = Sidebar,
        })
        Corner(TabButton, 8)
        local ButtonStroke = Stroke(TabButton, "OutlineColor", 1)

        -- Compact layout shows tab names as tooltips.
        local TabTooltip = Library:AddTooltip(nil, nil, TabButton)

        -- The selected tab gets the same theme-tinted fill as buttons.
        local TabSkin = CreateNebulaSkin(TabButton, {
            Corner = 8,
            FollowTheme = true,
            Highlight = true,
            Style = "Tint",
            Wanted = false,
            ZIndex = 1,
            IsActive = function()
                return Library.Toggled and Library.ActiveTab == Tab
            end,
        })

        local Indicator = New("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "AccentColor",
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(3, 0),
            ZIndex = 2,
            Parent = TabButton,
        })
        Corner(Indicator, UDim.new(1, 0))

        local TabIcon
        local function MakeTabIcon(IconData)
            TabIcon = New("ImageLabel", {
                AnchorPoint = Vector2.new(0, 0.5),
                ImageColor3 = IconData.Custom and "WhiteColor" or "AccentColor",
                ImageTransparency = if Library.ActiveTab == Tab then 0 else 0.5,
                Position = UDim2.new(0, 12, 0.5, 0),
                Size = UDim2.fromOffset(18, 18),
                ZIndex = 2,
                Parent = TabButton,
            })
            ApplyIcon(TabIcon, IconData)
        end
        local IconData = Library:GetIcon(Icon)
        if IconData then
            MakeTabIcon(IconData)
        end

        -- Small lock on the right of locked tabs.
        local LockMark = New("ImageLabel", {
            AnchorPoint = Vector2.new(1, 0.5),
            ImageColor3 = "FontColor",
            ImageTransparency = 0.45,
            Position = UDim2.new(1, -10, 0.5, 0),
            Size = UDim2.fromOffset(14, 14),
            Visible = false,
            ZIndex = 3,
            Parent = TabButton,
        })
        local LockMarkIcon = Library:GetIcon("lock")
        if LockMarkIcon then
            ApplyIcon(LockMark, LockMarkIcon)
        end

        local TabLabel = New("TextLabel", {
            Position = UDim2.fromOffset(TabIcon and 40 or 14, 0),
            Size = UDim2.new(1, TabIcon and -48 or -22, 1, 0),
            Text = Name,
            TextSize = 14,
            TextTransparency = 0.5,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 2,
            Parent = TabButton,
        })

        --// Tab page \\--
        -- One scrolling page made of sections: rows of left/right columns, with big
        -- groupboxes spanning the full width between them, in the order they're added.
        local Page = RegisterScroll(New("ScrollingFrame", {
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
            CanvasSize = UDim2.fromScale(0, 0),
            ScrollBarImageColor3 = "AccentColor",
            ScrollBarImageTransparency = 0.4,
            ScrollBarThickness = 2,
            Size = UDim2.fromScale(1, 1),
            Visible = false,
            Parent = Container,
        }))
        local PagePadding = Padding(Page, 10, 10, 10, 10)
        List(Page, 10)

        local SectionCount = 0
        local ColumnSections = {}
        local CurrentColumns = nil

        -- Whole-pixel column widths; a 50% split of an odd width puts the right column on a half pixel.
        local function LayoutColumns(Section)
            local Total = ContentWidth()
            local Half = math.floor((Total - 10) / 2)
            Section.Left.Size = UDim2.new(0, Half, 0, 0)
            Section.Right.Position = UDim2.fromOffset(Half + 10, 0)
            Section.Right.Size = UDim2.new(0, Total - Half - 10, 0, 0)
        end

        local function NewColumns()
            SectionCount += 1
            local Frame = New("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                LayoutOrder = SectionCount,
                Size = UDim2.fromScale(1, 0),
                Parent = Page,
            })

            local function Column()
                local Col = New("Frame", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    Parent = Frame,
                })
                List(Col, 10)
                return Col
            end

            local Section = { Frame = Frame, Left = Column(), Right = Column() }
            LayoutColumns(Section)
            table.insert(ColumnSections, Section)
            return Section
        end

        local function Relayout()
            for _, Section in ColumnSections do
                LayoutColumns(Section)
            end
        end
        Library:GiveSignal(Root:GetPropertyChangedSignal("Size"):Connect(Relayout))

        Tab.Button = TabButton
        Tab.Container = Page

        table.insert(Library.Updaters, function()
            if Library.ActiveTab == Tab then
                TabButton.BackgroundTransparency = Library.Transparency.Element
            end
        end)

        function Tab:SetSelected(Selected)
            local TweenData = Library.TweenInfo
            TabSkin:SetWanted(Selected)
            Tween(TabButton, TweenData, { BackgroundTransparency = Selected and Library.Transparency.Element or 1 })
            Tween(ButtonStroke, TweenData, { Transparency = Selected and 0 or 1 })
            local Dim = if Tab.Locked then 0.75 else 0.5
            Tween(TabLabel, TweenData, { TextTransparency = Selected and 0 or Dim })
            Tween(Indicator, TweenData, {
                BackgroundTransparency = Selected and 0 or 1,
                Size = UDim2.fromOffset(3, Selected and 18 or 0),
            })
            if TabIcon then
                Tween(TabIcon, TweenData, { ImageTransparency = Selected and 0 or Dim })
            end
        end

        -- Restyle this tab's button and page for the current layout.
        function Tab:ApplyLayout()
            local Mode = Layout.TabMode

            TabButton.Size = UDim2.new(1, 0, 0, Layout.TabHeight)
            local TipText = if Mode == "Icons" then Name else nil
            if Tab.Locked then
                TipText = (if TipText then TipText .. " - " else "") .. "Locked" .. (if Tab.LockedReason then ": " .. Tab.LockedReason else "")
            end
            TabTooltip.Text = TipText

            -- The lock sits on the right in the list, in the corner on the icon rail.
            if Mode == "Icons" then
                LockMark.AnchorPoint = Vector2.new(1, 0)
                LockMark.Position = UDim2.new(1, -3, 0, 3)
                LockMark.Size = UDim2.fromOffset(11, 11)
            else
                LockMark.AnchorPoint = Vector2.new(1, 0.5)
                LockMark.Position = UDim2.new(1, -10, 0.5, 0)
                LockMark.Size = UDim2.fromOffset(14, 14)
            end
            LockMark.Visible = Tab.Locked and LockMarkIcon ~= nil

            if Mode == "Icons" then
                if TabIcon then
                    TabIcon.AnchorPoint = Vector2.new(0.5, 0.5)
                    TabIcon.Position = UDim2.fromScale(0.5, 0.5)
                end
                -- No icon: show the first letter.
                TabLabel.Visible = TabIcon == nil
                TabLabel.AutomaticSize = Enum.AutomaticSize.None
                TabLabel.Position = UDim2.fromOffset(0, 0)
                TabLabel.Size = UDim2.fromScale(1, 1)
                TabLabel.Text = Name:sub(1, 1):upper()
                TabLabel.TextXAlignment = Enum.TextXAlignment.Center
            else
                if TabIcon then
                    TabIcon.AnchorPoint = Vector2.new(0, 0.5)
                    TabIcon.Position = UDim2.new(0, 14, 0.5, 0)
                end
                local TextX = if TabIcon then 42 else 14
                TabLabel.Visible = true
                TabLabel.Text = Name
                TabLabel.TextXAlignment = Enum.TextXAlignment.Left
                TabLabel.Position = UDim2.fromOffset(TextX, 0)
                TabLabel.AutomaticSize = Enum.AutomaticSize.None
                TabLabel.Size = UDim2.new(1, -TextX - (if Tab.Locked then 30 else 8), 1, 0)
            end
            TabLabel.TextSize = if Layout.TabHeight >= 40 then 15 else 14

            local Inset = UDim.new(0, Layout.PagePadding)
            PagePadding.PaddingTop = Inset
            PagePadding.PaddingBottom = Inset
            PagePadding.PaddingLeft = Inset
            PagePadding.PaddingRight = Inset
            Relayout()
        end

        -- Locked or hidden tabs can't be opened (Force skips that check).
        function Tab:Show(Force)
            if Library.ActiveTab == Tab then
                return true
            end
            if not Force and (Tab.Locked or not Tab.Visible) then
                return false
            end
            CloseOpenedPopup()

            for _, Other in Window.Tabs do
                if Other ~= Tab then
                    Other.Container.Visible = false
                    Other:SetSelected(false)
                end
            end

            Library.ActiveTab = Tab
            Tab:SetSelected(true)

            TabInfoTitle.Text = Name
            TabInfoDescription.Text = Description or ""
            TabInfoDescription.Visible = Description ~= nil and Description ~= ""

            -- Syde-ish entrance: slide up into place.
            Page.Visible = true
            Page.Position = UDim2.fromOffset(0, 14)
            Tween(Page, Library.TweenInfo, { Position = UDim2.fromOffset(0, 0) })
            return true
        end
        Tab.Select = Tab.Show

        -- When the open tab gets hidden, locked or removed, open the first tab that can be.
        local function LeaveIfActive()
            if Library.ActiveTab ~= Tab then
                return
            end
            for _, Other in Window.Tabs do
                if Other ~= Tab and Other.Visible and not Other.Locked then
                    Other:Show()
                    return
                end
            end
        end

        function Tab:SetName(NewName)
            NewName = tostring(NewName)
            if Library.Tabs[Name] == Tab then
                Library.Tabs[Name] = nil
            end
            Name = NewName
            Tab.Name = NewName
            Library.Tabs[NewName] = Tab
            if Library.ActiveTab == Tab then
                TabInfoTitle.Text = NewName
            end
            Tab:ApplyLayout()
        end
        Tab.SetTitle = Tab.SetName
        Tab.SetText = Tab.SetName

        function Tab:SetDescription(Text)
            Description = Text
            Tab.Description = Text
            if Library.ActiveTab == Tab then
                TabInfoDescription.Text = Text or ""
                TabInfoDescription.Visible = Text ~= nil and Text ~= ""
            end
        end

        function Tab:SetIcon(NewIcon)
            local Data = Library:GetIcon(NewIcon)
            if not Data then
                if TabIcon then
                    TabIcon:Destroy()
                    TabIcon = nil
                end
            elseif TabIcon then
                SetThemed(TabIcon, "ImageColor3", Data.Custom and "WhiteColor" or "AccentColor", false)
                ApplyIcon(TabIcon, Data)
            else
                MakeTabIcon(Data)
            end
            Tab:ApplyLayout()
        end

        function Tab:SetVisible(Visible)
            Tab.Visible = Visible ~= false
            TabButton.Visible = Tab.Visible
            if not Tab.Visible then
                LeaveIfActive()
            end
        end

        function Tab:IsVisible()
            return Tab.Visible
        end

        -- Locked tabs stay in the list with a lock; clicking one says why it's locked.
        function Tab:SetLocked(Locked, Reason)
            Tab.Locked = Locked ~= false
            Tab.LockedReason = if Tab.Locked then Reason else nil
            Tween(TabLabel, Library.FastTweenInfo, {
                TextTransparency = if Library.ActiveTab == Tab then 0 elseif Tab.Locked then 0.75 else 0.5,
            })
            if TabIcon then
                Tween(TabIcon, Library.FastTweenInfo, {
                    ImageTransparency = if Library.ActiveTab == Tab then 0 elseif Tab.Locked then 0.75 else 0.5,
                })
            end
            Tab:ApplyLayout()
            if Tab.Locked then
                LeaveIfActive()
            end
        end

        function Tab:IsLocked()
            return Tab.Locked
        end

        function Tab:GetGroupbox(GroupboxName)
            for _, Groupbox in Tab.Groupboxes do
                if Groupbox.Name == GroupboxName then
                    return Groupbox
                end
            end
            return nil
        end

        function Tab:Destroy()
            LeaveIfActive()
            if Library.ActiveTab == Tab then
                Library.ActiveTab = nil
            end
            local Index = table.find(Window.Tabs, Tab)
            if Index then
                table.remove(Window.Tabs, Index)
            end
            if Library.Tabs[Name] == Tab then
                Library.Tabs[Name] = nil
            end
            ForgetElementsUnder(Page)
            Page:Destroy()
            TabButton:Destroy()
            Tab.Destroyed = true
        end

        OnHover(TabButton, function()
            if Library.ActiveTab ~= Tab and not Tab.Locked then
                Tween(TabLabel, Library.FastTweenInfo, { TextTransparency = 0.25 })
            end
        end, function()
            if Library.ActiveTab ~= Tab and not Tab.Locked then
                Tween(TabLabel, Library.FastTweenInfo, { TextTransparency = 0.5 })
            end
        end)
        TabButton.MouseButton1Click:Connect(function()
            if not Library:CanInteract() then
                return
            end
            if Tab.Locked then
                Library:Notify({
                    Title = Name .. " is locked",
                    Description = Tab.LockedReason or "This tab can't be opened right now.",
                    Icon = "lock",
                    Time = 3,
                })
                return
            end
            Tab:Show()
        end)

        --// Groupboxes \\--
        function Tab:AddGroupbox(Info)
            Info = Library:Validate(Info, Templates.Groupbox)

            local SideIndex = Info.Side
            if typeof(SideIndex) == "string" then
                SideIndex = SideIndex:lower() == "right" and 2 or 1
            end

            if not CurrentColumns then
                CurrentColumns = NewColumns()
            end
            local Column = SideIndex == 2 and CurrentColumns.Right or CurrentColumns.Left

            local Groupbox = CreateGroupbox(Column, Info, #Tab.Groupboxes, Tab, false)
            table.insert(Tab.Groupboxes, Groupbox)
            return Groupbox
        end

        function Tab:AddLeftGroupbox(Name, IconName)
            return Tab:AddGroupbox({ Side = "Left", Name = Name, IconName = IconName })
        end

        function Tab:AddRightGroupbox(Name, IconName)
            return Tab:AddGroupbox({ Side = "Right", Name = Name, IconName = IconName })
        end

        -- Full width groupbox. Groupboxes added after it start a new row of columns below it.
        function Tab:AddBigGroupbox(Info, IconName)
            if typeof(Info) ~= "table" then
                Info = { Name = Info, IconName = IconName }
            end
            Info = Library:Validate(Info, Templates.Groupbox)

            SectionCount += 1
            CurrentColumns = nil

            local Groupbox = CreateGroupbox(Page, Info, SectionCount, Tab, true)
            table.insert(Tab.Groupboxes, Groupbox)
            return Groupbox
        end

        table.insert(Window.Tabs, Tab)
        Library.Tabs[Name] = Tab
        Tab:ApplyLayout()

        if Data.Locked then
            Tab:SetLocked(true, Data.LockedReason)
        end
        if Data.Visible == false then
            Tab:SetVisible(false)
        end
        if Library.ActiveTab == nil and Tab.Visible and not Tab.Locked then
            Tab:Show()
        end

        return Tab
    end

    function Window:GetTab(TabName)
        for _, Tab in Window.Tabs do
            if Tab.Name == TabName then
                return Tab
            end
        end
        return nil
    end

    function Window:SelectTab(Tab)
        if typeof(Tab) ~= "table" then
            Tab = Window:GetTab(Tab)
        end
        return Tab ~= nil and Tab:Show() == true
    end

    --// Settings panel (gear, top right) \\--
    local PanelWidth = 280
    local SettingsOpen = false

    local SettingsButton = SettingsControl.Button
    local Gear = SettingsControl.Glyph
    local PanelTop = 49
    local PanelBottom = 21

    local Overlay = New("TextButton", {
        BackgroundColor3 = "DarkColor",
        BackgroundTransparency = 1,
        Position = UDim2.fromOffset(0, 49),
        Size = UDim2.new(1, 0, 1, -70),
        Visible = false,
        ZIndex = 8,
        Parent = Main,
    })

    local Panel = New("Frame", {
        BackgroundColor3 = "BackgroundColor",
        Position = UDim2.new(1, 0, 0, 49),
        Size = UDim2.new(0, PanelWidth, 1, -70),
        Visible = false,
        ZIndex = 9,
        Parent = Main,
    })
    MakeLine({ Size = UDim2.new(0, 1, 1, 0), ZIndex = 9, Parent = Panel })

    local PanelHeader = New("Frame", {
        BackgroundTransparency = 1,
        Size = UDim2.new(1, 0, 0, 42),
        ZIndex = 9,
        Parent = Panel,
    })
    Padding(PanelHeader, 0, 0, 14, 10)
    New("TextLabel", {
        FontFace = SemiBold,
        Size = UDim2.new(1, -30, 1, 0),
        Text = "Settings",
        TextSize = 15,
        TextXAlignment = Enum.TextXAlignment.Left,
        ZIndex = 9,
        Parent = PanelHeader,
    })

    local CloseButton = New("TextButton", {
        AnchorPoint = Vector2.new(1, 0.5),
        BackgroundTransparency = 1,
        Position = UDim2.new(1, 0, 0.5, 0),
        Size = UDim2.fromOffset(24, 24),
        Text = "",
        ZIndex = 9,
        Parent = PanelHeader,
    })
    local CloseIcon = Library:GetIcon("x")
    if CloseIcon then
        local CloseImage = New("ImageLabel", {
            ImageColor3 = "FontColor",
            ImageTransparency = 0.4,
            Position = UDim2.fromOffset(3, 3),
            Size = UDim2.fromOffset(18, 18),
            ZIndex = 9,
            Parent = CloseButton,
        })
        ApplyIcon(CloseImage, CloseIcon)
    else
        CloseButton.Text = "X"
    end

    MakeLine({ Position = UDim2.fromOffset(0, 42), Size = UDim2.new(1, 0, 0, 1), ZIndex = 9, Parent = Panel })

    local PanelScroll = RegisterScroll(New("ScrollingFrame", {
        AutomaticCanvasSize = Enum.AutomaticSize.Y,
        CanvasSize = UDim2.fromScale(0, 0),
        Position = UDim2.fromOffset(1, 43),
        ScrollBarImageColor3 = "AccentColor",
        ScrollBarImageTransparency = 0.4,
        ScrollBarThickness = 2,
        Size = UDim2.new(1, -1, 1, -43),
        ZIndex = 9,
        Parent = Panel,
    }))
    Padding(PanelScroll, 10, 10, 10, 10)
    List(PanelScroll, 10)

    function Window:IsSettingsOpen()
        return SettingsOpen
    end

    function Window:SetSettingsOpen(Open)
        if Open == SettingsOpen then
            return
        end
        SettingsOpen = Open
        CloseOpenedPopup()

        if Open then
            Panel.Visible = true
            Overlay.Visible = true
        end

        Tween(Panel, Library.TweenInfo, {
            Position = UDim2.new(1, Open and -PanelWidth or 0, 0, PanelTop),
        })
        Tween(Gear, Library.TweenInfo, { Rotation = Open and 90 or 0 })
        SettingsControl:SetActive(Open)
        local Fade = Tween(Overlay, Library.FastTweenInfo, { BackgroundTransparency = Open and 0.45 or 1 })

        if not Open then
            Fade.Completed:Connect(function()
                if not SettingsOpen then
                    Panel.Visible = false
                    Overlay.Visible = false
                end
            end)
        end
    end

    function Window:OpenSettings()
        Window:SetSettingsOpen(true)
    end

    function Window:CloseSettings()
        Window:SetSettingsOpen(false)
    end

    SettingsButton.MouseButton1Click:Connect(function()
        if Library:CanInteract() then
            Window:SetSettingsOpen(not SettingsOpen)
        end
    end)
    CloseButton.MouseButton1Click:Connect(function()
        Window:SetSettingsOpen(false)
    end)
    Overlay.MouseButton1Click:Connect(function()
        if Library:CanInteract() then
            Window:SetSettingsOpen(false)
        end
    end)

    --// Minimize / close / layout controls \\--
    local Minimized = false
    local ExpandedHeight

    function Window:IsMinimized()
        return Minimized
    end

    -- Everything under the top bar. Bottom-anchored pieces (profile card, footer) would
    -- otherwise slide up over the title while the window is folded.
    ApplyBodyVisibility = function()
        local Open = not Minimized
        Sidebar.Visible = Open
        SideLine.Visible = Open and Layout.Lines
        Profile.Visible = Open and Layout.Profile == true
        Container.Visible = Open
        BottomLine.Visible = Open and Layout.Footer == true
        BottomBar.Visible = Open and Layout.Footer == true
        TopLine.Visible = Open and Layout.Lines == true
    end

    -- Folds the window up to its top bar (the top edge stays where it is).
    function Window:SetMinimized(Value)
        Value = Value == true
        if Value == Minimized then
            return
        end
        Minimized = Value
        CloseOpenedPopup()
        if Value then
            Window:SetSettingsOpen(false)
        end

        local OldHeight = Root.Size.Y.Offset
        local NewHeight
        if Value then
            ExpandedHeight = OldHeight
            NewHeight = Layout.TopHeight
        else
            NewHeight = ExpandedHeight or OldHeight
        end

        Tween(Root, Library.TweenInfo, {
            Size = UDim2.fromOffset(Root.Size.X.Offset, NewHeight),
            Position = Root.Position + UDim2.fromOffset(0, math.floor((NewHeight - OldHeight) * Library.DPIScale / 2)),
        })
        if Grip then
            Grip.Visible = not Value
        end
        ApplyBodyVisibility()
        MinimizeControl:SetActive(Value)
    end

    MinimizeControl.Button.MouseButton1Click:Connect(function()
        if Library:CanInteract() then
            Window:SetMinimized(not Minimized)
        end
    end)

    local CloseHintShown = false
    CloseControl.Button.MouseButton1Click:Connect(function()
        if not Library:CanInteract() then
            return
        end
        Library:Toggle(false)
        if not CloseHintShown then
            CloseHintShown = true
            local Key = Library.ToggleKeybind and Library.ToggleKeybind.Name or "your menu key"
            Library:Notify({
                Title = "Menu hidden",
                Description = if Library.IsMobile then "Tap Toggle to open it again." else "Press " .. Key .. " to open it again.",
                Icon = "eye-off",
                Time = 4,
            })
        end
    end)

    function Window:GetLayout()
        return LayoutName
    end

    function Window:SetLayout(Name)
        if not Layouts[Name] then
            warn("[Ui3] Unknown layout '" .. tostring(Name) .. "'")
            return false
        end
        if Minimized then
            Window:SetMinimized(false)
        end
        LayoutName = Name
        Layout = Layouts[Name]
        Window.Layout = Name
        if ApplyLayout then
            ApplyLayout()
        end
        return true
    end

    -- The layout button cycles through the layouts (and keeps the settings dropdown in sync).
    LayoutControl.Button.MouseButton1Click:Connect(function()
        if not Library:CanInteract() then
            return
        end
        local Names = Library.LayoutNames
        local Next = Names[(table.find(Names, LayoutName) or 0) % #Names + 1]
        if Options.Ui3_Layout then
            Options.Ui3_Layout:SetValue(Next)
        else
            Window:SetLayout(Next)
        end
    end)

    -- Settings sections are ordinary groupboxes, so they use the exact same elements.
    local SettingsSections = 0
    function Window:AddSettingsGroupbox(Info, IconName)
        if typeof(Info) ~= "table" then
            Info = { Name = Info, IconName = IconName }
        end
        SettingsSections += 1
        return CreateGroupbox(PanelScroll, Info, SettingsSections, nil, false)
    end

    local MenuBox = Window:AddSettingsGroupbox("Menu", "sliders-horizontal")

    MenuBox:AddLabel("Menu keybind"):AddKeyPicker("Ui3_MenuKeybind", {
        Default = Library.ToggleKeybind and Library.ToggleKeybind.Name or "RightControl",
        Text = "Menu keybind",
        NoMode = true,
        ChangedCallback = function(Key)
            local Success, KeyCode = pcall(function()
                return Enum.KeyCode[Key]
            end)
            if Success and KeyCode and Key ~= "None" then
                Library.ToggleKeybind = KeyCode
            else
                -- Never leave the menu without a keyboard key to open it.
                local Previous = Library.ToggleKeybind and Library.ToggleKeybind.Name or "RightControl"
                task.defer(function()
                    if Options.Ui3_MenuKeybind then
                        Options.Ui3_MenuKeybind:SetValue({ Previous })
                    end
                end)
                Library:Notify({ Title = "Invalid menu keybind", Description = "Pick a keyboard key.", Time = 3 })
            end
        end,
    })

    -- Only the area behind the window is blurred; see the Glass blur section above.
    MenuBox:AddToggle("Ui3_Blur", {
        Text = "Glass blur",
        Default = WindowInfo.Blur == true,
        Tooltip = "Blurs the game behind the window on Liquid (Glassy always blurs). Depth of field, graphics quality 8+",
        Callback = function(Value)
            Library:SetBlur(Value)
        end,
    })
    Library:SetBlur(WindowInfo.Blur == true)

    MenuBox:AddDropdown("Ui3_Layout", {
        Text = "Layout",
        Values = Library.LayoutNames,
        Default = LayoutName,
        Callback = function(Value)
            if Value then
                Window:SetLayout(Value)
            end
        end,
    })

    -- "Auto" follows the screen size; a fixed % stays put.
    local DPIValues = { 50, 75, 90, 100, 110, 125, 150, 175, 200 }
    local CurrentDPI = math.floor(Library.DPIScale * 100 + 0.5)
    if not Library.AutoScale and not table.find(DPIValues, CurrentDPI) then
        table.insert(DPIValues, CurrentDPI)
        table.sort(DPIValues)
    end
    for Index, Value in DPIValues do
        DPIValues[Index] = Value .. "%"
    end
    table.insert(DPIValues, 1, "Auto")

    MenuBox:AddDropdown("Ui3_DPI", {
        Text = "DPI scale",
        Values = DPIValues,
        Default = if Library.AutoScale then "Auto" else CurrentDPI .. "%",
        Callback = function(Value)
            if Value then
                Library:SetDPIScale(Value)
            end
        end,
    })

    local ConfigBox = Window:AddSettingsGroupbox("Configs", "folder")
    Library:SetIgnoreIndexes({ "Ui3_ConfigName", "Ui3_ConfigList" })

    if not HasFileSystem() then
        ConfigBox:AddLabel("Your executor doesn't support files, so configs can't be saved.", true)
    else
        local AutoloadLabel

        local function RefreshAutoloadLabel()
            AutoloadLabel:SetText("Autoload: " .. (Library:GetAutoloadConfig() or "none"))
        end

        local NameInput = ConfigBox:AddInput("Ui3_ConfigName", {
            Text = "Config name",
            Placeholder = "my config",
        })

        local ConfigList

        local function RefreshList(Select)
            ConfigList:SetValues(Library:GetConfigs())
            if Select then
                ConfigList:SetValue(Select)
            end
        end

        local function Report(Success, Error, Message)
            if Success then
                Library:Notify({ Title = Message, Time = 3 })
            else
                Library:Notify({ Title = "Config error", Description = tostring(Error), Time = 4 })
            end
        end

        ConfigBox:AddButton({
            Text = "Create config",
            Func = function()
                local Name = SanitizeName(NameInput.Value)
                if Name == "" then
                    Report(false, "Type a config name first.")
                    return
                end
                if table.find(Library:GetConfigs(), Name) then
                    Report(false, "'" .. Name .. "' already exists. Select it and press Overwrite.")
                    return
                end
                local Success, Error = Library:SaveConfig(Name)
                Report(Success, Error, "Created config '" .. Name .. "'")
                if Success then
                    NameInput:SetValue("")
                    RefreshList(Name)
                end
            end,
        })

        ConfigList = ConfigBox:AddDropdown("Ui3_ConfigList", {
            Text = "Configs",
            Values = Library:GetConfigs(),
            AllowNull = true,
        })

        local function Selected()
            local Name = ConfigList.Value
            if not Name then
                Report(false, "Select a config first.")
            end
            return Name
        end

        ConfigBox:AddButton({
            Text = "Load",
            Func = function()
                local Name = Selected()
                if Name then
                    local Success, Error = Library:LoadConfig(Name)
                    Report(Success, Error, "Loaded config '" .. Name .. "'")
                end
            end,
        }):AddButton({
            Text = "Overwrite",
            DoubleClick = true,
            Func = function()
                local Name = Selected()
                if Name then
                    local Success, Error = Library:SaveConfig(Name)
                    Report(Success, Error, "Overwrote config '" .. Name .. "'")
                end
            end,
        })

        ConfigBox:AddButton({
            Text = "Delete",
            Risky = true,
            DoubleClick = true,
            Func = function()
                local Name = Selected()
                if Name then
                    local Success, Error = Library:DeleteConfig(Name)
                    Report(Success, Error, "Deleted config '" .. Name .. "'")
                    RefreshList()
                    RefreshAutoloadLabel()
                end
            end,
        }):AddButton({
            Text = "Refresh",
            Func = function()
                RefreshList()
            end,
        })

        ConfigBox:AddButton({
            Text = "Set autoload",
            Func = function()
                local Name = Selected()
                if Name then
                    local Success, Error = Library:SetAutoloadConfig(Name)
                    Report(Success, Error, "'" .. Name .. "' will load automatically")
                    RefreshAutoloadLabel()
                end
            end,
        }):AddButton({
            Text = "Reset autoload",
            Func = function()
                Library:ClearAutoloadConfig()
                Report(true, nil, "Autoload cleared")
                RefreshAutoloadLabel()
            end,
        })

        AutoloadLabel = ConfigBox:AddLabel("Autoload: none", true)
        RefreshAutoloadLabel()

        if Library.LoadedAutoload then
            ConfigList:SetValue(Library.LoadedAutoload)
        end
    end

    --// Theme picker: a grid of live nebula cards \\--
    local ThemeBox = Window:AddSettingsGroupbox("Theme", "palette")

    local Grid = New("Frame", {
        AutomaticSize = Enum.AutomaticSize.Y,
        BackgroundTransparency = 1,
        Size = UDim2.fromScale(1, 0),
        Parent = ThemeBox.Container,
    })
    New("UIGridLayout", {
        CellPadding = UDim2.fromOffset(10, 12),
        CellSize = UDim2.new(0.5, -5, 0, 42),
        SortOrder = Enum.SortOrder.LayoutOrder,
        Parent = Grid,
    })

    local ThemePicker = {
        Type = "ThemePicker",
        Value = Library.CurrentTheme.Name,
        Changed = nil,
        Cards = {},
    }

    local function RefreshCards()
        for Name, Card in ThemePicker.Cards do
            local Selected = Name == ThemePicker.Value
            local Stroke = Card.Skin.BorderStroke
            Tween(Stroke, Library.FastTweenInfo, {
                Thickness = Selected and 1.5 or 1,
                Transparency = Selected and 0 or (Card.Hovered and 0.6 or 0.82),
            })
            Card.Check.Visible = Selected
        end
    end

    -- Each card is the website button: nebula, stars, 1px soft border, inner top highlight,
    -- colored glow; hover lifts it 3px, brightens it and strengthens the glow.
    local function BuildCard(Theme, Order)
        local Cell = New("TextButton", {
            BackgroundTransparency = 1,
            LayoutOrder = Order,
            Parent = Grid,
        })

        -- Inner moves on hover (the grid owns the cell's position).
        local Inner = New("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            Parent = Cell,
        })

        local Skin = CreateNebulaSkin(Inner, {
            Theme = Theme,
            Preview = true,
            Corner = 12,
            Border = true,
            Highlight = true,
            Glow = 12,
            GlowTransparency = 0.5,
            Stars = PreviewStars,
            ZIndex = 1,
            IsActive = function()
                return Library.Toggled and SettingsOpen
            end,
        })

        -- Outside the CanvasGroup so the text stays crisp.
        New("TextLabel", {
            FontFace = SemiBold,
            Size = UDim2.fromScale(1, 1),
            Text = Theme.Name,
            TextColor3 = Color3.new(1, 1, 1),
            TextSize = 13,
            TextStrokeColor3 = Color3.new(0, 0, 0),
            TextStrokeTransparency = 0.75,
            ZIndex = 4,
            Parent = Inner,
        })

        -- Selected marker: a small white dot in the corner.
        local Check = New("Frame", {
            AnchorPoint = Vector2.new(1, 0),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.new(1, -7, 0, 7),
            Size = UDim2.fromOffset(6, 6),
            Visible = false,
            ZIndex = 4,
            Parent = Inner,
        })
        Corner(Check, UDim.new(1, 0))

        local Card = { Skin = Skin, Check = Check, Hovered = false }
        ThemePicker.Cards[Theme.Name] = Card

        OnHover(Cell, function()
            Card.Hovered = true
            Tween(Inner, Library.FastTweenInfo, { Position = UDim2.fromOffset(0, -3) })
            Skin:SetHover(true)
            RefreshCards()
        end, function()
            Card.Hovered = false
            Tween(Inner, Library.FastTweenInfo, { Position = UDim2.fromOffset(0, 0) })
            Skin:SetHover(false)
            RefreshCards()
        end)

        Cell.InputBegan:Connect(function(Input)
            if IsClick(Input) then
                Tween(Inner, Library.FastTweenInfo, { Position = UDim2.fromOffset(0, 0) }) -- :active
            end
        end)

        Cell.MouseButton1Click:Connect(function()
            if Library:CanInteract() then
                ThemePicker:SetValue(Theme.Name)
            end
        end)
    end

    function ThemePicker:SetValue(Name)
        Library:SetTheme(Name)
    end

    function ThemePicker:OnChanged(Func)
        ThemePicker.Changed = Func
    end

    for Order, Theme in Library.Themes do
        BuildCard(Theme, Order)
    end

    table.insert(Library.ThemeHooks, function(Theme)
        local Changed = ThemePicker.Value ~= Theme.Name
        ThemePicker.Value = Theme.Name
        RefreshCards()
        if Changed then
            Library:SafeCallback(ThemePicker.Changed, Theme.Name)
        end
    end)
    RefreshCards()
    RegisterElement("Ui3_Theme", ThemePicker)

    local DangerBox = Window:AddSettingsGroupbox("Script", "power")
    DangerBox:AddButton({
        Text = "Unload",
        Risky = true,
        DoubleClick = true,
        Func = function()
            Library:Unload()
        end,
    })

    --// Apply the current layout to every piece of the window \\--
    ApplyLayout = function()
        local TopEdge, BottomEdge, LeftEdge = Geometry()

        local Radius = UDim.new(0, Layout.Corner)
        MainCorner.CornerRadius = Radius
        BorderCorner.CornerRadius = Radius
        GlareCorner.CornerRadius = Radius
        if WindowNebula.CornerObject then
            WindowNebula.CornerObject.CornerRadius = Radius
        end

        --// Top bar + title \\--
        TopBar.Size = UDim2.new(1, 0, 0, Layout.TopHeight)
        TopLine.Position = UDim2.fromOffset(0, Layout.TopHeight)

        local TitleMode = Layout.Title
        TitleStack.Visible = TitleMode ~= "Icon"
        Monogram.Visible = TitleMode == "Icon" and IconImage == nil
        SubtitleLabel.Visible = Layout.Subtitle == true and SubtitleLabel.Text ~= ""
        TitleLabel.TextSize = if Layout.Subtitle then 18 else 19
        if IconImage then
            -- Lucide icons are 24px sprites; only custom images get the bigger logo size.
            local Size = if Layout.Subtitle and WindowIcon.Custom then 36 else 24
            IconImage.Size = UDim2.fromOffset(Size, Size)
        end

        if TitleMode == "Left" then
            TitleHolder.Position = UDim2.fromOffset(18, 0)
            TitleHolder.Size = UDim2.new(1, -18 - ControlsWidth(), 1, 0)
            TitleList.HorizontalAlignment = Enum.HorizontalAlignment.Left
        else
            TitleHolder.Position = UDim2.fromOffset(0, 0)
            TitleHolder.Size = UDim2.new(0, math.max(Layout.Sidebar, 60), 1, 0)
            TitleList.HorizontalAlignment = Enum.HorizontalAlignment.Center
        end

        TabInfo.Visible = Layout.TabInfo
        TabInfo.Position = UDim2.fromOffset(LeftEdge, 0)
        TabInfo.Size = UDim2.new(1, -LeftEdge - ControlsWidth(), 1, 0)

        --// Tabs: sidebar list or icon rail \\--
        local ProfileHeight = if Layout.Profile then 64 else 0
        Sidebar.Position = UDim2.fromOffset(0, TopEdge)
        Sidebar.Size = UDim2.new(0, Layout.Sidebar, 1, -TopEdge - BottomEdge - ProfileHeight)
        SidebarList.Padding = UDim.new(0, if Layout.TabMode == "Icons" then 6 else 4)
        local Side = if Layout.TabMode == "Icons" then 10 else 12
        SidebarPadding.PaddingLeft = UDim.new(0, Side)
        SidebarPadding.PaddingRight = UDim.new(0, Side)
        Sidebar.CanvasPosition = Vector2.new(0, 0)

        SideLine.Position = UDim2.fromOffset(Layout.Sidebar, TopEdge)
        SideLine.Size = UDim2.new(0, 1, 1, -TopEdge - BottomEdge)

        Profile.Position = UDim2.new(0, 0, 1, -BottomEdge - ProfileHeight)
        Profile.Size = UDim2.new(0, Layout.Sidebar, 0, ProfileHeight)

        --// Content \\--
        Container.Position = UDim2.fromOffset(LeftEdge, TopEdge)
        Container.Size = UDim2.new(1, -LeftEdge, 1, -TopEdge - BottomEdge)
        ContainerCorner.CornerRadius = UDim.new(0, if Layout.Panel then 16 else 0)
        ContainerStroke.Enabled = Layout.Panel == true


        --// Settings panel: everything below the top bar \\--
        PanelTop = Layout.TopHeight + (if Layout.Lines then 1 else 0)
        PanelBottom = BottomEdge
        Overlay.Position = UDim2.fromOffset(0, PanelTop)
        Overlay.Size = UDim2.new(1, 0, 1, -PanelTop - PanelBottom)
        Panel.Position = UDim2.new(1, if SettingsOpen then -PanelWidth else 0, 0, PanelTop)
        Panel.Size = UDim2.new(0, PanelWidth, 1, -PanelTop - PanelBottom)

        for _, Section in Window.Sections do
            Section:ApplyLayout()
        end
        for _, Tab in Window.Tabs do
            Tab:ApplyLayout()
        end
        ApplyBodyVisibility()
    end
    ApplyLayout()

    --// Mobile open/close button \\--
    -- A small lock sits next to it: unlocked, the button (lock included) can be dragged anywhere.
    if Library.IsMobile then
        local ToggleHolder = New("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(12, 12),
            Size = UDim2.fromOffset(76 + 6 + 26, 30),
            Parent = ScreenGui,
        })

        local MobileButton = New("TextButton", {
            BackgroundColor3 = "MainColor",
            Size = UDim2.fromOffset(76, 30),
            Text = "Toggle",
            Parent = ToggleHolder,
        })
        Corner(MobileButton, 8)
        Stroke(MobileButton, "AccentColor")

        local LockButton = New("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = "MainColor",
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(26, 26),
            Parent = ToggleHolder,
        })
        Corner(LockButton, 7)
        local LockStroke = Stroke(LockButton)

        local LockIcon = New("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = "FontColor",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(14, 14),
            Parent = LockButton,
        })
        local LockText = New("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = "",
            TextSize = 11,
            Visible = false,
            Parent = LockButton,
        })

        local Locked = true
        local function ShowLock()
            local Icon = Library:GetIcon(if Locked then "lock" else "lock-open")
            if Icon then
                LockIcon.Visible = true
                LockText.Visible = false
                ApplyIcon(LockIcon, Icon)
            else
                LockIcon.Visible = false
                LockText.Visible = true
                LockText.Text = if Locked then "L" else "U"
            end
            LockIcon.ImageTransparency = if Locked then 0.35 else 0
            -- Unlocked shows the accent outline so it's clear the button can move.
            SetThemed(LockStroke, "Color", if Locked then "OutlineColor" else "AccentColor", Library.FastTweenInfo)
        end
        ShowLock()

        LockButton.MouseButton1Click:Connect(function()
            if Library:CanInteract() then
                Locked = not Locked
                ShowLock()
            end
        end)

        MobileButton.MouseButton1Click:Connect(function()
            -- Releasing a drag isn't a tap.
            if Library:CanInteract() then
                Library:Toggle()
            end
        end)

        -- Drag from either button while unlocked; the pair stays on screen.
        local StartInput, StartPos
        local function BeginDrag(Position)
            StartInput = Position
            StartPos = ToggleHolder.Position
        end
        local function MoveDrag(Position)
            if not StartInput then
                return
            end
            local Delta = Position - StartInput
            local Screen = ScreenGui.AbsoluteSize
            local Size = ToggleHolder.AbsoluteSize
            Tween(ToggleHolder, Library.DragTweenInfo, {
                Position = UDim2.fromOffset(
                    math.clamp(math.floor(StartPos.X.Offset + Delta.X), 0, math.max(0, Screen.X - Size.X)),
                    math.clamp(math.floor(StartPos.Y.Offset + Delta.Y), 0, math.max(0, Screen.Y - Size.Y))
                ),
            })
        end
        local function Unlocked()
            return not Locked
        end
        TrackDrag(MobileButton, BeginDrag, MoveDrag, nil, Unlocked)
        TrackDrag(LockButton, BeginDrag, MoveDrag, nil, Unlocked)

        Window.ToggleButton = MobileButton
        Window.ToggleLock = LockButton
        function Window:SetToggleLocked(Value)
            Locked = Value ~= false
            ShowLock()
        end
    end

    if WindowInfo.AutoShow then
        task.defer(Library.Toggle, Library, true)
    end

    if Library.LoadedAutoload then
        task.defer(function()
            Library:Notify({ Title = "Loaded autoload config", Description = Library.LoadedAutoload, Time = 3 })
        end)
    end

    return Window
end

pcall(function()
    getgenv().Library = Library
    getgenv().Toggles = Toggles
    getgenv().Options = Options
end)

return Library
