-- X4 stage: grant one relic to the local player by attaching the next harness modifier TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_1..4
-- (MODIFIER_PLAYER_GRANT_RELIC, RelicSource RELIC_SOURCE_TRIBAL_VILLAGE, copy of GOODY_CULTURE_GRANT_ONE_RELIC). State: GameCore_Tuner.
-- Status: probe, not yet run in game. Precondition: x4_setup.lua ran (a slot building holds the relic). Call it up to four times.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x4_relic.lua --timeout 30
-- Judge: part=relic ok=true; within a second the listener prints ui_event GreatWorkCreated (relics also fire it) and, after its recount, ui_send with relic
--   raised by one for the city that took the relic. If the relic stays unplaced (no slot taken) the recount shows no change: record that.
-- Output: TSODTL_PROBE x4 part=relic n=.. ok=.. err=..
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
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local n = (prop("TSODTL_X4_RELIC_N") or 0) + 1
if n > 4 then
    emit("x4", "part", "relic", "n", n, "ok", false, "err", "only_four_modifiers")
else
    local ok, err = pcall(function() Players[pid]:AttachModifierByID("TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_" .. n) end)
    emit("x4", "part", "relic", "n", n, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60), "turn", Game.GetCurrentGameTurn())
    if ok then setProp("TSODTL_X4_RELIC_N", n) end
end
