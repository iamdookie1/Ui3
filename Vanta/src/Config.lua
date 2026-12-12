return function(V)
    local HttpService = V.Services.HttpService

    V.ConfigRoot = "Vanta/Default"
    V.ConfigFolderName = "Default"
    V.ConfigFolder = "Vanta/Default/Default"
    V.IgnoreFlags = {}
    V.ConfigFolderCallbacks = {}

    local function FoldersChanged()
        for _, Callback in V.ConfigFolderCallbacks do
            V:SafeCall(Callback)
        end
    end

    function V:OnConfigFolderChanged(Callback)
        table.insert(V.ConfigFolderCallbacks, Callback)
    end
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

    local function EnsurePath(Full)
        local Path = ""
        for Part in Full:gmatch("[^/]+") do
            Path = if Path == "" then Part else Path .. "/" .. Part
            if not isfolder(Path) then
                makefolder(Path)
            end
        end
    end

    local function EnsureFolder()
        EnsurePath(V.ConfigFolder)
    end

    local function PathOf(Name)
        return V.ConfigFolder .. "/" .. Name .. ".json"
    end

    local function PlaceId()
        return tonumber(game.PlaceId) or 0
    end

    local function GameKey()
        local Id = tonumber(game.GameId) or 0
        return if Id ~= 0 then Id else PlaceId()
    end

    local function GamesPath(Suffix)
        return V.ConfigRoot .. "/games/" .. tostring(GameKey()) .. (Suffix or "") .. ".txt"
    end

    local function ReadName(Path)
        if HasFiles() and isfile(Path) then
            local Name = Clean(readfile(Path))
            if Name ~= "" then
                return Name
            end
        end
        return nil
    end

    local function WriteName(Path, Name)
        if HasFiles() then
            EnsurePath(V.ConfigRoot .. "/games")
            pcall(writefile, Path, Name)
        end
    end

    function V:SetConfigRoot(Name)
        Name = Clean(Name)
        V.ConfigRoot = "Vanta/" .. (if Name ~= "" then Name else "Default")
        V.ConfigFolder = V.ConfigRoot .. "/" .. V.ConfigFolderName
    end

    function V:GetGameFolderName()
        local Saved = ReadName(GamesPath(".default"))
        if Saved then
            return Saved
        end
        local Name
        if PlaceId() == 0 then
            Name = "Studio"
        else
            local Ok, Info = pcall(function()
                return V.Services.MarketplaceService:GetProductInfo(PlaceId())
            end)
            Name = if Ok and typeof(Info) == "table" then Clean(Info.Name) else ""
            if Name == "" then
                Name = "Game " .. tostring(GameKey())
            end
        end
        WriteName(GamesPath(".default"), Name)
        return Name
    end

    function V:SetConfigFolder(Name, Remember)
        Name = Clean(Name)
        if Name == "" then
            return false
        end
        V.ConfigFolderName = Name
        V.ConfigFolder = V.ConfigRoot .. "/" .. Name
        if HasFiles() then
            EnsureFolder()
            if Remember ~= false then
                WriteName(GamesPath(), Name)
            end
        end
        FoldersChanged()
        return true
    end

    function V:UseGameFolder()
        local Name = ReadName(GamesPath())
            or ReadName(V.ConfigRoot .. "/games/" .. tostring(PlaceId()) .. ".txt")
            or V:GetGameFolderName()
        V:SetConfigFolder(Name)
        return Name
    end

    function V:GetConfigFolders()
        local Names = {}
        if not HasFiles() then
            return { V.ConfigFolderName }
        end
        EnsurePath(V.ConfigRoot)
        for _, Entry in listfiles(V.ConfigRoot) do
            local Path = tostring(Entry):gsub("\\", "/")
            local Name = Path:match("([^/]+)$")
            if Name and Name ~= "games" and isfolder(V.ConfigRoot .. "/" .. Name) then
                table.insert(Names, Name)
            end
        end
        if not table.find(Names, V.ConfigFolderName) then
            table.insert(Names, V.ConfigFolderName)
        end
        table.sort(Names, function(A, B)
            return A:lower() < B:lower()
        end)
        return Names
    end

    function V:CreateConfigFolder(Name)
        Name = Clean(Name)
        if Name == "" or Name == "games" or not HasFiles() then
            return false
        end
        EnsurePath(V.ConfigRoot .. "/" .. Name)
        FoldersChanged()
        return true
    end

    function V:DeleteConfigFolder(Name)
        Name = Clean(Name)
        if Name == "" or typeof(delfolder) ~= "function" or not HasFiles() then
            return false
        end
        local Path = V.ConfigRoot .. "/" .. Name
        if not isfolder(Path) then
            return false
        end
        delfolder(Path)
        if Name == V.ConfigFolderName then
            V:SetConfigFolder(V:GetGameFolderName())
        else
            FoldersChanged()
        end
        return true
    end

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
