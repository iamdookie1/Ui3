-- Color pickers: name on the left, a swatch on the right that opens a picker.
return function(V)
    local Methods = V.ContainerMethods

    local SaturationMap = "rbxassetid://4155801252" -- white -> color, fading to black
    local HueKeys = {}
    for Index = 0, 6 do
        table.insert(HueKeys, ColorSequenceKeypoint.new(Index / 6, Color3.fromHSV((Index / 6) % 1, 1, 1)))
    end
    local HueSequence = ColorSequence.new(HueKeys)

    -- Container:AddColorPicker(Flag, { Text, Default = Color3, Callback })
    function Methods:AddColorPicker(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Picker = {
            Text = tostring(Info.Text or Info.Name or "Color"),
            Value = Info.Default or Color3.new(1, 1, 1),
            Callback = Info.Callback,
            Changed = Info.Changed,
            Type = "ColorPicker",
        }
        local H, S, Va = Picker.Value:ToHSV()

        local Holder = V.Create("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 26),
            Parent = self.Content,
        })
        Picker.Holder = Holder

        V.Create("TextLabel", {
            Size = UDim2.new(1, -60, 1, 0),
            Text = Picker.Text,
            TextColor3 = "Label",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        local Swatch = V.Create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = Picker.Value,
            BackgroundTransparency = 0,
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(46, 18),
            Parent = Holder,
        })
        V.Corner(Swatch, 6)
        local SwatchStroke = V.Stroke(Swatch, "ElementStroke")

        --// Picker popup \\--
        local Popup = V.NewPopup(216, 198)

        local Field = V.Create("TextButton", {
            BackgroundColor3 = Color3.fromHSV(H, 1, 1),
            BackgroundTransparency = 0,
            Position = UDim2.fromOffset(10, 10),
            Size = UDim2.fromOffset(196, 120),
            ZIndex = 61,
            Parent = Popup,
        })
        V.Corner(Field, 6)
        local Map = V.Create("ImageLabel", {
            Image = SaturationMap,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 62,
            Parent = Field,
        })
        V.Corner(Map, 6)
        local FieldCursor = V.Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundTransparency = 1,
            Size = UDim2.fromOffset(10, 10),
            ZIndex = 63,
            Parent = Field,
        })
        V.Corner(FieldCursor, UDim.new(1, 0))
        V.Create("UIStroke", { Color = Color3.new(1, 1, 1), Thickness = 2, Parent = FieldCursor })

        local HueBar = V.Create("TextButton", {
            BackgroundColor3 = Color3.new(1, 1, 1),
            BackgroundTransparency = 0,
            Position = UDim2.fromOffset(10, 140),
            Size = UDim2.fromOffset(196, 10),
            ZIndex = 61,
            Parent = Popup,
        })
        V.Corner(HueBar, UDim.new(1, 0))
        V.Create("UIGradient", { Color = HueSequence, Parent = HueBar })
        local HueCursor = V.Create("Frame", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            BackgroundColor3 = Color3.new(1, 1, 1),
            Position = UDim2.fromScale(H, 0.5),
            Size = UDim2.fromOffset(4, 14),
            ZIndex = 62,
            Parent = HueBar,
        })
        V.Corner(HueCursor, UDim.new(1, 0))

        local Hex = V.Create("TextBox", {
            BackgroundColor3 = "Element",
            BackgroundTransparency = 0,
            Position = UDim2.fromOffset(10, 160),
            Size = UDim2.fromOffset(196, 28),
            Text = "",
            TextSize = 12,
            ZIndex = 61,
            Parent = Popup,
        })
        V.Corner(Hex, 7)
        V.Stroke(Hex, "ElementStroke")

        local function Display()
            Field.BackgroundColor3 = Color3.fromHSV(H, 1, 1)
            FieldCursor.Position = UDim2.fromScale(S, 1 - Va)
            HueCursor.Position = UDim2.fromScale(H, 0.5)
            Swatch.BackgroundColor3 = Picker.Value
            Hex.Text = "#" .. Picker.Value:ToHex():upper()
        end

        local function Apply(Silent)
            Picker.Value = Color3.fromHSV(H, S, Va)
            Display()
            if not Silent then
                Picker:Fire()
            end
        end

        function Picker:SetValue(Color, Silent)
            if typeof(Color) == "string" then
                local Ok, Parsed = pcall(Color3.fromHex, Color)
                Color = if Ok then Parsed else nil
            end
            if typeof(Color) ~= "Color3" then
                return
            end
            H, S, Va = Color:ToHSV()
            Picker.Value = Color
            Display()
            if not Silent then
                Picker:Fire()
            end
        end

        function Picker:Save()
            return Picker.Value:ToHex()
        end
        function Picker:Load(Value)
            Picker:SetValue(Value)
        end

        V.Drag(Field, function(Point)
            S = math.clamp((Point.X - Field.AbsolutePosition.X) / Field.AbsoluteSize.X, 0, 1)
            Va = 1 - math.clamp((Point.Y - Field.AbsolutePosition.Y) / Field.AbsoluteSize.Y, 0, 1)
            Apply()
        end, function(Point)
            S = math.clamp((Point.X - Field.AbsolutePosition.X) / Field.AbsoluteSize.X, 0, 1)
            Va = 1 - math.clamp((Point.Y - Field.AbsolutePosition.Y) / Field.AbsoluteSize.Y, 0, 1)
            Apply()
        end)
        local function HueFrom(Point)
            H = math.clamp((Point.X - HueBar.AbsolutePosition.X) / HueBar.AbsoluteSize.X, 0, 1)
            Apply()
        end
        V.Drag(HueBar, HueFrom, HueFrom)

        Hex.FocusLost:Connect(function()
            local Ok, Color = pcall(Color3.fromHex, (Hex.Text:gsub("#", "")))
            if Ok and Color then
                Picker:SetValue(Color)
            else
                Display()
            end
        end)

        Swatch.MouseButton1Click:Connect(function()
            if not V:CanInteract() then
                return
            end
            if V.IsPopupOpen(Popup) then
                V.ClosePopup()
                return
            end
            V.OpenPopup(Popup, Swatch, function()
                V.SetThemed(SwatchStroke, "Color", "ElementStroke")
            end)
            V.SetThemed(SwatchStroke, "Color", "SubText")
        end)

        Display()
        V.Register(self, Picker, Flag, Picker.Text)
        self:Refresh()
        return Picker
    end
end
