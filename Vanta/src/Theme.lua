-- Theme: the default dark look, and V:SetTheme to change any of it at runtime.
return function(V)
    local Gotham = "rbxasset://fonts/families/GothamSSm.json"

    V.DefaultTheme = {
        -- Surfaces, darkest to lightest
        Background = Color3.fromRGB(11, 11, 12), -- window, top bar, sidebar
        Content = Color3.fromRGB(9, 9, 10), -- behind the cards
        Card = Color3.fromRGB(17, 17, 19), -- sections and modules
        Element = Color3.fromRGB(13, 13, 15), -- dropdowns, inputs, buttons, keybind boxes
        ElementHover = Color3.fromRGB(22, 22, 25),
        Selected = Color3.fromRGB(44, 44, 48), -- selected tab (fades out to the right)

        -- Lines
        Stroke = Color3.fromRGB(35, 35, 39), -- card borders
        ElementStroke = Color3.fromRGB(40, 40, 45), -- element borders
        StrokeActive = Color3.fromRGB(222, 222, 228), -- border of an enabled module
        Divider = Color3.fromRGB(30, 30, 33),

        -- Text
        Text = Color3.fromRGB(245, 245, 247), -- titles, values
        Label = Color3.fromRGB(196, 196, 202), -- element names
        SubText = Color3.fromRGB(132, 132, 140), -- descriptions, subtitles
        Muted = Color3.fromRGB(92, 92, 100), -- placeholders

        -- Accent (white by default) and the things drawn on it
        Accent = Color3.fromRGB(240, 240, 242),
        AccentText = Color3.fromRGB(10, 10, 11),
        ToggleOff = Color3.fromRGB(24, 24, 27),
        Knob = Color3.fromRGB(128, 128, 134), -- switch knob while off
        SliderTrack = Color3.fromRGB(32, 32, 36),

        Font = Font.new(Gotham, Enum.FontWeight.Medium),
        FontBold = Font.new(Gotham, Enum.FontWeight.Bold),
    }

    V.Theme = table.clone(V.DefaultTheme)

    -- V:SetTheme({ Accent = Color3.fromRGB(120, 160, 255), Card = ... }) changes only what you
    -- pass; everything already on screen updates.
    function V:SetTheme(Changes)
        for Key, Value in Changes or {} do
            if V.DefaultTheme[Key] ~= nil then
                V.Theme[Key] = Value
            end
        end
        for Object, Properties in V.Registry do
            for Property, Key in Properties do
                Object[Property] = V.Theme[Key]
            end
        end
        for _, Callback in V.ThemeCallbacks do
            V:SafeCall(Callback)
        end
    end

    function V:ResetTheme()
        V:SetTheme(V.DefaultTheme)
    end

    -- Things that draw with raw colors (gradients) re-run these after a theme change.
    V.ThemeCallbacks = {}
    function V:OnThemeChanged(Callback)
        table.insert(V.ThemeCallbacks, Callback)
    end
end
