-- Sliders: name and value on top, a thin track below with a fading fill and a round knob.
return function(V)
    local Methods = V.ContainerMethods

    -- Container:AddSlider(Flag, { Text, Min, Max, Default, Increment = 1, Suffix = "", Callback })
    function Methods:AddSlider(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Slider = {
            Text = tostring(Info.Text or Info.Name or "Slider"),
            Min = tonumber(Info.Min) or 0,
            Max = tonumber(Info.Max) or 100,
            Increment = tonumber(Info.Increment or Info.Rounding) or 1,
            Suffix = Info.Suffix or "",
            Callback = Info.Callback,
            Changed = Info.Changed,
            Disabled = Info.Disabled == true,
            Type = "Slider",
        }
        if Slider.Increment <= 0 then
            Slider.Increment = 1
        end
        Slider.Value = math.clamp(tonumber(Info.Default) or Slider.Min, Slider.Min, Slider.Max)

        local Holder = V.Create("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 34),
            Parent = self.Content,
        })
        Slider.Holder = Holder

        local Label = V.Create("TextLabel", {
            Size = UDim2.new(1, -70, 0, 16),
            Text = Slider.Text,
            TextColor3 = "Label",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })
        local ValueLabel = V.Create("TextLabel", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.fromOffset(70, 16),
            Text = "",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = Holder,
        })

        -- A taller invisible hitbox around the 4px track.
        local Hitbox = V.Create("TextButton", {
            AnchorPoint = Vector2.new(0, 1),
            Position = UDim2.fromScale(0, 1),
            Size = UDim2.new(1, 0, 0, 16),
            Parent = Holder,
        })
        local Track = V.Create("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "SliderTrack",
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.new(1, 0, 0, 4),
            Parent = Hitbox,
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
                NumberSequenceKeypoint.new(0, 0.65),
                NumberSequenceKeypoint.new(1, 0),
            }),
            Parent = Fill,
        })

        local Knob = V.Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = "Accent",
            Position = UDim2.fromScale(0, 0.5),
            Size = UDim2.fromOffset(10, 10),
            Parent = Track,
        })
        V.Corner(Knob, UDim.new(1, 0))

        local function Round(Value)
            local Steps = math.floor((Value - Slider.Min) / Slider.Increment + 0.5)
            Value = Slider.Min + Steps * Slider.Increment
            -- Trim float noise (0.30000000000000004).
            local Decimals = #(tostring(Slider.Increment):match("%.(%d+)") or "")
            return math.clamp(tonumber(string.format("%." .. Decimals .. "f", Value)), Slider.Min, Slider.Max)
        end

        local function Display(Instant)
            local Range = Slider.Max - Slider.Min
            local Alpha = if Range > 0 then (Slider.Value - Slider.Min) / Range else 0
            ValueLabel.Text = tostring(Slider.Value) .. Slider.Suffix
            local FillSize = UDim2.fromScale(Alpha, 1)
            local KnobPosition = UDim2.fromScale(Alpha, 0.5)
            if Instant then
                Fill.Size = FillSize
                Knob.Position = KnobPosition
            else
                V.Tween(Fill, { Size = FillSize }, V.FastTween)
                V.Tween(Knob, { Position = KnobPosition }, V.FastTween)
            end
        end

        function Slider:SetValue(Value, Silent)
            Value = Round(math.clamp(tonumber(Value) or Slider.Min, Slider.Min, Slider.Max))
            local Changed = Value ~= Slider.Value
            Slider.Value = Value
            Display()
            if Changed and not Silent then
                Slider:Fire()
            end
        end

        function Slider:SetMin(Value)
            Slider.Min = tonumber(Value) or Slider.Min
            Slider:SetValue(Slider.Value)
        end

        function Slider:SetMax(Value)
            Slider.Max = tonumber(Value) or Slider.Max
            Slider:SetValue(Slider.Value)
        end

        function Slider:SetText(Text)
            Slider.Text = tostring(Text)
            Label.Text = Slider.Text
        end

        function Slider:SetDisabled(Disabled)
            Slider.Disabled = Disabled == true
            Label.TextTransparency = if Slider.Disabled then 0.6 else 0
            Fill.BackgroundTransparency = if Slider.Disabled then 0.6 else 0
            Knob.BackgroundTransparency = if Slider.Disabled then 0.6 else 0
        end

        function Slider:Save()
            return Slider.Value
        end
        function Slider:Load(Value)
            Slider:SetValue(Value)
        end

        local function FromPoint(Point)
            local Width = Track.AbsoluteSize.X
            if Width <= 0 then
                return
            end
            local Alpha = math.clamp((Point.X - Track.AbsolutePosition.X) / Width, 0, 1)
            Slider:SetValue(Slider.Min + (Slider.Max - Slider.Min) * Alpha)
        end
        V.Drag(Hitbox, function(Point)
            if not Slider.Disabled then
                FromPoint(Point)
            end
        end, function(Point)
            if not Slider.Disabled then
                FromPoint(Point)
            end
        end)

        V.OnHover(Hitbox, function()
            V.Tween(Knob, { Size = UDim2.fromOffset(12, 12) }, V.FastTween)
        end, function()
            V.Tween(Knob, { Size = UDim2.fromOffset(10, 10) }, V.FastTween)
        end)

        Slider.Value = Round(Slider.Value)
        Display(true)
        if Slider.Disabled then
            Slider:SetDisabled(true)
        end
        V.Register(self, Slider, Flag, Slider.Text)
        self:Refresh()
        return Slider
    end
end
