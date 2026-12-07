return function(V)
    local Methods = V.ContainerMethods

    local RowHeight = 28
    local MaxRows = 7

    local Players = V.Services.Players

    local function PlayerNames(ExcludeSelf)
        local Names = {}
        for _, Player in Players:GetPlayers() do
            if not (ExcludeSelf and Player == V.LocalPlayer) then
                table.insert(Names, Player.Name)
            end
        end
        table.sort(Names, function(A, B)
            return A:lower() < B:lower()
        end)
        return Names
    end

    function Methods:AddDropdown(Flag, Info)
        Flag, Info = V.Args(Flag, Info)
        local PlayerList = Info.SpecialType == "Player" or Info.Players == true
        if PlayerList then
            Info.Values = PlayerNames(Info.ExcludeLocalPlayer)
            if Info.AllowNone == nil then
                Info.AllowNone = true
            end
            if Info.Searchable == nil then
                Info.Searchable = true
            end
        end
        local Dropdown = {
            Text = Info.Text or Info.Name,
            Values = table.clone(Info.Values or Info.Options or {}),
            Multi = Info.Multi == true,
            AllowNone = Info.AllowNone == true,
            Callback = Info.Callback,
            Changed = Info.Changed,
            Disabled = Info.Disabled == true,
            Type = "Dropdown",
        }
        Dropdown.Value = if Dropdown.Multi then {} else nil

        local Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.fromScale(1, 0),
            Parent = self.Content,
        })
        V.List(Holder, 7)
        Dropdown.Holder = Holder

        local Label = V.Create("TextLabel", {
            Size = UDim2.new(1, 0, 0, 16),
            Text = tostring(Dropdown.Text or ""),
            TextColor3 = "Label",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = Dropdown.Text ~= nil,
            Parent = Holder,
        })

        local Box = V.Create("TextButton", {
            BackgroundColor3 = "Element",
            BackgroundTransparency = 0,
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, 36),
            Parent = Holder,
        })
        V.Corner(Box, 10)
        local BoxStroke = V.Stroke(Box, "ElementStroke")

        local ValueLabel = V.Create("TextLabel", {
            Position = UDim2.fromOffset(14, 0),
            Size = UDim2.new(1, -46, 1, 0),
            Text = "",
            TextSize = 13,
            TextTruncate = Enum.TextTruncate.AtEnd,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Box,
        })
        local Chevron = V.Icon("chevron-down", {
            AnchorPoint = Vector2.new(1, 0.5),
            ImageColor3 = "SubText",
            Position = UDim2.new(1, -12, 0.5, 0),
            Size = UDim2.fromOffset(16, 16),
            Parent = Box,
        })

        local Popup = V.NewPopup(200, 100)
        Popup:SetAttribute("AlignLeft", true)
        V.Padding(Popup, 6)
        V.List(Popup, 6)

        local Search
        if Info.Searchable or #Dropdown.Values > 10 then
            Search = V.Create("TextBox", {
                BackgroundColor3 = "Element",
                BackgroundTransparency = 0,
                PlaceholderText = "Search...",
                Size = UDim2.new(1, 0, 0, 28),
                Text = "",
                TextSize = 12,
                TextXAlignment = Enum.TextXAlignment.Left,
                ZIndex = 61,
                Parent = Popup,
            })
            V.Corner(Search, 8)
            V.Stroke(Search, "ElementStroke")
            V.Padding(Search, 0, 0, 10, 10)
        end

        local List = V.Create("ScrollingFrame", {
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, RowHeight),
            ZIndex = 61,
            Parent = Popup,
        })
        V.List(List, 2)

        local Rows = {}

        local function IsPicked(Value)
            if Dropdown.Multi then
                return table.find(Dropdown.Value, Value) ~= nil
            end
            return Dropdown.Value == Value
        end

        local function Display()
            local Text
            if Dropdown.Multi then
                local Picked = {}
                for _, Value in Dropdown.Values do
                    if IsPicked(Value) then
                        table.insert(Picked, tostring(Value))
                    end
                end
                Text = table.concat(Picked, ", ")
            else
                Text = if Dropdown.Value ~= nil then tostring(Dropdown.Value) else ""
            end
            ValueLabel.Text = if Text == "" then "None" else Text
            V.SetThemed(ValueLabel, "TextColor3", if Text == "" then "Muted" else "Text", true)

            for _, Row in Rows do
                local Picked = IsPicked(Row.Value)
                V.SetThemed(Row.Label, "TextColor3", if Picked then "Text" else "Label", true)
                if Row.Check then
                    Row.Check.Visible = Picked
                end
            end
        end

        local function Resize()
            local Shown = 0
            for _, Row in Rows do
                if Row.Button.Visible then
                    Shown += 1
                end
            end
            local Count = math.clamp(Shown, 1, MaxRows)
            local ListHeight = Count * RowHeight + (Count - 1) * 2
            List.Size = UDim2.new(1, 0, 0, ListHeight)
            local Width = math.floor(Box.AbsoluteSize.X / V.Scale)
            Popup.Size = UDim2.fromOffset(Width, ListHeight + 12 + (if Search then 34 else 0))
        end

        local function Filter()
            local Query = if Search then Search.Text:lower() else ""
            for _, Row in Rows do
                Row.Button.Visible = Query == "" or tostring(Row.Value):lower():find(Query, 1, true) ~= nil
            end
            Resize()
        end

        local function Pick(Value)
            if Dropdown.Disabled or not V:CanInteract() then
                return
            end
            if Dropdown.Multi then
                local Index = table.find(Dropdown.Value, Value)
                if Index then
                    table.remove(Dropdown.Value, Index)
                else
                    table.insert(Dropdown.Value, Value)
                end
            elseif Dropdown.Value == Value then
                if not Dropdown.AllowNone then
                    V.ClosePopup()
                    return
                end
                Dropdown.Value = nil
            else
                Dropdown.Value = Value
            end
            Display()
            Dropdown:Fire()
            if not Dropdown.Multi then
                V.ClosePopup()
            end
        end

        local function Build()
            for _, Row in Rows do
                Row.Button:Destroy()
            end
            table.clear(Rows)

            for Order, Value in Dropdown.Values do
                local Button = V.Create("TextButton", {
                    BackgroundColor3 = "ElementHover",
                    BackgroundTransparency = 1,
                    LayoutOrder = Order,
                    Size = UDim2.new(1, -4, 0, RowHeight),
                    ZIndex = 62,
                    Parent = List,
                })
                V.Corner(Button, 7)
                local TextX = 10
                if PlayerList then
                    local Player = Players:FindFirstChild(tostring(Value))
                    local Avatar = V.Create("ImageLabel", {
                        AnchorPoint = Vector2.new(0, 0.5),
                        BackgroundColor3 = "ElementHover",
                        BackgroundTransparency = 0,
                        Image = if Player
                            then "rbxthumb://type=AvatarHeadShot&id=" .. tostring(Player.UserId) .. "&w=48&h=48"
                            else "",
                        Position = UDim2.new(0, 8, 0.5, 0),
                        Size = UDim2.fromOffset(20, 20),
                        ZIndex = 63,
                        Parent = Button,
                    })
                    V.Corner(Avatar, UDim.new(1, 0))
                    TextX = 36
                end
                local RowLabel = V.Create("TextLabel", {
                    Position = UDim2.fromOffset(TextX, 0),
                    Size = UDim2.new(1, -TextX - 26, 1, 0),
                    Text = tostring(Value),
                    TextColor3 = "Label",
                    TextSize = 13,
                    TextTruncate = Enum.TextTruncate.AtEnd,
                    TextXAlignment = Enum.TextXAlignment.Left,
                    ZIndex = 63,
                    Parent = Button,
                })
                local Check = V.Icon("check", {
                    AnchorPoint = Vector2.new(1, 0.5),
                    ImageColor3 = "Text",
                    Position = UDim2.new(1, -8, 0.5, 0),
                    Size = UDim2.fromOffset(14, 14),
                    Visible = false,
                    ZIndex = 63,
                    Parent = Button,
                })

                V.OnHover(Button, function()
                    V.Tween(Button, { BackgroundTransparency = 0 }, V.FastTween)
                end, function()
                    V.Tween(Button, { BackgroundTransparency = 1 }, V.FastTween)
                end)
                Button.MouseButton1Click:Connect(function()
                    Pick(Value)
                end)

                table.insert(Rows, { Button = Button, Label = RowLabel, Check = Check, Value = Value })
            end
            Filter()
            Display()
        end

        local function Prune()
            if Dropdown.Multi then
                for Index = #Dropdown.Value, 1, -1 do
                    if not table.find(Dropdown.Values, Dropdown.Value[Index]) then
                        table.remove(Dropdown.Value, Index)
                    end
                end
            elseif Dropdown.Value ~= nil and not table.find(Dropdown.Values, Dropdown.Value) then
                Dropdown.Value = nil
            end
        end

        function Dropdown:SetValue(Value, Silent)
            if Dropdown.Multi then
                local Picked = {}
                for _, Entry in (if typeof(Value) == "table" then Value else { Value }) do
                    if table.find(Dropdown.Values, Entry) and not table.find(Picked, Entry) then
                        table.insert(Picked, Entry)
                    end
                end
                Dropdown.Value = Picked
            elseif Value == nil or table.find(Dropdown.Values, Value) then
                Dropdown.Value = Value
            end
            Display()
            if not Silent then
                Dropdown:Fire()
            end
        end

        function Dropdown:SetValues(Values)
            Dropdown.Values = table.clone(Values or {})
            Prune()
            Build()
        end
        Dropdown.Refresh = Dropdown.SetValues

        function Dropdown:AddValue(Value)
            if not table.find(Dropdown.Values, Value) then
                table.insert(Dropdown.Values, Value)
                Build()
            end
        end

        function Dropdown:RemoveValue(Value)
            local Index = table.find(Dropdown.Values, Value)
            if Index then
                table.remove(Dropdown.Values, Index)
                Prune()
                Build()
            end
        end

        function Dropdown:SetText(Text)
            Dropdown.Text = Text
            Label.Text = tostring(Text or "")
            Label.Visible = Text ~= nil
        end

        function Dropdown:SetDisabled(Disabled)
            Dropdown.Disabled = Disabled == true
            ValueLabel.TextTransparency = if Dropdown.Disabled then 0.6 else 0
            if Dropdown.Disabled and V.IsPopupOpen(Popup) then
                V.ClosePopup()
            end
        end

        function Dropdown:Save()
            return Dropdown.Value
        end
        function Dropdown:Load(Value)
            Dropdown:SetValue(Value)
        end

        local function OnClose()
            V.SetThemed(BoxStroke, "Color", "ElementStroke")
            if Chevron then
                V.Tween(Chevron, { Rotation = 0 })
            end
            if Search and Search.Text ~= "" then
                Search.Text = ""
            end
        end

        Box.MouseButton1Click:Connect(function()
            if Dropdown.Disabled or not V:CanInteract() then
                return
            end
            if V.IsPopupOpen(Popup) then
                V.ClosePopup()
                return
            end
            Resize()
            V.OpenPopup(Popup, Box, OnClose)
            V.SetThemed(BoxStroke, "Color", "SubText")
            if Chevron then
                V.Tween(Chevron, { Rotation = 180 })
            end
        end)
        V.OnHover(Box, function()
            V.SetThemed(Box, "BackgroundColor3", "ElementHover")
        end, function()
            V.SetThemed(Box, "BackgroundColor3", "Element")
        end)
        if Search then
            Search:GetPropertyChangedSignal("Text"):Connect(Filter)
        end

        local Default = Info.Default
        if typeof(Default) == "number" and Dropdown.Values[Default] ~= nil then
            Default = Dropdown.Values[Default]
        end
        if Default ~= nil then
            Dropdown:SetValue(Default, true)
        end
        Build()
        if Dropdown.Disabled then
            Dropdown:SetDisabled(true)
        end
        if PlayerList then
            local function Refresh()
                if Holder.Parent then
                    Dropdown:SetValues(PlayerNames(Info.ExcludeLocalPlayer))
                end
            end
            V:Connect(Players.PlayerAdded, Refresh)
            V:Connect(Players.PlayerRemoving, function()
                task.defer(Refresh)
            end)
        end

        V.Register(self, Dropdown, Flag, tostring(Dropdown.Text or ""))
        self:Refresh()
        return Dropdown
    end
end
