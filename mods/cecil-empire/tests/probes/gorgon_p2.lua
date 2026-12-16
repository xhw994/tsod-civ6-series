-- P2 production-list reading for the local player: which of Observation Balloon, Drone, Gorgon Platform (and a Biplane as the control) the capital may build.
-- State: InGame. Run it at stage 0 (before Flight), after Flight, after Computers, and once more after switching the local player to an AI
-- (python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner -e "PlayerManager.SetLocalPlayerAndObserver(1)" then this file again; switch back with ...(0)).
-- Precondition: gorgon_p2_setup.lua ran; the stage number comes from the game property TSODCE_P2_STAGE.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p2.lua --timeout 30
-- Output: [TsoDCE-P2] step=unit stage=.. player=.. unit=.. canProduceHash=.. canProduceTable=.. canProduceFull=.. queueCost=.. dbCost=.. prereq=..
-- Pass for player 0 (Cecil): the Gorgon is producible from Flight on; the Drone is never producible; once the Gorgon is producible the Balloon is not.
-- Pass for an AI of another civilization: the Gorgon is never producible; Balloon until Computers, Drone from Computers on (vanilla order).

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P2]"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
end
local function emit(...)
    local a, parts = { ... }, {}
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = tostring(a[i]) .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end
-- a missing object, a missing method or an error comes back as a marker string, never as a Lua error
local function call(obj, name, ...)
    if type(obj) ~= "table" and type(obj) ~= "userdata" then return "noobj" end
    local okf, f = pcall(function() return obj[name] end)
    if not okf or type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR:" .. tostring(r):sub(1, 50) end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
local player = Players[pid]
local cap = player ~= nil and player:GetCities():GetCapitalCity() or nil
if cap == nil then emit("step", "unit", "err", "no_capital", "player", pid) return end
local stage = prop("TSODCE_P2_STAGE")
local queue = cap:GetBuildQueue()
local techs = player:GetTechs()
emit("step", "header", "stage", stage, "player", pid, "civ", PlayerConfigurations[pid]:GetCivilizationTypeName(),
    "hasFlight", techs:HasTech(GameInfo.Technologies["TECH_FLIGHT"].Index),
    "hasComputers", techs:HasTech(GameInfo.Technologies["TECH_COMPUTERS"].Index), "turn", Game.GetCurrentGameTurn())
local formation = MilitaryFormationTypes and MilitaryFormationTypes.STANDARD_MILITARY_FORMATION or 0
for _, name in ipairs({ "UNIT_OBSERVATION_BALLOON", "UNIT_DRONE", "UNIT_TSOD_GORGON_PLATFORM", "UNIT_BIPLANE" }) do
    local row = GameInfo.Units[name]
    if row ~= nil then
        local okF, full = pcall(function() return queue:CanProduce(row.Hash, false, true) end)
        emit("step", "unit", "stage", stage, "player", pid, "unit", name, "prereq", row.PrereqTech, "dbCost", row.Cost,
            "canTrain", row.CanTrain, "canProduceHash", call(queue, "CanProduce", row.Hash, true),
            "canProduceTable", call(queue, "CanProduce", { UnitType = row.Hash, MilitaryFormationType = formation }, true),
            "canProduceFull", okF and full or "ERR", "queueCost", call(queue, "GetUnitCost", row.Index))
    else
        emit("step", "unit", "unit", name, "err", "no_row")
    end
end
