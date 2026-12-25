-- Andar property round-trip: the shipped script writes the keep-fee bonus (ANDAR_ITEM_PLUS), the ledger strings and counters as player properties.
-- This checks that a non-integer number, a long comma string and a nil survive SetProperty / GetProperty in the Gameplay state and are readable in the InGame state,
-- and that the engine hands back an empty string as 0 and a string of digits as a number (T.GetText of src/Lib/TsoDTL_Lib.lua turns both back into text).
-- State: GameCore_Tuner (stage set) and InGame or GameCore_Tuner (stage read). Status: run in game (docs/test-log.md, T41 and round 13).
-- Precondition: a running game. Game property TSODTL_ANDAR_STAGE: set (default) | read. TSODTL_PLAYER: the player to write on (default the local player).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_prop_roundtrip.lua --timeout 30
--      (stage read:) ... run InGame mods/talronde-empire/tests/probes/andar_prop_roundtrip.lua --timeout 30     then again after the next turn, and after a save and load
-- Judge: every part=prop line with match=true. Stage set prints the value read back at once; stage read in InGame must show the same values (the keep-fee formula in the
--   Mithril script runs in Gameplay and reads them there; the UI never needs them). A 0.5 that reads back as 0 or 1 = the number is rounded: report it.
-- Output: TSODTL_PROBE apr part=prop stage=.. key=.. kind=.. wrote=.. read=.. type=.. match=..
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
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end

local ID = "apr"
local stage = prop("TSODTL_ANDAR_STAGE") or "set"
local pid = prop("TSODTL_PLAYER") or Game.GetLocalPlayer()
local player = Players[pid]
if player == nil then emit(ID, "part", "prop", "err", "no_player_" .. fmt(pid)) return end

local CASES = {
    { "TSODTL_ANDAR_RT_HALF", "decimal", 0.5 },
    { "TSODTL_ANDAR_RT_TWO", "integer", 2 },
    { "TSODTL_ANDAR_RT_TENTH", "decimal", 0.1 },
    { "TSODTL_ANDAR_RT_BIG", "integer", 123456789 },
    { "TSODTL_ANDAR_RT_NEG", "integer", -3 },
    { "TSODTL_ANDAR_RT_LEDGER", "string", "1,10,30,300,300,15,1,90,18" },
    { "TSODTL_ANDAR_RT_LONG", "string", string.rep("2,45,20,120,120,6,0,0,0;", 12) },
    { "TSODTL_ANDAR_RT_EMPTY", "string", "", 0 },             -- the fourth field is what the engine returns when it is not what was written
    { "TSODTL_ANDAR_RT_DIGITS", "string", "196608", 196608 },
    { "TSODTL_ANDAR_RT_NIL", "nil", nil },
}
local bad = 0
for _, case in ipairs(CASES) do
    local key, kind, value = case[1], case[2], case[3]
    if stage == "set" then
        local ok, err = pcall(function() player:SetProperty(key, value) end)
        if not ok then emit(ID, "part", "prop", "stage", stage, "key", key, "kind", kind, "err", tostring(err):sub(1, 60)) bad = bad + 1 end
    end
    local ok, read = pcall(function() return player:GetProperty(key) end)
    local expected = value
    if case[4] ~= nil then expected = case[4] end
    local match = ok and read == expected
    if kind == "decimal" and type(read) == "number" and type(value) == "number" then match = math.abs(read - value) < 1e-6 end
    if not match then bad = bad + 1 end
    emit(ID, "part", "prop", "stage", stage, "key", key, "kind", kind, "wrote", (kind == "string") and #value or value, "read", (type(read) == "string") and #read or read,
        "type", type(read), "match", match)
end
emit(ID, "part", "verdict", "stage", stage, "player", pid, "turn", Game.GetCurrentGameTurn(), "ctx", (UI ~= nil) and "ui" or "gp", "ok", bad == 0, "mismatches", bad)
