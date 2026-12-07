-- Notifications: small cards that stack in a corner of the screen.
return function(V)
    V.NotifyPosition = "Bottom Right"
    V.NotifyPositions = { "Bottom Right", "Top Right", "Bottom Left", "Top Left" }

    local Holder, HolderList

    local function Place()
        local Top = V.NotifyPosition:find("Top") ~= nil
        local Left = V.NotifyPosition:find("Left") ~= nil
        Holder.AnchorPoint = Vector2.new(if Left then 0 else 1, if Top then 0 else 1)
        Holder.Position = UDim2.new(if Left then 0 else 1, if Left then 16 else -16, if Top then 0 else 1, if Top then 16 else -16)
        HolderList.VerticalAlignment = if Top then Enum.VerticalAlignment.Top else Enum.VerticalAlignment.Bottom
        HolderList.HorizontalAlignment = if Left then Enum.HorizontalAlignment.Left else Enum.HorizontalAlignment.Right
    end

    local function GetHolder()
        if Holder and Holder.Parent then
            return Holder
        end
        V.GetGui()
        -- Sized by its cards and scaled from the corner it's pinned to.
        Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(280, 0),
            ZIndex = 80,
            Parent = V.PopupLayer,
        })
        V.NewScale(Holder)
        HolderList = V.List(Holder, 8)
        Place()
        return Holder
    end

    function V:SetNotifyPosition(Position)
        if table.find(V.NotifyPositions, Position) then
            V.NotifyPosition = Position
            if Holder then
                Place()
            end
        end
    end

    local Order = 0
    local Shown = {} -- oldest first
    local MaxShown = 5

    -- V:Notify({ Title, Content, Duration = 4, Icon })  or  V:Notify("Title", "Content", Duration)
    function V:Notify(Info, Content, Duration)
        if typeof(Info) ~= "table" then
            Info = { Title = Info, Content = Content, Duration = Duration }
        end
        local Parent = GetHolder()
        Order += 1
        -- Newest closest to the screen edge.
        local Top = V.NotifyPosition:find("Top") ~= nil

        local Card = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundColor3 = "Card",
            BackgroundTransparency = 1,
            LayoutOrder = if Top then -Order else Order,
            Size = UDim2.fromOffset(280, 0),
            ZIndex = 81,
            Parent = Parent,
        })
        V.Corner(Card, 12)
        local CardStroke = V.Stroke(Card)
        CardStroke.Transparency = 1
        V.Padding(Card, 12, 14, 14, 14)

        local Body = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            ZIndex = 82,
            Parent = Card,
        })
        V.List(Body, 4)

        local TitleRow = V.Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            ZIndex = 82,
            Parent = Body,
        })
        local Icon = V.Icon(Info.Icon, {
            AnchorPoint = Vector2.new(0, 0.5),
            ImageColor3 = "Text",
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(16, 16),
            ZIndex = 83,
            Parent = TitleRow,
        })
        local Title = V.Create("TextLabel", {
            FontFace = "FontBold",
            Position = UDim2.fromOffset(Icon and 24 or 0, 0),
            Size = UDim2.new(1, Icon and -24 or 0, 1, 0),
            Text = tostring(Info.Title or "Notification"),
            TextSize = 14,
            TextTransparency = 1,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            ZIndex = 83,
            Parent = TitleRow,
        })

        local Text
        if Info.Content or Info.Description then
            Text = V.Create("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                LayoutOrder = 1,
                Size = UDim2.fromScale(1, 0),
                Text = tostring(Info.Content or Info.Description),
                TextColor3 = "SubText",
                TextSize = 12,
                TextTransparency = 1,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 83,
                Parent = Body,
            })
        end

        -- Time left, as a thin line along the bottom.
        local Bar = V.Create("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "Accent",
            BackgroundTransparency = 0.6,
            Position = UDim2.new(0, 0, 1, 8),
            Size = UDim2.new(1, 0, 0, 2),
            ZIndex = 83,
            Parent = Card,
        })
        V.Corner(Bar, 1)

        V.Tween(Card, { BackgroundTransparency = 0 })
        V.Tween(CardStroke, { Transparency = 0 })
        V.Tween(Title, { TextTransparency = 0 })
        if Text then
            V.Tween(Text, { TextTransparency = 0 })
        end

        local Notification = { Card = Card }
        local Closed = false
        function Notification:Close()
            if Closed then
                return
            end
            Closed = true
            local Index = table.find(Shown, Notification)
            if Index then
                table.remove(Shown, Index)
            end
            local Fade = V.Tween(Card, { BackgroundTransparency = 1 }, V.FastTween)
            V.Tween(CardStroke, { Transparency = 1 }, V.FastTween)
            V.Tween(Title, { TextTransparency = 1 }, V.FastTween)
            if Text then
                V.Tween(Text, { TextTransparency = 1 }, V.FastTween)
            end
            Bar.Visible = false
            Fade.Completed:Connect(function()
                Card:Destroy()
            end)
        end

        -- Too many at once: the oldest go first (fewer on short screens).
        table.insert(Shown, Notification)
        local Limit = if V.ScreenSize().Y < 500 then 3 else MaxShown
        while #Shown > Limit do
            Shown[1]:Close()
        end

        local Time = tonumber(Info.Duration or Info.Time) or 4
        V.Tween(Bar, { Size = UDim2.new(0, 0, 0, 2) }, TweenInfo.new(Time, Enum.EasingStyle.Linear))
        task.delay(Time, Notification.Close, Notification)
        return Notification
    end
end
