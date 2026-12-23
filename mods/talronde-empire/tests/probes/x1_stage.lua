-- X1 stage step: move the scenario cities to the next stacking stage. State: GameCore_Tuner.
-- Precondition: x1_setup.lua ran and x1_watch.lua printed part=done for the current stage. One call = one stage.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x1_stage.lua --timeout 60
-- Stages (growth modifiers added on top of the stage before; the table is balance-analysis.md 2.2):
--   A (setup)  ecstatic +20 or happy +10, stop on the city
--   B          official HANGING_GARDEN_ADDGROWTH +15 and WC_RES_CITY_GROWTH_BONUS +20 on the player
--   C          official SURPLUS_LOGISTICS_EXTRA_GROWTH +20 on every city, and the three MIMIC rows +15 +15 +10: ecstatic city sums to +115
--   D          player-scope TSOD_TALRONDE_EGGS_PROBE_STOP_220 on the player (the shipped form); C0 carries no city stop and tests it alone
-- Output: TSODTL_PROBE x1 part=stage from=A to=B step=<modifier> ok=true|false err=..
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

local pid = prop("TSODTL_PLAYER") or Game.GetLocalPlayer()
local player = Players[pid]
local cities = player:GetCities()
local from = prop("TSODTL_X1_STAGE")
local n = prop("TSODTL_X1_N")
if from == nil or n == nil then
    emit("x1", "part", "stage", "err", "run_x1_setup_first")
    return
end
local NEXT = { A = "B", B = "C", C = "D" }
local to = NEXT[from]
if to == nil then
    emit("x1", "part", "stage", "from", from, "err", "no_next_stage")
    return
end

local function attachPlayer(id)
    local ok, err = pcall(function() player:AttachModifierByID(id) end)
    emit("x1", "part", "stage", "from", from, "to", to, "step", id, "scope", "player", "ok", ok, "err", ok and "none" or err)
end
local function attachCity(city, scn, id)
    local ok, err = pcall(function() city:AttachModifierByID(id) end)
    emit("x1", "part", "stage", "from", from, "to", to, "step", id, "scope", "city", "scn", scn, "ok", ok, "err", ok and "none" or err)
end

if to == "B" then
    attachPlayer("HANGING_GARDEN_ADDGROWTH")
    attachPlayer("WC_RES_CITY_GROWTH_BONUS")
elseif to == "C" then
    for i = 1, n do
        local city = cities:FindID(prop("TSODTL_X1_CITY_" .. i))
        local scn = prop("TSODTL_X1_SCN_" .. i)
        if city == nil then
            emit("x1", "part", "stage", "from", from, "to", to, "scn", scn, "err", "city_missing")
        else
            attachCity(city, scn, "SURPLUS_LOGISTICS_EXTRA_GROWTH")
            attachCity(city, scn, "TSOD_TALRONDE_EGGS_PROBE_MIMIC_COLONIAL_15")
            attachCity(city, scn, "TSOD_TALRONDE_EGGS_PROBE_MIMIC_PALENQUE_15")
            attachCity(city, scn, "TSOD_TALRONDE_EGGS_PROBE_MIMIC_FERTILITY_10")
        end
    end
else
    attachPlayer("TSOD_TALRONDE_EGGS_PROBE_STOP_220")
end

setProp("TSODTL_X1_STAGE", to)
setProp("TSODTL_LABEL", "x1:stage" .. to)
emit("x1", "part", "stage_done", "from", from, "to", to, "turn", Game.GetCurrentGameTurn())
