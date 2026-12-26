-- Stand-in world of the retest dry run: tuner_client.py, the game process, xdotool and ps in one file. It models only what the retest probes and
-- drivers touch, and writes mod log lines in the shapes of the shipped scripts (retest_dryrun.lua checks those shapes against the sources).
-- It proves no engine behaviour (impl-plan 0.4).
--   luajit stub_env.lua states | run <state> <file | -e code> [--timeout N] | devbox | modgroup .. | click x y | key k | ps <args..>
--   STANDIN_STATE world file, LUALOG log file, SAVE_DIR save folder, STANDIN_CFG Lua table of faults, e.g. "{ noHook = true }"

local STATE, LUALOG, SAVE_DIR = os.getenv("STANDIN_STATE"), os.getenv("LUALOG"), os.getenv("SAVE_DIR")
local CFG = assert(loadstring("return " .. (os.getenv("STANDIN_CFG") or "{}")))()
assert(STATE and LUALOG and SAVE_DIR, "STANDIN_STATE, LUALOG and SAVE_DIR must be set")

local ORIGIN = { 273, 120 }
local ENVOY, DRAGON = "UNIT_TSOD_TALRONDE_MITHRIL_ENVOY", "UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON"
local CAPITALS = { { 8, 8 }, { 20, 8 }, { 32, 8 }, { 8, 24 }, { 20, 24 }, { 32, 24 } }
local BARB = 63
local SIGHT = 3                                                       -- distance from a city at which a unit meets its owner
local WALKERS = { UNIT_SCOUT = true, UNIT_WARRIOR = true }
local PAIRS = {
    { "ANDAR", "LEADER_TSOD_GAWAIN_CECIL", "ANDAR_GAWAIN" }, { "ANDAR", "LEADER_TSOD_BELSETIA_MORNINGSTAR", "ANDAR_BELSETIA" },
    { "ANDAR", "LEADER_TSOD_ROSETTA_AUGUSTUS", "ANDAR_ROSETTA" }, { "ENYA", "LEADER_TSOD_GAWAIN_CECIL", "ENYA_GAWAIN" },
    { "ENYA", "LEADER_TSOD_ROSETTA_AUGUSTUS", "ENYA_ROSETTA" }, { "HERAGOR", "LEADER_TSOD_GAWAIN_CECIL", "HERAGOR_GAWAIN" },
}

-- ---------------------------------------------------------------- persistence
local function dump(v, out)
    local t = type(v)
    if t == "table" then
        out[#out + 1] = "{"
        for k, x in pairs(v) do
            out[#out + 1] = "["
            dump(k, out)
            out[#out + 1] = "]="
            dump(x, out)
            out[#out + 1] = ","
        end
        out[#out + 1] = "}"
    elseif t == "string" then
        out[#out + 1] = string.format("%q", v)
    else
        out[#out + 1] = tostring(v)
    end
end
local function writeFile(path, value)
    local out = { "return " }
    dump(value, out)
    local f = assert(io.open(path, "w"))
    f:write(table.concat(out))
    f:close()
end
local function readFile(path)
    local f = io.open(path, "r")
    if f == nil then return nil end
    local text = f:read("*a")
    f:close()
    return assert(loadstring(text))()
end

local W = readFile(STATE) or { screen = "none" }

-- stub_g5.lua adds what g5_dod.sh needs through the G5_* hooks below
local G5 = os.getenv("STANDIN_G5") and assert(loadfile(os.getenv("PROBES") .. "/../retest_harness/dryrun/stub_g5.lua"))()

local function log(text)
    local f = assert(io.open(LUALOG, "a"))
    f:write("[00:00:00.000] Stub: " .. text .. "\n")
    f:close()
end
local function say(text)
    log(text)
    print(text)
end
local function mod(script, text) log("[TsoDTL] " .. script .. ": " .. text) end

-- ---------------------------------------------------------------- world helpers
local function dist(x1, y1, x2, y2)
    local dx, dy = x2 - x1, y2 - y1
    return math.max(math.abs(dx), math.abs(dy), math.abs(dx - dy))
end
local function isTalronde(pid) return W.players[pid] ~= nil and W.players[pid].leader:find("TALRONDE") ~= nil end
local function cityOf(pid)
    for _, c in ipairs(W.cities) do
        if c.owner == pid then return c end
    end
end
local function cityNear(x, y)
    for _, c in ipairs(W.cities) do
        if dist(c.x, c.y, x, y) <= 1 then return c end
    end
end
local function ownerAt(x, y)
    local c = cityNear(x, y)
    return c and c.owner or -1
end
local function unitsAt(x, y)
    local n = 0
    for _, u in pairs(W.units) do
        if u.x == x and u.y == y then n = n + 1 end
    end
    return n
end
local function unitsOf(pid)
    local list = {}
    for _, u in pairs(W.units) do
        if u.owner == pid then list[#list + 1] = u end
    end
    table.sort(list, function(a, b) return a.id < b.id end)
    return list
end
local function newUnit(pid, typeName, x, y)
    W.nextUnit = W.nextUnit + 1
    local u = { id = W.nextUnit, owner = pid, type = typeName, x = x, y = y, moves = 2, damage = 0, born = W.turn }
    W.units[u.id] = u
    return u
end
local function freeNear(x, y, minD)
    for r = minD, 6 do
        for dx = -r, r do
            for dy = -r, r do
                if dist(x, y, x + dx, y + dy) == r and unitsAt(x + dx, y + dy) == 0 then return x + dx, y + dy end
            end
        end
    end
end
local function atWar(a, b) return W.war[a .. ":" .. b] == true end
local function foreignPeace(u)
    local owner = ownerAt(u.x, u.y)
    return owner >= 0 and owner ~= u.owner and not atWar(u.owner, owner)
end
local function forms(pid)
    local list = {}
    for _, u in ipairs(unitsOf(pid)) do
        if u.type == ENVOY or u.type == DRAGON then list[#list + 1] = u end
    end
    return list
end
local function prop(pid, k) return W.players[pid].props["TSOD_TALRONDE_" .. k] end
local function setp(pid, k, v) W.players[pid].props["TSOD_TALRONDE_" .. k] = v end

local function lookup(tag, a)
    if tag == "LOC_TSOD_TALRONDE_LEDGER_SYNC_TURN" then return "synced on turn " .. tostring(a) end
    if tag == "LOC_TSOD_TALRONDE_LEDGER_SYNC_NONE" then return "not synced yet" end
    local leader = tag:match("^LOC_(LEADER_.+)_NAME$")
    if leader then return "名字_" .. leader:gsub("LEADER_", "") end
    if a ~= nil then return tag .. "[" .. tostring(a) .. "]" end
    return "文本_" .. tag
end

-- ---------------------------------------------------------------- the mod behaviour (simplified)
local function switchForm(u)
    local nu = newUnit(u.owner, u.type == ENVOY and DRAGON or ENVOY, u.x, u.y)
    W.units[u.id] = nil
    mod("Dragon", "player " .. u.owner .. " unit " .. u.id .. " is now " .. (nu.type == DRAGON and "a dragon" or "human") .. " (unit " .. nu.id .. ", TYPE)")
end
local function openBranch(pid, u)
    local owner = ownerAt(u.x, u.y)
    if owner < 0 or owner == pid or isTalronde(owner) then return "NOT_FOREIGN" end
    if atWar(pid, owner) then return "AT_WAR" end
    local city = cityNear(u.x, u.y)
    if city.branch ~= nil then return "HAS_BRANCH" end
    if (prop(pid, "BRANCH_SHARES") or 0) < 1 then return "NO_SHARE" end
    if W.players[pid].gold < 100 then return "NO_GOLD" end
    W.players[pid].gold = W.players[pid].gold - 100
    city.branch = pid
    setp(pid, "BRANCH_SHARES", prop(pid, "BRANCH_SHARES") - 1)
    setp(pid, "BRANCH_OPEN", (prop(pid, "BRANCH_OPEN") or 0) + 1)
    u.moves = 0
    mod("Mithril", "player " .. pid .. " opened a branch in city " .. city.id .. " of player " .. owner .. ", luxury copy 1, shares left "
        .. prop(pid, "BRANCH_SHARES") .. ", unit " .. u.id .. " stands")
    if CFG.aiEnvoyVanishes and not W.players[pid].human then W.units[u.id] = nil end
    return "OK"
end

local function dragonTurn(pid)
    local p = W.players[pid]
    if p.human then return end
    if p.techs.TECH_CURRENCY then
        local last = prop(pid, "AI_SUPPLY_TURN")
        local have, cap = #forms(pid), 3
        if (last == nil or W.turn - last >= (CFG.aiGap or 6)) and have < cap then
            local c = cityOf(pid)
            local x, y = freeNear(c.x, c.y, 1)
            local u = newUnit(pid, ENVOY, x, y)
            setp(pid, "AI_SUPPLY_TURN", W.turn)
            mod("Dragon", "AI player " .. pid .. " was given unit " .. u.id .. " (" .. ENVOY .. "), units " .. (have + 1) .. " of " .. cap)
        end
    end
    local keep = (prop(pid, "BRANCH_SHARES") or 0) >= 1 and 1 or 0
    local envoys = {}
    for _, u in ipairs(forms(pid)) do
        if u.type == ENVOY then envoys[#envoys + 1] = u end
    end
    for i = keep + 1, #envoys do
        local u = envoys[i]
        if not CFG.aiMorphLate and not foreignPeace(u) then switchForm(u) end
    end
end

local function mithrilTurn(pid)
    local p = W.players[pid]
    local branches, paused = prop(pid, "BRANCH_OPEN") or 0, prop(pid, "RITE_STATE") == 1
    local milli = paused and 0 or branches * 2000
    p.gold = p.gold + milli / 1000
    mod("Mithril", "turn " .. W.turn .. " player " .. pid .. ": " .. branches .. " branches, fees " .. milli .. "/1000, paid " .. (milli / 1000))
    if not p.human and (prop(pid, "BRANCH_SHARES") or 0) >= 1 then
        if p.gold < 100 then
            if p.goldLogged == nil or W.turn - p.goldLogged >= 10 then
                p.goldLogged = W.turn
                mod("Mithril", "AI player " .. pid .. " opens no branch: Gold " .. math.floor(p.gold) .. " is below the fee 100, shares " .. prop(pid, "BRANCH_SHARES"))
            end
        else
            for _, u in ipairs(forms(pid)) do
                local host = cityOf(0)
                if u.type == ENVOY and foreignPeace(u) then
                    openBranch(pid, u)
                elseif u.type == ENVOY and dist(u.x, u.y, host.x, host.y) <= 3 and not CFG.noWalk then
                    local x, y = freeNear(host.x, host.y, 1)
                    mod("Mithril", "envoy " .. u.id .. " of player " .. pid .. " ordered from (" .. u.x .. "," .. u.y .. ") to (" .. x .. "," .. y .. "), territory of city 0:" .. host.id)
                    u.x, u.y = x, y
                end
            end
        end
    end
end

local function eggsTurn(pid)
    local paused = prop(pid, "RITE_STATE") == 1
    local aged = false
    for _, c in ipairs(W.cities) do
        if c.owner == pid and c.props.TSOD_TALRONDE_FOUNDED_TURN ~= nil then aged = true end
    end
    if not paused then
        setp(pid, "HATCH", (prop(pid, "HATCH") or 0) + (aged and 3 or 0))
        setp(pid, "HATCH_FRAC", prop(pid, "HATCH_FRAC") or 0)
        setp(pid, "EGGS", (prop(pid, "EGGS") or 0) + 1)
    end
    mod("Eggs", "turn " .. W.turn .. " player " .. pid .. ": national +" .. (paused and 0 or 1) .. ", cities +0, hatched +0, auto-claimed 0, reserve 0, stock "
        .. (prop(pid, "EGGS") or 0) .. ", hatch " .. (prop(pid, "HATCH") or 0) .. "." .. (prop(pid, "HATCH_FRAC") or 0) .. (paused and ", paused" or ""))
end

local function monsters()
    return unitsOf(BARB)
end
local function addNote(pid, slot, message, tag, summary)
    local before = #W.notes
    W.notes[#W.notes + 1] = { id = 500 + #W.notes, pid = pid, type = 100 + slot, message = message, summary = summary or tag }
    mod("Rite", "notification " .. tag .. " sent to player " .. pid .. ", list " .. before .. " -> " .. #W.notes)
end
local function spawnWave(pid)
    local wave = (prop(pid, "RITE_WAVE") or 0) + 1
    local c = cityOf(pid)
    for _ = 1, 2 do
        local x, y = freeNear(c.x, c.y, 3)
        newUnit(BARB, "UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN", x, y)
    end
    setp(pid, "RITE_WAVE", wave)
    mod("Rite", "player " .. pid .. " wave " .. wave .. ": 2 monsters")
end
local function spawnBoss(pid, phase)
    local c = cityOf(pid)
    local x, y = freeNear(c.x, c.y, 3)
    local u = newUnit(BARB, "UNIT_TSOD_TALRONDE_DERANGED_DRAGON_" .. phase, x, y)
    u.damage = CFG.bossArrivesHurt or 0
    setp(pid, "RITE_PHASE", phase)
    setp(pid, "RITE_BOSS", u.id)
    mod("Rite", "player " .. pid .. " Boss phase " .. phase .. " arrives as unit " .. u.id)
    W.events[#W.events + 1] = { "UnitAddedToMap", BARB, u.id }
end
local function finishRite(pid)
    setp(pid, "RITE_STATE", 2)
    setp(pid, "RITE_NOTICE_END", 1)
    mod("Rite", "player " .. pid .. " ends the ceremony")
    mod("Rite", "player " .. pid .. " reward +" .. 30 .. " percent production and science, 2 modifiers")
    if G5_RITE_END then G5_RITE_END(pid) end
end
local function deliverEnd(pid)
    if prop(pid, "RITE_NOTICE_END") ~= 1 or CFG.noEndNotice then return end
    setp(pid, "RITE_NOTICE_END", 0)
    addNote(pid, 9, lookup("LOC_TSOD_TALRONDE_RITE_END_MESSAGE"), "LOC_TSOD_TALRONDE_RITE_END_MESSAGE", lookup("LOC_TSOD_TALRONDE_RITE_END_SUMMARY"))
    mod("Rite", "scene TSOD_TALRONDE_RITE_END requested for player " .. pid)
end
local function advance(pid)
    if prop(pid, "RITE_STATE") ~= 1 then return end
    local phase = prop(pid, "RITE_PHASE") or 0
    if phase > 0 then
        if W.units[prop(pid, "RITE_BOSS")] == nil then
            if phase >= 2 then finishRite(pid) else spawnBoss(pid, phase + 1) end
        end
        return
    end
    if (prop(pid, "RITE_WAVE") or 0) >= 4 and #monsters() == 0 then spawnBoss(pid, 1) end
end
local function riteTurn(pid)
    local state = prop(pid, "RITE_STATE") or 0
    if state == 2 then
        deliverEnd(pid)
        return
    end
    if state ~= 1 then return end
    advance(pid)
    if prop(pid, "RITE_STATE") ~= 1 then
        deliverEnd(pid)
        return
    end
    if (prop(pid, "RITE_WAVE") or 0) < 4 then spawnWave(pid) end
    local boss = W.units[prop(pid, "RITE_BOSS") or 0]
    if boss then boss.damage = math.max(0, boss.damage - 10) end
    mod("Rite", "turn " .. W.turn .. " player " .. pid .. ": wave " .. prop(pid, "RITE_WAVE") .. ", phase " .. (prop(pid, "RITE_PHASE") or 0)
        .. ", standing wave " .. #monsters() .. ", Boss " .. (prop(pid, "RITE_BOSS") or 0))
end
-- the barbarian Boss hits a Dragon beside it and is hit back
local function barbarians()
    for _, b in ipairs(monsters()) do
        if b.type:find("DERANGED") then
            for _, u in pairs(W.units) do
                if u.type == DRAGON and dist(u.x, u.y, b.x, b.y) == 1 then
                    local old = b.damage
                    b.damage = b.damage + 21
                    W.events[#W.events + 1] = { "Combat", BARB, b.id, u.owner, u.id, 21, 30 }
                    W.events[#W.events + 1] = { "UnitDamageChanged", BARB, b.id, b.damage, old }
                    break
                end
            end
        end
    end
end

local function endTurn()
    if next(W.sessions) ~= nil then return end
    for pid = 1, W.majors - 1 do
        if isTalronde(pid) then
            dragonTurn(pid)
            mithrilTurn(pid)
            eggsTurn(pid)
        end
    end
    barbarians()
    W.turn = W.turn + 1
    for _, u in pairs(W.units) do u.moves = 2 end
    if isTalronde(0) then
        dragonTurn(0)
        mithrilTurn(0)
        riteTurn(0)
        eggsTurn(0)
        setp(0, "LEDGER_TURN", W.turn)
    end
    if G5_TURN then G5_TURN() end
end

-- ---------------------------------------------------------------- contact, the first-meet screen and movement
-- As in the live game: a contact a unit makes by walking raises the leader screen; a scout a script builds within sight sets HasMet and opens a
-- session whose screen never shows (silent). A Scout or Warrior a script places within sight is taken to do the same (not observed in the game).
local function contact(a, b, silent)
    local key = math.min(a, b) .. ":" .. math.max(a, b)
    if W.met[key] then return end
    W.met[key] = true
    if a ~= 0 then return end
    if silent then
        W.sessions[b] = { silent = true }
        return
    end
    local text, tag = "官方问候 of " .. W.players[b].leader, nil
    for _, p in ipairs(PAIRS) do
        if W.players[b].leader == "LEADER_TSOD_TALRONDE_" .. p[1] and W.players[0].leader == p[2] then tag = "LOC_TSOD_TALRONDE_GREETING_" .. p[3] end
    end
    if tag and not CFG.noHook then
        text = lookup(tag)
        log("[TsoDTL] Greeting shown: " .. tag .. " to player 0")
    end
    W.sessions[b] = { text = text }
end
local function look(u, silent, range)
    for _, c in ipairs(W.cities) do
        if c.owner ~= u.owner and dist(c.x, c.y, u.x, u.y) <= (range or SIGHT) then contact(u.owner, c.owner, silent) end
    end
end
local function onScreen()   -- the player whose talk the leader screen shows, and that session
    for other, s in pairs(W.sessions or {}) do
        if not s.silent then return other, s end
    end
end
local function hills(x, y) return CFG.meetNoPlot or (x + 2 * y) % 7 == 0 end
local function cost(x, y) return hills(x, y) and 2 or 1 end
-- turns the path finder gives: one for a neighbour whose cost the unit's movement covers
local function turnsTo(u, x, y)
    return dist(u.x, u.y, x, y) == 1 and u.moves >= cost(x, y) and 1 or 2
end
-- a move request: dropped without a word for a plot two turns away, and held while a popup is up
local function walk(u, x, y)
    if CFG.moveIgnored or #(W.popups or {}) > 0 or turnsTo(u, x, y) ~= 1 then return end
    u.x, u.y, u.moves = x, y, u.moves - cost(x, y)
    if u.owner == 0 then
        if CFG.meetThird then contact(0, CFG.meetThird) end
        look(u)
    end
end

-- ---------------------------------------------------------------- the engine API seen by the probes
local function gameInfo(rows, key)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index, row.Hash = i - 1, 7000 + i - 1
        t[row[key]], t[row.Index], t[row.Hash] = row, row, row
    end
    return setmetatable(t, { __call = function()
        local i = 0
        return function()
            i = i + 1
            return rows[i]
        end
    end })
end

local function buildEnv(state)
    local E = setmetatable({}, { __index = _G })
    E.print = function(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        say(table.concat(parts, " "))
    end
    local units = { { UnitType = ENVOY, PrereqTech = "TECH_CURRENCY" }, { UnitType = DRAGON }, { UnitType = "UNIT_SCOUT" }, { UnitType = "UNIT_SETTLER" },
        { UnitType = "UNIT_BUILDER" }, { UnitType = "UNIT_SLINGER" }, { UnitType = "UNIT_WARRIOR" }, { UnitType = "UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN" },
        { UnitType = "UNIT_TSOD_TALRONDE_DERANGED_DRAGON_1" }, { UnitType = "UNIT_TSOD_TALRONDE_DERANGED_DRAGON_2" } }
    local lux = {}
    for i = 1, 12 do lux[i] = { ResourceType = "RESOURCE_LUX" .. i, ResourceClassType = "RESOURCECLASS_LUXURY" } end
    local leaderRows = {}
    for _, p in pairs(W.players or {}) do leaderRows[#leaderRows + 1] = { LeaderType = p.leader, Name = "LOC_" .. p.leader .. "_NAME" } end
    local pairRows = {}
    for _, p in ipairs(PAIRS) do pairRows[#pairRows + 1] = { TextTag = "LOC_TSOD_TALRONDE_GREETING_" .. p[3] } end
    E.GameInfo = {
        Units = gameInfo(units, "UnitType"),
        Technologies = gameInfo({ { TechnologyType = "TECH_CURRENCY" }, { TechnologyType = "TECH_INDUSTRIALIZATION" } }, "TechnologyType"),
        Districts = gameInfo({ { DistrictType = "DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT" } }, "DistrictType"),
        Buildings = gameInfo({ { BuildingType = "BUILDING_MONUMENT" }, { BuildingType = "BUILDING_ORACLE", IsWonder = true },
            { BuildingType = "BUILDING_COLOSSEUM", IsWonder = true }, { BuildingType = "BUILDING_PYRAMIDS", IsWonder = true } }, "BuildingType"),
        Resources = gameInfo(lux, "ResourceType"),
        Leaders = gameInfo(leaderRows, "LeaderType"),
        Projects = gameInfo({ { ProjectType = "PROJECT_TSOD_TALRONDE_COMING_OF_AGE" } }, "ProjectType"),
        Civics = gameInfo({}, "CivicType"),
        TSOD_TALRONDE_GreetingPairs = gameInfo(pairRows, "TextTag"),
    }
    local E_ = E

    local function unitProxy(u)
        local o = {}
        function o:GetID() return u.id end
        function o:GetType() return E_.GameInfo.Units[u.type].Index end
        function o:GetOwner() return u.owner end
        function o:GetX() return u.x end
        function o:GetY() return u.y end
        function o:GetMovesRemaining() return u.moves end
        function o:GetDamage() return u.damage end
        function o:SetDamage(v) u.damage = v end
        if G5_UNIT then G5_UNIT(o, u) end
        return o
    end
    local function unitSet(pid)
        local set = {}
        -- a script-created unit reaches the UI lists from the next turn on
        local function visible(u) return state ~= "InGame" or u.born < W.turn end
        function set:Members()
            local list, i = {}, 0
            for _, u in ipairs(unitsOf(pid)) do
                if visible(u) then list[#list + 1] = u end
            end
            return function()
                i = i + 1
                if list[i] then return i, unitProxy(list[i]) end
            end
        end
        function set:FindID(id)
            local u = W.units[id]
            if u and u.owner == pid and visible(u) then return unitProxy(u) end
        end
        function set:Destroy(o) W.units[o:GetID()] = nil end
        return set
    end

    local function cityProxy(c)
        local o = {}
        function o:GetID() return c.id end
        function o:GetOwner() return c.owner end
        function o:GetX() return c.x end
        function o:GetY() return c.y end
        function o:SetProperty(k, v) c.props[k] = v end
        function o:GetProperty(k) return c.props[k] end
        function o:GetBuildings() return { HasBuilding = function(_, i) return c.buildings[i] == true end } end
        function o:GetBuildQueue()
            local q = {}
            function q:CreateIncompleteDistrict(index, plotIndex)
                W.districts[plotIndex] = { type = index, owner = c.owner }
                setp(c.owner, "BRANCH_SHARES", (prop(c.owner, "BRANCH_SHARES") or 0) + 1)
            end
            function q:CreateIncompleteBuilding(index) c.buildings[index] = true end
            function q:CanProduce(hash)
                local u = E_.GameInfo.Units[hash]
                if u and u.PrereqTech then return W.players[c.owner].techs[u.PrereqTech] == true end
                return true
            end
            function q:GetSize() return 1 end
            function q:CurrentlyBuilding() return c.current or "NONE" end
            function q:FinishProgress()
                if c.current == "PROJECT_TSOD_TALRONDE_COMING_OF_AGE" and (prop(c.owner, "RITE_STATE") or 0) == 0 then
                    c.current = nil
                    setp(c.owner, "RITE_STATE", 1)
                    local eggs = prop(c.owner, "EGGS") or 0
                    setp(c.owner, "RITE_SACRIFICE", eggs)
                    setp(c.owner, "EGGS", 0)
                    mod("Rite", "player " .. c.owner .. " starts the ceremony, sacrificed " .. eggs .. " eggs, monsters belong to player 63 (BARBARIAN)")
                    addNote(c.owner, 8, "start", "LOC_TSOD_TALRONDE_RITE_START_MESSAGE")
                    mod("Rite", "scene TSOD_TALRONDE_RITE_START requested for player " .. c.owner)
                    spawnWave(c.owner)
                end
            end
            return q
        end
        if G5_CITY then G5_CITY(o, c) end
        return o
    end

    local function playerProxy(pid)
        local p = W.players[pid]
        local o = {}
        function o:GetID() return pid end
        function o:IsHuman() return p.human end
        function o:IsAlive() return true end
        function o:IsMajor() return pid ~= BARB end
        function o:GetProperty(k) return p.props[k] end
        function o:SetProperty(k, v) p.props[k] = v end
        function o:GetUnits() return unitSet(pid) end
        function o:GetCities()
            local set = {}
            function set:GetCapitalCity() local c = cityOf(pid); return c and cityProxy(c) end
            function set:GetCount() return cityOf(pid) and 1 or 0 end
            function set:Members()
                local list, i = {}, 0
                for _, c in ipairs(W.cities) do
                    if c.owner == pid then list[#list + 1] = c end
                end
                return function()
                    i = i + 1
                    if list[i] then return i, cityProxy(list[i]) end
                end
            end
            function set:Create(x, y)
                -- founding the human's capital raises popups that hold the event queue
                if pid == 0 and cityOf(0) == nil then W.popups = { "HistoricMoments", "BoostUnlockedPopup" } end
                local c = { id = 65536 + #W.cities, owner = pid, x = x, y = y, props = {}, buildings = {} }
                W.cities[#W.cities + 1] = c
                return cityProxy(c)
            end
            return set
        end
        function o:GetTechs()
            return { HasTech = function(_, i) return p.techs[E_.GameInfo.Technologies[i].TechnologyType] == true end,
                SetTech = function(_, i) p.techs[E_.GameInfo.Technologies[i].TechnologyType] = true end,
                GetResearchingTech = function() return 0 end }
        end
        function o:GetCulture() return { GetProgressingCivic = function() return 0 end } end
        function o:GetTreasury() return { GetGoldBalance = function() return p.gold end, ChangeGoldBalance = function(_, d) p.gold = p.gold + d end } end
        function o:GetResources()
            return { GetResourceAmount = function(_, i) return p.res[i] or 0 end, ChangeResourceAmount = function(_, i, d) p.res[i] = (p.res[i] or 0) + d end }
        end
        function o:GetDistricts()
            local list = {}
            for _, d in pairs(W.districts) do
                if d.owner == pid then list[#list + 1] = d end
            end
            local set = {}
            function set:Members()
                local i = 0
                return function()
                    i = i + 1
                    local d = list[i]
                    if d then return i, { GetType = function() return d.type end, IsComplete = function() return true end } end
                end
            end
            return set
        end
        function o:GetDiplomacy()
            local d = {}
            function d:HasMet(other) return W.met[math.min(pid, other) .. ":" .. math.max(pid, other)] == true end
            function d:SetHasMet(other) W.met[math.min(pid, other) .. ":" .. math.max(pid, other)] = true end
            function d:IsAtWarWith(other) return atWar(pid, other) end
            function d:DeclareWarOn(other)
                W.war[pid .. ":" .. other], W.war[other .. ":" .. pid] = true, true
                local c = cityOf(pid)
                for _, u in ipairs(unitsOf(pid)) do
                    if ownerAt(u.x, u.y) == other then u.x, u.y = freeNear(c.x, c.y, 1) end
                end
            end
            return d
        end
        if G5_PLAYER then G5_PLAYER(o, pid) end
        return o
    end

    E.Players = setmetatable({}, { __index = function(_, pid) if W.players and W.players[pid] then return playerProxy(pid) end end })
    E.PlayerConfigurations = setmetatable({}, { __index = function(_, pid)
        return { GetLeaderTypeName = function() return W.players and W.players[pid] and W.players[pid].leader end,
            SetLeaderTypeName = function(_, name) W.config.leaders[pid + 1] = name end }
    end })
    E.PlayerManager = {
        GetAliveMajors = function()
            local list = {}
            for pid = 0, W.majors - 1 do list[#list + 1] = playerProxy(pid) end
            return list
        end,
        GetAliveBarbarianIDs = function() return { BARB } end,
    }
    E.Game = {
        GetCurrentGameTurn = function() return W.turn end,
        GetLocalPlayer = function() return 0 end,
        GetEras = function() return { GetCurrentEra = function() return 0 end } end,
    }
    E.GameConfiguration = {
        GetGameSpeedType = function() return 0 end,
        SetToDefaults = function() W.config = { leaders = {} } end,
        SetRuleSet = function() end,
        SetGameSpeedType = function(v) W.config.speed = v end,
    }
    E.MapConfiguration = { SetScript = function() end, SetMapSize = function(v) W.config.size = v end }

    local function plotProxy(x, y)
        local o = {}
        function o:GetX() return x end
        function o:GetY() return y end
        function o:GetIndex() return y * 100 + x end
        function o:GetOwner() return ownerAt(x, y) end
        function o:IsWater() return false end
        function o:IsMountain() return false end
        function o:IsImpassable() return false end
        function o:IsCity()
            local c = cityNear(x, y)
            return c ~= nil and c.x == x and c.y == y
        end
        function o:GetUnitCount() return unitsAt(x, y) end
        function o:GetDistrictType() return W.districts[y * 100 + x] and W.districts[y * 100 + x].type or -1 end
        function o:GetResourceType() return -1 end
        function o:GetTerrainType() return 0 end
        function o:GetFeatureType() return -1 end
        function o:IsHills() return hills(x, y) end
        if G5_PLOT then G5_PLOT(o, x, y) end
        return o
    end
    local ADJ = { { 1, 0 }, { 1, 1 }, { 0, 1 }, { -1, 0 }, { -1, -1 }, { 0, -1 } }
    E.Map = {
        GetPlot = function(x, y) return plotProxy(x, y) end,
        GetPlotDistance = dist,
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, range)
            if dist(x, y, x + dx, y + dy) > range then return nil end
            return plotProxy(x + dx, y + dy)
        end,
        GetAdjacentPlot = function(x, y, d) return plotProxy(x + ADJ[d + 1][1], y + ADJ[d + 1][2]) end,
    }
    E.WarTypes = { SURPRISE_WAR = 1, FORMAL_WAR = 2 }
    E.UnitManager = {
        InitUnit = function(pid, typeName, x, y)
            if unitsAt(x, y) > 0 then return nil end
            local u = newUnit(pid, typeName, x, y)
            if typeName == "UNIT_SCOUT" then look(u, true) end
            return unitProxy(u)
        end,
        PlaceUnit = function(o, x, y)
            local u = W.units[o:GetID()]
            u.x, u.y = x, y
            if WALKERS[u.type] then look(u, true, CFG.scriptSight) end
        end,
        GetMoveToPath = function(o, index)
            local u = W.units[o:GetID()]
            return { u.y * 100 + u.x, index }, { 0, turnsTo(u, index % 100, math.floor(index / 100)) }
        end,
        Kill = function(o) W.units[o:GetID()] = nil end,
        RestoreMovement = function(o) W.units[o:GetID()].moves = 2 end,
        CanStartOperation = function(o) return W.units[o:GetID()].moves > 0 end,
        RequestOperation = function(o, _, params)
            local u = W.units[o:GetID()]
            if params.m == nil then return walk(u, params.x, params.y) end
            if CFG.attackFails then return end
            u.moves = 0
            for _, b in ipairs(monsters()) do
                if b.x == params.x and b.y == params.y then
                    b.damage = b.damage + 30
                    if b.damage >= 100 then
                        W.units[b.id] = nil
                        if b.id == prop(u.owner, "RITE_BOSS") then advance(u.owner) end
                    end
                end
            end
        end,
        RequestCommand = function(o, _, params)
            local u = W.units[o:GetID()]
            local name, pid = params.name, u.owner
            if name == "TSOD_TALRONDE_SWITCH_FORM" then
                local result = "OK"
                if u.moves <= 0 then
                    result = "NO_MOVES"
                elseif u.type == ENVOY and foreignPeace(u) then
                    result = "FOREIGN"
                else
                    switchForm(u)
                end
                mod("Dragon", "switch form by player " .. pid .. " unit " .. u.id .. ": " .. result)
            elseif name == "TSOD_TALRONDE_OPEN_BRANCH" then
                local result = openBranch(pid, u)
                mod("Mithril", "open branch by player " .. pid .. " unit " .. u.id .. ": " .. result)
            end
        end,
    }

    -- UI
    local function control(id, fields)
        local o = { id = id }
        fields = fields or {}
        function o:GetID() return id end
        function o:GetChildren() return fields.children or {} end
        function o:GetScreenOffset() return fields.x or 0, fields.y or 0 end
        function o:GetSizeX() return fields.w or 100 end
        function o:GetSizeY() return fields.h or 30 end
        function o:IsHidden() return fields.hidden == true end
        function o:IsDisabled() return fields.disabled == true end
        function o:GetToolTipString() return fields.tip or "" end
        function o:GetText() return fields.text or "" end
        function o:GetParent() return o.parent end
        for _, child in ipairs(fields.children or {}) do child.parent = o end
        return o
    end
    E.ContextPtr = { LookUpControl = function(_, path)
        local _, s = onScreen()
        for _, name in ipairs(W.popups or {}) do
            if path == "/InGame/" .. name then return control(name) end
        end
        if path:find("DiplomacyActionView", 1, true) then
            if path == "/InGame/DiplomacyActionView" then return control("DiplomacyActionView", { hidden = s == nil }) end
            if path:find("LeaderResponseText", 1, true) then return control("LeaderResponseText", { text = s and s.text or "" }) end
            if path:find("VoiceoverTextContainer", 1, true) then return control("VoiceoverTextContainer", { hidden = true }) end
            if path:find("ConversationSelectionStack", 1, true) then
                local buttons = {}
                for i, caption in ipairs({ "很高兴见到你", "再会" }) do
                    buttons[i] = control("SelectionButton", { x = 600, y = 600 + 40 * i, w = 240, h = 30, children = { control("SelectionText", { text = caption }) } })
                end
                return control("ConversationSelectionStack", { children = buttons })
            end
            return nil
        end
        local u = W.selected and W.units[W.selected]
        local switch = control("SwitchButton", { disabled = u == nil or (u.type == ENVOY and foreignPeace(u)), tip = "tip" })
        local ledger = control("LedgerButton", { x = 1300, y = 10, w = 40, h = 40 })
        local turn = W.players and W.players[0].props.TSOD_TALRONDE_LEDGER_TURN or 0
        local label = control("SyncLabel", { text = turn > 0 and lookup("LOC_TSOD_TALRONDE_LEDGER_SYNC_TURN", turn) or lookup("LOC_TSOD_TALRONDE_LEDGER_SYNC_NONE") })
        local window = control("Window", { hidden = not W.ledgerOpen, children = { label } })
        local panels = {
            ["/InGame/UnitPanel"] = control("UnitPanel", { children = { switch } }),
            ["/InGame/LaunchBar"] = control("LaunchBar", { children = { ledger } }),
            ["/InGame/PartialScreens"] = control("PartialScreens", { children = { window } }),
        }
        if path == "/InGame" then
            return control("InGame", { children = { panels["/InGame/UnitPanel"], panels["/InGame/LaunchBar"], panels["/InGame/PartialScreens"] } })
        end
        return panels[path]
    end }
    E.Locale = { Lookup = lookup }
    E.UI = {
        SelectUnit = function(o) W.selected = o:GetID() end,
        RequestAction = function() endTurn() end,
        RequestPlayerOperation = function() end,
    }
    E.UnitCommandTypes = { PARAM_NAME = "name", EXECUTE_SCRIPT = 1 }
    E.UnitOperationTypes = { PARAM_X = "x", PARAM_Y = "y", PARAM_MODIFIERS = "m", MOVE_TO = 2 }
    E.UnitOperationMoveModifiers = { ATTACK = 1, MOVE_IGNORE_UNEXPLORED_DESTINATION = 2 }
    E.CityOperationTypes = { PARAM_PROJECT_TYPE = "project", PARAM_INSERT_MODE = "mode", VALUE_REPLACE_AT = 1, PARAM_QUEUE_DESTINATION_LOCATION = "slot", PARAM_UNIT_TYPE = "unit",
        VALUE_EXCLUSIVE_INSERT = 2, BUILD = 3 }
    E.CityManager = { RequestOperation = function(o, _, params)
        for _, c in ipairs(W.cities) do
            if c.id == o:GetID() and params.project then c.current = E.GameInfo.Projects[params.project].ProjectType end
        end
    end }
    E.PlayerOperations = {}
    E.ActionTypes = { ACTION_ENDTURN = 1 }
    E.DiplomacyManager = {
        FindOpenSessionID = function(_, other) if W.sessions[other] then return 900 + other end end,
        CloseSession = function(sid) W.sessions[sid - 900] = nil end,
    }
    E.NotificationTypes = { USER_DEFINED_8 = 108, USER_DEFINED_9 = 109 }
    E.NotificationManager = {
        GetList = function(pid)
            local ids = {}
            for _, n in ipairs(W.notes) do
                if n.pid == pid then ids[#ids + 1] = n.id end
            end
            return ids
        end,
        Find = function(_, id)
            for _, n in ipairs(W.notes) do
                if n.id == id then
                    return { GetType = function() return n.type end, GetMessage = function() return n.message end, GetSummary = function() return n.summary end }
                end
            end
        end,
    }
    local handlers = {}
    E.handlers = handlers
    E.Events = setmetatable({
        ExitToMainMenu = function() W.screen = "MainMenu" end,
        UserConfirmedClose = function() W.screen, W.proc = "none", nil end,
    }, { __index = function(t, name)
        local event = { Add = function(f) handlers[name] = f end }
        rawset(t, name, event)
        return event
    end })
    E.CombatResultParameters = { ATTACKER = "attacker", DEFENDER = "defender", ID = "id", DAMAGE_TO = "damage" }

    -- front end, save and load
    local function startScripts()
        for _, s in ipairs({ "Eggs", "Mithril", "Dragon", "Rite" }) do
            if not CFG.modMissing then mod(s, "script loaded") end
        end
        log("[TsoDTL] Greeting ready, 6 pair(s) registered")
        log("LoadScreen: OnLoadGameViewStateDone")
    end
    E.ServerType = { SERVER_TYPE_NONE = 0 }
    E.SaveLocations = { LOCAL_STORAGE = 1 }
    E.SaveTypes = { SINGLE_PLAYER = 1 }
    E.Network = {
        HostGame = function()
            local leaders = W.config.leaders
            W.turn, W.players, W.units, W.cities, W.districts = 1, {}, {}, {}, {}
            W.war, W.met, W.sessions, W.notes, W.events, W.nextUnit = {}, {}, {}, {}, {}, 100
            W.majors, W.listening, W.ledgerOpen, W.selected = #leaders, false, false, nil
            W.popups = {}
            for i, leader in ipairs(leaders) do
                local pid = i - 1
                if CFG.seatMissing and pid == 1 then leader = "LEADER_VICTORIA" end
                W.players[pid] = { leader = leader, human = pid == 0, props = {}, techs = {}, res = {}, gold = 10 }
                -- the units the game starts with are listed by the UI at once
                newUnit(pid, "UNIT_SETTLER", CAPITALS[i][1], CAPITALS[i][2]).born = 0
                newUnit(pid, "UNIT_WARRIOR", CAPITALS[i][1] - 1, CAPITALS[i][2]).born = 0
            end
            W.players[BARB] = { leader = "LEADER_BARBARIAN", human = false, props = {}, techs = {}, res = {}, gold = 0 }
            W.screen = "loading"
            startScripts()
        end,
        SaveGame = function(info)
            if not CFG.saveFails then writeFile(SAVE_DIR .. "/" .. info.Name .. ".Civ6Save", W) end
        end,
        LoadGame = function(info)
            local saved = assert(readFile(SAVE_DIR .. "/" .. info.Name .. ".Civ6Save"), "no save")
            saved.proc, saved.screen, saved.listening, saved.sessions, saved.events = W.proc, "loading", false, {}, {}
            W = saved
            startScripts()
            if CFG.waveDupOnLoad and prop(0, "RITE_STATE") == 1 then spawnWave(0) end
        end,
    }
    if G5 then
        G5(E, { world = function() return W end, cfg = CFG, mod = mod, log = log, say = say, prop = prop, setp = setp, newUnit = newUnit, unitsOf = unitsOf,
            unitsAt = unitsAt, dist = dist, cityOf = cityOf, gameInfo = gameInfo, endTurn = endTurn, isTalronde = isTalronde, lookup = lookup, monsters = monsters,
            unitProxy = unitProxy, BARB = BARB, DRAGON = DRAGON })
    end
    return E
end

-- ---------------------------------------------------------------- running a chunk
local function runChunk(state, source, name)
    local E = buildEnv(state)
    local chunk = assert(loadstring(source, name))
    setfenv(chunk, E)
    local ok, err = pcall(chunk)
    if not ok then say("Runtime Error: " .. tostring(err) .. " (TSODTL stub)") end
    -- listeners registered by retest_ui.lua live as long as the InGame state; they are re-registered here to receive this call's events
    if name:find("retest_ui") and source:find("cmd='listen'", 1, true) then W.listening = true end
    if W.events and #W.events > 0 then
        local events = W.events
        W.events = {}
        if W.listening then
            local L = buildEnv("InGame")
            local probe = assert(loadfile(os.getenv("PROBES") .. "/retest_ui.lua"))
            L.RT = { cmd = "listen" }
            L.print = function(text) if tostring(text):find("part=listen_", 1, true) then log(tostring(text)) end end
            setfenv(probe, L)
            probe()
            for _, e in ipairs(events) do
                if e[1] == "Combat" then
                    local result = { attacker = { id = { player = e[2], id = e[3] }, damage = e[6] }, defender = { id = { player = e[4], id = e[5] }, damage = e[7] } }
                    if L.handlers.Combat then L.handlers.Combat(result) end
                elseif L.handlers[e[1]] then
                    L.handlers[e[1]](e[2], e[3], e[4], e[5])
                end
            end
        end
    end
end

local function note(text)
    local f = assert(io.open(STATE .. ".calls", "a"))
    f:write(text .. "\n")
    f:close()
end

local mode = arg[1]
if mode == "states" then
    if W.screen == "MainMenu" then
        print("1 MainMenu")
    elseif W.screen == "InGame" or W.screen == "loading" then
        print("2 GameCore_Tuner")
        print("3 InGame")
    end
elseif mode == "run" then
    local state = arg[2]
    note("run " .. state .. " " .. tostring(arg[3]))
    local inGame = W.screen == "InGame" or W.screen == "loading"
    if (state == "MainMenu" and W.screen ~= "MainMenu") or (state ~= "MainMenu" and not inGame) then
        print("state not available: " .. state)
        os.exit(1)
    end
    if arg[3] == "-e" then
        runChunk(state, arg[4], "-e")
    else
        local f = assert(io.open(arg[3], "r"))
        local source = f:read("*a")
        f:close()
        runChunk(state, source, arg[3])
    end
elseif mode == "devbox" then
    if not W.proc then
        W = { screen = "MainMenu", proc = 4242 }
        assert(io.open(LUALOG, "w")):close()
    end
    print("main menu reached")
elseif mode == "modgroup" then
    note("modgroup " .. table.concat(arg, " ", 2))
elseif mode == "ps" then
    local argsOnly = table.concat(arg, " ", 2):find("args", 1, true)
    if argsOnly then
        print("COMMAND         COMMAND")
        if CFG.otherTuner then print("python3         python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame x.lua") end
    else
        print("PID COMMAND")
        if W.proc or CFG.foreignGame then print((W.proc or 777) .. " CivilizationVI.") end
    end
elseif mode == "key" then
    note("key " .. tostring(arg[2]))
    if W.screen == "loading" and arg[2] == "Escape" then
        W.screen = "InGame"
    elseif arg[2] == "Escape" and W.popups and #W.popups > 0 then
        table.remove(W.popups, 1)
    end
elseif mode == "click" then
    local x, y = tonumber(arg[2]) - ORIGIN[1], tonumber(arg[3]) - ORIGIN[2]
    note("click " .. x .. " " .. y)
    if not CFG.clickIgnored and W.screen == "InGame" then
        local other = onScreen()
        if other and x >= 600 and x <= 840 and y >= 640 and y <= 710 then
            if y >= 680 then W.sessions[other] = nil else W.sessions[other].text = "follow-up" end
        elseif x >= 1300 and x <= 1340 and y >= 10 and y <= 50 then
            W.ledgerOpen = not W.ledgerOpen
        end
    end
end
if mode ~= "states" and mode ~= "ps" then writeFile(STATE, W) end
