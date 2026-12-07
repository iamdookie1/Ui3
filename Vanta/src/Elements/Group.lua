return function(V)
    local Methods = V.ContainerMethods
    local Slide = TweenInfo.new(0.28, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)

    function Methods:AddGroup(Info)
        if typeof(Info) ~= "table" then
            Info = { Title = Info }
        end
        local Parent = self

        local Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = Parent:NextOrder(),
            Size = UDim2.fromScale(1, 0),
            Parent = Parent.Content,
        })
        V.List(Holder, 0)

        local Header = V.Create("TextButton", {
            Size = UDim2.new(1, 0, 0, 24),
            Parent = Holder,
        })
        local Title = V.Create("TextLabel", {
            FontFace = "FontBold",
            Size = UDim2.new(1, -24, 1, 0),
            Text = tostring(Info.Title or Info.Name or "Group"),
            TextColor3 = "Label",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Header,
        })
        local Chevron = V.Icon("chevron-down", {
            AnchorPoint = Vector2.new(1, 0.5),
            ImageColor3 = "SubText",
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            Parent = Header,
        })

        local Drawer = V.Create("Frame", {
            BackgroundTransparency = 1,
            ClipsDescendants = true,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 0),
            Parent = Holder,
        })
        local Content = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Position = UDim2.fromOffset(1, 10),
            Size = UDim2.new(1, -2, 0, 0),
            Parent = Drawer,
        })
        V.List(Content, 12)

        local Group = setmetatable({
            Kind = Parent.Kind,
            Content = Content,
            Holder = Holder,
            Order = 0,
            SearchText = Parent.SearchText,
            Collapsed = Info.Collapsed == true,
            Container = Parent,
            Type = "Group",
        }, { __index = Methods })

        local Animating = false
        local function Height()
            return if Group.Collapsed then 0 else 10 + math.ceil(Content.AbsoluteSize.Y / V.Scale) + 2
        end

        function Group:Refresh()
            if not Animating then
                Drawer.Size = UDim2.new(1, 0, 0, Height())
            end
        end

        function Group:SetCollapsed(Collapsed, Instant)
            Group.Collapsed = Collapsed == true
            if Chevron then
                V.Tween(Chevron, { Rotation = if Group.Collapsed then -90 else 0 })
            end
            if Instant then
                Drawer.Size = UDim2.new(1, 0, 0, Height())
                return
            end
            Animating = true
            local Tween = V.Tween(Drawer, { Size = UDim2.new(1, 0, 0, Height()) }, Slide)
            Tween.Completed:Connect(function()
                Animating = false
                Group:Refresh()
            end)
        end

        function Group:Toggle()
            Group:SetCollapsed(not Group.Collapsed)
        end

        function Group:SetTitle(Text)
            Title.Text = tostring(Text)
        end

        function Group:SetVisible(Visible)
            Holder.Visible = Visible ~= false
            Parent:Refresh()
        end

        function Group:Destroy()
            for Flag, Element in V.Flags do
                if Element.Container == Group then
                    V.Flags[Flag] = nil
                end
            end
            Holder:Destroy()
        end

        Header.MouseButton1Click:Connect(function()
            if V:CanInteract() then
                Group:Toggle()
            end
        end)
        V.OnHover(Header, function()
            V.SetThemed(Title, "TextColor3", "Text")
        end, function()
            V.SetThemed(Title, "TextColor3", "Label")
        end)
        Content:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
            Group:Refresh()
        end)

        if Chevron and Group.Collapsed then
            Chevron.Rotation = -90
        end
        Group:Refresh()
        Parent:AddSearchText(Title.Text)
        Parent:Refresh()
        return Group
    end
end
