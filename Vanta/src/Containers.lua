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

    -- Shows the divider and element area only when there's something to show.
    function Methods:Refresh()
        local Show = HasElements(self.Content)
        if self.Kind == "Module" then
            Show = Show and (self.Value or self.AlwaysOpen)
        end
        self.Divider.Visible = Show
        self.Content.Visible = Show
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
        V.Padding(Holder, 14, 14, 16, 16)
        V.List(Holder, 12)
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

        Card.Divider = V.Line(Holder, { LayoutOrder = 1, Visible = false })

        Card.Content = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = 2,
            Size = UDim2.fromScale(1, 0),
            Visible = false,
            Parent = Holder,
        })
        V.List(Card.Content, 10)

        -- Elements can come and go (SetVisible, Destroy): keep the divider honest.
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

        local Switch = V.Switch(Module.Header)
        Switch.Track.Position = UDim2.new(1, 0, 0, 10)
        local Bell = V.Bell(Module.Header, Module.Title, Info.Notify)
        Bell.Button.Position = UDim2.new(1, -48, 0, 10)
        Module.Bell = Bell

        function Module:SetValue(Value, Silent)
            Value = Value == true
            local Changed = Value ~= Module.Value
            Module.Value = Value
            Switch:Set(Value, Silent == "Instant")
            V.SetThemed(Module.Stroke, "Color", if Value then "StrokeActive" else "Stroke")
            V.Tween(Module.Stroke, { Thickness = if Value then 1.4 else 1 })
            Module:Refresh()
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
