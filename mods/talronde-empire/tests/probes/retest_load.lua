-- Retest load of the save RT.name (the driver puts "local RT = { name=.. }" in front of the file). State: MainMenu: loading inside a game freezes it.
-- After the call the loading screen waits for Escape once Lua.log reports OnLoadGameViewStateDone (drive/common.sh rt_load).
-- Output: TSODTL_PROBE rts part=load call=.. result=..
local P = RT or {}
local info = { Name = P.name, Location = SaveLocations.LOCAL_STORAGE, Type = SaveTypes.SINGLE_PLAYER, IsAutosave = false, IsQuicksave = false,
    Directory = SaveDirectories ~= nil and SaveDirectories.DEFAULT or nil }
local ok, result = pcall(Network.LoadGame, info, ServerType.SERVER_TYPE_NONE)
print("TSODTL_PROBE rts part=load call=" .. tostring(ok) .. " result=" .. tostring(result):gsub("[ \t\r\n]", "_"))
