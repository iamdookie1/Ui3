# Vanta

A dark, minimal Roblox UI library built from small modules instead of one big file. Its main feature is **modules**: feature cards with their own switch and notification bell, whose settings show up while they're on.

```lua
local Vanta = loadstring(game:HttpGet("https://raw.githubusercontent.com/iamdookie1/Ui3/main/Vanta/init.lua"))()
```

See [Example.lua](Example.lua) for everything in one script.

## Files

`init.lua` downloads the files in `src/` in order and puts them together. Each file returns a function that adds its part to the library.

| File | What it does |
| --- | --- |
| `src/Core.lua` | Services, instance helpers, theme registry, icons, input and drag helpers, the flag registry, unload |
| `src/Theme.lua` | The default colors and `SetTheme` |
| `src/Popups.lua` | The ScreenGui, scaling, and the layer dropdowns and color pickers open in |
| `src/Notifications.lua` | `Notify` |
| `src/Elements/*.lua` | One file per element: Label, Toggle, Button, Slider, RangeSlider, Dropdown, Input, Keybind, ColorPicker, Progress, Log, Image, Group |
| `src/Containers.lua` | Sections and modules |
| `src/Window.lua` | The window, top bar, search, sidebar tabs and pages |
| `src/Config.lua` | Saving and loading configs |
| `src/Settings.lua` | The optional ready-made settings tab |

To load from a fork or another branch, set `getgenv().VantaSource = "https://.../Vanta/src/"` before loading. In Studio, put the `src` files as ModuleScripts in a folder named `src` next to `init.lua`, and they're required instead of downloaded.

Adding an element means adding one file: write `function V.ContainerMethods:AddThing(Flag, Info)`, put the file in `src/Elements/`, and add it to the list in `init.lua`.

## Window

```lua
local Window = Vanta:CreateWindow({
	Title = "My Hub",
	Subtitle = "Game name",           -- grey, next to the title
	Size = Vector2.new(920, 640),     -- shrinks to fit small screens (pages scroll)
	Keybind = Enum.KeyCode.RightControl, -- opens and closes it
	Search = true,                    -- the search box in the top bar
	SidebarWidth = 200,
	Columns = 2,                      -- 1 for a single column of cards
	AutoScale = true,                 -- scale from the screen height (0.75x to 1.25x); false: Scale = 1
	ToggleButton = false,             -- the round open/close button (always on for phones)
	Resizable = true,                 -- the grip in the bottom right corner
	MinSize = Vector2.new(560, 380),
})

Window:SetTitle("New title")
Window:SetSubtitle("New subtitle")
Window:SetMinimized(true)              -- fold to the top bar (also the button top right)
Window:SetKeybind(Enum.KeyCode.Insert)
Window:SetSize(Vector2.new(800, 560))   -- same as dragging the corner grip
Window:SetSidebarWidth(170)            -- same as dragging the line next to the sidebar
Window:SelectTab("Player")
Vanta:Toggle()                         -- show / hide
Vanta:Unload()
```

Drag the grip in the bottom right corner to resize the window (it keeps its top left corner in place and never gets smaller than `MinSize` or bigger than the screen), and drag the line between the sidebar and the pages to resize the sidebar.

The search box filters cards in every tab by their titles, descriptions and element names. Tabs with no results fade, and if the open tab has none it jumps to one that does.

## Tabs

```lua
local Tab = Window:AddTab("Player", "user") -- lucide icon name (https://lucide.dev) or asset id
Window:AddSidebarLabel("Other")             -- a small heading between tabs

Tab:Select()
Tab:SetTitle("Me")
Tab:SetIcon("smile")
Tab:SetVisible(false)
```

## Modules

A module is a feature card: title and description on the left, a bell and a switch on the right. Clicking anywhere on its header flips it. While it's on its border lights up, and the elements you added to it show under a divider.

```lua
local Speed = Tab:AddModule("Speed", {
	Title = "Speed",
	Description = "move faster",
	Side = "Left",          -- "Left", "Right", or leave it out for the shorter column
	Default = false,
	Notify = false,         -- start with the bell on
	AlwaysOpen = false,     -- true: show its settings even while it's off
	Callback = function(Enabled) end,
})
Speed:AddSlider("SpeedValue", { Text = "Speed", Min = 16, Max = 100, Default = 32 })

Speed:SetValue(true)
Speed:Toggle()
print(Speed.Value)
```

The **bell** turns notifications on for that switch: while it's on, flipping the switch sends an "Enabled" / "Disabled" notification. Toggles inside modules get a bell too; toggles in sections don't unless you pass `Bell = true`.

## Sections

Plain titled cards.

```lua
local Section = Tab:AddSection({ Title = "Camera", Description = "Optional", Side = "Right" })
-- or Tab:AddSection("Camera", "Optional", "Right")
```

Sections and modules both have `SetTitle`, `SetDescription`, `SetVisible` and `Destroy`.

## Elements

Every element works in both sections and modules. With a flag, it's in `Vanta.Flags[Flag]` and saved in configs. You can pass the flag first (`AddToggle("Flag", { ... })`) or inside the table (`AddToggle({ Flag = "Flag", ... })`).

```lua
Section:AddToggle("Flag", { Text = "Toggle", Description = "optional second line", Default = false, Bell = false, Style = "Checkbox", Callback = function(Value) end })
Section:AddCheckbox("Flag", { Text = "Checkbox", Default = false })  -- same as AddToggle with Style = "Checkbox"
Section:AddSlider("Flag", { Text = "Slider", Min = 0, Max = 100, Default = 50, Increment = 1, Suffix = "%", Callback = function(Value) end })
Section:AddRangeSlider("Flag", { Text = "Range", Min = 0, Max = 500, Default = { 25, 200 }, Suffix = "m", Callback = function(Range) end }) -- Range.Min, Range.Max
Section:AddDropdown("Flag", { Text = "Dropdown", Values = { "A", "B" }, Default = "A", Multi = false, Searchable = false, AllowNone = false, Callback = function(Value) end })
Section:AddDropdown("Flag", { Text = "Player", SpecialType = "Player", ExcludeLocalPlayer = true }) -- every player, with avatars, kept up to date
Section:AddInput("Flag", { Text = "Input", Placeholder = "...", Default = "", Numeric = false, Finished = true, Callback = function(Text) end })
Section:AddKeybind("Flag", { Text = "Key", Default = "E", Mode = "Toggle", Bind = SomeModule, Callback = function(State) end })
Section:AddColorPicker("Flag", { Text = "Color", Default = Color3.new(1, 1, 1), Callback = function(Color) end })
Section:AddButton("Text", function() end)  -- or { Text, Callback, Confirm = true }
Section:AddButtonRow({ { Text = "Save", Callback = Save }, { Text = "Load", Callback = Load } })
Section:AddProgress("Flag", { Text = "Progress", Max = 100, Default = 40 })  -- Suffix = "" shows "40 / 100" instead of "40%"
Section:AddLog({ Text = "Console", Height = 150, MaxLines = 200, Timestamps = true, Copy = true })
Section:AddImage({ Image = 123456789, Height = 150, Caption = "optional" }) -- or AssetId = catalog id, or Model = an in-game Model / Part / Tool (3D, Spin = true)
Section:AddLabel("Text")                   -- or { Text, Color = "SubText" }
Section:AddParagraph({ Title = "Title", Content = "Longer text" })
Section:AddDivider()
```

Groups fold a set of elements inside a section or module. They take every `Add...` method:

```lua
local Group = Module:AddGroup({ Title = "Advanced", Collapsed = true })
Group:AddSlider("Smoothing", { Text = "Smoothing", Min = 0, Max = 1, Default = 0.4, Increment = 0.05 })
Group:SetCollapsed(false)
```

Every element has `Value`, `SetValue(Value)`, `GetValue()`, `OnChanged(Callback)`, `SetVisible(Bool)` and `Destroy()`. Most also have `SetText` and `SetDisabled`. Dropdowns add `SetValues`, `AddValue` and `RemoveValue`, sliders add `SetMin` and `SetMax`, progress bars add `Increment` and `SetMax`, logs have `Log(Text, Color)`, `Clear` and `GetText`, images have `SetImage`, `SetCaption` and `SetHeight`.

Keybind modes: `Toggle` (each press flips `State`), `Hold` (on while held) and `Press` (just runs the callback). `Bind = Module` (or `Keybind:Bind(Module)`) makes the key flip a module or toggle. Backspace clears a key, Escape cancels.

## Notifications

```lua
Vanta:Notify({ Title = "Hi", Content = "Some text", Duration = 4, Icon = "bell" })
Vanta:SetNotifyPosition("Top Right") -- "Bottom Right", "Top Right", "Bottom Left", "Top Left"
```

Tap or click a notification to close it early. At most 5 show at once (3 on phones); the oldest go first.

## Theme

The default look is the dark one, and it stays that way unless you change it. Every color can be changed live:

```lua
Vanta:SetTheme({ Accent = Color3.fromRGB(130, 170, 255), Card = Color3.fromRGB(20, 20, 24) })
Vanta:ResetTheme()
```

Keys: `Background`, `Card`, `Element`, `ElementHover`, `Selected`, `Stroke`, `ElementStroke`, `StrokeActive`, `Divider`, `Text`, `Label`, `SubText`, `Muted`, `Accent`, `AccentText`, `ToggleOff`, `Knob`, `SliderTrack`, `Font`, `FontBold`.

## Settings tab and configs

```lua
Window:AddSettingsTab({ Title = "Settings", Icon = "settings" })
```

This adds a tab with the menu key, fit-to-screen and scale, notification corner, color pickers (saved in configs), configs (folder, save, load, delete, autoload) and unload. It also loads the autoload config. Elements created later still get their saved values.

### Config folders

Configs are JSON files in `Vanta/<hub>/<folder>/`. `<hub>` is the window title. `<folder>` defaults to the game's name the first time you run the script there, and that name is then saved for the game (by its GameId, which never changes), so renaming the game never moves your configs. Every game has its own configs and its own autoload.

In the settings tab, the **Folder** dropdown switches folders, and the **Folders** group creates a new one, jumps back to this game's folder, or deletes the current one. The folder you pick is remembered per game (in `Vanta/<hub>/games/<GameId>.txt`), so autoload reads from it the next time you run the script in that game.

Scripts can choose these too:

```lua
Vanta:CreateWindow({ Title = "My Hub", ConfigRoot = "MyHub", ConfigFolder = "Main" }) -- fixed folder, no per-game default
Vanta:SetConfigFolder("Blade Ball")  -- switch (and remember it for this game)
Vanta:CreateConfigFolder("Alt account")
Vanta:DeleteConfigFolder("Old")
Vanta:GetConfigFolders()
Vanta:UseGameFolder()                -- back to the remembered / default folder for this game
print(Vanta.ConfigFolder)            -- "Vanta/My Hub/Da Hood"
```

Using configs directly:

```lua
Vanta:SaveConfig("main")
Vanta:LoadConfig("main")
Vanta:DeleteConfig("main")
Vanta:GetConfigs()
Vanta:SetAutoload("main")
Vanta:IgnoreFlag("SomeFlag") -- never saved
```
