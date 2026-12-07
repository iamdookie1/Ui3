-- Text inputs: name above, a box to type in.
return function(V)
    local Methods = V.ContainerMethods

    -- Container:AddInput(Flag, { Text, Default, Placeholder, Numeric, Finished = true, Callback })
    -- Finished = true runs the callback when you press enter / click away, not on every letter.
    function Methods:AddInput(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Input = {
            Text = Info.Text or Info.Name,
            Value = tostring(Info.Default or ""),
            Numeric = Info.Numeric == true,
            Finished = Info.Finished ~= false,
            Callback = Info.Callback,
            Changed = Info.Changed,
            Type = "Input",
        }

        local Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.fromScale(1, 0),
            Parent = self.Content,
        })
        V.List(Holder, 7)
        Input.Holder = Holder

        local Label = V.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            Text = tostring(Input.Text or ""),
            TextColor3 = "Label",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = Input.Text ~= nil,
            Parent = Holder,
        })

        local Frame = V.Create("Frame", {
            BackgroundColor3 = "Element",
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 36),
            Parent = Holder,
        })
        V.Corner(Frame, 10)
        local Stroke = V.Stroke(Frame, "ElementStroke")

        local Box = V.Create("TextBox", {
            PlaceholderText = tostring(Info.Placeholder or ""),
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.new(1, -28, 1, 0),
            Text = Input.Value,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Frame,
        })

        local function Clean(Text)
            if Input.Numeric and Text ~= "" and Text ~= "-" and Text ~= "." then
                local Number = tonumber(Text)
                if not Number then
                    return Input.Value
                end
            end
            if Info.MaxLength and #Text > Info.MaxLength then
                return Text:sub(1, Info.MaxLength)
            end
            return Text
        end

        function Input:SetValue(Text, Silent)
            Text = Clean(tostring(Text or ""))
            local Changed = Text ~= Input.Value
            Input.Value = Text
            if Box.Text ~= Text then
                Box.Text = Text
            end
            if Changed and not Silent then
                Input:Fire()
            end
        end

        function Input:SetText(Text)
            Input.Text = Text
            Label.Text = tostring(Text or "")
            Label.Visible = Text ~= nil
        end

        function Input:SetPlaceholder(Text)
            Box.PlaceholderText = tostring(Text or "")
        end

        function Input:Save()
            return Input.Value
        end
        function Input:Load(Value)
            Input:SetValue(Value)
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
            V.SetThemed(Stroke, "Color", "SubText")
        end)
        Box.FocusLost:Connect(function()
            V.SetThemed(Stroke, "Color", "ElementStroke")
            if Input.Finished then
                Input:SetValue(Box.Text)
            end
        end)

        V.Register(self, Input, Flag, tostring(Input.Text or ""))
        self:Refresh()
        return Input
    end
end
