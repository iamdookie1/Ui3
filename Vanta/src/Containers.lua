-- Containers: the cards that hold elements.
--   Section: a titled card (like "Interface - Window behavior").
--   Module: a feature card with its own switch and bell. Its settings show while it's on.
return function(V)
    local Methods = V.ContainerMethods

    --// Shared by sections and modules \\--
    function Methods:NextOrder()
        self.Order += 1
        return self.Order
    end

    function Methods:AddSearchText(Text)
        Text = tostring(Text or ""):lower()
        if Text ~= "" then
            table.insert(self.SearchText, Text)
        end
    end

    function Methods:Matches(Query)
        if Query == "" then
            return true
        end
        for _, Text in self.SearchText do
            if Text:find(Query, 1, true) then
                return true
            end
        end
        return false
    end

    local function HasElements(Content)
        for _, Child in Content:GetChildren() do
            if Child:IsA("GuiObject") and Child.Visible then
                return true
            end
        end
        return false
    end

    -- The drawer under the header: a divider at the top, the elements below it.
    local DividerGap = 12 -- header -> divider and divider -> elements
    local DrawerTween = TweenInfo.new(0.32, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

    function Methods:DrawerHeight()
        return DividerGap * 2 + 1 + math.ceil(self.Content.AbsoluteSize.Y / V.Scale) + 2
    end

    -- Opens the drawer when there's something to show (for modules: while they're on), and
    -- closes it otherwise. Modules slide; Instant skips the animation.
    function Methods:Refresh(Instant)
        local Show = HasElements(self.Content)
        if self.Kind == "Module" then
            Show = Show and (self.Value or self.AlwaysOpen) == true
        end
        Instant = Instant or self.Kind ~= "Module"

        if Show == self.Open then
            if Show and not self.Animating then
                self.Drawer.Size = UDim2.new(1, 0, 0, self:DrawerHeight())
            end
            return
        end
        self.Open = Show

        local Target = if Show then self:DrawerHeight() else 0
        if Instant then
            self.Animating = false
            self.Drawer.Size = UDim2.new(1, 0, 0, Target)
            self.Divider.BackgroundTransparency = if Show then 0 else 1
            return
        end

        self.Animating = true
        V.Tween(self.Divider, { BackgroundTransparency = if Show then 0 else 1 }, DrawerTween)
        local Slide = V.Tween(self.Drawer, { Size = UDim2.new(1, 0, 0, Target) }, DrawerTween)
        Slide.Completed:Connect(function()
            if self.Open == Show then
                self.Animating = false
                -- Elements may have changed size while it moved.
                self.Drawer.Size = UDim2.new(1, 0, 0, if Show then self:DrawerHeight() else 0)
            end
        end)
    end

    function Methods:SetTitle(Text)
        self.Title = tostring(Text)
        self.TitleLabel.Text = self.Title
    end
    Methods.SetName = Methods.SetTitle

    function Methods:SetDescription(Text)
        self.Description = Text
        self.DescriptionLabel.Text = tostring(Text or "")
        self.DescriptionLabel.Visible = Text ~= nil and Text ~= ""
    end

    function Methods:SetVisible(Visible)
        self.Visible = Visible ~= false
        if self.Tab and self.Tab.Window then
            self.Tab.Window:ApplySearch()
        else
            self.Holder.Visible = self.Visible
        end
    end

    function Methods:Destroy()
        if self.Tab then
            local Index = table.find(self.Tab.Cards, self)
            if Index then
                table.remove(self.Tab.Cards, Index)
            end
        end
        for Flag, Element in V.Flags do
            if Element == self or (Element.Container == self) then
                V.Flags[Flag] = nil
            end
        end
        self.Holder:Destroy()
    end

    --// Card builder \\--
    local function NewCard(Tab, Info, Kind)
        local Card = {
            Kind = Kind,
            Tab = Tab,
            Title = tostring(Info.Title or Info.Name or Kind),
            Description = Info.Description,
            SearchText = {},
            Order = 0,
            Visible = true,
        }

        local Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "Card",
            LayoutOrder = Tab:NextCardOrder(),
            Size = UDim2.fromScale(1, 0),
            Parent = Tab:GetColumn(Info.Side),
        })
        V.Corner(Holder, 14)
        Card.Stroke = V.Stroke(Holder)
        V.Padding(Holder, 16, 14, 18, 18)
        V.List(Holder, 0)
        Card.Holder = Holder

        -- Modules: the whole header is a button that flips the module.
        local Header = V.Create(if Kind == "Module" then "TextButton" else "Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Parent = Holder,
        })
        Card.Header = Header

        local Texts = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.new(1, if Kind == "Module" then -84 else 0, 0, 0),
            Parent = Header,
        })
        V.List(Texts, 3)

        Card.TitleLabel = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            FontFace = "FontBold",
            Size = UDim2.new(1, 0, 0, 18),
            Text = Card.Title,
            TextSize = 15,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Texts,
        })
        Card.DescriptionLabel = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            Size = UDim2.fromScale(1, 0),
            Text = tostring(Info.Description or ""),
            TextColor3 = "SubText",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = Info.Description ~= nil and Info.Description ~= "",
            Parent = Texts,
        })

        -- Divider + elements live in a clipped drawer that slides open and shut. The elements
        -- sit 1px in from each side so their borders aren't clipped.
        Card.Drawer = V.Create("Frame", {
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Parent = Holder,
        })
        Card.Divider = V.Line(Card.Drawer, {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(1, DividerGap),
            Size = UDim2.new(1, -2, 0, 1),
        })
        Card.Content = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(1, DividerGap * 2 + 1),
            Size = UDim2.new(1, -2, 0, 0),
            Parent = Card.Drawer,
        })
        V.List(Card.Content, 12)
        Card.Open = false

        -- Elements can come and go or change size (SetVisible, Destroy, dropdown text): keep
        -- the drawer the right height.
        Card.Content.ChildAdded:Connect(function()
            task.defer(function()
                if Card.Holder.Parent then
                    Card:Refresh()
                end
            end)
        end)
        Card.Content.ChildRemoved:Connect(function()
            if Card.Holder.Parent then
                Card:Refresh()
            end
        end)
        Card.Content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            if Card.Open and not Card.Animating then
                Card.Drawer.Size = UDim2.new(1, 0, 0, Card:DrawerHeight())
            end
        end)

        setmetatable(Card, { __index = Methods })
        Card:AddSearchText(Card.Title)
        Card:AddSearchText(Info.Description)
        table.insert(Tab.Cards, Card)
        return Card
    end

    --// Tab methods (Window.lua makes tabs use these) \\--
    V.TabMethods = V.TabMethods or {}

    -- Tab:AddSection({ Title, Description, Side = "Left" | "Right" })  or  AddSection("Title", "Description", "Left")
    function V.TabMethods:AddSection(Info, Description, Side)
        if typeof(Info) ~= "table" then
            Info = { Title = Info, Description = Description, Side = Side }
        end
        local Section = NewCard(self, Info, "Section")
        self.Window:ApplySearch()
        return Section
    end

    -- Tab:AddModule(Flag, { Title, Description, Default, Callback, Notify, AlwaysOpen, Side })
    -- A feature with an on/off switch and a bell. Settings added to it show while it's on
    -- (always, with AlwaysOpen = true).
    function V.TabMethods:AddModule(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Module = NewCard(self, Info, "Module")
        Module.Value = false
        Module.AlwaysOpen = Info.AlwaysOpen == true
        Module.Callback = Info.Callback
        Module.Changed = Info.Changed
        Module.Flag = Flag
        Module.Type = "Module"

        -- Bell and switch sit centered on the title + description.
        local Switch = V.Switch(Module.Header)
        local Bell = V.Bell(Module.Header, Module.Title, Info.Notify)
        Bell.Button.Position = UDim2.new(1, -48, 0.5, 0)
        Module.Bell = Bell

        function Module:SetValue(Value, Silent)
            Value = Value == true
            local Changed = Value ~= Module.Value
            Module.Value = Value
            Switch:Set(Value, Silent == "Instant")
            V.SetThemed(Module.Stroke, "Color", if Value then "StrokeActive" else "Stroke", Silent == "Instant")
            V.Tween(Module.Stroke, { Thickness = if Value then 1.5 else 1 })
            -- The description brightens a touch while it's on.
            V.Tween(Module.DescriptionLabel, { TextTransparency = if Value then 0 else 0.15 })
            Module:Refresh(Silent == "Instant")
            if Changed and Silent ~= true and Silent ~= "Instant" then
                Bell:Announce(Value)
                V:SafeCall(Module.Callback, Value)
                V:SafeCall(Module.Changed, Value)
            end
        end

        function Module:GetValue()
            return Module.Value
        end

        function Module:OnChanged(Callback)
            Module.Changed = Callback
            return Module
        end

        function Module:Toggle()
            Module:SetValue(not Module.Value)
        end

        function Module:Save()
            return Module.Value
        end
        function Module:Load(Value)
            Module:SetValue(Value == true)
        end

        Module.Header.MouseButton1Click:Connect(function()
            if V:CanInteract() then
                Module:Toggle()
            end
        end)
        V.OnHover(Module.Header, function()
            if not Module.Value then
                V.SetThemed(Module.Stroke, "Color", "ElementStroke")
            end
        end, function()
            V.SetThemed(Module.Stroke, "Color", if Module.Value then "StrokeActive" else "Stroke")
        end)

        if Info.Default then
            Module:SetValue(true, "Instant")
        end
        Switch:Set(Module.Value, true)

        if Flag then
            V.Flags[Flag] = Module
            local Pending = V.PendingConfig and V.PendingConfig[Flag]
            if Pending ~= nil then
                V.PendingConfig[Flag] = nil
                Module:Load(Pending)
            end
        end
        self.Window:ApplySearch()
        return Module
    end
end
