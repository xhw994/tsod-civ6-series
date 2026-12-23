-- T42 plunder payout: puts one warrior of Andar's stand-in on an improved plot owned by the debtor and pillages it, so that GameEvents.OnPillage fires and the shipped
-- script (Andar.OnPillage) pays a slice of the recovery pool. Two stages.
--   setup   (GameCore_Tuner)  finds a land plot owned by the debtor next to its capital (an improvement is placed with ImprovementBuilder when the plot has none), puts a warrior of
--                             Andar's player on it, stores the unit id in the Game property TSODTL_ANDAR_PILLAGE_UNIT.
--   pillage (InGame)          asks the unit to pillage (UnitManager.RequestOperation with the pillage operation).
-- Status: probe, not yet run in game. Precondition: andar_war_step.lua debtor_war has run (the ledger entry is in default, state=1) and the debtor's capital has owned land.
-- Game properties: TSODTL_ANDAR_STAGE (setup | pillage), TSODTL_ANDAR_A (default local player), TSODTL_ANDAR_D (default the first other major).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_pillage.lua --timeout 30     (setup)
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/andar_pillage.lua --timeout 30           (pillage)
--      andar_x11_listen.lua installed before, andar_ledger_read.lua before and after.
-- Judge: part=pillage canStart=true and request=true; the listener shows GameEvents.OnPillage with its arguments (player, unit, improvement flag, building type) in ctx=gp; the ledger
--   pool falls by slice and the gold rises by the same. A pillage of a district (the plot has a district, not an improvement) pays two slices.
--   No OnPillage line = the event does not fire in this context; the shipped script then has no plunder trigger (report; the ledger read after the pillage shows the pool unchanged).
-- Output: TSODTL_PROBE apl part=setup|pillage ... (fields in each line)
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

local ID = "apl"
local stage = prop("TSODTL_ANDAR_STAGE") or "setup"
local A = prop("TSODTL_ANDAR_A") or Game.GetLocalPlayer()
local D = prop("TSODTL_ANDAR_D")
if D == nil then
    local ok, majors = pcall(PlayerManager.GetAliveMajorIDs)
    if ok and type(majors) == "table" then for _, i in ipairs(majors) do if i ~= A then D = i break end end end
end
if A == nil or D == nil or Players[A] == nil or Players[D] == nil then emit(ID, "part", stage, "err", "players") return end

if stage == "setup" then
    local cap = Players[D]:GetCities():GetCapitalCity()
    if cap == nil then emit(ID, "part", "setup", "err", "no_debtor_capital") return end
    local chosen
    for r = 1, 4 do
        for _, p in ipairs(Map.GetNeighborPlots(cap:GetX(), cap:GetY(), r)) do
            if chosen == nil and p:GetOwner() == D and not p:IsWater() and not p:IsMountain() and not p:IsCity() and p:GetUnitCount() == 0
                and (p:GetDistrictType() == nil or p:GetDistrictType() == -1) then
                chosen = p
            end
        end
        if chosen ~= nil then break end
    end
    if chosen == nil then emit(ID, "part", "setup", "err", "no_free_plot_of_debtor") return end
    local improvement = call(chosen, "GetImprovementType")
    local placed = "kept"
    if improvement == nil or improvement == -1 or improvement == "nomethod" then
        local farm = GameInfo.Improvements["IMPROVEMENT_FARM"]
        local ok = farm ~= nil and pcall(function() ImprovementBuilder.SetImprovementType(chosen, farm.Index, D) end)
        placed = ok and "farm" or "failed"
    end
    local okU, unit = pcall(UnitManager.InitUnit, A, "UNIT_WARRIOR", chosen:GetX(), chosen:GetY())
    if not okU or unit == nil then emit(ID, "part", "setup", "err", "unit_not_created", "plot", chosen:GetX() .. "_" .. chosen:GetY()) return end
    pcall(function() unit:SetProperty("TSODTL_ANDAR_UNIT", 1) end)
    setProp("TSODTL_ANDAR_PILLAGE_UNIT", unit:GetID())
    emit(ID, "part", "setup", "x", chosen:GetX(), "y", chosen:GetY(), "owner", chosen:GetOwner(), "improvement", call(chosen, "GetImprovementType"), "placed", placed,
        "unit", unit:GetID(), "atWar", Players[A]:GetDiplomacy():IsAtWarWith(D), "gold", call(Players[A]:GetTreasury(), "GetGoldBalance"))
elseif stage == "pillage" then
    if UnitManager == nil or UI == nil then emit(ID, "part", "pillage", "err", "needs_InGame_state") return end
    local unit = Players[A]:GetUnits():FindID(prop("TSODTL_ANDAR_PILLAGE_UNIT") or -1)
    if unit == nil then emit(ID, "part", "pillage", "err", "no_unit_run_setup") return end
    local opHash = UnitOperationTypes.PILLAGE
    if opHash == nil and GameInfo.UnitOperations["UNITOPERATION_PILLAGE"] ~= nil then opHash = GameInfo.UnitOperations["UNITOPERATION_PILLAGE"].Hash end
    if opHash == nil then emit(ID, "part", "pillage", "err", "no_pillage_operation") return end
    local gold = call(Players[A]:GetTreasury(), "GetGoldBalance")
    local canStart = UnitManager.CanStartOperation(unit, opHash, nil, true)
    local ok, err = pcall(UnitManager.RequestOperation, unit, opHash, {})
    emit(ID, "part", "pillage", "unit", unit:GetID(), "x", unit:GetX(), "y", unit:GetY(), "canStart", canStart, "request", ok, "err", ok and "none" or tostring(err):sub(1, 60),
        "goldBefore", gold, "turn", Game.GetCurrentGameTurn())
else
    emit(ID, "part", stage, "err", "unknown_stage")
end
