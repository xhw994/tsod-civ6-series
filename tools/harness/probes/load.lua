-- Generic single-player load helper. State: MainMenu (loading in-game freezes Civ6).
local P = RT or {}
local info = {
    Name = P.name,
    Location = SaveLocations.LOCAL_STORAGE,
    Type = SaveTypes.SINGLE_PLAYER,
    IsAutosave = false,
    IsQuicksave = false,
    Directory = SaveDirectories ~= nil and SaveDirectories.DEFAULT or nil,
}
local ok, result = pcall(Network.LoadGame, info, ServerType.SERVER_TYPE_NONE)
print("TSOD_HARNESS part=load call=" .. tostring(ok) .. " result=" .. tostring(result):gsub("[ \t\r\n]", "_"))
