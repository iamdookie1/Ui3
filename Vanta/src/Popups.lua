-- Popups: the ScreenGui, scaling, and the overlay layer dropdowns and color pickers open in,
-- so scrolling frames never clip them. One popup is open at a time.
return function(V)
    local Services = V.Services

    local getgenv = getgenv or function()
        return shared
    end
    local protectgui = protectgui or (syn and syn.protect_gui) or function() end
    local gethui = gethui or function()
        return Services.CoreGui
    end

    --// Scale \\--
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
        -- The window shrinks to fit the screen at this scale (its pages scroll).
        if V.Window and V.Window.Fit then
            V.Window:Fit()
        end
    end

    function V.ViewportSize()
        local Camera = workspace.CurrentCamera
        return if Camera then Camera.ViewportSize else Vector2.new(1920, 1080)
    end

    -- Picks a scale from the screen height: 1x around 900px, up to 1.25x on big screens, and
    -- never below 0.9x so text stays readable on phones. A window that doesn't fit at that
    -- scale gets smaller instead of shrinking everything.
    function V:AutoScale()
        local Height = V.ViewportSize().Y
        V:SetScale(math.clamp(math.floor(Height / 900 * 20) / 20, 0.9, 1.25))
    end

    --// ScreenGui (made on first use) \\--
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

        -- Popups and notifications sit above the window.
        V.PopupLayer = V.Create("Frame", {
            BackgroundTransparency = 1,
            Size = UDim2.fromScale(1, 1),
            ZIndex = 50,
            Parent = Gui,
        })
        NewScale(V.PopupLayer)

        -- Re-running the script replaces the old copy.
        local Env = getgenv()
        if Env.VantaLoaded and Env.VantaLoaded ~= V and Env.VantaLoaded.Unload then
            pcall(Env.VantaLoaded.Unload, Env.VantaLoaded)
        end
        Env.VantaLoaded = V

        return Gui
    end

    --// One popup at a time \\--
    local Open = nil -- { Frame, Anchor, OnClose }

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

    -- Puts Frame (a child of V.PopupLayer) under Anchor, or above it if there's no room below.
    function V.PlacePopup(Frame, Anchor)
        local Scale = V.Scale
        local Position, Size = Anchor.AbsolutePosition, Anchor.AbsoluteSize
        local Screen = V.ScreenGui.AbsoluteSize / Scale
        local Width, Height = Frame.Size.X.Offset, Frame.Size.Y.Offset

        local X = Position.X / Scale + (Size.X / Scale - Width) -- right-aligned with the anchor
        if Frame:GetAttribute("AlignLeft") then
            X = Position.X / Scale
        end
        local Y = (Position.Y + Size.Y) / Scale + 6
        if Y + Height > Screen.Y - 8 then
            Y = Position.Y / Scale - Height - 6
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

    -- A popup panel: a card in the popup layer, hidden until opened.
    function V.NewPopup(Width, Height)
        V.GetGui()
        local Frame = V.Create("Frame", {
            BackgroundColor3 = "Card",
            Size = UDim2.fromOffset(Width, Height),
            Visible = false,
            ZIndex = 60,
            Parent = V.PopupLayer,
        })
        V.Corner(Frame, 10)
        V.Stroke(Frame, "ElementStroke")
        return Frame
    end

    -- Clicking anywhere else closes it; it follows its anchor while open (scrolling, dragging).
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
