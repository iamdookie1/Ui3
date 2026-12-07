--[[
    Vanta
    A dark, module-based Roblox UI library. Every part lives in its own file under src/;
    this loader fetches them in order and puts them together.

        local Vanta = loadstring(game:HttpGet("https://raw.githubusercontent.com/iamdookie1/Ui3/main/Vanta/init.lua"))()

    Load from somewhere else (a fork, a branch) by setting getgenv().VantaSource to the URL of
    the src/ folder first. In Studio, put the src files as ModuleScripts under a "src" folder
    next to this script and they're required instead.
]]

local Vanta = { Version = "1.0.0" }

local getgenv = getgenv or function()
    return shared
end

local Source = getgenv().VantaSource or "https://raw.githubusercontent.com/iamdookie1/Ui3/main/Vanta/src/"
if Source:sub(-1) ~= "/" then
    Source ..= "/"
end

-- Studio / Rojo: src as ModuleScripts next to this script.
local LocalSource = typeof(script) == "Instance" and script:FindFirstChild("src")

local function Fetch(Path)
    if LocalSource then
        local Node = LocalSource
        for Part in Path:gmatch("[^/]+") do
            Node = Node:FindFirstChild(Part) or error("[Vanta] missing module " .. Path)
        end
        return require(Node)
    end

    local Ok, Code = pcall(game.HttpGet, game, Source .. Path .. ".lua")
    assert(Ok, "[Vanta] couldn't download " .. Path .. ": " .. tostring(Code))
    local Chunk, Err = loadstring(Code, "=Vanta/" .. Path)
    assert(Chunk, "[Vanta] " .. Path .. " failed to compile: " .. tostring(Err))
    return Chunk()
end

-- Load order matters: each module can use what the ones before it added.
local Modules = {
    "Core",
    "Theme",
    "Popups",
    "Notifications",
    "Elements/Label",
    "Elements/Toggle",
    "Elements/Button",
    "Elements/Slider",
    "Elements/Dropdown",
    "Elements/Input",
    "Elements/Keybind",
    "Elements/ColorPicker",
    "Containers",
    "Window",
    "Config",
    "Settings",
}

for _, Path in Modules do
    local Install = Fetch(Path)
    assert(typeof(Install) == "function", "[Vanta] " .. Path .. " must return a function")
    Install(Vanta)
end

return Vanta
