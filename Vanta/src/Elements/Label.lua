-- Labels, paragraphs and dividers.
return function(V)
    local Methods = V.ContainerMethods

    -- Container:AddLabel("Text") or AddLabel({ Text, Wrap = true, Color = "SubText" })
    function Methods:AddLabel(Info)
        if typeof(Info) ~= "table" then
            Info = { Text = Info }
        end
        local Label = { Text = tostring(Info.Text or ""), Type = "Label" }

        Label.Holder = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.new(1, 0, 0, 18),
            Text = Label.Text,
            TextColor3 = Info.Color or "Label",
            TextSize = 13,
            TextWrapped = Info.Wrap ~= false,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = self.Content,
        })

        function Label:SetText(Text)
            Label.Text = tostring(Text)
            Label.Holder.Text = Label.Text
        end

        V.Register(self, Label, nil, Label.Text)
        self:Refresh()
        return Label
    end

    -- Container:AddParagraph({ Title, Content })
    function Methods:AddParagraph(Info)
        local Paragraph = { Type = "Paragraph" }

        local Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.fromScale(1, 0),
            Parent = self.Content,
        })
        V.List(Holder, 3)
        Paragraph.Holder = Holder

        local Title = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            FontFace = "FontBold",
            Size = UDim2.new(1, 0, 0, 16),
            Text = tostring(Info.Title or ""),
            TextSize = 13,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })
        local Body = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            Size = UDim2.fromScale(1, 0),
            Text = tostring(Info.Content or ""),
            TextColor3 = "SubText",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Parent = Holder,
        })

        function Paragraph:SetTitle(Text)
            Title.Text = tostring(Text)
        end
        function Paragraph:SetContent(Text)
            Body.Text = tostring(Text)
        end

        V.Register(self, Paragraph, nil, tostring(Info.Title or "") .. " " .. tostring(Info.Content or ""))
        self:Refresh()
        return Paragraph
    end

    function Methods:AddDivider()
        local Divider = { Type = "Divider" }
        Divider.Holder = V.Line(self.Content, { LayoutOrder = self:NextOrder() })
        V.Register(self, Divider)
        self:Refresh()
        return Divider
    end
end
