local Vanta = { Version = "1.0.0" }

local getgenv = getgenv or function()
    return shared
end

local Source = getgenv().VantaSource or "https://raw.githubusercontent.com/iamdookie1/Ui3/main/Vanta/src/"
if Source:sub(-1) ~= "/" then
    Source ..= "/"
end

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
    "Elements/RangeSlider",
    "Elements/Progress",
    "Elements/Log",
    "Elements/Image",
    "Elements/Group",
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
