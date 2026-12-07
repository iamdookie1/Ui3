-- Core: services, instance helpers, the theme registry, icons, input helpers and the element
-- registry. Everything else builds on these.
return function(V)
    local cloneref = cloneref or clonereference or function(Object)
        return Object
    end

    local Services = {}
    for _, Name in { "Players", "RunService", "TweenService", "UserInputService", "HttpService", "CoreGui", "TextService", "GuiService" } do
        Services[Name] = cloneref(game:GetService(Name))
    end
    V.Services = Services
    V.LocalPlayer = Services.Players.LocalPlayer

    V.Flags = {} -- Flag -> element, for every element added with a flag
    V.Connections = {}
    V.UnloadCallbacks = {}
    V.Unloaded = false
    V.Toggled = true
    V.Dragging = nil -- whatever is being dragged right now; other elements ignore input meanwhile
    V.LastDragEnd = 0
    V.IsMobile = Services.UserInputService.TouchEnabled and not Services.UserInputService.KeyboardEnabled

    V.TweenInfo = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
    V.FastTween = TweenInfo.new(0.12, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)

    function V:Connect(Signal, Callback)
        local Connection = Signal:Connect(Callback)
        table.insert(V.Connections, Connection)
        return Connection
    end

    function V:OnUnload(Callback)
        table.insert(V.UnloadCallbacks, Callback)
    end

    function V:SafeCall(Callback, ...)
        if typeof(Callback) ~= "function" then
            return
        end
        local Ok, Err = pcall(Callback, ...)
        if not Ok then
            warn("[Vanta] callback error: " .. tostring(Err))
        end
    end

    -- Nothing reacts to clicks while something is dragged, or right after a drag ends.
    function V:CanInteract()
        return V.Dragging == nil and os.clock() - V.LastDragEnd > 0.1
    end

    --// Theme registry \\--
    -- Color / font properties can be given a theme key ("Card", "Text", ...) instead of a value.
    -- Those objects are remembered and recolored by V:SetTheme.
    V.Registry = {}
    local ThemedProps = {
        BackgroundColor3 = true,
        TextColor3 = true,
        ImageColor3 = true,
        Color = true,
        ScrollBarImageColor3 = true,
        PlaceholderColor3 = true,
        FontFace = true,
    }

    local function IsThemed(Property, Value)
        return ThemedProps[Property] == true and typeof(Value) == "string" and V.Theme[Value] ~= nil
    end

    local function Remember(Object, Property, Key)
        local Entry = V.Registry[Object]
        if not Entry then
            Entry = {}
            V.Registry[Object] = Entry
            Object.Destroying:Connect(function()
                V.Registry[Object] = nil
            end)
        end
        Entry[Property] = Key
    end

    -- Defaults so every new object starts clean (no borders, transparent labels, theme font).
    local Defaults = {
        Frame = { BorderSizePixel = 0, BackgroundColor3 = "Card" },
        ScrollingFrame = {
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            ScrollBarThickness = 2,
            ScrollBarImageColor3 = "Stroke",
            CanvasSize = UDim2.new(),
            AutomaticCanvasSize = Enum.AutomaticSize.Y,
        },
        TextLabel = {
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            FontFace = "Font",
            TextColor3 = "Text",
            TextSize = 13,
            RichText = true,
        },
        TextButton = {
            BorderSizePixel = 0,
            AutoButtonColor = false,
            BackgroundTransparency = 1,
            FontFace = "Font",
            Text = "",
            TextColor3 = "Text",
            TextSize = 13,
        },
        TextBox = {
            BorderSizePixel = 0,
            BackgroundTransparency = 1,
            ClearTextOnFocus = false,
            FontFace = "Font",
            PlaceholderColor3 = "Muted",
            TextColor3 = "Text",
            TextSize = 13,
        },
        ImageLabel = { BorderSizePixel = 0, BackgroundTransparency = 1 },
        ImageButton = { BorderSizePixel = 0, BackgroundTransparency = 1, AutoButtonColor = false },
    }

    function V.Create(ClassName, Props)
        local Object = Instance.new(ClassName)
        local Merged = {}
        for Key, Value in Defaults[ClassName] or {} do
            Merged[Key] = Value
        end
        for Key, Value in Props or {} do
            Merged[Key] = Value
        end

        local Parent = Merged.Parent
        Merged.Parent = nil
        for Key, Value in Merged do
            if IsThemed(Key, Value) then
                Remember(Object, Key, Value)
                Object[Key] = V.Theme[Value]
            else
                Object[Key] = Value
            end
        end
        if Parent then
            Object.Parent = Parent
        end
        return Object
    end

    -- Rebind a themed property (e.g. a stroke from "Stroke" to "StrokeActive") and fade to it.
    function V.SetThemed(Object, Property, Key, Instant)
        Remember(Object, Property, Key)
        if Instant or Property == "FontFace" then
            Object[Property] = V.Theme[Key]
        else
            V.Tween(Object, { [Property] = V.Theme[Key] })
        end
    end

    function V.Tween(Object, Goal, Info)
        local Tween = Services.TweenService:Create(Object, Info or V.TweenInfo, Goal)
        Tween:Play()
        return Tween
    end

    function V.Corner(Parent, Radius)
        return V.Create("UICorner", {
            CornerRadius = typeof(Radius) == "UDim" and Radius or UDim.new(0, Radius or 8),
            Parent = Parent,
        })
    end

    function V.Stroke(Parent, Key, Thickness)
        return V.Create("UIStroke", {
            ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
            Color = Key or "Stroke",
            Thickness = Thickness or 1,
            Parent = Parent,
        })
    end

    function V.Padding(Parent, Top, Bottom, Left, Right)
        return V.Create("UIPadding", {
            PaddingTop = UDim.new(0, Top or 0),
            PaddingBottom = UDim.new(0, Bottom or Top or 0),
            PaddingLeft = UDim.new(0, Left or Top or 0),
            PaddingRight = UDim.new(0, Right or Left or Top or 0),
            Parent = Parent,
        })
    end

    function V.List(Parent, Gap, Direction)
        return V.Create("UIListLayout", {
            FillDirection = Direction or Enum.FillDirection.Vertical,
            Padding = UDim.new(0, Gap or 0),
            SortOrder = Enum.SortOrder.LayoutOrder,
            Parent = Parent,
        })
    end

    -- A 1px divider line.
    function V.Line(Parent, Props)
        local Line = V.Create("Frame", {
            BackgroundColor3 = "Divider",
            Size = UDim2.new(1, 0, 0, 1),
            Parent = Parent,
        })
        for Key, Value in Props or {} do
            Line[Key] = Value
        end
        return Line
    end

    -- Parses (Flag, Info) or (Info) into Flag, Info.
    function V.Args(Flag, Info)
        if typeof(Flag) == "table" then
            return Flag.Flag, Flag
        end
        return Flag, Info or {}
    end

    --// Icons: Lucide names (https://lucide.dev), or an asset id \\--
    -- Tried in order; the first that loads wins.
    local IconSources = {
        "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/refs/heads/main/source.lua",
        "https://raw.githubusercontent.com/deividcomsono/lucide-roblox-direct/main/source.lua",
    }
    local Icons
    for _, Url in IconSources do
        local Ok, Result = pcall(function()
            return loadstring(game:HttpGet(Url))()
        end)
        if Ok and typeof(Result) == "table" and Result.GetAsset then
            Icons = Result
            break
        end
    end
    if not Icons then
        warn("[Vanta] couldn't load the icon pack; only the built-in icons will show")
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

    function V.GetIcon(Icon)
        if Icon == nil then
            return nil
        end
        if tonumber(Icon) then
            return { Url = "rbxassetid://" .. tostring(Icon) }
        end
        if typeof(Icon) == "string" and Icon:match("^rbxasset") then
            return { Url = Icon }
        end
        if Icons then
            local Ok, Result = pcall(Icons.GetAsset, Icon)
            if Ok and Result then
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

    -- An ImageLabel showing Icon, or nil if the icon doesn't exist.
    function V.Icon(Icon, Props)
        local Data = V.GetIcon(Icon)
        if not Data then
            return nil
        end
        local Image = V.Create("ImageLabel", Props)
        V.SetIcon(Image, Data)
        return Image
    end

    function V.SetIcon(Image, Data)
        if typeof(Data) ~= "table" then
            Data = V.GetIcon(Data)
        end
        Image.Image = Data and Data.Url or ""
        Image.ImageRectOffset = Data and Data.ImageRectOffset or Vector2.zero
        Image.ImageRectSize = Data and Data.ImageRectSize or Vector2.zero
    end

    --// Input helpers \\--
    function V.IsClick(Input)
        return Input.UserInputType == Enum.UserInputType.MouseButton1 or Input.UserInputType == Enum.UserInputType.Touch
    end

    function V.IsMove(Input)
        return Input.UserInputType == Enum.UserInputType.MouseMovement or Input.UserInputType == Enum.UserInputType.Touch
    end

    function V.OnHover(Object, Enter, Leave)
        Object.MouseEnter:Connect(function()
            if V.Dragging == nil then
                Enter()
            end
        end)
        Object.MouseLeave:Connect(Leave)
    end

    -- Calls OnMove with the pointer position while Handle is held; drag-locks everything else.
    function V.Drag(Handle, OnStart, OnMove, OnEnd)
        local Held = false
        Handle.InputBegan:Connect(function(Input)
            if not V.IsClick(Input) or V.Dragging or Held then
                return
            end
            Held = true
            V.Dragging = Handle
            if OnStart then
                OnStart(Vector2.new(Input.Position.X, Input.Position.Y))
            end
            local Ended
            Ended = Input.Changed:Connect(function()
                if Input.UserInputState ~= Enum.UserInputState.End then
                    return
                end
                Ended:Disconnect()
                Held = false
                if V.Dragging == Handle then
                    V.Dragging = nil
                end
                V.LastDragEnd = os.clock()
                if OnEnd then
                    OnEnd()
                end
            end)
        end)
        V:Connect(Services.UserInputService.InputChanged, function(Input)
            if Held and V.IsMove(Input) then
                OnMove(Vector2.new(Input.Position.X, Input.Position.Y))
            end
        end)
    end

    -- Is a screen point inside a GuiObject?
    function V.Inside(Object, Point)
        local Position, Size = Object.AbsolutePosition, Object.AbsoluteSize
        return Point.X >= Position.X and Point.X <= Position.X + Size.X and Point.Y >= Position.Y and Point.Y <= Position.Y + Size.Y
    end

    --// Elements \\--
    -- Shared methods every element gets (its own methods win). Element files register their
    -- Add* functions in V.ContainerMethods; sections and modules use those through __index.
    V.ContainerMethods = {}
    V.ElementMethods = {}

    function V.ElementMethods:GetValue()
        return self.Value
    end

    function V.ElementMethods:OnChanged(Callback)
        self.Changed = Callback
        return self
    end

    function V.ElementMethods:SetVisible(Visible)
        self.Visible = Visible ~= false
        if self.Holder then
            self.Holder.Visible = self.Visible
        end
        if self.Container and self.Container.Refresh then
            self.Container:Refresh()
        end
    end

    function V.ElementMethods:Destroy()
        if self.Flag and V.Flags[self.Flag] == self then
            V.Flags[self.Flag] = nil
        end
        if self.Holder then
            self.Holder:Destroy()
        end
        self.Destroyed = true
    end

    -- Runs the element's callbacks with its value.
    function V.ElementMethods:Fire()
        V:SafeCall(self.Callback, self.Value)
        V:SafeCall(self.Changed, self.Value)
    end

    -- Every element goes through here: shared methods, flag registry, search text, and any
    -- value waiting for it from an autoloaded config.
    function V.Register(Container, Element, Flag, Search)
        Element.Container = Container
        Element.Flag = Flag
        setmetatable(Element, { __index = V.ElementMethods })
        if Flag then
            V.Flags[Flag] = Element
            local Pending = V.PendingConfig and V.PendingConfig[Flag]
            if Pending ~= nil and Element.Load then
                V.PendingConfig[Flag] = nil
                Element:Load(Pending)
            end
        end
        if Search and Container and Container.AddSearchText then
            Container:AddSearchText(Search)
        end
        return Element
    end

    --// Unload \\--
    function V:Unload()
        if V.Unloaded then
            return
        end
        V.Unloaded = true
        for _, Callback in V.UnloadCallbacks do
            V:SafeCall(Callback)
        end
        for _, Connection in V.Connections do
            pcall(function()
                Connection:Disconnect()
            end)
        end
        table.clear(V.Connections)
        if V.ScreenGui then
            V.ScreenGui:Destroy()
        end
        table.clear(V.Registry)
        table.clear(V.Flags)
    end
end
