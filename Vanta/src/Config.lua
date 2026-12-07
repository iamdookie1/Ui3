-- Configs: save every flagged element to a JSON file and load it back. Values for elements
-- that don't exist yet wait in V.PendingConfig and apply when the element is created.
return function(V)
    local HttpService = V.Services.HttpService

    V.ConfigFolder = "Vanta/Default"
    V.IgnoreFlags = {}
    V.PendingConfig = {}

    local function HasFiles()
        return typeof(writefile) == "function"
            and typeof(readfile) == "function"
            and typeof(isfile) == "function"
            and typeof(isfolder) == "function"
            and typeof(makefolder) == "function"
            and typeof(listfiles) == "function"
    end
    V.HasFiles = HasFiles

    local function Clean(Name)
        return (tostring(Name or ""):gsub("[^%w%s%-_%.]", ""):gsub("^%s+", ""):gsub("%s+$", ""))
    end

    local function EnsureFolder()
        local Path = ""
        for Part in V.ConfigFolder:gmatch("[^/]+") do
            Path = if Path == "" then Part else Path .. "/" .. Part
            if not isfolder(Path) then
                makefolder(Path)
            end
        end
    end

    local function PathOf(Name)
        return V.ConfigFolder .. "/" .. Name .. ".json"
    end

    function V:SetConfigFolder(Name)
        V.ConfigFolder = "Vanta/" .. Clean(Name)
    end

    -- Flags listed here are never saved (e.g. the config name box itself).
    function V:IgnoreFlag(...)
        for _, Flag in { ... } do
            V.IgnoreFlags[Flag] = true
        end
    end

    function V:SaveConfig(Name)
        Name = Clean(Name)
        if Name == "" or not HasFiles() then
            return false, "No name, or this executor can't save files"
        end
        local Data = {}
        for Flag, Element in V.Flags do
            if not V.IgnoreFlags[Flag] and Element.Save then
                local Ok, Value = pcall(Element.Save, Element)
                if Ok and Value ~= nil then
                    Data[Flag] = Value
                end
            end
        end
        EnsureFolder()
        local Ok, Err = pcall(writefile, PathOf(Name), HttpService:JSONEncode(Data))
        return Ok, Err
    end

    function V:LoadConfig(Name)
        Name = Clean(Name)
        if Name == "" or not HasFiles() or not isfile(PathOf(Name)) then
            return false, "Config not found"
        end
        local Ok, Data = pcall(function()
            return HttpService:JSONDecode(readfile(PathOf(Name)))
        end)
        if not Ok or typeof(Data) ~= "table" then
            return false, "Config is broken"
        end
        for Flag, Value in Data do
            if not V.IgnoreFlags[Flag] then
                local Element = V.Flags[Flag]
                if Element and Element.Load then
                    pcall(Element.Load, Element, Value)
                else
                    V.PendingConfig[Flag] = Value
                end
            end
        end
        return true
    end

    function V:DeleteConfig(Name)
        Name = Clean(Name)
        if not HasFiles() or typeof(delfile) ~= "function" or not isfile(PathOf(Name)) then
            return false
        end
        delfile(PathOf(Name))
        if V:GetAutoload() == Name then
            V:SetAutoload(nil)
        end
        return true
    end

    function V:GetConfigs()
        local Names = {}
        if not HasFiles() then
            return Names
        end
        EnsureFolder()
        for _, File in listfiles(V.ConfigFolder) do
            local Name = tostring(File):gsub("\\", "/"):match("([^/]+)%.json$")
            if Name then
                table.insert(Names, Name)
            end
        end
        table.sort(Names)
        return Names
    end

    local function AutoloadPath()
        return V.ConfigFolder .. "/autoload.txt"
    end

    function V:SetAutoload(Name)
        if not HasFiles() then
            return
        end
        EnsureFolder()
        if Name == nil then
            if typeof(delfile) == "function" and isfile(AutoloadPath()) then
                delfile(AutoloadPath())
            end
            return
        end
        writefile(AutoloadPath(), Clean(Name))
    end

    function V:GetAutoload()
        if not HasFiles() or not isfile(AutoloadPath()) then
            return nil
        end
        local Name = Clean(readfile(AutoloadPath()))
        return if Name ~= "" then Name else nil
    end

    function V:LoadAutoload()
        local Name = V:GetAutoload()
        if Name then
            return V:LoadConfig(Name)
        end
        return false
    end
end
