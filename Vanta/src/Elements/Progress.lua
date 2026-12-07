return function(V)
    local Methods = V.ContainerMethods

    function Methods:AddProgress(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Bar = {
            Text = tostring(Info.Text or Info.Name or "Progress"),
            Max = tonumber(Info.Max) or 100,
            Suffix = Info.Suffix,
            Percent = Info.Percent ~= false,
            Callback = Info.Callback,
            Changed = Info.Changed,
            Type = "Progress",
        }
        Bar.Value = math.clamp(tonumber(Info.Default or Info.Value) or 0, 0, Bar.Max)

        local Holder = V.Create("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 30),
            Parent = self.Content,
        })
        Bar.Holder = Holder

        local Label = V.Create("TextLabel", {
            Size = UDim2.new(1, -90, 0, 16),
            Text = Bar.Text,
            TextColor3 = "Label",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })
        local ValueLabel = V.Create("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.fromOffset(90, 16),
            Text = "",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = Holder,
        })

        local Track = V.Create("Frame", {
            AnchorPoint = Vector2.new(0, 1),
            BackgroundColor3 = "SliderTrack",
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 6),
            Parent = Holder,
        })
        V.Corner(Track, UDim.new(1, 0))
        local Fill = V.Create("Frame", {
            BackgroundColor3 = "Accent",
            Size = UDim2.fromScale(0, 1),
            Parent = Track,
        })
        V.Corner(Fill, UDim.new(1, 0))
        V.Create("UIGradient", {
            Transparency = NumberSequence.new({
                NumberSequenceKeypoint.new(0, 0.5),
                NumberSequenceKeypoint.new(1, 0),
            }),
            Parent = Fill,
        })

        local function Display(Instant)
            local Alpha = if Bar.Max > 0 then Bar.Value / Bar.Max else 0
            if Bar.Percent and not Bar.Suffix then
                ValueLabel.Text = tostring(math.floor(Alpha * 100 + 0.5)) .. "%"
            else
                ValueLabel.Text = tostring(Bar.Value) .. (Bar.Suffix or "") .. " / " .. tostring(Bar.Max) .. (Bar.Suffix or "")
            end
            local Goal = UDim2.fromScale(Alpha, 1)
            if Instant then
                Fill.Size = Goal
            else
                V.Tween(Fill, { Size = Goal })
            end
        end

        function Bar:SetValue(Value, Silent)
            local New = math.clamp(tonumber(Value) or 0, 0, Bar.Max)
            local Changed = New ~= Bar.Value
            Bar.Value = New
            Display()
            if Changed and not Silent then
                Bar:Fire()
            end
        end

        function Bar:Increment(Amount)
            Bar:SetValue(Bar.Value + (tonumber(Amount) or 1))
        end

        function Bar:SetMax(Max)
            Bar.Max = math.max(tonumber(Max) or Bar.Max, 0)
            Bar.Value = math.min(Bar.Value, Bar.Max)
            Display()
        end

        function Bar:SetText(Text)
            Bar.Text = tostring(Text)
            Label.Text = Bar.Text
        end

        Display(true)
        V.Register(self, Bar, Flag, Bar.Text)
        self:Refresh()
        return Bar
    end
end
