-- Vanta example: modules (feature cards with a switch and bell) and sections.
local Vanta = loadstring(game:HttpGet("https://raw.githubusercontent.com/iamdookie1/Ui3/main/Vanta/init.lua"))()

local Window = Vanta:CreateWindow({
	Title = "Vanta",
	Subtitle = "Example hub",
	Size = Vector2.new(920, 640),
	Keybind = Enum.KeyCode.RightControl,
	-- Columns = 1,      -- one column of cards instead of two
	-- AutoScale = false, -- keep 100% size instead of fitting the screen
})

local Player = Window:AddTab("Player", "user")
local Visuals = Window:AddTab("Visuals", "eye")
Window:AddSidebarLabel("Other")
local World = Window:AddTab("World", "globe")

--// Modules: a switch, a bell, and settings that show while it's on \\--
local Humanoid = function()
	local Character = game:GetService("Players").LocalPlayer.Character
	return Character and Character:FindFirstChildOfClass("Humanoid")
end

local Walk = Player:AddModule("WalkSpeed", {
	Title = "Walk Speed",
	Description = "move faster than normal",
	Side = "Left",
	Callback = function(Enabled)
		local H = Humanoid()
		if H then
			H.WalkSpeed = if Enabled then Vanta.Flags.WalkSpeedValue.Value else 16
		end
	end,
})
Walk:AddSlider("WalkSpeedValue", {
	Text = "Speed",
	Min = 16,
	Max = 100,
	Default = 32,
	Callback = function(Value)
		local H = Humanoid()
		if H and Walk.Value then
			H.WalkSpeed = Value
		end
	end,
})

local Jump = Player:AddModule("HighJump", {
	Title = "High Jump",
	Description = "jump higher",
	Side = "Right",
})
Jump:AddSlider("JumpHeight", { Text = "Height", Min = 7, Max = 50, Default = 20, Suffix = " studs" })

Player:AddModule("NoClip", {
	Title = "Walk Through Walls",
	Description = "ignore collisions while on",
	Side = "Right",
})

local Dance = Player:AddModule("Dance", {
	Title = "Dance",
	Description = "plays an emote on a loop",
	Side = "Left",
})
Dance:AddDropdown("DanceEmote", {
	Text = "Emote",
	Values = { "/e dance", "/e dance2", "/e dance3", "/e wave", "/e cheer" },
	Default = 1,
})
-- Toggles inside modules get a bell too.
Dance:AddToggle("DanceStopOnMove", { Text = "Stop when moving" })

--// Sections: plain titled cards \\--
local Camera = Visuals:AddSection({ Title = "Camera", Description = "Field of view and zoom", Side = "Left" })
Camera:AddSlider("CameraFOV", {
	Text = "Field of view",
	Min = 40,
	Max = 120,
	Default = 70,
	Callback = function(Value)
		workspace.CurrentCamera.FieldOfView = Value
	end,
})
Camera:AddToggle("CameraUnlockZoom", { Text = "Unlock zoom distance" })

local Lighting = Visuals:AddSection({ Title = "Lighting", Description = "How the world looks", Side = "Right" })
Lighting:AddToggle("Fullbright", {
	Text = "Fullbright",
	Description = "light everything evenly",
	Callback = function(Value)
		game:GetService("Lighting").Ambient = if Value then Color3.new(1, 1, 1) else Color3.fromRGB(70, 70, 70)
	end,
})
Lighting:AddColorPicker("FogColor", {
	Text = "Fog color",
	Default = Color3.fromRGB(190, 200, 220),
	Callback = function(Color)
		game:GetService("Lighting").FogColor = Color
	end,
})

local Elements = World:AddSection({ Title = "Every element", Description = "What a section can hold", Side = "Left" })
Elements:AddLabel("A plain label. Labels wrap when the text is long.")
Elements:AddParagraph({ Title = "Paragraph", Content = "A title with a longer description under it." })
Elements:AddDivider()
Elements:AddInput("Nickname", { Text = "Name", Placeholder = "type here", Finished = true })
Elements:AddDropdown("Teams", {
	Text = "Teams (multi)",
	Values = { "Red", "Blue", "Green", "Yellow" },
	Multi = true,
	Default = { "Red" },
})
Elements:AddKeybind("PanicKey", {
	Text = "Panic key",
	Default = "P",
	Mode = "Press",
	Callback = function()
		Vanta:Notify({ Title = "Panic", Content = "Key pressed", Duration = 2 })
	end,
})
Elements:AddButton("Notify me", function()
	Vanta:Notify({ Title = "Hello", Content = "Notifications stack in a corner.", Icon = "bell", Duration = 4 })
end)
Elements:AddButton({
	Text = "Needs confirming",
	Confirm = true,
	Callback = function()
		print("confirmed")
	end,
})

-- A key that flips a module.
local Binds = World:AddSection({ Title = "Binds", Description = "Keys for modules", Side = "Right" })
Binds:AddKeybind("WalkSpeedKey", { Text = "Walk Speed", Default = "None", Bind = Walk })

-- Menu key, scale, notification corner, colors, configs and unload.
Window:AddSettingsTab({ Title = "Settings", Icon = "settings" })

-- Read values anywhere:
print(Vanta.Flags.WalkSpeedValue.Value, Vanta.Flags.WalkSpeed.Value)
