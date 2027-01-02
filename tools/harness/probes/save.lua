-- Generic single-player save helper. State: InGame.
-- Precondition: TutorialLevel -1 (advisor closed), otherwise Network.SaveGame silently skips writing.
local P = RT or {}
local info = {
    Name = P.name,
    Location = SaveLocations.LOCAL_STORAGE,
    Type = SaveTypes.SINGLE_PLAYER,
    IsAutosave = false,
    IsQuicksave = false,
}
local ok, err = pcall(Network.SaveGame, info)
print("TSOD_HARNESS part=save call=" .. tostring(ok) .. " turn=" .. Game.GetCurrentGameTurn()
    .. (ok and "" or " err=" .. tostring(err):sub(1, 60):gsub("[ \t\r\n]", "_")))
