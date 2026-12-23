-- X4 load: loads the save TSODTL_X4 from the main menu (loading inside a running game freezes it, impl-plan 0.3). State: MainMenu.
-- Status: probe, not yet run in game. Precondition: the game is at the main menu with the harness enabled (same mod group as when the save was made).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run MainMenu mods/talronde-empire/tests/probes/x4_load.lua --timeout 60
--   then wait for OnLoadGameViewStateDone in Lua.log and press Escape on the loading screen (as drive/start_game.sh does).
-- Judge: part=load call=true; after the load x4_read_gp.lua and x4_read_ui.lua show the same city values as before the save.
-- Output: TSODTL_PROBE x4 part=load call=.. result=.. err=..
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

local info = { Name = "TSODTL_X4", Location = SaveLocations.LOCAL_STORAGE, Type = SaveTypes.SINGLE_PLAYER, IsAutosave = false, IsQuicksave = false,
    Directory = SaveDirectories ~= nil and SaveDirectories.DEFAULT or nil }
local ok, result = pcall(Network.LoadGame, info, ServerType.SERVER_TYPE_NONE)
emit("x4", "part", "load", "call", ok, "result", ok and result or nil, "err", ok and "none" or tostring(result):sub(1, 60))
