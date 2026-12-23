-- Enya Eternal Great Shield (#77, T45/T46 live half): combat strength and healing of Enya's units inside and outside her borders. State: GameCore_Tuner.
-- Status: probe, not yet run in game.
-- Precondition: enya_setup.lua world ran (Game properties TSODTL_ENYA_P, TSODTL_ENYA_F); Enya has a capital with owned plots; the main mod is enabled (the ability and the two
--   modifiers come from the leader trait, this probe attaches nothing). The command is the Game property TSODTL_ENYA_SH.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/enya_shield.lua --timeout 60
-- Commands:
--   war    Enya declares war on the first foreign major (the combat preview wants an enemy; peace readings may need it, same as the dragon harness)
--   make   three Enya warriors on plots of the same flat terrain, 60 damage each: in = inside Enya's borders, out = unowned land, foreign = inside the foreign major's borders;
--          rows part=unit with the ability count of ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD. Units stay where they are (they must not move before the heal reading).
--   sim    for each unit a foreign warrior is created next to it and CombatManager.SimulateAttackVersus is read both ways: part=sim dir=def (Enya's unit defends) and dir=att
--          (it attacks): its COMBAT_STRENGTH (base) and STRENGTH_MODIFIER, and the enemy's. The foreign warrior is removed again.
--   read   the damage of the three units now: healed = 60 - damage. Run it after one turn passed (drive/common.sh pass_turn); the units did not move or fight.
--   clean  kill the three units
-- Judge: ability=1 on all three; sim: eMod(in) - eMod(out) = 5 (the +5 of the shield, same terrain) in both dirs, eMod(foreign) = eMod(out);
--   read: official heal rates are 15 own territory, 10 neutral, 5 enemy (GlobalParameters COMBAT_HEAL_LAND_*), so healed(in) = 25 and healed(out) = 10 means the +10 acts only inside the borders.
-- Output: TSODTL_PROBE enyas part=war|unit|sim|read|clean ...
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

local ID = "enyas"
local SHIELD = "ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD"
local WARRIOR = "UNIT_WARRIOR"
local DAMAGE = 60
local CASES = { "in", "out", "foreign" }
local cmd = prop("TSODTL_ENYA_SH") or "make"
local E = prop("TSODTL_ENYA_P")
local F = tonumber((tostring(prop("TSODTL_ENYA_F") or ""):match("(%d+)")))
if E == nil or F == nil then emit(ID, "part", cmd, "err", "no_enya_run_enya_setup_world") return end

local function ownedPlots(city)
    local list = {}
    local ok, plots = pcall(function() return Map.GetCityPlots():GetPurchasedPlots(city) end)
    if not ok or type(plots) ~= "table" then ok, plots = pcall(function() return city:GetOwnedPlots() end) end
    for _, v in ipairs(ok and type(plots) == "table" and plots or {}) do
        local plot = type(v) == "number" and Map.GetPlotByIndex(v) or v
        if plot ~= nil then list[#list + 1] = plot end
    end
    return list
end
local function flat(p)
    return p ~= nil and not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and not p:IsCity() and p:GetUnitCount() == 0
        and p:GetFeatureType() == -1 and p:GetResourceType() == -1 and p:GetImprovementType() == -1
end
local function terrainOf(p)
    local row = GameInfo.Terrains[p:GetTerrainType()]
    return row and row.TerrainType or "unknown"
end
local function makeUnit(pid, plot)
    local ok, u = pcall(UnitManager.InitUnit, pid, WARRIOR, plot:GetX(), plot:GetY())
    if not ok or u == nil then return nil, ok and "nil" or tostring(u):sub(1, 50) end
    if u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY() then pcall(UnitManager.Kill, u) return nil, "not_placed" end
    return u
end
local function saved(case) return prop("TSODTL_ENYA_U_" .. case) end
local function unitOf(case)
    local id = saved(case)
    return id ~= nil and id >= 0 and Players[E]:GetUnits():FindID(id) or nil
end
local function result(a, d)
    local ok, r = pcall(CombatManager.SimulateAttackVersus, a:GetComponentID(), d:GetComponentID())
    if not ok or type(r) ~= "table" then return nil, ok and "nil_result" or tostring(r):sub(1, 50) end
    local att, def = r[CombatResultParameters.ATTACKER], r[CombatResultParameters.DEFENDER]
    if att == nil or def == nil then return nil, "no_sides" end
    return { aCS = att[CombatResultParameters.COMBAT_STRENGTH], aMod = att[CombatResultParameters.STRENGTH_MODIFIER] or 0,
        dCS = def[CombatResultParameters.COMBAT_STRENGTH], dMod = def[CombatResultParameters.STRENGTH_MODIFIER] or 0,
        dmgToD = def[CombatResultParameters.DAMAGE_TO], dmgToA = att[CombatResultParameters.DAMAGE_TO] }
end

if cmd == "war" then
    local ok, err = pcall(function() Players[E]:GetDiplomacy():DeclareWarOn(F, WarTypes.SURPRISE_WAR, true) end)
    emit(ID, "part", "war", "call", ok and "ok" or tostring(err):sub(1, 50), "foreign", F, "atWar", call(Players[E]:GetDiplomacy(), "IsAtWarWith", F))
elseif cmd == "make" then
    local cap = Players[E]:GetCities():GetCapitalCity()
    if cap == nil then emit(ID, "part", "unit", "err", "no_capital") return end
    local fcap = Players[F]:GetCities():GetCapitalCity()
    local inside
    for _, p in ipairs(ownedPlots(cap)) do
        if inside == nil and flat(p) and p:GetOwner() == E then inside = p end
    end
    if inside == nil then emit(ID, "part", "unit", "err", "no_flat_plot_in_enya_territory") return end
    local terrain = terrainOf(inside)
    local outside, foreign
    for i = 0, Map.GetPlotCount() - 1 do
        local p = Map.GetPlotByIndex(i)
        if flat(p) and terrainOf(p) == terrain then
            if outside == nil and p:GetOwner() == -1 then outside = p end
            if foreign == nil and p:GetOwner() == F then foreign = p end
        end
    end
    local plots = { inside, outside, foreign }
    for k, case in ipairs(CASES) do
        local p = plots[k]
        if p == nil then
            emit(ID, "part", "unit", "case", case, "err", "no_" .. terrain .. "_plot")
        else
            local u, why = makeUnit(E, p)
            if u == nil then
                emit(ID, "part", "unit", "case", case, "err", why)
            else
                pcall(function() u:SetDamage(DAMAGE) end)
                setProp("TSODTL_ENYA_U_" .. case, u:GetID())
                emit(ID, "part", "unit", "case", case, "unit", u:GetID(), "plot", p:GetIndex(), "x", p:GetX(), "y", p:GetY(), "terrain", terrain, "owner", p:GetOwner(),
                    "ability", call(u:GetAbility(), "GetAbilityCount", SHIELD), "combat", u:GetCombat(), "damage", u:GetDamage(), "turn", Game.GetCurrentGameTurn())
            end
        end
    end
elseif cmd == "sim" then
    for _, case in ipairs(CASES) do
        local u = unitOf(case)
        if u == nil then
            emit(ID, "part", "sim", "case", case, "err", "no_unit")
        else
            local spot
            for _, q in ipairs(Map.GetNeighborPlots(u:GetX(), u:GetY(), 1)) do
                if spot == nil and flat(q) then spot = q end
            end
            local enemy = spot ~= nil and makeUnit(F, spot) or nil
            if enemy == nil then
                emit(ID, "part", "sim", "case", case, "err", "no_enemy_spot")
            else
                local def, whyD = result(enemy, u)
                local att, whyA = result(u, enemy)
                emit(ID, "part", "sim", "case", case, "dir", "def", "eCS", def and def.dCS, "eMod", def and def.dMod, "xCS", def and def.aCS, "xMod", def and def.aMod,
                    "dmgToE", def and def.dmgToD, "err", def and "none" or whyD)
                emit(ID, "part", "sim", "case", case, "dir", "att", "eCS", att and att.aCS, "eMod", att and att.aMod, "xCS", att and att.dCS, "xMod", att and att.dMod,
                    "dmgToE", att and att.dmgToA, "err", att and "none" or whyA)
                pcall(UnitManager.Kill, enemy)
            end
        end
    end
elseif cmd == "read" then
    for _, case in ipairs(CASES) do
        local u = unitOf(case)
        if u == nil then
            emit(ID, "part", "read", "case", case, "err", "no_unit_or_dead")
        else
            emit(ID, "part", "read", "case", case, "unit", u:GetID(), "damage", u:GetDamage(), "healed", DAMAGE - u:GetDamage(), "owner", Map.GetPlot(u:GetX(), u:GetY()):GetOwner(),
                "turn", Game.GetCurrentGameTurn())
        end
    end
elseif cmd == "clean" then
    for _, case in ipairs(CASES) do
        local u = unitOf(case)
        if u ~= nil then pcall(UnitManager.Kill, u) end
        setProp("TSODTL_ENYA_U_" .. case, -1)
    end
    emit(ID, "part", "clean", "done", true)
else
    emit(ID, "part", cmd, "err", "unknown_command")
end
