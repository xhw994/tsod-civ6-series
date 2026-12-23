-- P6 combat damage: CombatManager.SimulateAttackVersus between two fresh units of players 0 and 1, read three times each.
-- Cases: 20v20, 50v35, 35v50, then each again with the defender at 50 HP, and last 130v85 (Modern Armor 95 + the probe
-- modifier TSOD_TALRONDE_PROBE_CS_PLUS_35 against Mechanized Infantry 85; the modifier stays, so reload the save afterwards).
-- State: GameCore_Tuner. Precondition: two alive major players, player 0 owning a city; the probe harness mod enabled.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/p6_combat.lua --timeout 120
-- Output: TSODTL_PROBE P6 case=<a>v<b> hp=<defender hp> run=<k> aCS=.. dCS=.. aMod=.. dMod=.. dmgToD=.. dmgToA=..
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

local A, D = 0, 1
local attackerPlayer, defenderPlayer = Players[A], Players[D]
if attackerPlayer == nil or defenderPlayer == nil then
    emit("P6", "case", "setup", "err", "need_players_0_and_1")
    return
end
pcall(function()
    attackerPlayer:GetDiplomacy():SetHasMet(D)
    defenderPlayer:GetDiplomacy():SetHasMet(A)
    attackerPlayer:GetDiplomacy():DeclareWarOn(D, WarTypes.SURPRISE_WAR, true)
end)

local function landPair()
    local cap = attackerPlayer:GetCities():GetCapitalCity()
    local x0, y0 = 0, 0
    if cap ~= nil then x0, y0 = cap:GetX(), cap:GetY() end
    for r = 2, 4 do
        for _, p in ipairs(Map.GetNeighborPlots(x0, y0, r)) do
            if not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and p:GetOwner() == -1 and not p:IsCity() then
                for _, q in ipairs(Map.GetNeighborPlots(p:GetX(), p:GetY(), 1)) do
                    if not q:IsWater() and not q:IsMountain() and not q:IsImpassable() and q:GetOwner() == -1 then
                        return p, q
                    end
                end
            end
        end
    end
end

local pa, pd = landPair()
if pa == nil then
    emit("P6", "case", "setup", "err", "no_land_pair")
    return
end

local function make(player, unitType, plot)
    local u = UnitManager.InitUnit(player, unitType, plot:GetX(), plot:GetY())
    if u ~= nil and u:GetX() == plot:GetX() and u:GetY() == plot:GetY() then return u end
    if u ~= nil then UnitManager.Kill(u) end
    return nil
end

local function results(a, d)
    local ok, r = pcall(CombatManager.SimulateAttackVersus, a:GetComponentID(), d:GetComponentID())
    if not ok or type(r) ~= "table" then return nil end
    local att, def = r[CombatResultParameters.ATTACKER], r[CombatResultParameters.DEFENDER]
    return {
        aCS = att and att[CombatResultParameters.COMBAT_STRENGTH], dCS = def and def[CombatResultParameters.COMBAT_STRENGTH],
        aMod = att and att[CombatResultParameters.STRENGTH_MODIFIER], dMod = def and def[CombatResultParameters.STRENGTH_MODIFIER],
        dmgToD = def and def[CombatResultParameters.DAMAGE_TO], dmgToA = att and att[CombatResultParameters.DAMAGE_TO],
    }
end

local function run(label, aType, dType, dDamage)
    local a, d = make(A, aType, pa), make(D, dType, pd)
    if a == nil or d == nil then
        emit("P6", "case", label, "err", "unit_not_placed", "attacker", aType, "defender", dType)
        if a ~= nil then UnitManager.Kill(a) end
        if d ~= nil then UnitManager.Kill(d) end
        return
    end
    if dDamage > 0 then d:SetDamage(dDamage) end
    for k = 1, 3 do
        local r = results(a, d) or {}
        emit("P6", "case", label, "hp", d:GetMaxDamage() - d:GetDamage(), "run", k, "attacker", aType, "defender", dType,
            "aBase", a:GetCombat(), "dBase", d:GetCombat(), "aCS", r.aCS, "dCS", r.dCS, "aMod", r.aMod, "dMod", r.dMod,
            "dmgToD", r.dmgToD, "dmgToA", r.dmgToA)
    end
    UnitManager.Kill(a)
    UnitManager.Kill(d)
end

for _, hit in ipairs({ 0, 50 }) do
    run("20v20", "UNIT_WARRIOR", "UNIT_WARRIOR", hit)
    run("50v35", "UNIT_KNIGHT", "UNIT_SWORDSMAN", hit)
    run("35v50", "UNIT_SWORDSMAN", "UNIT_KNIGHT", hit)
end
local ok, err = pcall(function() attackerPlayer:AttachModifierByID("TSOD_TALRONDE_PROBE_CS_PLUS_35") end)
emit("P6", "case", "130v85", "step", "attach_cs_plus_35", "ok", ok, "err", ok and "none" or err)
run("130v85", "UNIT_MODERN_ARMOR", "UNIT_MECHANIZED_INFANTRY", 0)
run("130v85", "UNIT_MODERN_ARMOR", "UNIT_MECHANIZED_INFANTRY", 50)
