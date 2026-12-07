-- Buttons: full width, outlined, text in the middle.
return function(V)
    local Methods = V.ContainerMethods

    -- Container:AddButton("Text", Callback) or AddButton({ Text, Callback, Confirm = true })
    -- Confirm = true asks for a second click before running.
    function Methods:AddButton(Info, Callback)
        if typeof(Info) ~= "table" then
            Info = { Text = Info, Callback = Callback }
        end
        local Button = {
            Text = tostring(Info.Text or Info.Name or "Button"),
            Callback = Info.Callback or Info.Func,
            Disabled = Info.Disabled == true,
            Type = "Button",
        }

        local Holder = V.Create("TextButton", {
            BackgroundColor3 = "Element",
            BackgroundTransparency = 0,
            ClipsDescendants = true,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 34),
            Parent = self.Content,
        })
        V.Corner(Holder, 10)
        local Stroke = V.Stroke(Holder, "ElementStroke")
        Button.Holder = Holder

        local Label = V.Create("TextLabel", {
            Size = UDim2.fromScale(1, 1),
            Text = Button.Text,
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            Parent = Holder,
        })
        V.Padding(Label, 0, 0, 10, 10)

        local Armed = false
        local function Reset()
            Armed = false
            Label.Text = Button.Text
        end

        function Button:SetText(Text)
            Button.Text = tostring(Text)
            if not Armed then
                Label.Text = Button.Text
            end
        end

        function Button:SetDisabled(Disabled)
            Button.Disabled = Disabled == true
            Holder.Active = not Button.Disabled
            Label.TextTransparency = if Button.Disabled then 0.6 else 0
        end

        function Button:Press()
            V:SafeCall(Button.Callback)
        end

        V.OnHover(Holder, function()
            if not Button.Disabled then
                V.SetThemed(Holder, "BackgroundColor3", "ElementHover")
                V.SetThemed(Stroke, "Color", "SubText")
            end
        end, function()
            V.SetThemed(Holder, "BackgroundColor3", "Element")
            V.SetThemed(Stroke, "Color", "ElementStroke")
        end)

        Holder.MouseButton1Click:Connect(function()
            if Button.Disabled or not V:CanInteract() then
                return
            end
            if Info.Confirm and not Armed then
                Armed = true
                Label.Text = "Click again to confirm"
                task.delay(2.5, function()
                    if Armed then
                        Reset()
                    end
                end)
                return
            end
            Reset()
            -- A quick press: the label dips and comes back.
            Label.TextTransparency = 0.5
            V.Tween(Label, { TextTransparency = 0 })
            Button:Press()
        end)

        if Button.Disabled then
            Button:SetDisabled(true)
        end
        V.Register(self, Button, nil, Button.Text)
        self:Refresh()
        return Button
    end

    -- Container:AddButtonRow({ { Text, Callback }, ... }) - buttons side by side, sharing the width.
    function Methods:AddButtonRow(Buttons)
        local Gap = 8
        local Row = V.Create("Frame", {
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 34),
            Parent = self.Content,
        })
        V.List(Row, Gap, Enum.FillDirection.Horizontal)

        -- The buttons are built into the row as if it were a container.
        local Inner = setmetatable({
            Content = Row,
            Kind = self.Kind,
            Order = 0,
            SearchText = self.SearchText,
            Refresh = function() end,
        }, { __index = Methods })

        local Count = #Buttons
        local Made = {}
        for _, Info in Buttons do
            local Button = Inner:AddButton(Info)
            Button.Holder.Size = UDim2.new(1 / Count, -Gap * (Count - 1) / Count, 1, 0)
            table.insert(Made, Button)
        end

        local Group = { Holder = Row, Buttons = Made, Type = "ButtonRow" }
        V.Register(self, Group)
        self:Refresh()
        return Group
    end
end
