-- X4 save: writes the single-player save TSODTL_X4 (the ledger properties are in it). State: InGame. Status: probe, not yet run in game.
-- Precondition: no advisor popup open (RUN.txt: TutorialLevel -1), or the call writes nothing without an error. Check the file after the call:
--   ls "$CIV6_USER_DIR/Saves/Single/" | grep TSODTL_X4
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x4_save.lua --timeout 30
-- Judge: part=save call=true and the file exists. Then leave the game (RUN.txt), start to the main menu, and run x4_load.lua in the MainMenu state.
-- Output: TSODTL_PROBE x4 part=save call=.. err=.. turn=..
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emitList(id, a, n)
    local parts = {}
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. id .. " " .. table.concat(parts, " "))
end
local function emit(id, ...) emitList(id, { ... }, select("#", ...)) end
local function call(obj, name, ...)
    if obj == nil then return "noobj" end
    local f = obj[name]
    if type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR" end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local info = { Name = "TSODTL_X4", Location = SaveLocations.LOCAL_STORAGE, Type = SaveTypes.SINGLE_PLAYER, IsAutosave = false, IsQuicksave = false }
local ok, err = pcall(Network.SaveGame, info)
emit("x4", "part", "save", "call", ok, "err", ok and "none" or tostring(err):sub(1, 60), "turn", Game.GetCurrentGameTurn())
