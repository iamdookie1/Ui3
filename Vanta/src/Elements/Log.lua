return function(V)
    local Methods = V.ContainerMethods
    local setclipboard = setclipboard or toclipboard or (Clipboard and Clipboard.set)

    function Methods:AddLog(Info)
        Info = Info or {}
        local Log = {
            Text = Info.Text or Info.Name,
            MaxLines = tonumber(Info.MaxLines) or 200,
            Timestamps = Info.Timestamps == true,
            Lines = {},
            Type = "Log",
        }

        local Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.fromScale(1, 0),
            Parent = self.Content,
        })
        V.List(Holder, 7)
        Log.Holder = Holder

        local Top = V.Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.new(1, 0, 0, 18),
            Parent = Holder,
        })
        V.Create("TextLabel", {
            Size = UDim2.new(1, -70, 1, 0),
            Text = tostring(Log.Text or ""),
            TextColor3 = "Label",
            TextSize = 13,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Top,
        })
        local CopyButton = V.Create("TextButton", {
            AnchorPoint = Vector2.new(1, 0),
            Position = UDim2.fromScale(1, 0),
            Size = UDim2.fromOffset(60, 18),
            Text = "Copy",
            TextColor3 = "SubText",
            TextSize = 12,
            TextXAlignment = Enum.TextXAlignment.Right,
            Visible = Info.Copy ~= false,
            Parent = Top,
        })
        Top.Visible = Log.Text ~= nil or Info.Copy ~= false

        local Box = V.Create("Frame", {
            BackgroundColor3 = "Element",
            LayoutOrder = 1,
            Size = UDim2.new(1, 0, 0, tonumber(Info.Height) or 150),
            Parent = Holder,
        })
        V.Corner(Box, 10)
        V.Stroke(Box, "ElementStroke")

        local Scroll = V.Create("ScrollingFrame", {
            ScrollBarThickness = 3,
            Size = UDim2.fromScale(1, 1),
            Parent = Box,
        })
        local Lines = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 0),
            Parent = Scroll,
        })
        V.Padding(Lines, 10, 10, 12, 12)
        V.List(Lines, 3)

        local Order = 0
        local function ScrollToEnd()
            task.defer(function()
                if Scroll.Parent then
                    Scroll.CanvasPosition = Vector2.new(0, math.max(0, Scroll.AbsoluteCanvasSize.Y - Scroll.AbsoluteWindowSize.Y))
                end
            end)
        end

        function Log:Log(Text, Color)
            Text = tostring(Text)
            if Log.Timestamps then
                Text = os.date("%H:%M:%S") .. "  " .. Text
            end
            Order += 1
            local Line = V.Create("TextLabel", {
                AutomaticSize = Enum.AutomaticSize.Y,
                FontFace = "FontMono",
                LayoutOrder = Order,
                RichText = false,
                Size = UDim2.fromScale(1, 0),
                Text = Text,
                TextColor3 = if typeof(Color) == "Color3" then Color else "Label",
                TextSize = 12,
                TextWrapped = true,
                TextXAlignment = Enum.TextXAlignment.Left,
                Parent = Lines,
            })
            table.insert(Log.Lines, { Text = Text, Label = Line })
            while #Log.Lines > Log.MaxLines do
                table.remove(Log.Lines, 1).Label:Destroy()
            end
            ScrollToEnd()
        end
        Log.Print = Log.Log
        Log.Add = Log.Log

        function Log:Clear()
            for _, Line in Log.Lines do
                Line.Label:Destroy()
            end
            table.clear(Log.Lines)
        end

        function Log:GetText()
            local Out = {}
            for _, Line in Log.Lines do
                table.insert(Out, Line.Text)
            end
            return table.concat(Out, "\n")
        end

        CopyButton.MouseButton1Click:Connect(function()
            if not V:CanInteract() then
                return
            end
            if typeof(setclipboard) == "function" then
                pcall(setclipboard, Log:GetText())
                V:Notify({ Title = "Copied", Content = #Log.Lines .. " lines copied.", Duration = 2 })
            else
                V:Notify({ Title = "Can't copy", Content = "Your executor has no clipboard.", Duration = 3 })
            end
        end)
        V.OnHover(CopyButton, function()
            V.SetThemed(CopyButton, "TextColor3", "Text")
        end, function()
            V.SetThemed(CopyButton, "TextColor3", "SubText")
        end)

        for _, Line in Info.Lines or {} do
            Log:Log(Line)
        end

        V.Register(self, Log, nil, tostring(Log.Text or ""))
        self:Refresh()
        return Log
    end
end
