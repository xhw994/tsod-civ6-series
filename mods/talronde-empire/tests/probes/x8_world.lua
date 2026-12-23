-- X8 world: picks the plots every X8 / T33 / X9 step uses and stores them in Game properties. State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: fresh game (turn 1-5) with TSODTalrondeDragonProbe enabled, two or more major players, both with a capital (drive/start_game.sh founds them),
--   the two at peace. Run once per game; running it again only rereads.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x8_world.lua --timeout 60
-- Judge: part=players pid and opp are alive majors that met; part=plot what=a (own land, free) and what=e (next to a) found; part=border pairs >= 1
--   (pairs = 3 lets T33 test all three units; fewer reuse the first pair); part=minor is optional (a city-state or other non-major owner for the T33 rule table).
-- Property TSODTL_X8_NOMEET = 1 (set before the run) skips the forced contact; see x8_meet.lua.
-- Output: TSODTL_PROBE x8 part=players pid=.. opp=.. cap=x,y   part=plot what=a|e|o1|i1|o2|i2|o3|i3|neutral|minor x=.. y=.. owner=..
--   part=border pairs=..   part=world ok=..
-- Game properties written: TSODTL_X8_PID, _OPP, and for each plot label L: TSODTL_X8_<L>_X, _Y (L = A, E, O1, I1, O2, I2, O3, I3, NEUTRAL, MINOR); _MINOR_PID.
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
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local me = Players[pid]
local opp
for i = 0, 61 do
    local p = Players[i]
    if i ~= pid and p ~= nil and p:IsAlive() and p:IsMajor() then opp = i break end
end
if me == nil or opp == nil then
    emit("x8", "part", "world", "ok", false, "err", "need_two_majors")
    return
end
-- Game property TSODTL_X8_NOMEET = 1 leaves the contact to the game (x8_meet.lua puts a scout next to the opponent's border); otherwise contact is forced
local noMeet = false
pcall(function() noMeet = Game:GetProperty("TSODTL_X8_NOMEET") == 1 end)
if not noMeet then
    pcall(function()
        me:GetDiplomacy():SetHasMet(opp)
        Players[opp]:GetDiplomacy():SetHasMet(pid)
    end)
end
local cap = me:GetCities():GetCapitalCity()
if cap == nil then
    emit("x8", "part", "world", "ok", false, "err", "no_capital")
    return
end
setProp("TSODTL_X8_PID", pid)
setProp("TSODTL_X8_OPP", opp)
emit("x8", "part", "players", "pid", pid, "opp", opp, "cap", cap:GetX() .. "," .. cap:GetY(), "met", call(me:GetDiplomacy(), "HasMet", opp),
    "war", call(me:GetDiplomacy(), "IsAtWarWith", opp))

local function walkable(p)
    return p ~= nil and not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and not p:IsCity()
end
local function plain(p) return walkable(p) and p:GetUnitCount() == 0 end
local function save(label, p)
    setProp("TSODTL_X8_" .. label .. "_X", p:GetX())
    setProp("TSODTL_X8_" .. label .. "_Y", p:GetY())
    emit("x8", "part", "plot", "what", string.lower(label), "x", p:GetX(), "y", p:GetY(), "owner", p:GetOwner())
end

-- A: own or free land near the capital; E: a free land plot next to A (the enemy stands there in the target test)
local a, e
for r = 2, 4 do
    for _, p in ipairs(Map.GetNeighborPlots(cap:GetX(), cap:GetY(), r)) do
        if a == nil and plain(p) and (p:GetOwner() == pid or p:GetOwner() == -1) then
            for _, q in ipairs(Map.GetNeighborPlots(p:GetX(), p:GetY(), 1)) do
                if (q:GetX() ~= p:GetX() or q:GetY() ~= p:GetY()) and plain(q) and (q:GetOwner() == pid or q:GetOwner() == -1) then a, e = p, q break end
            end
        end
    end
end
if a ~= nil then save("A", a) save("E", e) end

-- border pairs: an inside plot owned by the opponent and a walkable plot next to it that the opponent does not own
local used, pairsFound = {}, 0
local function key(p) return p:GetX() .. "," .. p:GetY() end
local function pairNext()
    local best
    for i = 0, Map.GetPlotCount() - 1 do
        local ins = Map.GetPlotByIndex(i)
        if ins:GetOwner() == opp and plain(ins) and not used[key(ins)] then
            for _, out in ipairs(Map.GetNeighborPlots(ins:GetX(), ins:GetY(), 1)) do
                if plain(out) and out:GetOwner() ~= opp and not used[key(out)] then
                    local d = Map.GetPlotDistance(cap:GetX(), cap:GetY(), ins:GetX(), ins:GetY())
                    if best == nil or d < best.d then best = { ins = ins, out = out, d = d } end
                    break
                end
            end
        end
    end
    return best
end
for n = 1, 3 do
    local b = pairNext()
    if b == nil then break end
    used[key(b.ins)], used[key(b.out)] = true, true
    save("O" .. n, b.out)
    save("I" .. n, b.ins)
    pairsFound = pairsFound + 1
end
emit("x8", "part", "border", "pairs", pairsFound)

-- a plot nobody owns (rule table) and a plot owned by a non-major, non-barbarian player (city-state), if there is one
local neutral, minor
for i = 0, Map.GetPlotCount() - 1 do
    local p = Map.GetPlotByIndex(i)
    local o = p:GetOwner()
    if neutral == nil and o == -1 and plain(p) then neutral = p end
    if minor == nil and o >= 0 and o ~= pid and o ~= opp and Players[o] ~= nil and not Players[o]:IsMajor() and not Players[o]:IsBarbarian() and plain(p) then
        minor = p
        setProp("TSODTL_X8_MINOR_PID", o)
    end
end
if neutral ~= nil then save("NEUTRAL", neutral) end
if minor ~= nil then save("MINOR", minor) end
emit("x8", "part", "world", "ok", a ~= nil and pairsFound >= 1, "a", a ~= nil, "pairs", pairsFound, "neutral", neutral ~= nil, "minor", minor ~= nil)
