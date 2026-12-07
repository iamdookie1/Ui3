return function(V)
    local Gotham = "rbxasset://fonts/families/GothamSSm.json"

    V.DefaultTheme = {
        Background = Color3.fromRGB(11, 11, 12),
        Card = Color3.fromRGB(17, 17, 19),
        Element = Color3.fromRGB(13, 13, 15),
        ElementHover = Color3.fromRGB(22, 22, 25),
        Selected = Color3.fromRGB(44, 44, 48),

        Stroke = Color3.fromRGB(35, 35, 39),
        ElementStroke = Color3.fromRGB(40, 40, 45),
        StrokeActive = Color3.fromRGB(222, 222, 228),
        Divider = Color3.fromRGB(30, 30, 33),

        Text = Color3.fromRGB(245, 245, 247),
        Label = Color3.fromRGB(196, 196, 202),
        SubText = Color3.fromRGB(132, 132, 140),
        Muted = Color3.fromRGB(92, 92, 100),

        Accent = Color3.fromRGB(240, 240, 242),
        AccentText = Color3.fromRGB(10, 10, 11),
        ToggleOff = Color3.fromRGB(24, 24, 27),
        Knob = Color3.fromRGB(128, 128, 134),
        SliderTrack = Color3.fromRGB(32, 32, 36),

        Font = Font.new(Gotham, Enum.FontWeight.Medium),
        FontBold = Font.new(Gotham, Enum.FontWeight.Bold),
        FontMono = Font.new("rbxasset://fonts/families/RobotoMono.json"),
    }

    V.Theme = table.clone(V.DefaultTheme)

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

    V.ThemeCallbacks = {}
    function V:OnThemeChanged(Callback)
        table.insert(V.ThemeCallbacks, Callback)
    end
end
