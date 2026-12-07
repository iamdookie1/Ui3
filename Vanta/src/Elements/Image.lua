return function(V)
    local Methods = V.ContainerMethods
    local RunService = V.Services.RunService

    local function ImageUrl(Info)
        if Info.AssetId then
            return "rbxthumb://type=" .. tostring(Info.Thumbnail or "Asset") .. "&id=" .. tostring(Info.AssetId) .. "&w=420&h=420"
        end
        local Image = Info.Image
        if Image == nil then
            return ""
        end
        if tonumber(Image) then
            return "rbxassetid://" .. tostring(Image)
        end
        return tostring(Image)
    end

    local function CloneModel(Source)
        local Ok, Copy = pcall(function()
            local Archivable = Source.Archivable
            Source.Archivable = true
            local Result = Source:Clone()
            Source.Archivable = Archivable
            return Result
        end)
        if not Ok or not Copy then
            return nil
        end
        for _, Descendant in Copy:GetDescendants() do
            if Descendant:IsA("LuaSourceContainer") then
                Descendant:Destroy()
            end
        end
        if Copy:IsA("Model") then
            return Copy
        end
        local Holder = Instance.new("Model")
        Copy.Parent = Holder
        return Holder
    end

    function Methods:AddImage(Info)
        if typeof(Info) ~= "table" then
            Info = { Image = Info }
        end
        local Card = { Type = "Image", Spin = Info.Spin == true }

        local Holder = V.Create("Frame", {
            AutomaticSize = Enum.AutomaticSize.Y,
            BackgroundTransparency = 1,
            LayoutOrder = self:NextOrder(),
            Size = UDim2.fromScale(1, 0),
            Parent = self.Content,
        })
        V.List(Holder, 7)
        Card.Holder = Holder

        local Box = V.Create("Frame", {
            BackgroundColor3 = "Element",
            ClipsDescendants = true,
            Size = UDim2.new(1, 0, 0, tonumber(Info.Height) or 150),
            Parent = Holder,
        })
        V.Corner(Box, 10)
        V.Stroke(Box, "ElementStroke")
        Card.Box = Box

        local Caption = V.Create("TextLabel", {
            AutomaticSize = Enum.AutomaticSize.Y,
            LayoutOrder = 1,
            Size = UDim2.fromScale(1, 0),
            Text = tostring(Info.Caption or ""),
            TextColor3 = "SubText",
            TextSize = 12,
            TextWrapped = true,
            TextXAlignment = Enum.TextXAlignment.Left,
            Visible = Info.Caption ~= nil,
            Parent = Holder,
        })

        local Picture, Camera, Spinner
        local Yaw = 0

        local function Clear()
            if Spinner then
                Spinner:Disconnect()
                Spinner = nil
            end
            if Picture then
                Picture:Destroy()
                Picture, Camera = nil, nil
            end
        end

        local function ShowModel(Source)
            local Copy = CloneModel(Source)
            if not Copy then
                return false
            end
            Picture = V.Create("ViewportFrame", {
                Ambient = Color3.fromRGB(200, 200, 200),
                BackgroundTransparency = 1,
                LightColor = Color3.new(1, 1, 1),
                LightDirection = Vector3.new(-1, -1, -1),
                Size = UDim2.fromScale(1, 1),
                Parent = Box,
            })
            Camera = Instance.new("Camera")
            Camera.FieldOfView = 40
            Camera.Parent = Picture
            Picture.CurrentCamera = Camera
            Copy.Parent = Picture

            local Center, Extents = Copy:GetBoundingBox()
            local Distance = math.max(Extents.Magnitude / 2, 0.1) / math.sin(math.rad(Camera.FieldOfView / 2)) * (Info.Zoom or 1)
            local function Turn()
                Camera.CFrame = CFrame.new(Center.Position)
                    * CFrame.Angles(0, math.rad((Info.Yaw or 35) + Yaw), 0)
                    * CFrame.Angles(math.rad(-(Info.Pitch or 15)), 0, 0)
                    * CFrame.new(0, 0, Distance)
            end
            Turn()
            if Card.Spin then
                Spinner = RunService.RenderStepped:Connect(function(Delta)
                    Yaw = (Yaw + Delta * 40) % 360
                    Turn()
                end)
                table.insert(V.Connections, Spinner)
            end
            return true
        end

        function Card:SetImage(Source)
            Clear()
            if typeof(Source) == "Instance" then
                if ShowModel(Source) then
                    return
                end
                Source = nil
            end
            local Data = if typeof(Source) == "table" then Source else { Image = Source }
            Picture = V.Create("ImageLabel", {
                Image = ImageUrl(Data),
                ScaleType = if Info.Fit == "Crop" then Enum.ScaleType.Crop else Enum.ScaleType.Fit,
                Size = UDim2.new(1, -16, 1, -16),
                Position = UDim2.fromOffset(8, 8),
                Parent = Box,
            })
            if Info.Fit == "Crop" then
                Picture.Size = UDim2.fromScale(1, 1)
                Picture.Position = UDim2.new()
            end
        end
        Card.SetModel = Card.SetImage

        function Card:SetCaption(Text)
            Caption.Text = tostring(Text or "")
            Caption.Visible = Text ~= nil and Text ~= ""
        end

        function Card:SetHeight(Height)
            Box.Size = UDim2.new(1, 0, 0, tonumber(Height) or 150)
        end

        Holder.Destroying:Connect(Clear)
        Card:SetImage(Info.Model or { Image = Info.Image, AssetId = Info.AssetId, Thumbnail = Info.Thumbnail })
        V.Register(self, Card, nil, tostring(Info.Caption or ""))
        self:Refresh()
        return Card
    end
end
