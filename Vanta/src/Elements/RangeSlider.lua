return function(V)
    local Methods = V.ContainerMethods

    function Methods:AddRangeSlider(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Default = Info.Default or {}
        local Slider = {
            Text = tostring(Info.Text or Info.Name or "Range"),
            Min = tonumber(Info.Min) or 0,
            Max = tonumber(Info.Max) or 100,
            Increment = tonumber(Info.Increment or Info.Rounding) or 1,
            Suffix = Info.Suffix or "",
            Callback = Info.Callback,
            Changed = Info.Changed,
            Disabled = Info.Disabled == true,
            Type = "RangeSlider",
        }
        if Slider.Increment <= 0 then
            Slider.Increment = 1
        end
        Slider.Value = {
            Min = math.clamp(tonumber(Default.Min or Default[1]) or Slider.Min, Slider.Min, Slider.Max),
            Max = math.clamp(tonumber(Default.Max or Default[2]) or Slider.Max, Slider.Min, Slider.Max),
        }

        local Holder = V.Create("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 34),
            Parent = self.Content,
        })
        Slider.Holder = Holder

        local Label = V.Create("TextLabel", {
            Size = UDim2.new(1, -110, 0, 16),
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
            Size = UDim2.fromOffset(110, 16),
            Text = "",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            Parent = Holder,
        })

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

        local function Knob()
            local Frame = V.Create("Frame", {
                AnchorPoint = Vector2.new(0.5, 0.5),
                BackgroundColor3 = "Accent",
                Position = UDim2.fromScale(0, 0.5),
                Size = UDim2.fromOffset(10, 10),
                ZIndex = 2,
                Parent = Track,
            })
            V.Corner(Frame, UDim.new(1, 0))
            return Frame
        end
        local LowKnob, HighKnob = Knob(), Knob()

        local Decimals = #(tostring(Slider.Increment):match("%.(%d+)") or "")
        local function Round(Value)
            local Steps = math.floor((Value - Slider.Min) / Slider.Increment + 0.5)
            Value = Slider.Min + Steps * Slider.Increment
            return math.clamp(tonumber(string.format("%." .. Decimals .. "f", Value)), Slider.Min, Slider.Max)
        end

        local function Alpha(Value)
            local Range = Slider.Max - Slider.Min
            return if Range > 0 then (Value - Slider.Min) / Range else 0
        end

        local function Display(Instant)
            local Low, High = Alpha(Slider.Value.Min), Alpha(Slider.Value.Max)
            ValueLabel.Text = tostring(Slider.Value.Min) .. Slider.Suffix .. " - " .. tostring(Slider.Value.Max) .. Slider.Suffix
            local Goals = {
                [Fill] = { Position = UDim2.fromScale(Low, 0), Size = UDim2.fromScale(High - Low, 1) },
                [LowKnob] = { Position = UDim2.fromScale(Low, 0.5) },
                [HighKnob] = { Position = UDim2.fromScale(High, 0.5) },
            }
            for Object, Goal in Goals do
                if Instant then
                    for Key, Value in Goal do
                        Object[Key] = Value
                    end
                else
                    V.Tween(Object, Goal, V.FastTween)
                end
            end
        end

        function Slider:SetValue(Value, Silent)
            if typeof(Value) ~= "table" then
                return
            end
            local Low = Round(tonumber(Value.Min or Value[1]) or Slider.Min)
            local High = Round(tonumber(Value.Max or Value[2]) or Slider.Max)
            if Low > High then
                Low, High = High, Low
            end
            local Changed = Low ~= Slider.Value.Min or High ~= Slider.Value.Max
            Slider.Value = { Min = Low, Max = High }
            Display()
            if Changed and not Silent then
                Slider:Fire()
            end
        end

        function Slider:SetText(Text)
            Slider.Text = tostring(Text)
            Label.Text = Slider.Text
        end

        function Slider:SetDisabled(Disabled)
            Slider.Disabled = Disabled == true
            Label.TextTransparency = if Slider.Disabled then 0.6 else 0
            Fill.BackgroundTransparency = if Slider.Disabled then 0.6 else 0
        end

        function Slider:Save()
            return { Slider.Value.Min, Slider.Value.Max }
        end
        function Slider:Load(Value)
            Slider:SetValue(Value)
        end

        local Dragging = "Min"
        local function ValueAt(Point)
            local Width = Track.AbsoluteSize.X
            if Width <= 0 then
                return nil
            end
            local A = math.clamp((Point.X - Track.AbsolutePosition.X) / Width, 0, 1)
            return Slider.Min + (Slider.Max - Slider.Min) * A
        end
        V.Drag(Hitbox, function(Point)
            local Value = ValueAt(Point)
            if Slider.Disabled or not Value then
                return
            end
            Dragging = if math.abs(Value - Slider.Value.Min) <= math.abs(Value - Slider.Value.Max) then "Min" else "Max"
            if Slider.Value.Min == Slider.Value.Max then
                Dragging = if Value < Slider.Value.Min then "Min" else "Max"
            end
            local New = table.clone(Slider.Value)
            New[Dragging] = Value
            Slider:SetValue(New)
        end, function(Point)
            local Value = ValueAt(Point)
            if Slider.Disabled or not Value then
                return
            end
            local New = table.clone(Slider.Value)
            if Dragging == "Min" then
                New.Min = math.min(Value, New.Max)
            else
                New.Max = math.max(Value, New.Min)
            end
            Slider:SetValue(New)
        end)

        Slider.Value = { Min = Round(math.min(Slider.Value.Min, Slider.Value.Max)), Max = Round(math.max(Slider.Value.Min, Slider.Value.Max)) }
        Display(true)
        if Slider.Disabled then
            Slider:SetDisabled(true)
        end
        V.Register(self, Slider, Flag, Slider.Text)
        self:Refresh()
        return Slider
    end
end
