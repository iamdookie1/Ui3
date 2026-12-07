return function(V)
    local Methods = V.ContainerMethods

    function V.Switch(Parent)
        local Track = V.Create("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = "ToggleOff",
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(34, 18),
            Parent = Parent,
        })
        V.Corner(Track, UDim.new(1, 0))
        local Stroke = V.Stroke(Track, "ElementStroke")

        local Knob = V.Create("Frame", {
            AnchorPoint = Vector2.new(0, 0.5),
            BackgroundColor3 = "Knob",
            Position = UDim2.new(0, 3, 0.5, 0),
            Size = UDim2.fromOffset(12, 12),
            Parent = Track,
        })
        V.Corner(Knob, UDim.new(1, 0))

        local Switch = { Track = Track }
        function Switch:Set(Value, Instant)
            V.SetThemed(Track, "BackgroundColor3", if Value then "Accent" else "ToggleOff", Instant)
            V.SetThemed(Stroke, "Color", if Value then "Accent" else "ElementStroke", Instant)
            V.SetThemed(Knob, "BackgroundColor3", if Value then "AccentText" else "Knob", Instant)
            local Goal = UDim2.new(0, if Value then 34 - 15 else 3, 0.5, 0)
            if Instant then
                Knob.Position = Goal
            else
                V.Tween(Knob, { Position = Goal })
            end
        end
        return Switch
    end

    function V.Checkbox(Parent)
        local Box = V.Create("Frame", {
            AnchorPoint = Vector2.new(1, 0.5),
            BackgroundColor3 = "ToggleOff",
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(18, 18),
            Parent = Parent,
        })
        V.Corner(Box, 5)
        local Stroke = V.Stroke(Box, "ElementStroke")
        local Tick = V.Icon("check", {
            AnchorPoint = Vector2.new(0.5, 0.5),
            ImageColor3 = "AccentText",
            ImageTransparency = 1,
            Position = UDim2.fromScale(0.5, 0.5),
            Size = UDim2.fromOffset(12, 12),
            Parent = Box,
        })

        local Checkbox = { Track = Box }
        function Checkbox:Set(Value, Instant)
            V.SetThemed(Box, "BackgroundColor3", if Value then "Accent" else "ToggleOff", Instant)
            V.SetThemed(Stroke, "Color", if Value then "Accent" else "ElementStroke", Instant)
            if Tick then
                if Instant then
                    Tick.ImageTransparency = if Value then 0 else 1
                else
                    V.Tween(Tick, { ImageTransparency = if Value then 0 else 1 }, V.FastTween)
                end
            end
        end
        return Checkbox
    end

    function V.Bell(Parent, Name, Enabled)
        local Button = V.Create("ImageButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            ImageColor3 = "SubText",
            Position = UDim2.new(1, -44, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            Parent = Parent,
        })

        local Bell = { Button = Button, Enabled = Enabled == true }
        local function Show()
            V.SetIcon(Button, if Bell.Enabled then "bell-ring" else "bell")
            V.SetThemed(Button, "ImageColor3", if Bell.Enabled then "Text" else "SubText")
            Button.ImageTransparency = if Bell.Enabled then 0 else 0.2
        end
        Show()

        Button.MouseButton1Click:Connect(function()
            if not V:CanInteract() then
                return
            end
            Bell.Enabled = not Bell.Enabled
            Show()
            V:Notify({
                Title = Name,
                Content = if Bell.Enabled then "You'll get a notification when this changes." else "Notifications off.",
                Icon = if Bell.Enabled then "bell-ring" else "bell-off",
                Duration = 2,
            })
        end)

        function Bell:Set(Value)
            Bell.Enabled = Value == true
            Show()
        end

        function Bell:Announce(Value)
            if Bell.Enabled then
                V:Notify({
                    Title = Name,
                    Content = if Value then "Enabled" else "Disabled",
                    Icon = if Value then "toggle-right" else "toggle-left",
                    Duration = 2,
                })
            end
        end
        return Bell
    end

    function Methods:AddToggle(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Toggle = {
            Text = tostring(Info.Text or Info.Name or "Toggle"),
            Value = Info.Default == true,
            Callback = Info.Callback,
            Changed = Info.Changed,
            Disabled = Info.Disabled == true,
            Type = "Toggle",
        }

        local ShowBell = if Info.Bell ~= nil
            then Info.Bell == true
            else self.Kind == "Module" and Info.Style ~= "Checkbox" and Info.Checkbox ~= true
        local Height = if Info.Description then 34 else 22

        local Holder = V.Create("TextButton", {
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, Height),
            Parent = self.Content,
        })
        Toggle.Holder = Holder

        local IsCheckbox = Info.Style == "Checkbox" or Info.Checkbox == true
        local TextRight = (if ShowBell then 24 else 0) + (if IsCheckbox then 28 else 46)
        local Label = V.Create("TextLabel", {
            Size = UDim2.new(1, -TextRight, 0, 18),
            Position = UDim2.fromOffset(0, if Info.Description then 0 else 2),
            Text = Toggle.Text,
            TextColor3 = "Label",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })
        if Info.Description then
            V.Create("TextLabel", {
                Position = UDim2.fromOffset(0, 18),
                Size = UDim2.new(1, -TextRight, 0, 14),
                Text = tostring(Info.Description),
                TextColor3 = "SubText",
                TextSize = 11,
                TextTruncate = Enum.TextTruncate.AtEnd,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Holder,
            })
        end

        local Switch = if IsCheckbox then V.Checkbox(Holder) else V.Switch(Holder)
        local Bell = if ShowBell then V.Bell(Holder, Toggle.Text, Info.Notify) else nil
        if Bell and IsCheckbox then
            Bell.Button.Position = UDim2.new(1, -28, 0.5, 0)
        end

        function Toggle:SetValue(Value, Silent)
            Value = Value == true
            local Changed = Value ~= Toggle.Value
            Toggle.Value = Value
            Switch:Set(Value)
            if Changed and not Silent then
                if Bell then
                    Bell:Announce(Value)
                end
                Toggle:Fire()
            end
        end

        function Toggle:SetText(Text)
            Toggle.Text = tostring(Text)
            Label.Text = Toggle.Text
        end

        function Toggle:SetDisabled(Disabled)
            Toggle.Disabled = Disabled == true
            Holder.Active = not Toggle.Disabled
            Label.TextTransparency = if Toggle.Disabled then 0.6 else 0
            Switch.Track.BackgroundTransparency = if Toggle.Disabled then 0.5 else 0
        end

        function Toggle:Save()
            return Toggle.Value
        end
        function Toggle:Load(Value)
            Toggle:SetValue(Value == true)
        end

        Holder.MouseButton1Click:Connect(function()
            if not Toggle.Disabled and V:CanInteract() then
                Toggle:SetValue(not Toggle.Value)
            end
        end)
        V.OnHover(Holder, function()
            V.SetThemed(Label, "TextColor3", "Text")
        end, function()
            V.SetThemed(Label, "TextColor3", "Label")
        end)

        Switch:Set(Toggle.Value, true)
        if Toggle.Disabled then
            Toggle:SetDisabled(true)
        end
        V.Register(self, Toggle, Flag, Toggle.Text)
        self:Refresh()
        return Toggle
    end

    function Methods:AddCheckbox(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        Info.Style = "Checkbox"
        return self:AddToggle(Flag, Info)
    end
end
