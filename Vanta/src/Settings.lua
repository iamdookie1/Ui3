return function(V)
    V.WindowMethods = V.WindowMethods or {}

    local ThemeColors = {
        { Key = "Background", Text = "Background" },
        { Key = "Card", Text = "Cards" },
        { Key = "Accent", Text = "Accent" },
        { Key = "Stroke", Text = "Borders" },
        { Key = "Text", Text = "Text" },
    }

    function V.WindowMethods:AddSettingsTab(Info)
        Info = Info or {}
        local Window = self
        local Tab = Window:AddTab(Info.Title or "Settings", Info.Icon or "settings")
        V:SetConfigRoot(Info.ConfigRoot or Window.ConfigRoot or Window.Title)
        local FixedFolder = Info.ConfigFolder or Window.ConfigFolder
        if FixedFolder then
            V:SetConfigFolder(FixedFolder, false)
        else
            V:UseGameFolder()
        end

        local Interface = Tab:AddSection({ Title = "Interface", Description = "Opening and sizing the window", Side = "Left" })
        Interface:AddKeybind("Vanta_MenuKey", {
            Text = "Menu key",
            Default = Window.Keybind.Name,
            Mode = "Press",
            ChangedCallback = function(Key)
                if Key ~= "None" then
                    Window:SetKeybind(Key)
                end
            end,
        })

        local ScaleSlider
        Interface:AddToggle("Vanta_AutoScale", {
            Text = "Fit to screen",
            Default = V.AutoScaleEnabled,
            Callback = function(Value)
                V.AutoScaleEnabled = Value
                ScaleSlider:SetDisabled(Value)
                if Value then
                    V:AutoScale()
                else
                    V:SetScale(ScaleSlider.Value / 100)
                end
            end,
        })
        ScaleSlider = Interface:AddSlider("Vanta_Scale", {
            Text = "Scale",
            Min = 60,
            Max = 150,
            Default = math.floor(V.Scale * 20 + 0.5) * 5,
            Increment = 5,
            Suffix = "%",
            Disabled = V.AutoScaleEnabled,
            Callback = function(Value)
                if not V.AutoScaleEnabled then
                    V:SetScale(Value / 100)
                end
            end,
        })

        local Notifications = Tab:AddSection({ Title = "Notifications", Description = "Where they show up", Side = "Right" })
        Notifications:AddDropdown("Vanta_NotifyPosition", {
            Text = "Corner",
            Values = V.NotifyPositions,
            Default = V.NotifyPosition,
            Callback = function(Value)
                if Value then
                    V:SetNotifyPosition(Value)
                end
            end,
        })
        Notifications:AddButton("Send a test", function()
            V:Notify({ Title = "Test", Content = "This is where notifications show up.", Icon = "bell", Duration = 3 })
        end)

        local Appearance = Tab:AddSection({ Title = "Appearance", Description = "Colors, saved with your config", Side = "Right" })
        for _, Entry in ThemeColors do
            Appearance:AddColorPicker("Vanta_Color_" .. Entry.Key, {
                Text = Entry.Text,
                Default = V.Theme[Entry.Key],
                Callback = function(Color)
                    V:SetTheme({ [Entry.Key] = Color })
                end,
            })
        end
        Appearance:AddButton("Reset colors", function()
            V:ResetTheme()
            for _, Entry in ThemeColors do
                local Picker = V.Flags["Vanta_Color_" .. Entry.Key]
                if Picker then
                    Picker:SetValue(V.DefaultTheme[Entry.Key], true)
                end
            end
        end)

        local Configs = Tab:AddSection({ Title = "Configs", Description = "Save and load your settings", Side = "Left" })
        if not V.HasFiles() then
            Configs:AddLabel({ Text = "Your executor can't save files, so configs are off.", Color = "SubText" })
        else
            V:IgnoreFlag("Vanta_ConfigName", "Vanta_ConfigList", "Vanta_ConfigFolder", "Vanta_NewFolder")
            local FolderList, PathLabel, List, AutoloadLabel

            local function Sync()
                if not (FolderList and PathLabel and List and AutoloadLabel) then
                    return
                end
                FolderList:SetValues(V:GetConfigFolders())
                FolderList:SetValue(V.ConfigFolderName, true)
                PathLabel:SetText("Saved in " .. V.ConfigFolder)
                List:SetValues(V:GetConfigs())
                AutoloadLabel:SetText("Autoload: " .. (V:GetAutoload() or "none"))
            end
            V:OnConfigFolderChanged(Sync)

            FolderList = Configs:AddDropdown("Vanta_ConfigFolder", {
                Text = "Folder",
                Values = V:GetConfigFolders(),
                Default = V.ConfigFolderName,
                Callback = function(Name)
                    if Name and Name ~= V.ConfigFolderName then
                        V:SetConfigFolder(Name)
                        V:Notify({ Title = "Configs", Content = "Using the " .. Name .. " folder.", Duration = 2 })
                    end
                end,
            })
            PathLabel = Configs:AddLabel({ Text = "Saved in " .. V.ConfigFolder, Color = "SubText" })

            local Folders = Configs:AddGroup({ Title = "Folders", Collapsed = true })
            local NewFolder = Folders:AddInput("Vanta_NewFolder", { Text = "New folder", Placeholder = "game or profile name" })

            local function UseFolder(Name)
                V:SetConfigFolder(Name)
            end

            Folders:AddButtonRow({
                {
                    Text = "Create",
                    Callback = function()
                        local Name = NewFolder.Value
                        if V:CreateConfigFolder(Name) then
                            UseFolder(Name)
                            NewFolder:SetValue("", true)
                            V:Notify({ Title = "Configs", Content = "Created the " .. V.ConfigFolderName .. " folder.", Duration = 2 })
                        else
                            V:Notify({ Title = "Configs", Content = "Type a folder name first.", Duration = 3 })
                        end
                    end,
                },
                {
                    Text = "This game",
                    Callback = function()
                        UseFolder(V:GetGameFolderName())
                    end,
                },
            })
            if typeof(delfolder) == "function" then
                Folders:AddButton({
                    Text = "Delete this folder",
                    Confirm = true,
                    Callback = function()
                        local Name = V.ConfigFolderName
                        if V:DeleteConfigFolder(Name) then
                            V:Notify({ Title = "Configs", Content = "Deleted the " .. Name .. " folder.", Duration = 2 })
                        end
                    end,
                })
            end

            local NameBox = Configs:AddInput("Vanta_ConfigName", { Text = "Name", Placeholder = "my config" })
            List = Configs:AddDropdown("Vanta_ConfigList", { Text = "Saved configs", Values = V:GetConfigs(), AllowNone = true })
            AutoloadLabel = Configs:AddLabel({ Text = "", Color = "SubText" })

            local function RefreshAutoload()
                AutoloadLabel:SetText("Autoload: " .. (V:GetAutoload() or "none"))
            end
            local function Selected()
                return List.Value or (if NameBox.Value ~= "" then NameBox.Value else nil)
            end
            local function Refresh()
                List:SetValues(V:GetConfigs())
                RefreshAutoload()
            end

            local function Save()
                local Name = if NameBox.Value ~= "" then NameBox.Value else List.Value
                if not Name then
                    V:Notify({ Title = "Configs", Content = "Type a name first.", Duration = 3 })
                    return
                end
                local Ok, Err = V:SaveConfig(Name)
                V:Notify({ Title = "Configs", Content = if Ok then "Saved " .. Name else "Couldn't save: " .. tostring(Err), Duration = 3 })
                Refresh()
                List:SetValue(Name, true)
            end
            local function Load()
                local Name = Selected()
                local Ok, Err = V:LoadConfig(Name or "")
                V:Notify({ Title = "Configs", Content = if Ok then "Loaded " .. Name else "Couldn't load: " .. tostring(Err), Duration = 3 })
            end
            local function Autoload()
                local Name = Selected()
                if Name then
                    V:SetAutoload(Name)
                    RefreshAutoload()
                end
            end
            local function Delete()
                local Name = List.Value
                if Name and V:DeleteConfig(Name) then
                    Refresh()
                end
            end

            Configs:AddButtonRow({ { Text = "Save", Callback = Save }, { Text = "Load", Callback = Load } })
            Configs:AddButtonRow({
                { Text = "Autoload", Callback = Autoload },
                { Text = "Delete", Confirm = true, Callback = Delete },
            })
            Configs:AddButton("Refresh list", Refresh)
            RefreshAutoload()
        end

        local Script = Tab:AddSection({ Title = "Script", Description = "Close everything", Side = "Left" })
        Script:AddButton({
            Text = "Unload",
            Confirm = true,
            Callback = function()
                V:Unload()
            end,
        })

        V:LoadAutoload()
        return Tab
    end
end
