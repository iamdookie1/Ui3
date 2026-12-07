local Vanta = loadstring(game:HttpGet("https://raw.githubusercontent.com/iamdookie1/Ui3/main/Vanta/init.lua"))()

local Window = Vanta:CreateWindow({
	Title = "Vanta",
	Subtitle = "Example hub",
	Size = Vector2.new(920, 640),
	Keybind = Enum.KeyCode.RightControl,

})

local Player = Window:AddTab("Player", "user")
local Visuals = Window:AddTab("Visuals", "eye")
Window:AddSidebarLabel("Other")
local World = Window:AddTab("World", "globe")
local Extras = Window:AddTab("Extras", "sparkles")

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

Dance:AddToggle("DanceStopOnMove", { Text = "Stop when moving" })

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

local Binds = World:AddSection({ Title = "Binds", Description = "Keys for modules", Side = "Right" })
Binds:AddKeybind("WalkSpeedKey", { Text = "Walk Speed", Default = "None", Bind = Walk })

local Targeting = Extras:AddModule("Targeting", {
	Title = "Targeting",
	Description = "pick who and how",
	Side = "Left",
	AlwaysOpen = true,
})
Targeting:AddDropdown("Target", { Text = "Player", SpecialType = "Player", ExcludeLocalPlayer = true })
Targeting:AddRangeSlider("TargetDistance", { Text = "Distance", Min = 0, Max = 500, Default = { 25, 200 }, Suffix = "m" })
local Parts = Targeting:AddGroup({ Title = "Body parts" })
Parts:AddCheckbox("TargetHead", { Text = "Head", Default = true })
Parts:AddCheckbox("TargetTorso", { Text = "Torso" })
Parts:AddCheckbox("TargetLimbs", { Text = "Arms and legs" })
local Advanced = Targeting:AddGroup({ Title = "Advanced", Collapsed = true })
Advanced:AddSlider("TargetSmoothing", { Text = "Smoothing", Min = 0, Max = 1, Default = 0.4, Increment = 0.05 })

local Farm = Extras:AddSection({ Title = "Progress", Description = "Bars the script fills", Side = "Right" })
local Quest = Farm:AddProgress("QuestProgress", { Text = "Daily quest", Max = 10, Default = 6, Suffix = "" })
local Level = Farm:AddProgress("LevelProgress", { Text = "Level 12", Default = 63 })
Farm:AddButton("Add progress", function()
	Quest:Increment(1)
	Level:SetValue(Level.Value + 7)
end)

local Output = Extras:AddSection({ Title = "Output", Description = "A log with a copy button", Side = "Right" })
local Log = Output:AddLog({ Text = "Console", Height = 120, Timestamps = true })
Log:Log("Script loaded")
Log:Log("Found 12 targets")
Log:Log("Something went wrong", Color3.fromRGB(255, 110, 110))

local Preview = Extras:AddSection({ Title = "Preview", Description = "Images, thumbnails or 3D models", Side = "Left" })
Preview:AddImage({ AssetId = 1365767, Height = 130, Caption = "Catalog thumbnail (AssetId)" })

Window:AddSettingsTab({ Title = "Settings", Icon = "settings" })

print(Vanta.Flags.WalkSpeedValue.Value, Vanta.Flags.WalkSpeed.Value)
