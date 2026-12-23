-- X9 setup, monster faction (#74, impl-plan 4.4 X9, T37): finds the players, puts the exclusive-faction stand-in at permanent war, and builds one test group per
-- faction candidate with a sentinel of every other player next to it. State: GameCore_Tuner. Status: probe, run in game 2026-12-16.
-- Precondition: fresh game (turn 1-5) with TSODTalrondeRiteProbe enabled, capitals founded (drive/start_game.sh does it), at least three major players
--   (slot 0 = human stand-in for Talronde, slot 1 = other civilization, slot 2 = the exclusive faction stand-in) and, to read city-state hostility, one city-state.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/rite_x9_setup.lua --timeout 60
--   Game property TSODTL_RITE_E_WAR = 0 before the run skips the war and never-peace setup of the exclusive faction (the stand-in then stays an ordinary AI).
-- Groups (one unit each, next to the capital of the human, a sentinel of every other player on the free plots around it):
--   FREE   unit of the Free Cities player (PlayerManager.GetFreeCitiesPlayerID)         candidate 1: free city
--   BARB   unit of the barbarian player (PlayerManager.GetAliveBarbarianIDs)            candidate 2: barbarians, no ability
--   BARBI  the same player, the ORDEAL probe type with its stand-in ability              candidate 2: barbarians plus the exclusive ability
--   HORDE  unit of the major player in slot 2, at war with everybody, NeverMakePeaceWith both ways (the Pirates scenario recipe)   candidate 3: exclusive faction
-- Judge: part=setup ok=true and a part=group row with placed=true for every group the game has the player for; part=skip rows name the missing players.
-- Output: TSODTL_PROBE rx9 part=roles / part=war_setup / part=group / part=skip / part=setup
-- Game properties written: TSODTL_RITE_H, _O, _E, _M (first city-state or -1), _F, _B (player ids or -1), TSODTL_RITE_G_<GROUP> ("owner,id,x,y"),
--   TSODTL_RITE_S_<GROUP> ("owner,id,x,y;..." sentinels), TSODTL_RITE_GROUPS (names, comma separated).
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
local function fcall(f, ...)
    if type(f) ~= "function" then return false, "nofunction" end
    return pcall(f, ...)
end
-- test-unit helpers: free land plots, unit creation with the probe mark, and the roles of the run (written by rite_x9_setup.lua)
local function landOK(p)
    return p ~= nil and not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and not p:IsCity() and p:GetUnitCount() == 0
end
local function ring1(p)
    local out = {}
    for _, q in ipairs(Map.GetNeighborPlots(p:GetX(), p:GetY(), 1)) do
        if q:GetX() ~= p:GetX() or q:GetY() ~= p:GetY() then out[#out + 1] = q end
    end
    return out
end
local function freeRing(p)
    local out = {}
    for _, q in ipairs(ring1(p)) do if landOK(q) then out[#out + 1] = q end end
    return out
end
local function makeUnit(pid, unitType, plot)
    local ok, u = pcall(UnitManager.InitUnit, pid, unitType, plot:GetX(), plot:GetY())
    if not ok or u == nil then return nil, ok and "nil" or tostring(u):sub(1, 60) end
    if u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY() then pcall(UnitManager.Kill, u) return nil, "not_placed" end
    pcall(function() u:SetProperty("TSODTL_RITE", 1) end)
    return u
end
local function aliveIds()
    local ids, seen = {}, {}
    local ok, all = pcall(PlayerManager.GetAliveIDs)
    if ok and type(all) == "table" then for _, i in ipairs(all) do if not seen[i] then seen[i] = true ids[#ids + 1] = i end end end
    local okF, f = pcall(PlayerManager.GetFreeCitiesPlayerID)
    if okF and type(f) == "number" and f >= 0 and not seen[f] then seen[f] = true ids[#ids + 1] = f end
    local okB, b = pcall(PlayerManager.GetAliveBarbarianIDs)
    if okB and type(b) == "table" then for _, i in ipairs(b) do if not seen[i] then seen[i] = true ids[#ids + 1] = i end end end
    return ids
end
-- kills every unit that carries the probe mark (units made by makeUnit); returns the count
local function cleanup()
    local list = {}
    for _, pid in ipairs(aliveIds()) do
        local p = Players[pid]
        if p ~= nil then
            for _, u in p:GetUnits():Members() do
                if u:GetProperty("TSODTL_RITE") ~= nil then list[#list + 1] = u end
            end
        end
    end
    for _, u in ipairs(list) do pcall(UnitManager.Kill, u) end
    return #list
end
local function unitOf(owner, id)
    if owner == nil or id == nil or owner < 0 or Players[owner] == nil then return nil end
    return Players[owner]:GetUnits():FindID(id)
end
-- "owner,id,x,y;owner,id,x,y" <-> list of { owner, id, x, y }
local function encode(list)
    local parts = {}
    for _, r in ipairs(list) do parts[#parts + 1] = table.concat({ r[1], r[2], r[3], r[4] }, ",") end
    return table.concat(parts, ";")
end
local function decode(s)
    local out = {}
    if type(s) ~= "string" then return out end
    for item in string.gmatch(s, "[^;]+") do
        local o, i, x, y = string.match(item, "^(-?%d+),(-?%d+),(-?%d+),(-?%d+)$")
        if o ~= nil then out[#out + 1] = { tonumber(o), tonumber(i), tonumber(x), tonumber(y) } end
    end
    return out
end
local ID = "rx9"
local WARRIOR = "UNIT_WARRIOR"
local MONSTER = "UNIT_TSOD_TALRONDE_RITE_PROBE_MONSTER"
local ORDEAL = "UNIT_TSOD_TALRONDE_RITE_PROBE_MONSTER_ORDEAL"

local removed = cleanup()

local majors = {}
local okM, majorIds = pcall(PlayerManager.GetAliveMajorIDs)
if okM and type(majorIds) == "table" then
    for _, i in ipairs(majorIds) do majors[#majors + 1] = i end
end
local H = Game.GetLocalPlayer()
if H == nil or H < 0 or Players[H] == nil then H = majors[1] end
local O, E
for _, i in ipairs(majors) do
    if i ~= H then
        if O == nil then O = i elseif E == nil then E = i end
    end
end
local minors = {}
local okN, minorIds = pcall(PlayerManager.GetAliveMinorIDs)
if okN and type(minorIds) == "table" then for _, i in ipairs(minorIds) do minors[#minors + 1] = i end end
local okF, F = pcall(PlayerManager.GetFreeCitiesPlayerID)
if not okF or type(F) ~= "number" or F < 0 or Players[F] == nil then F = nil end
local B
local okB, barbs = pcall(PlayerManager.GetAliveBarbarianIDs)
if okB and type(barbs) == "table" then B = barbs[1] end
if B == nil then
    for i = 0, 63 do
        local p = Players[i]
        if p ~= nil and call(p, "IsBarbarian") == true then B = i break end
    end
end
emit(ID, "part", "roles", "removedOld", removed, "human", H, "other", O, "exclusive", E, "minors", table.concat(minors, ","), "free", F, "barb", B,
    "turn", Game.GetCurrentGameTurn())
setProp("TSODTL_RITE_H", H or -1) setProp("TSODTL_RITE_O", O or -1) setProp("TSODTL_RITE_E", E or -1)
setProp("TSODTL_RITE_M", minors[1] or -1) setProp("TSODTL_RITE_F", F or -1) setProp("TSODTL_RITE_B", B or -1)
if H == nil or Players[H] == nil then emit(ID, "part", "setup", "ok", false, "err", "no_human_major") return end
local cap = Players[H]:GetCities():GetCapitalCity()
if cap == nil then emit(ID, "part", "setup", "ok", false, "err", "no_capital_run_start_game") return end

-- everybody that can meet meets; the exclusive faction goes to war with every other player and never makes peace (Pirates scenario recipe)
local everyone = {}
for _, i in ipairs(majors) do everyone[#everyone + 1] = i end
for _, i in ipairs(minors) do everyone[#everyone + 1] = i end
for _, a in ipairs(everyone) do
    for _, b in ipairs(everyone) do
        if a ~= b and Players[a] ~= nil and Players[b] ~= nil then fcall(function() Players[a]:GetDiplomacy():SetHasMet(b) end) end
    end
    for _, s in ipairs({ F, B }) do
        if s ~= nil and Players[a] ~= nil then fcall(function() Players[a]:GetDiplomacy():SetHasMet(s) end) end
    end
end
if E ~= nil and prop("TSODTL_RITE_E_WAR") ~= 0 then
    local wars, nevers, errs = 0, 0, 0
    for _, t in ipairs(everyone) do
        if t ~= E then
            local okW = pcall(function() Players[E]:GetDiplomacy():DeclareWarOn(t, WarTypes.FORMAL_WAR, true) end)
            local okN1 = pcall(function() Players[E]:GetDiplomacy():NeverMakePeaceWith(t) end)
            local okN2 = pcall(function() Players[t]:GetDiplomacy():NeverMakePeaceWith(E) end)
            if okW then wars = wars + 1 else errs = errs + 1 end
            if okN1 and okN2 then nevers = nevers + 1 else errs = errs + 1 end
        end
    end
    emit(ID, "part", "war_setup", "exclusive", E, "warDeclared", wars, "neverPeaceSet", nevers, "errors", errs)
else
    emit(ID, "part", "war_setup", "exclusive", E, "skipped", true)
end

-- sentinels: one warrior of every player that could attack the group (human, other, exclusive, first city-state)
local sentinelPlayers = {}
for _, i in ipairs({ H, O, E, minors[1] }) do if i ~= nil then sentinelPlayers[#sentinelPlayers + 1] = i end end

local groups = {
    { name = "FREE", owner = F, unitType = MONSTER, why = "no_free_cities_player" },
    { name = "BARB", owner = B, unitType = MONSTER, why = "no_barbarian_player" },
    { name = "BARBI", owner = B, unitType = ORDEAL, why = "no_barbarian_player" },
    { name = "HORDE", owner = E, unitType = MONSTER, why = "need_three_majors" },
}
local sites = {}
-- a free land plot 3..12 tiles from the capital, 3 tiles from the other groups, with room for the sentinels and one apostle on its ring (best ring when none has enough)
local function siteFor(need)
    local best, bestN
    for r = 3, 12 do
        for _, p in ipairs(Map.GetNeighborPlots(cap:GetX(), cap:GetY(), r)) do
            if landOK(p) then
                local far = true
                for _, s in ipairs(sites) do
                    if Map.GetPlotDistance(p:GetX(), p:GetY(), s:GetX(), s:GetY()) < 3 then far = false break end
                end
                if far then
                    local n = #freeRing(p)
                    if n >= need then return p end
                    if bestN == nil or n > bestN then best, bestN = p, n end
                end
            end
        end
    end
    return best
end

local names, built = {}, 0
for _, g in ipairs(groups) do
    if g.owner == nil or Players[g.owner] == nil then
        emit(ID, "part", "skip", "group", g.name, "reason", g.why)
    else
        local need = 1
        for _, sp in ipairs(sentinelPlayers) do if sp ~= g.owner then need = need + 1 end end
        local site = siteFor(need)
        local unit, err
        if site ~= nil then unit, err = makeUnit(g.owner, g.unitType, site) else err = "no_site" end
        if unit == nil then
            emit(ID, "part", "group", "group", g.name, "owner", g.owner, "placed", false, "err", err)
        else
            sites[#sites + 1] = site
            local sentinels, ring = {}, freeRing(site)
            local ringIdx = 1
            for _, sp in ipairs(sentinelPlayers) do
                if sp ~= g.owner then
                    local s
                    while s == nil and ring[ringIdx] ~= nil do
                        s = makeUnit(sp, WARRIOR, ring[ringIdx])
                        ringIdx = ringIdx + 1
                    end
                    if s ~= nil then sentinels[#sentinels + 1] = { sp, s:GetID(), s:GetX(), s:GetY() } end
                end
            end
            setProp("TSODTL_RITE_G_" .. g.name, encode({ { g.owner, unit:GetID(), unit:GetX(), unit:GetY() } }))
            setProp("TSODTL_RITE_S_" .. g.name, encode(sentinels))
            names[#names + 1] = g.name
            built = built + 1
            emit(ID, "part", "group", "group", g.name, "owner", g.owner, "type", (g.unitType:gsub("^UNIT_TSOD_TALRONDE_RITE_PROBE_", "")), "placed", true,
                "unit", unit:GetID(), "x", unit:GetX(), "y", unit:GetY(), "sentinels", #sentinels,
                "sentinelOwners", (function() local o = {} for _, s in ipairs(sentinels) do o[#o + 1] = s[1] end return table.concat(o, ",") end)())
        end
    end
end
setProp("TSODTL_RITE_GROUPS", table.concat(names, ","))
emit(ID, "part", "setup", "ok", built > 0, "groups", built, "names", table.concat(names, ","), "turn", Game.GetCurrentGameTurn())
