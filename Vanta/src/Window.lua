-- Window: top bar (title, subtitle, search, minimize), sidebar tabs and two-column pages.
return function(V)
    local Services = V.Services
    local UserInputService = Services.UserInputService

    local Shadow = "rbxassetid://5554236805"
    local TopHeight = 60

    V.TabMethods = V.TabMethods or {}
    local TabMethods = V.TabMethods
    -- Later modules (Settings) add window methods here.
    V.WindowMethods = V.WindowMethods or {}

    -- V:CreateWindow({ Title, Subtitle, Size = Vector2.new(920, 640), Keybind = Enum.KeyCode.RightControl,
    --                  Search = true, SidebarWidth = 200, Columns = 2, AutoScale = true })
    function V:CreateWindow(Info)
        Info = Info or {}
        local Gui = V.GetGui()

        local Size = Info.Size or Vector2.new(920, 640)
        if typeof(Size) == "UDim2" then
            Size = Vector2.new(Size.X.Offset, Size.Y.Offset)
        end
        local SidebarWidth = Info.SidebarWidth or 200
        local ColumnCount = if Info.Columns == 1 then 1 else 2

        local Window = {
            Title = tostring(Info.Title or "Vanta"),
            Subtitle = Info.Subtitle,
            Tabs = {},
            ActiveTab = nil,
            Minimized = false,
            Keybind = Info.Keybind or Enum.KeyCode.RightControl,
            Query = "",
        }
        setmetatable(Window, { __index = V.WindowMethods })
        V.Window = Window

        --// Frame \\--
        local Root = V.Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(Size.X, Size.Y),
            Parent = Gui,
        })
        local RootScale = V.NewScale(Root)
        Window.Root = Root

        V.Create("ImageLabel", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            Image = Shadow,
            ImageColor3 = Color3.new(0, 0, 0),
            ImageTransparency = 0.35,
            Position = UDim2.fromScale(0.5, 0.5),
            ScaleType = Enum.ScaleType.Slice,
            SliceCenter = Rect.new(23, 23, 277, 277),
            Size = UDim2.new(1, 50, 1, 50),
            ZIndex = 0,
            Parent = Root,
        })

        local Main = V.Create("Frame", {
            BackgroundColor3 = "Background",
            ClipsDescendants = true,
            Size = UDim2.fromScale(1, 1),
            Parent = Root,
        })
        V.Corner(Main, 14)
        V.Stroke(Main)
        Window.Main = Main

        --// Top bar \\--
        local TopBar = V.Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, TopHeight),
            Parent = Main,
        })
        V.Line(Main, { Position = UDim2.fromOffset(0, TopHeight) })

        local TitleRow = V.Create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(22, 0),
            Size = UDim2.new(1, -310, 1, 0),
            Parent = TopBar,
        })
        local TitleList = V.List(TitleRow, 16, Enum.FillDirection.Horizontal)
        TitleList.VerticalAlignment = Enum.VerticalAlignment.Center

        local TitleLabel = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            FontFace = "FontBold",
            Size = UDim2.fromOffset(0, 22),
            Text = Window.Title,
            TextSize = 18,
            Parent = TitleRow,
        })
        local SubtitleLabel = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.X,
            LayoutOrder = 1,
            Size = UDim2.fromOffset(0, 22),
            Text = tostring(Window.Subtitle or ""),
            TextColor3 = "SubText",
            TextSize = 14,
            Visible = Window.Subtitle ~= nil,
            Parent = TitleRow,
        })

        -- Minimize, far right.
        local MinimizeButton = V.Create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = "Background",
            BackgroundTransparency = 0,
            Position = UDim2.new(1, -16, 0.5, 0),
            Size = UDim2.fromOffset(32, 32),
            Parent = TopBar,
        })
        V.Corner(MinimizeButton, 9)
        local MinimizeStroke = V.Stroke(MinimizeButton, "ElementStroke")
        local MinimizeIcon = V.Icon("minus", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = "Label",
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(16, 16),
            Parent = MinimizeButton,
        })
        V.OnHover(MinimizeButton, function()
            V.SetThemed(MinimizeStroke, "Color", "SubText")
        end, function()
            V.SetThemed(MinimizeStroke, "Color", "ElementStroke")
        end)

        -- Search: filters every tab's cards by their names, descriptions and elements.
        local SearchBox
        if Info.Search ~= false then
            local SearchFrame = V.Create("Frame", {
                AnchorPoint = Vector2.new(1, 0.5),
                BackgroundColor3 = "Background",
                Position = UDim2.new(1, -58, 0.5, 0),
                Size = UDim2.fromOffset(210, 32),
                Parent = TopBar,
            })
            V.Corner(SearchFrame, 10)
            local SearchStroke = V.Stroke(SearchFrame, "ElementStroke")
            V.Icon("search", {
                AnchorPoint = Vector2.new(0, 0.5),
                ImageColor3 = "Label",
                Position = UDim2.new(0, 12, 0.5, 0),
                Size = UDim2.fromOffset(16, 16),
                Parent = SearchFrame,
            })
            SearchBox = V.Create("TextBox", {
                PlaceholderText = "Search",
                Position = UDim2.fromOffset(38, 0),
                Size = UDim2.new(1, -46, 1, 0),
                Text = "",
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = SearchFrame,
            })
            SearchBox.Focused:Connect(function()
                V.SetThemed(SearchStroke, "Color", "SubText")
            end)
            SearchBox.FocusLost:Connect(function()
                V.SetThemed(SearchStroke, "Color", "ElementStroke")
            end)
            SearchBox:GetPropertyChangedSignal("Text"):Connect(function()
                Window.Query = SearchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
                Window:ApplySearch()
            end)
        end

        --// Body: sidebar + pages \\--
        local Body = V.Create("Frame", {
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(0, TopHeight + 1),
            Size = UDim2.new(1, 0, 1, -TopHeight - 1),
            Parent = Main,
        })
        Window.Body = Body

        local Sidebar = V.Create("ScrollingFrame", {
            ScrollBarThickness = 0,
            Size = UDim2.new(0, SidebarWidth, 1, 0),
            Parent = Body,
        })
        V.Padding(Sidebar, 14, 14, 12, 12)
        V.List(Sidebar, 4)
        V.Line(Body, { Position = UDim2.fromOffset(SidebarWidth, 0), Size = UDim2.new(0, 1, 1, 0) })

        -- Transparent: a filled frame here would poke out past the window's rounded corner
        -- (Roblox clipping is square).
        local Pages = V.Create("Frame", {
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            Position = UDim2.fromOffset(SidebarWidth + 1, 0),
            Size = UDim2.new(1, -SidebarWidth - 1, 1, 0),
            Parent = Body,
        })

        local SidebarOrder = 0
        local function NextSidebarOrder()
            SidebarOrder += 1
            return SidebarOrder
        end

        -- A small heading between tabs.
        function Window:AddSidebarLabel(Text)
            local Label = V.Create("TextLabel", {
                LayoutOrder = NextSidebarOrder(),
                Size = UDim2.new(1, 0, 0, 24),
                Text = tostring(Text),
                TextColor3 = "Muted",
                TextSize = 11,
                TextXAlignment = Enum.TextXAlignment.Left,
                TextYAlignment = Enum.TextYAlignment.Bottom,
                Parent = Sidebar,
            })
            V.Padding(Label, 0, 4, 6, 0)
            return Label
        end

        --// Tabs \\--
        -- Window:AddTab("Name", "icon") or AddTab({ Title, Icon })
        function Window:AddTab(Name, Icon)
            if typeof(Name) == "table" then
                Icon = Name.Icon
                Name = Name.Title or Name.Name
            end
            local Tab = {
                Title = tostring(Name or "Tab"),
                Window = Window,
                Cards = {},
                CardOrder = 0,
                Visible = true,
            }

            local Button = V.Create("TextButton", {
                LayoutOrder = NextSidebarOrder(),
                Size = UDim2.new(1, 0, 0, 38),
                Parent = Sidebar,
            })

            -- Selected: a soft fill that fades out to the right, and a bar on the left edge.
            local Fill = V.Create("Frame", {
                BackgroundColor3 = "Selected",
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 1),
                Parent = Button,
            })
            V.Corner(Fill, 9)
            V.Create("UIGradient", {
                Transparency = NumberSequence.new({
                    NumberSequenceKeypoint.new(0, 0),
                    NumberSequenceKeypoint.new(0.6, 0.35),
                    NumberSequenceKeypoint.new(1, 1),
                }),
                Parent = Fill,
            })
            local Bar = V.Create("Frame", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "Accent",
                BackgroundTransparency = 1,
                Position = UDim2.new(0, 0, 0.5, 0),
                Size = UDim2.fromOffset(2, 0),
                ZIndex = 2,
                Parent = Button,
            })
            V.Corner(Bar, 1)

            local TabIcon = V.Icon(Icon, {
                AnchorPoint = Vector2.new(0, 0.5),
                ImageColor3 = "Label",
                Position = UDim2.new(0, 14, 0.5, 0),
                Size = UDim2.fromOffset(18, 18),
                ZIndex = 2,
                Parent = Button,
            })
            local Label = V.Create("TextLabel", {
                Position = UDim2.fromOffset(if TabIcon then 44 else 16, 0),
                Size = UDim2.new(1, if TabIcon then -48 else -20, 1, 0),
                Text = Tab.Title,
                TextColor3 = "Label",
                TextSize = 13,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 2,
                Parent = Button,
            })

            -- The page: two columns of cards.
            local Page = V.Create("ScrollingFrame", {
                Size = UDim2.fromScale(1, 1),
                Visible = false,
                Parent = Pages,
            })
            V.Padding(Page, 16, 16, 16, 16)
            local Columns = V.Create("Frame", {
                AutomaticSize = Enum.AutomaticSize.Y,
                BackgroundTransparency = 1,
                Size = UDim2.fromScale(1, 0),
                Parent = Page,
            })
            V.List(Columns, 14, Enum.FillDirection.Horizontal)

            local function Column(Order)
                local Frame = V.Create("Frame", {
                    AutomaticSize = Enum.AutomaticSize.Y,
                    BackgroundTransparency = 1,
                    LayoutOrder = Order,
                    Size = if ColumnCount == 2 then UDim2.new(0.5, -7, 0, 0) else UDim2.fromScale(1, 0),
                    Parent = Columns,
                })
                V.List(Frame, 14)
                return Frame
            end
            local Left = Column(1)
            local Right = if ColumnCount == 2 then Column(2) else Left

            Tab.Button = Button
            Tab.Page = Page

            function Tab:NextCardOrder()
                Tab.CardOrder += 1
                return Tab.CardOrder
            end

            -- "Left", "Right", or nothing for whichever column has fewer cards.
            function Tab:GetColumn(Side)
                if Side == "Left" or Side == 1 then
                    return Left
                elseif Side == "Right" or Side == 2 then
                    return Right
                end
                local LeftCount, RightCount = 0, 0
                for _, Card in Tab.Cards do
                    if Card.Holder.Parent == Left then
                        LeftCount += 1
                    else
                        RightCount += 1
                    end
                end
                return if RightCount < LeftCount then Right else Left
            end

            local function Style(Selected, Instant)
                local Motion = if Instant then TweenInfo.new(0) else V.TweenInfo
                V.Tween(Fill, { BackgroundTransparency = if Selected then 0 else 1 }, Motion)
                V.Tween(Bar, {
                    BackgroundTransparency = if Selected then 0 else 1,
                    Size = UDim2.fromOffset(2, if Selected then 20 else 0),
                }, Motion)
                V.SetThemed(Label, "TextColor3", if Selected then "Text" else "Label", Instant)
                if TabIcon then
                    V.SetThemed(TabIcon, "ImageColor3", if Selected then "Text" else "Label", Instant)
                end
            end
            Tab.Style = Style

            function Tab:Select()
                if Window.ActiveTab == Tab then
                    return
                end
                V.ClosePopup()
                if Window.ActiveTab then
                    Window.ActiveTab.Page.Visible = false
                    Window.ActiveTab.Style(false)
                end
                Window.ActiveTab = Tab
                Style(true)
                Page.Visible = true
                Page.Position = UDim2.fromOffset(0, 10)
                V.Tween(Page, { Position = UDim2.fromOffset(0, 0) })
            end
            Tab.Show = Tab.Select

            function Tab:SetTitle(Text)
                Tab.Title = tostring(Text)
                Label.Text = Tab.Title
            end

            function Tab:SetIcon(NewIcon)
                if TabIcon then
                    V.SetIcon(TabIcon, NewIcon)
                end
            end

            function Tab:SetVisible(Visible)
                Tab.Visible = Visible ~= false
                Button.Visible = Tab.Visible
                if not Tab.Visible and Window.ActiveTab == Tab then
                    for _, Other in Window.Tabs do
                        if Other ~= Tab and Other.Visible then
                            Other:Select()
                            break
                        end
                    end
                end
            end

            V.OnHover(Button, function()
                if Window.ActiveTab ~= Tab then
                    V.SetThemed(Label, "TextColor3", "Text")
                end
            end, function()
                if Window.ActiveTab ~= Tab then
                    V.SetThemed(Label, "TextColor3", "Label")
                end
            end)
            Button.MouseButton1Click:Connect(function()
                if V:CanInteract() then
                    Tab:Select()
                end
            end)

            setmetatable(Tab, { __index = TabMethods })
            table.insert(Window.Tabs, Tab)
            Style(false, true)
            if Window.ActiveTab == nil then
                Tab:Select()
            end
            return Tab
        end

        function Window:GetTab(Name)
            for _, Tab in Window.Tabs do
                if Tab.Title == Name then
                    return Tab
                end
            end
            return nil
        end

        function Window:SelectTab(Tab)
            if typeof(Tab) ~= "table" then
                Tab = Window:GetTab(Tab)
            end
            if Tab then
                Tab:Select()
            end
        end

        --// Search \\--
        function Window:ApplySearch()
            local Query = Window.Query
            local FirstMatch
            local ActiveHasMatch = false
            for _, Tab in Window.Tabs do
                local Count = 0
                for _, Card in Tab.Cards do
                    local Show = Card.Visible and Card:Matches(Query)
                    Card.Holder.Visible = Show
                    if Show then
                        Count += 1
                    end
                end
                -- Tabs without matches fade while searching.
                Tab.Button.BackgroundTransparency = 1
                for _, Child in Tab.Button:GetChildren() do
                    if Child:IsA("TextLabel") then
                        Child.TextTransparency = if Query ~= "" and Count == 0 then 0.6 else 0
                    elseif Child:IsA("ImageLabel") then
                        Child.ImageTransparency = if Query ~= "" and Count == 0 then 0.6 else 0
                    end
                end
                if Query ~= "" and Count > 0 then
                    FirstMatch = FirstMatch or Tab
                    if Tab == Window.ActiveTab then
                        ActiveHasMatch = true
                    end
                end
            end
            -- Jump to a tab that has results if this one has none.
            if Query ~= "" and not ActiveHasMatch and FirstMatch then
                FirstMatch:Select()
            end
        end

        --// Title \\--
        function Window:SetTitle(Text)
            Window.Title = tostring(Text)
            TitleLabel.Text = Window.Title
        end

        function Window:SetSubtitle(Text)
            Window.Subtitle = Text
            SubtitleLabel.Text = tostring(Text or "")
            SubtitleLabel.Visible = Text ~= nil
        end

        --// Dragging (by the top bar) \\--
        do
            local StartPoint, StartPosition
            V.Drag(TopBar, function(Point)
                StartPoint = Point
                StartPosition = Root.Position
            end, function(Point)
                local Delta = Point - StartPoint
                Root.Position = UDim2.new(
                    StartPosition.X.Scale,
                    StartPosition.X.Offset + Delta.X,
                    StartPosition.Y.Scale,
                    StartPosition.Y.Offset + Delta.Y
                )
            end)
        end

        --// Minimize \\--
        function Window:SetMinimized(Value)
            Window.Minimized = Value == true
            V.ClosePopup()
            Body.Visible = not Window.Minimized
            V.Tween(Root, { Size = UDim2.fromOffset(Window.Size.X, if Window.Minimized then TopHeight else Window.Size.Y) })
            if MinimizeIcon then
                V.SetIcon(MinimizeIcon, if Window.Minimized then "plus" else "minus")
            end
        end

        MinimizeButton.MouseButton1Click:Connect(function()
            if V:CanInteract() then
                Window:SetMinimized(not Window.Minimized)
            end
        end)

        --// Show / hide \\--
        function V:Toggle(Value)
            if Value == nil then
                Value = not V.Toggled
            end
            V.Toggled = Value == true
            V.ClosePopup()
            -- A small zoom in / out instead of popping.
            if V.Toggled then
                Root.Visible = true
                RootScale.Scale = V.Scale * 0.95
                V.Tween(RootScale, { Scale = V.Scale })
            else
                local Shrink = V.Tween(RootScale, { Scale = V.Scale * 0.95 }, V.FastTween)
                Shrink.Completed:Connect(function()
                    if not V.Toggled then
                        Root.Visible = false
                        RootScale.Scale = V.Scale
                    end
                end)
            end
        end
        Window.Toggle = function(_, Value)
            V:Toggle(Value)
        end

        function Window:SetKeybind(Key)
            if typeof(Key) == "string" then
                local Ok, KeyCode = pcall(function()
                    return Enum.KeyCode[Key]
                end)
                Key = if Ok then KeyCode else nil
            end
            if typeof(Key) == "EnumItem" then
                Window.Keybind = Key
            end
        end

        V:Connect(UserInputService.InputBegan, function(Input)
            if Input.KeyCode == Window.Keybind and not UserInputService:GetFocusedTextBox() then
                V:Toggle()
            end
        end)

        -- Phones: a small round button that opens and closes the window. Drag it to move it.
        if V.IsMobile or Info.ToggleButton then
            -- In the left margin, halfway down: the window never covers it (it takes at most 88%
            -- of the screen) and it stays clear of Roblox's own buttons at the top.
            local Toggle = V.Create("TextButton", {
                AnchorPoint = Vector2.new(0, 0.5),
                BackgroundColor3 = "Background",
                BackgroundTransparency = 0,
                Position = UDim2.new(0, 6, 0.5, 0),
                Size = UDim2.fromOffset(44, 44),
                Parent = Gui,
            })
            V.Corner(Toggle, UDim.new(1, 0))
            V.Stroke(Toggle, "ElementStroke")
            V.NewScale(Toggle)
            V.Icon(Info.ToggleIcon or "layout-grid", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                ImageColor3 = "Text",
                Position = UDim2.fromScale(0.5, 0.5),
                Size = UDim2.fromOffset(18, 18),
                Parent = Toggle,
            })
            local StartPoint, StartPosition, Moved
            V.Drag(Toggle, function(Point)
                StartPoint, StartPosition, Moved = Point, Toggle.Position, false
            end, function(Point)
                local Delta = Point - StartPoint
                if Delta.Magnitude > 4 then
                    Moved = true
                end
                Toggle.Position = StartPosition + UDim2.fromOffset(Delta.X, Delta.Y)
            end, function()
                if not Moved then
                    V:Toggle()
                end
            end)
        end

        --// Scale to the screen \\--
        -- The window is Size when it fits on screen, otherwise as big as fits (pages scroll).
        Window.DesignSize = Size
        Window.Size = Size
        function Window:Fit()
            local Room = V.ScreenSize() * 0.88 / V.Scale
            Window.Size = Vector2.new(math.floor(math.min(Size.X, Room.X)), math.floor(math.min(Size.Y, Room.Y)))
            Root.Size = UDim2.fromOffset(Window.Size.X, if Window.Minimized then TopHeight else Window.Size.Y)
        end

        V.AutoScaleEnabled = Info.AutoScale ~= false
        if V.AutoScaleEnabled then
            V:AutoScale()
        elseif Info.Scale then
            V:SetScale(Info.Scale)
        else
            Window:Fit()
        end
        -- Follow the usable screen area (rotation, resizing the Roblox window).
        V:Connect(Gui:GetPropertyChangedSignal("AbsoluteSize"), function()
            if V.AutoScaleEnabled then
                V:AutoScale()
            else
                Window:Fit()
            end
        end)

        function Window:Destroy()
            V:Unload()
        end

        return Window
    end
end
