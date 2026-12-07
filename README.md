# Ui3

A Roblox UI library that combines **Obsidian's layout and API** with **Syde's style**: a very dark theme, smooth exponential animations, and **animated themes**: black-and-white Monochrome, frosted-glass Liquid and blurred Glassy themes, and six nebula themes with drifting clouds and twinkling stars.

If you've used Obsidian (or Linoria), you already know how to use this. Most scripts carry over with few or no changes.


> **Also in this repo: [Vanta](Vanta/)**, a second library built from small files instead of one big one, with feature "modules" (cards with their own switch, bell and settings).

## Features

- **3 layouts** players can switch between in settings: Modern, Classic and Compact
- Sidebar tabs with section headings, groupboxes in two columns, and **big groupboxes** that span both columns
- Toggles, checkboxes, buttons (with sub-buttons and double-click confirm), labels, dividers, sliders, dropdowns (single, multi, searchable, player and team lists), text inputs
- Color pickers and keybind pickers that attach to toggles and labels
- Catalog-style elements: search bar, inline dropdowns in rows, chip-grid dropdowns, section headers and item card grids with 3D in-game models
- Big groupbox only: progress bars, stat cards and a log console
- Notifications and tooltips
- A built-in **settings panel** (gear icon, top right) with menu keybind, layout, DPI scale, themes, configs and unload
- Window buttons in the top right: switch layout, settings, minimize and close
- **Configs** that save, load and **autoload**, applied as each element is created, so they work even if your script creates elements late
- **Auto scaling** from the screen size (bigger on 1440p / 4K, smaller on small screens, always fits), or a fixed 50% to 200%, saved in configs
- While you drag a slider, color picker or the window, every other element ignores hovers and clicks
- **9 animated themes**: Monochrome (black and white), Liquid (frosted glass), Glassy (liquid glass with the game blurred behind it), Violet, Ocean, Magenta, Emerald, Ember and Aurora, picked from live preview cards in settings and saved in configs
- A light sweeps across accent fills and another travels around the window border

## Quick start

```lua
local Library = loadstring(game:HttpGet("https://raw.githubusercontent.com/iamdookie1/Ui3/main/Ui.lua"))()

local Options = Library.Options
local Toggles = Library.Toggles

local Window = Library:CreateWindow({
	Title = "My Script",
	Footer = "v1.0",
	Icon = "sparkles", -- lucide icon name or an asset id
})

local Main = Window:AddTab("Main", "user", "Everything important")
local Box = Main:AddLeftGroupbox("Combat", "swords")

Box:AddToggle("AutoParry", {
	Text = "Auto parry",
	Default = false,
	Callback = function(Value)
		print("Auto parry:", Value)
	end,
})
```

> While this is still on the development branch, replace `main` in the URL with `ccr-26bcb4bb-7izgsr`.

To see every element in action, run the example script:

```lua
loadstring(game:HttpGet("https://raw.githubusercontent.com/iamdookie1/Ui3/main/Example.lua"))()
```

Press **RightControl** to hide or show the menu. You can change this key in settings.

## Reading values

Every element with an index is stored in `Library.Toggles` (toggles and checkboxes) or `Library.Options` (everything else). These tables are also in `getgenv()` as `Toggles` and `Options`.

```lua
print(Toggles.AutoParry.Value)

Toggles.AutoParry:OnChanged(function(Value)
	print("changed to", Value)
end)

Toggles.AutoParry:SetValue(true)
```

The recommended pattern is to build the UI first and hook up `OnChanged` afterwards, like in Obsidian.

## Window

```lua
local Window = Library:CreateWindow({
	Title = "Ui3",
	Subtitle = nil,             -- shown under the title in the Modern layout (defaults to Footer)
	Footer = "",
	Icon = nil,                 -- lucide name or asset id
	Size = UDim2.fromOffset(720, 560),
	Center = true,
	Position = nil,             -- used when Center = false
	AutoShow = true,
	Resizable = true,
	SidebarWidth = 190,
	CornerRadius = 10,
	ToggleKeybind = Enum.KeyCode.RightControl,
	DPIScale = "Auto",          -- "Auto" (from the screen size) or a percent, e.g. 125
	Theme = nil,                -- starting theme, e.g. "Violet" (players can change it in settings)
	Layout = "Modern",          -- Modern, Classic or Compact (players can change it in settings)
	ShowSettings = true,        -- the gear icon, layout button and settings panel
	ShowControls = true,        -- minimize and close buttons
	ShowProfile = true,         -- avatar card at the bottom of the sidebar (Modern layout)
	Blur = false,               -- glass blur behind the window on glass themes (toggle in settings)
	ConfigFolder = nil,         -- defaults to "Ui3/<Title>"
	AutoLoad = true,            -- load the autoload config on start
	Font = nil,                 -- Font or Enum.Font
})

Window:SetTitle("New title")
Window:SetSubtitle("New subtitle")
Window:SetFooter("New footer")
Window:OpenSettings()
Window:CloseSettings()
Window:SetLayout("Compact")
Window:SetMinimized(true)   -- fold the window up to its top bar
```

### Layouts

| Layout | Look |
| --- | --- |
| `Modern` | Default. Big rounded window, title with subtitle, sidebar with a profile card at the bottom, content on a floating rounded panel |
| `Classic` | The original Obsidian look: top bar, sidebar, divider lines and a footer |
| `Compact` | Icon-only sidebar for the most content space; tab names show as tooltips |

Players switch layouts from settings or with the layout button in the top right, and the choice is saved in configs.

### Scaling

By default (`DPIScale = "Auto"`) the UI picks its scale from the screen size: about 100% on 1080p, bigger on 1440p and 4K, smaller on small screens, and never so big that the window wouldn't fit. It keeps following the screen if the Roblox window is resized. Players can pick a fixed scale in settings instead.

## Tabs and groupboxes

```lua
Window:AddSection("Demo") -- a small heading between tabs in the sidebar

local Tab = Window:AddTab("Main", "user", "Optional description shown in the top bar")
-- or Window:AddTab({ Name = "Main", Icon = "user", Description = "..." })

local Left = Tab:AddLeftGroupbox("Left", "boxes")
local Right = Tab:AddRightGroupbox("Right", "palette")

local Box = Tab:AddGroupbox({
	Side = "Left",          -- "Left" or "Right"
	Name = "Groupbox",
	Description = "Optional",
	IconName = "boxes",
})

-- Spans both columns. Groupboxes added after it start a new row below it.
local Big = Tab:AddBigGroupbox({ Name = "Overview", Description = "Optional", IconName = "gauge" })
-- or Tab:AddBigGroupbox("Overview", "gauge")
```

Icons are [lucide](https://lucide.dev/) names, or a Roblox asset id for a custom image. Lucide icons are tinted with the accent.

### Managing tabs, groupboxes and elements

Everything can be renamed, hidden, locked or removed while the script runs.

```lua
-- Tabs
local Shop = Window:AddTab({ Name = "Shop", Icon = "store", Locked = true, LockedReason = "Coming soon" })
Shop:SetLocked(false)             -- locked tabs show a lock; clicking one says why
Shop:SetLocked(true, "VIP only")
Shop:SetVisible(false)            -- hide the tab button (Visible = false in AddTab works too)
Shop:SetName("Store")             -- also SetTitle; updates Library.Tabs
Shop:SetDescription("New text")
Shop:SetIcon("shopping-cart")
Shop:Select()                     -- same as Show; returns false if locked or hidden
Shop:GetGroupbox("Items")
Shop:Destroy()
Window:GetTab("Main")
Window:SelectTab("Main")          -- name or tab

-- Hiding, locking or removing the open tab opens the first tab that can be opened.

-- Sidebar sections
local Section = Window:AddSection("Extras")
Section:SetText("More")
Section:SetVisible(false)
Section:Destroy()

-- Groupboxes
local Box = Tab:AddGroupbox({ Name = "Aim", Collapsible = true, Collapsed = false, Locked = false })
Box:SetName("Aimbot")             -- also SetTitle
Box:SetDescription("Optional")
Box:SetIcon("crosshair")          -- nil removes it
Box:SetVisible(false)
Box:SetCollapsed(true)            -- collapsible groupboxes fold from their header too
Box:SetCollapsible(true)
Box:SetLocked(true, "Turn on Aim first") -- a cover blocks clicks and shows the reason
Box:Destroy()                     -- also removes its elements from Options / Toggles
```

Every element also has these, on top of its own methods:

| Method | What it does |
| --- | --- |
| `SetVisible(Bool)` / `IsVisible()` | Show or hide it |
| `SetLocked(Bool, Reason?)` / `IsLocked()` | Disable it (toggles, checkboxes, buttons, sliders, dropdowns, inputs); the reason shows on hover |
| `SetTooltip(Text, DisabledText?)` | Add or change its hover text |
| `GetValue()` | Its current value |
| `Destroy()` | Remove it and its `Options` / `Toggles` entry |

## Elements

All of these work in normal groupboxes, big groupboxes and the settings panel.

### Toggle / Checkbox

```lua
Box:AddToggle("MyToggle", {
	Text = "This is a toggle",
	Default = false,
	Tooltip = "Shown on hover",
	DisabledTooltip = "Shown on hover while disabled",
	Disabled = false,
	Visible = true,
	Risky = false,          -- red text
	Callback = function(Value) end,
})

Box:AddCheckbox("MyCheckbox", { Text = "This is a checkbox", Default = true })
```

Methods: `SetValue`, `OnChanged`, `SetText`, `SetDisabled`, `SetVisible`.
Set `Library.ForceCheckbox = true` to turn every toggle into a checkbox.

### Button

```lua
local Button = Box:AddButton({
	Text = "Button",
	Func = function() print("clicked") end,
	DoubleClick = false,    -- true asks "Are you sure?" first
	Tooltip = nil,
	Risky = false,
	Disabled = false,
})

-- A sub button sits next to the first one
Button:AddButton({ Text = "Sub button", Func = function() end })

-- Short form
Box:AddButton("Text", function() end)
```

Methods: `SetText`, `SetDisabled`, `SetVisible`.

### Label and divider

```lua
local Label = Box:AddLabel("Some text")
Box:AddLabel("Long text that wraps onto several lines", true)
Box:AddLabel("LabelIdx", { Text = "With an index", DoesWrap = false })

Box:AddDivider()
Box:AddDivider("With text")
```

Label methods: `SetText`, `SetVisible`. Labels can hold color pickers and keybinds.

### Slider

```lua
Box:AddSlider("MySlider", {
	Text = "Walk speed",
	Default = 16,
	Min = 0,
	Max = 200,
	Rounding = 0,           -- decimal places
	Prefix = "",
	Suffix = " studs",
	Compact = false,        -- shows "Text: value" on one line
	HideMax = false,        -- hides "/ max"
	FormatDisplayValue = function(Slider, Value)
		-- return a string to override the text, or nil for the default
	end,
	Callback = function(Value) end,
})
```

Click the number on the right to type an exact value.
Methods: `SetValue`, `SetMin`, `SetMax`, `SetText`, `SetPrefix`, `SetSuffix`, `SetDisabled`, `SetVisible`, `OnChanged`.

### Dropdown

```lua
Box:AddDropdown("MyDropdown", {
	Text = "A dropdown",
	Values = { "One", "Two", "Three" },
	Default = 1,            -- index or value
	Multi = false,          -- true: Value becomes { [value] = true }
	AllowNull = false,      -- clicking the selected value clears it
	Searchable = false,     -- adds a search box
	MaxVisibleDropdownItems = 8,
	Inline = false,         -- no label above; the box reads "Text: Value"
	Style = "List",         -- "Chips": the popup is a grid of pills (see below)
	Columns = 3,            -- pills per row for Style = "Chips"
	DisabledValues = {},    -- shown but can't be picked
	FormatDisplayValue = function(Value) return Value end,
	Callback = function(Value) end,
})

-- Dictionary values: keys go in .Value, values are the labels shown
Box:AddDropdown("Weapon", {
	Values = { item01 = "Excalibur", item02 = "Wooden Club" },
	Default = "item01",
})

-- Fills itself with players (or teams) and stays up to date
Box:AddDropdown("Target", { SpecialType = "Player", ExcludeLocalPlayer = true, Text = "Target" })
Box:AddDropdown("Team", { SpecialType = "Team", Text = "Team" })
```

A chip dropdown opens a grid of pills instead of a list; the selected ones are filled with the accent:

```lua
Box:AddDropdown("Rarity", {
	Text = "Rarity",
	Inline = true,
	Style = "Chips",
	Columns = 3,
	Values = { "All", "Godly", "Ancient", "Legendary", "Rare", "Common" },
	Default = "All",
})
```

Methods: `SetValue`, `SetValues`, `AddValues`, `GetActiveValues(ReturnCount)`, `SetDisabledValues`, `AddDisabledValues`, `SetText`, `SetDisabled`, `SetVisible`, `OnChanged`.

### Input

```lua
Box:AddInput("MyInput", {
	Text = "Display name",
	Default = "",
	Placeholder = "Type something...",
	Numeric = false,        -- numbers only
	Finished = false,       -- only fires when Enter is pressed
	ClearTextOnFocus = false,
	MaxLength = nil,
	Callback = function(Value) end,
})
```

Methods: `SetValue`, `SetText`, `SetDisabled`, `SetVisible`, `OnChanged`.

### Color picker

Attach it to a toggle or a label. Calls can be chained.

```lua
Box:AddToggle("ESP", { Text = "ESP" })
	:AddColorPicker("ESPColor", {
		Default = Color3.fromRGB(255, 151, 227),
		Title = "ESP color",
		Transparency = 0,   -- set to a number to show the transparency bar
		Callback = function(Color, Transparency) end,
	})

Box:AddLabel("Outline"):AddColorPicker("OutlineColor", { Default = Color3.new(1, 1, 1) })
```

Methods: `SetValueRGB(Color, Transparency)`, `SetValue({ H, S, V }, Transparency)`, `OnChanged`.
The picker also has hex and RGB boxes for typing exact colors.

### Keybind picker

Attach it to a toggle or a label. Click it to bind a new key (Escape or Backspace clears it), and right-click it to choose the mode.

```lua
Box:AddToggle("Fly", { Text = "Fly" })
	:AddKeyPicker("FlyKey", {
		Default = "F",          -- KeyCode name, or "MB1" / "MB2" / "MB3"
		Mode = "Toggle",        -- "Toggle", "Hold" or "Always"
		SyncToggleState = true, -- pressing the key flips the toggle
		NoMode = false,         -- true hides the mode menu
		Text = "Fly",
		Callback = function(State) end,        -- state changed
		ChangedCallback = function(NewKey) end, -- key rebound
	})

print(Options.FlyKey:GetState())
```

Methods: `GetState`, `SetValue({ Key, Mode })`, `OnChanged`, `OnClick`.

### Rows

Elements added to a row sit side by side and share the width.

```lua
local Filters = Box:AddRow()
Filters:AddDropdown("Type", { Text = "Type", Inline = true, Values = { "All", "Hat", "Face" }, Default = "All" })
Filters:AddDropdown("Sort", { Text = "Sort", Inline = true, Values = { "Rarity", "Name" }, Default = "Rarity" })
```

`Inline = true` on a dropdown drops the label above it, so the box reads "Type: All".

### Search box

```lua
local Search = Box:AddSearchBox("Search", {
	Placeholder = "Search items...",
	Icon = "search",
	Callback = function(Text) end,
})
```

Methods: `SetValue`, `SetPlaceholder`, `SetVisible`, `OnChanged`. Search text isn't saved in configs.

### Header

```lua
local Header = Box:AddHeader("Items", "30 items, click one to pick it")
Header:SetSubtitle("12 items")
```

### Item grid

Cards with a picture, name and rarity, tinted with the rarity color. As many columns as fit.

```lua
local Grid = Box:AddItemGrid("PickedItem", {
	Items = {
		-- Model: any in-game Model / Part / Tool / Accessory, rendered in 3D (it's cloned, scripts removed)
		{ Name = "Sword", Model = game.ReplicatedStorage.Items.Sword, Rarity = "Legendary", Value = "sword_01" },
		-- AssetId: a thumbnail (Thumbnail = "Asset" by default, or "BundleThumbnail", "GamePass", ...)
		{ Name = "Dominus Empyreus", AssetId = 21070012, Rarity = "Godly" },
		-- Image: any image id or url (ImageRectOffset / ImageRectSize for sprite sheets, ImageColor to tint)
		{ Name = "Potion", Image = 123456789, Rarity = "Rare" },
	},
	Multi = false,
	Spin = "Hover",                          -- 3D items turn while hovered; true = always, false = never
	Filter = function(Item) return true end, -- optional extra filter
	Callback = function(Value) end,          -- Value is the item's Value (or Name)
})

Grid:SetFilter("dom")         -- name search
Grid:SetRarityFilter("Godly") -- or "All"
print(Grid:GetVisibleCount())
```

3D items can also set `Spin`, `Yaw`, `Pitch` (camera angles in degrees), `Zoom` (1 = fit, bigger = further), `FieldOfView` and `Ambient`.

Rarity colors come from `Library.Rarities` (Common, Uncommon, Rare, Epic, Legendary, Mythic, Ancient, Godly). Override them per grid with `Rarities = { ... }`. Methods: `SetItems`, `AddItems`, `SetFilter`, `SetRarityFilter`, `GetVisibleCount`, `SetValue`, `GetActiveValues`, `Display`, `OnChanged`.

## Big groupbox elements

These can only be added to a groupbox made with `Tab:AddBigGroupbox`.

```lua
local Big = Tab:AddBigGroupbox("Overview", "gauge")

local Stats = Big:AddStatCards("Stats", {
	Cards = {
		{ Title = "Kills", Value = 0, Icon = "swords" },
		{ Title = "Coins", Value = 1250, Icon = "coins" },
	},
})
Stats:SetValue("Kills", 5)
print(Stats:GetValue("Coins"))

local Progress = Big:AddProgressBar("Progress", {
	Text = "Auto farm",
	Default = 35,
	Max = 100,
	Percent = true,     -- false shows "35 / 100" plus Suffix
	Rounding = 0,
	Suffix = "",
})
Progress:SetValue(60)

local Log = Big:AddLog("Log", {
	Text = nil,         -- optional title above the console
	Height = 150,
	MaxLines = 200,
	Timestamps = true,
})
Log:Log("Hello")
Log:Log("Colored line", Color3.fromRGB(150, 200, 255))
Log:Clear()
```

## Notifications

```lua
Library:Notify("Short message", 3)

local Notification = Library:Notify({
	Title = "Saved",
	Description = "Your config was saved.",
	Time = 4,
	Icon = "check",     -- lucide name, defaults to a bell
})

Notification:SetTitle("New title")
Notification:SetDescription("New text")
Notification:Destroy()
```

## Settings panel

The gear icon in the top right opens a panel that every script gets for free:

- **Menu:** menu keybind, layout and DPI scale (Auto or a fixed %)
- **Theme:** a grid of live, animated theme cards. Click one to switch
- **Configs:** create, load, overwrite, delete, refresh, set autoload, reset autoload
- **Script:** unload

You can add your own sections to it:

```lua
local Extra = Window:AddSettingsGroupbox("My settings", "wrench")
Extra:AddToggle("Watermark", { Text = "Show watermark" })
```

## Configs

Configs are JSON files saved in `Ui3/<window title>/configs/`, or in the folder you pass as `ConfigFolder`. They store toggles, checkboxes, sliders, dropdowns, item grid picks, color pickers, keybinds, inputs, and the menu keybind, layout, DPI and theme from settings.

Autoload applies saved values the moment each element is created. That way it works even if your script creates elements after a wait. Loading a value runs that element's callback, so features turn back on.

You normally do all of this from the settings panel, but it can also be scripted:

```lua
Library:SaveConfig("legit")
Library:LoadConfig("legit")
Library:DeleteConfig("legit")
print(Library:GetConfigs())

Library:SetAutoloadConfig("legit")
Library:ClearAutoloadConfig()
print(Library:GetAutoloadConfig())

-- Don't save these elements
Library:SetIgnoreIndexes({ "MyInput", "Target" })
```

Each of these returns `success, errorMessage`. Configs need an executor with file functions (`writefile`, `readfile`, `isfile`, `isfolder`, `makefolder`, `listfiles`). If those are missing, the settings panel says so.

## Theme, DPI and other library functions

```lua
Library:SetFont(Enum.Font.Gotham)
Library:SetDPIScale(125)                           -- 50 to 200, like Obsidian
Library:SetDPIScale("Auto")                        -- back to following the screen size
Library:SetTransparency({ Groupbox = 0.25, Element = 0.12 }) -- 0 = solid, 1 = invisible

Library:Toggle()        -- show or hide the window
Library:Toggle(true)

Library:OnUnload(function() print("bye") end)
Library:Unload()
```

### Mobile toggle button

On mobile a small **Toggle** button opens and closes the menu. Next to it is a lock: tap it to unlock, then drag the button (or the lock) anywhere on screen. They move together and stay on screen. Tap the lock again to lock it in place. While it's locked, taps always open and close the menu.

```lua
Window:SetToggleLocked(false) -- unlock from code
print(Window.ToggleButton, Window.ToggleLock) -- nil on desktop
```

### Glass blur

**Glassy** always blurs. On Liquid, players can turn on **Glass blur** in settings (saved in configs) to blur the game behind the window. Roblox can't blur behind UI directly, so it uses the depth of field trick: a nearly invisible glass pane sits right in front of the camera, sized to the window's rectangle on screen, and a `DepthOfFieldEffect` blurs what's seen through it. Only the area behind the window is blurred, and the pane follows the window as it moves, resizes, minimizes or scales.

- It only runs while the menu is open on a glass theme; hiding the menu or switching themes turns it off.
- Glassy uses the strongest blur Roblox allows (depth of field near intensity 1, the maximum) and lets it reach closer to the window's edges.
- While it runs, the game's own depth of field effects are paused, and they come back afterwards.
- Glass renders at **graphics quality 8 and up** (Roblox menu > Settings > Graphics: Manual, 8+). Below that Roblox draws the glass pane plainly and there is no blur. Automatic quality can't be read, so it counts as "can blur" on computers and "can't" on phones. If the blur can't show, a notification says so once, and Glassy switches to frostier glass (its `NoBlur` values) so it still looks good. It switches back by itself when you raise the graphics.
- Liquid gets clearer glass while its blur is on (its `Blurred` values), so the blur actually shows through.
- `Library:CanBlur()` and `Library:GetGraphicsQuality()` (0 = Automatic, 1 to 10) tell you what to expect.

```lua
Library:SetBlur(true)
print(Library.BlurEnabled)
```

### Transparency

Groupboxes are a little see-through (25%) so the theme shows behind them. Elements on them are more solid (12%): buttons, inputs, dropdowns, slider and progress tracks, switches and checkboxes while off, keybind chips, stat cards, the log and the selected tab. Accent fills (a switch that's on, slider fills, ticked boxes) stay solid so they pop. Popups and notifications stay solid so they're readable over the game. Change the levels live with `Library:SetTransparency`.

### Themes

Players pick a theme from the **Theme** section of the settings panel. Each option is a live preview card, and the choice is saved in configs. The themes are:

| Theme | Look |
| --- | --- |
| `Monochrome` | Default. Black and white: smoke-grey nebula, soft white highlights |
| `Glassy` | Liquid glass v2, always over a blurred game: much clearer panes in a cool blue-white frost, bright rims all the way round, a thin light along every top edge, a soft highlight in the window's top left and a quicker glare |
| `Liquid` | Liquid glass: a smoky see-through window with the game behind it, groupboxes and elements as light frosted panes, white rims that catch the light at the top left and fade around the edges, a faint silver liquid sheen and a band of light that glides across the window every few seconds |
| `Violet` | Deep purple nebula, lilac accent |
| `Ocean` | Navy nebula, sky blue accent |
| `Magenta` | Plum nebula, hot pink accent |
| `Emerald` | Deep green nebula, mint accent |
| `Ember` | Dark red nebula, orange accent |
| `Aurora` | Teal and gold nebula, cyan accent |

Every theme is animated. They recreate the animated buttons from [website5](https://github.com/iamdookie1/website5), using the same colors, cloud layout, drift keyframes, timings and star positions. Picking one:

- gives **every button** and the **selected tab** a fill made from the theme's colors: a soft gradient from its dark tone to a softened vivid tone that slowly shimmers, with an inner top highlight and a faint colored glow that brightens on hover. They match the theme without being a copy of the theme card;
- recolors the rest of the UI from the theme's four colors and turns the window shadow into a colored glow;
- adds a faint, slowly drifting nebula behind the whole window.

The theme cards in settings are full copies of the website buttons, including the 3px lift on hover. Switching themes cross-fades. Roblox has no blur or radial gradients, so each gas cloud is a separable Gaussian: a CanvasGroup faded horizontally holding a frame faded vertically, which multiplies out to a round, edgeless soft cloud. Nebulas only animate while you can see them.

```lua
Library:SetTheme("Ocean")
print(Library.CurrentTheme.Name)
print(Library:GetThemes())

-- Your own nebula theme (shows up in the settings grid if added before CreateWindow)
Library:AddTheme({
	Name = "Sunset",
	Colors = { Color3.fromHex("#5a1040"), Color3.fromHex("#ff6b4a"), Color3.fromHex("#ffd3a1"), Color3.fromHex("#1a0612") },
	Glow = Color3.fromRGB(255, 120, 90),
	Duration = 15, -- seconds per drift
})
```

A theme can be glass like Liquid by adding a `Glass` table: background transparency for `Window`, `Container`, `Groupbox`, `Element` and nebula `Button`s (0 solid, 1 invisible), how faint the window's `Nebula` sheen is, and `Glare` (seconds between light sweeps). Optional: `Rim = "Strong"` (brighter rims all round), `Shine = true` (light along top edges), `Highlight = true` (top-left glow), `AutoBlur = true` (always blur), `BlurIntensity` (0 to 1), `BlurInset` (below 1 lets the blur reach closer to the edges), `NoBlur = { ... }` (values used when the blur can't render) and `Blurred = { ... }` (values used while the optional blur is on). `Stars = false` turns the stars off. A glass theme's `Scheme` can also set `GroupboxColor` and `ElementColor` (the frost tint of groupboxes and elements) and `RimColor` (borders, which get a top-left light in glass themes); other themes use Main / Secondary / Outline for these. While a glass theme is on, its transparency replaces what `Library:SetTransparency` set; switching to another theme brings your values back.

The accent always comes from the theme, so `Library:SetAccent` only prints a warning.

### Theme animation

Besides the nebula, two lights animate the accent:

- **Shine:** every few seconds a light sweeps left to right across the screen. Each accent fill it passes (switches that are on, slider and progress fills, checked boxes, notification timers) gets a bright band sliding through it.
- **Border light:** a light slowly travels around the window's outline.

Both can be tuned or turned off:

```lua
Library.ThemeAnimation.ShinePeriod = 4.5    -- seconds between sweeps
Library.ThemeAnimation.ShineDuration = 2.2  -- seconds one sweep takes to cross the screen
Library.ThemeAnimation.BorderPeriod = 6     -- seconds per lap around the window

Library.ThemeAnimation.Shine = false        -- turn off the shine
Library.ThemeAnimation.BorderLight = false  -- turn off the border light
Library.ThemeAnimation.Nebula = false       -- freeze the nebula clouds and stars
Library.ThemeAnimation.Enabled = false      -- stop all of them
```

The current colors live in `Library.Scheme`. The defaults below are Monochrome's; themes replace them:

| Key | Default | Used for |
| --- | --- | --- |
| `BackgroundColor` | `9, 9, 9` | Window, sidebar, settings panel |
| `ContainerColor` | `11, 11, 11` | Tab content area |
| `MainColor` | `14, 14, 14` | Groupboxes, popups, notifications |
| `SecondaryColor` | `19, 19, 19` | Buttons, inputs, tracks |
| `OutlineColor` | `28, 28, 28` | Borders and lines |
| `AccentColor` | `225, 225, 225` | Accent. Fills show it at ~80%, with a white shine passing over them |
| `ShadowColor` | `0, 0, 0` | Window shadow (a colored glow in nebula themes) |
| `FontColor` | `255, 255, 255` | Text |
| `RedColor` | `255, 101, 104` | Risky elements |

After changing values in `Library.Scheme` directly, call `Library:UpdateColorsUsingRegistry()` to apply them. Picking a theme overwrites them again.

## Credits

- Layout and API based on [Obsidian](https://github.com/deividcomsono/Obsidian) by deivid
- Theme and style based on [Syde](https://github.com/essencejs/syde)
- Icons from [lucide](https://lucide.dev/) via [lucide-roblox-direct](https://github.com/deividcomsono/lucide-roblox-direct)
