-- Keybinds: name on the left, the key in a box on the right. Click the box, press a key.
return function(V)
    local Methods = V.ContainerMethods
    local UserInputService = V.Services.UserInputService

    local MouseNames = {
        [Enum.UserInputType.MouseButton2] = "MouseButton2",
        [Enum.UserInputType.MouseButton3] = "MouseButton3",
    }

    -- Container:AddKeybind(Flag, { Text, Default = "RightControl", Mode = "Toggle", Callback, ChangedCallback, Bind })
    -- Mode: "Toggle" (each press flips the state), "Hold" (on while held) or "Press" (just fires).
    -- Bind = a toggle or module: the key flips it.
    function Methods:AddKeybind(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local Default = Info.Default
        if typeof(Default) == "EnumItem" then
            Default = Default.Name
        end

        local Keybind = {
            Text = tostring(Info.Text or Info.Name or "Keybind"),
            Value = tostring(Default or "None"),
            Mode = Info.Mode or "Toggle",
            State = false,
            Callback = Info.Callback,
            ChangedCallback = Info.ChangedCallback,
            Bound = Info.Bind,
            Type = "Keybind",
        }

        local Holder = V.Create("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 30),
            Parent = self.Content,
        })
        Keybind.Holder = Holder

        V.Create("TextLabel", {
            Size = UDim2.new(1, -110, 1, 0),
            Text = Keybind.Text,
            TextColor3 = "Label",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        local Box = V.Create("TextButton", {
            AnchorPoint = Vector2.new(1, 0.5),
            AutomaticSize = Enum.AutomaticSize.X,
            BackgroundColor3 = "Element",
            BackgroundTransparency = 0,
            Position = UDim2.new(1, 0, 0.5, 0),
            Size = UDim2.fromOffset(0, 30),
            Text = Keybind.Value,
            TextSize = 12,
            Parent = Holder,
        })
        V.Corner(Box, 8)
        local Stroke = V.Stroke(Box, "ElementStroke")
        V.Padding(Box, 0, 0, 12, 12)
        V.Create("UISizeConstraint", { MinSize = Vector2.new(56, 30), Parent = Box })

        local Picking = false

        function Keybind:SetValue(Key, Silent)
            if typeof(Key) == "EnumItem" then
                Key = Key.Name
            end
            Keybind.Value = tostring(Key or "None")
            Box.Text = Keybind.Value
            if not Silent then
                V:SafeCall(Keybind.ChangedCallback, Keybind.Value)
                V:SafeCall(Keybind.Changed, Keybind.Value)
            end
        end

        function Keybind:GetState()
            return Keybind.State
        end

        -- Link the key to a toggle or module.
        function Keybind:Bind(Element)
            Keybind.Bound = Element
        end

        function Keybind:Save()
            return Keybind.Value
        end
        function Keybind:Load(Value)
            Keybind:SetValue(Value)
        end

        local function Matches(Input)
            if Keybind.Value == "None" then
                return false
            end
            if Input.UserInputType == Enum.UserInputType.Keyboard then
                return Input.KeyCode.Name == Keybind.Value
            end
            return MouseNames[Input.UserInputType] == Keybind.Value
        end

        local function SetState(State)
            Keybind.State = State
            V:SafeCall(Keybind.Callback, State)
        end

        Box.MouseButton1Click:Connect(function()
            if Picking or not V:CanInteract() then
                return
            end
            Picking = true
            Box.Text = "..."
            V.SetThemed(Stroke, "Color", "SubText")
        end)

        V:Connect(UserInputService.InputBegan, function(Input)
            if Picking then
                local Name
                if Input.UserInputType == Enum.UserInputType.Keyboard then
                    if Input.KeyCode == Enum.KeyCode.Escape then
                        Name = Keybind.Value -- cancel
                    elseif Input.KeyCode == Enum.KeyCode.Backspace or Input.KeyCode == Enum.KeyCode.Delete then
                        Name = "None"
                    else
                        Name = Input.KeyCode.Name
                    end
                elseif MouseNames[Input.UserInputType] then
                    Name = MouseNames[Input.UserInputType]
                else
                    return
                end
                Picking = false
                V.SetThemed(Stroke, "Color", "ElementStroke")
                -- Let this key press finish before it can trigger the bind.
                task.defer(Keybind.SetValue, Keybind, Name)
                return
            end

            if UserInputService:GetFocusedTextBox() or not Matches(Input) then
                return
            end
            if Keybind.Mode == "Hold" then
                SetState(true)
            elseif Keybind.Mode == "Press" then
                V:SafeCall(Keybind.Callback)
            else
                SetState(not Keybind.State)
            end
            if Keybind.Bound and Keybind.Bound.SetValue then
                Keybind.Bound:SetValue(not Keybind.Bound.Value)
            end
        end)

        V:Connect(UserInputService.InputEnded, function(Input)
            if Keybind.Mode == "Hold" and Keybind.State and Matches(Input) then
                SetState(false)
            end
        end)

        V.Register(self, Keybind, Flag, Keybind.Text)
        self:Refresh()
        return Keybind
    end
end
