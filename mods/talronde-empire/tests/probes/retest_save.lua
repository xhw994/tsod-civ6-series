-- Retest save: a single-player save named RT.name (the driver puts "local RT = { name=.. }" in front of the file). State: InGame.
-- Precondition: no advisor popup open (TutorialLevel -1), or the call writes nothing without an error; the driver checks that the file exists.
-- Output: TSODTL_PROBE rts part=save call=.. turn=..
local P = RT or {}
local info = { Name = P.name, Location = SaveLocations.LOCAL_STORAGE, Type = SaveTypes.SINGLE_PLAYER, IsAutosave = false, IsQuicksave = false }
local ok, err = pcall(Network.SaveGame, info)
print("TSODTL_PROBE rts part=save call=" .. tostring(ok) .. " turn=" .. Game.GetCurrentGameTurn() .. (ok and "" or " err=" .. tostring(err):sub(1, 60):gsub("[ \t\r\n]", "_")))
