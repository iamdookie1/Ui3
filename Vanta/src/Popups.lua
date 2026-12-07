return function(V)
    local Services = V.Services

    local getgenv = getgenv or function()
        return shared
    end
    local protectgui = protectgui or (syn and syn.protect_gui) or function() end
    local gethui = gethui or function()
        return Services.CoreGui
    end

    V.Scale = 1
    V.Scales = {}

    local function NewScale(Parent)
        local Scale = V.Create("UIScale", { Scale = V.Scale, Parent = Parent })
        table.insert(V.Scales, Scale)
        return Scale
    end
    V.NewScale = NewScale

    function V:SetScale(Value)
        V.Scale = math.clamp(tonumber(Value) or 1, 0.5, 2)
        for _, Scale in V.Scales do
            Scale.Scale = V.Scale
        end
        V.ClosePopup()

        if V.Window and V.Window.Fit then
            V.Window:Fit()
        end
    end

    function V.ScreenSize()
        local Gui = V.ScreenGui
        if Gui and Gui.AbsoluteSize.X > 0 and Gui.AbsoluteSize.Y > 0 then
            return Gui.AbsoluteSize
        end
        local Camera = workspace.CurrentCamera
        return if Camera then Camera.ViewportSize else Vector2.new(1920, 1080)
    end
    V.ViewportSize = V.ScreenSize

    function V:AutoScale()
        local Height = V.ScreenSize().Y
        V:SetScale(math.clamp(math.floor(Height / 900 * 20) / 20, 0.75, 1.25))
    end

    function V.GetGui()
        if V.ScreenGui then
            return V.ScreenGui
        end

        local Gui = V.Create("ScreenGui", {
            Name = "Vanta",
            DisplayOrder = 999,
            IgnoreGuiInset = false,
            ResetOnSpawn = false,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
        })
        pcall(protectgui, Gui)
        local Ok = pcall(function()
            Gui.Parent = gethui()
        end)
        if not Ok then
            Gui.Parent = V.LocalPlayer:WaitForChild("PlayerGui")
        end
        V.ScreenGui = Gui

        V.PopupLayer = V.Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 50,
            Parent = Gui,
        })

        local Env = getgenv()
        if Env.VantaLoaded and Env.VantaLoaded ~= V and Env.VantaLoaded.Unload then
            pcall(Env.VantaLoaded.Unload, Env.VantaLoaded)
        end
        Env.VantaLoaded = V

        return Gui
    end

    local Open = nil

    function V.ClosePopup()
        if not Open then
            return
        end
        local Current = Open
        Open = nil
        Current.Frame.Visible = false
        V:SafeCall(Current.OnClose)
    end

    function V.IsPopupOpen(Frame)
        return Open ~= nil and Open.Frame == Frame
    end

    function V.PlacePopup(Frame, Anchor)
        local Scale = V.Scale
        local Position, Size = Anchor.AbsolutePosition, Anchor.AbsoluteSize
        local Screen = V.ScreenGui.AbsoluteSize
        local Width, Height = Frame.Size.X.Offset * Scale, Frame.Size.Y.Offset * Scale
        local Gap = 6 * Scale

        local X = Position.X + Size.X - Width
        if Frame:GetAttribute("AlignLeft") then
            X = Position.X
        end
        local Y = Position.Y + Size.Y + Gap
        if Y + Height > Screen.Y - 8 then
            Y = Position.Y - Height - Gap
        end
        X = math.clamp(X, 8, math.max(8, Screen.X - Width - 8))
        Y = math.clamp(Y, 8, math.max(8, Screen.Y - Height - 8))
        Frame.Position = UDim2.fromOffset(math.floor(X), math.floor(Y))
    end

    function V.OpenPopup(Frame, Anchor, OnClose)
        V.ClosePopup()
        Open = { Frame = Frame, Anchor = Anchor, OnClose = OnClose }
        V.PlacePopup(Frame, Anchor)
        Frame.Visible = true
    end

    function V.NewPopup(Width, Height)
        V.GetGui()
        local Frame = V.Create("Frame", {
            BackgroundColor3 = "Card",
            Size = UDim2.fromOffset(Width, Height),
            Visible = false,
            ZIndex = 60,
            Parent = V.PopupLayer,
        })
        NewScale(Frame)
        V.Corner(Frame, 10)
        V.Stroke(Frame, "ElementStroke")
        return Frame
    end

    V:Connect(Services.UserInputService.InputBegan, function(Input)
        if not Open or not V.IsClick(Input) then
            return
        end
        local Point = Vector2.new(Input.Position.X, Input.Position.Y)
        if not V.Inside(Open.Frame, Point) and not V.Inside(Open.Anchor, Point) then
            V.ClosePopup()
        end
    end)

    V:Connect(Services.RunService.RenderStepped, function()
        if not Open then
            return
        end
        if not V.Toggled or not Open.Anchor:IsDescendantOf(game) or Open.Anchor.AbsoluteSize.X == 0 then
            V.ClosePopup()
            return
        end
        V.PlacePopup(Open.Frame, Open.Anchor)
    end)
end
