-- Stand-in world of the recheck dry run (recheck_dryrun.lua): tuner_client.py, the game process, xdotool and ps in one file. It runs the recheck probes against
-- a small fake engine and writes mod log lines in the shapes of the shipped scripts. It proves no engine behaviour (impl-plan 0.4).
--   luajit recheck_stub.lua states | run <state> <file | -e code> [--timeout N] | devbox | key k | ps <args..>
--   STANDIN_STATE world file, LUALOG log file, STANDIN_CFG Lua table of faults: dupBug, healBug, healEverywhere, noRetry, chatty, noPopup, foreign
local STATE, LUALOG = os.getenv("STANDIN_STATE"), os.getenv("LUALOG")
local CFG = assert(loadstring("return " .. (os.getenv("STANDIN_CFG") or "{}")))()
assert(STATE and LUALOG, "STANDIN_STATE and LUALOG must be set")

local WIDTH, HEIGHT, PID = 20, 12, 4242
local SATELLITE = "PROJECT_LAUNCH_EARTH_SATELLITE"
local PLAINS, HILLS = 1, 2
local CAPITALS = { [0] = { 4, 5 }, [1] = { 14, 5 } }
local POPUPS = { "NaturalWonderPopup", "NaturalDisasterPopup", "ProjectBuiltPopup", "WonderBuiltPopup", "EraCompletePopup", "HistoricMoments", "BoostUnlockedPopup",
    "TechCivicCompletedPopup", "DiplomacyActionView" }

-- ---------------------------------------------------------------- persistence
local function dump(v, out)
    if type(v) == "table" then
        out[#out + 1] = "{"
        for k, x in pairs(v) do
            out[#out + 1] = "["
            dump(k, out)
            out[#out + 1] = "]="
            dump(x, out)
            out[#out + 1] = ","
        end
        out[#out + 1] = "}"
    elseif type(v) == "string" then
        out[#out + 1] = string.format("%q", v)
    else
        out[#out + 1] = tostring(v)
    end
end
local function load_world()
    local f = io.open(STATE, "r")
    if f == nil then return { screen = "none" } end
    local text = f:read("*a")
    f:close()
    return assert(loadstring(text))()
end
local W = load_world()
local function save()
    local out = { "return " }
    dump(W, out)
    local f = assert(io.open(STATE, "w"))
    f:write(table.concat(out))
    f:close()
end
local function log(text)
    local f = assert(io.open(LUALOG, "a"))
    f:write("[00:00:00.000] Stub: " .. text .. "\n")
    f:close()
end
local function mod(script, text) log("[TsoDTL] " .. script .. ": " .. text) end

-- ---------------------------------------------------------------- world
local function dist(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
local function at(x, y) if x < 0 or y < 0 or x >= WIDTH or y >= HEIGHT then return nil end return y * WIDTH + x end
local function cityAt(x, y) for _, c in ipairs(W.cities) do if c.x == x and c.y == y then return c end end end
local function citiesOf(pid) local list = {} for _, c in ipairs(W.cities) do if c.owner == pid then list[#list + 1] = c end end return list end
local function ownerAt(x, y) for _, c in ipairs(W.cities) do if dist(c.x, c.y, x, y) <= 1 then return c.owner end end return -1 end
local function found(pid, x, y)
    local c = { owner = pid, id = 65536 * (#citiesOf(pid) + 1), x = x, y = y, queue = { "UNIT_BUILDER" } }
    W.cities[#W.cities + 1] = c
    return c
end
local function enya(pid) return W.players[pid].leader == "LEADER_TSOD_TALRONDE_ENYA" end

local function newGame(leaders)
    W.turn, W.players, W.cities, W.plots, W.units, W.gameProps, W.popups = 1, {}, {}, {}, {}, {}, { "HistoricMoments" }
    W.held, W.pending, W.nextUnit = 0, false, 100
    for slot, leader in pairs(leaders) do
        W.players[slot] = { leader = leader, props = {}, advanced = 0 }
        found(slot, CAPITALS[slot][1], CAPITALS[slot][2])
    end
    -- the plots beside the capital are wooded: the flat step has to open one for a Spaceport
    for x = 3, 5 do for y = 4, 6 do W.plots[at(x, y)] = { feature = 3 } end end
    W.screen = "ingame"
    log("OnLoadGameViewStateDone")
    mod("Mithril", "script loaded")
end

local function plotData(i)
    W.plots[i] = W.plots[i] or {}
    local d = W.plots[i]
    d.terrain, d.feature, d.resource, d.district = d.terrain or PLAINS, d.feature or -1, d.resource or -1, d.district or -1
    return d
end

local function spaceportCity(pid)
    for _, c in ipairs(citiesOf(pid)) do if c.spaceport then return c end end
end
local function placeSpaceport(pid)
    if spaceportCity(pid) then return end
    local props = W.players[pid].props
    for _, c in ipairs(citiesOf(pid)) do
        for y = c.y - 3, c.y + 3 do
            for x = c.x - 3, c.x + 3 do
                local i = at(x, y)
                local d = i and plotData(i)
                if d and ownerAt(x, y) == pid and not cityAt(x, y) and d.terrain == PLAINS and d.feature == -1 and d.resource == -1 then
                    d.district, c.spaceport = 0, true
                    mod("Heragor", "player " .. pid .. " Spaceport at " .. x .. "," .. y .. " next to city " .. c.id .. ": placed")
                    props.TSOD_TALRONDE_HERAGOR_NO_SITE, props.TSOD_TALRONDE_HERAGOR_LAUNCH_CITY = 0, c.id
                    return
                end
            end
        end
    end
    if props.TSOD_TALRONDE_HERAGOR_NO_SITE ~= 1 or CFG.chatty then
        mod("Heragor", "player " .. pid .. ": no plot for a Spaceport in any city; trying again every turn")
        props.TSOD_TALRONDE_HERAGOR_NO_SITE = 1
    end
end

-- The UI launcher once the held events arrive: one request of each kind, or one append per held request with the dupBug fault.
local function launcher()
    local p = W.players[0]
    local city = spaceportCity(0)
    if p.leader ~= "LEADER_TSOD_TALRONDE_HERAGOR" or p.props.TSOD_TALRONDE_HERAGOR_LAUNCH ~= 1 or city == nil then return end
    local copies = CFG.dupBug and 1 + W.held or 1
    for _ = 1, copies do
        city.queue[#city.queue + 1] = SATELLITE
        mod("HeragorLaunch", "queued " .. SATELLITE .. " in city " .. city.id .. " (appended)")
    end
    mod("HeragorLaunch", "moving " .. SATELLITE .. " from slot 1 to 0")
    mod("HeragorLaunch", "asked Gameplay to finish " .. SATELLITE .. " in city " .. city.id)
    for i, item in ipairs(city.queue) do if item == SATELLITE then table.remove(city.queue, i) break end end
    p.advanced, p.props.TSOD_TALRONDE_HERAGOR_LAUNCH, p.props.TSOD_TALRONDE_HERAGOR_SATELLITE = 1, 2, 1
    if not CFG.noPopup then W.popups[#W.popups + 1] = "ProjectBuiltPopup" end
end
local function deliver()
    if #W.popups > 0 then W.pending = true return end
    W.pending = false
    launcher()
end

local function turnStart()
    for _, u in ipairs(W.units) do
        if u.fresh then
            u.fresh = false
        else
            local own = ownerAt(u.x, u.y) == u.owner
            local heal = own and 15 or 10
            if enya(u.owner) and ((own and not CFG.healBug) or (not own and CFG.healEverywhere)) then heal = heal + 10 end
            u.damage = math.max(0, u.damage - heal)
        end
    end
    local p = W.players[0]
    local props = p.props
    if p.leader == "LEADER_TSOD_TALRONDE_HERAGOR" and props.TSOD_TALRONDE_RITE_STATE == 2 and (props.TSOD_TALRONDE_HERAGOR_LAUNCH or 0) < 2 then
        if props.TSOD_TALRONDE_HERAGOR_LAUNCH ~= 1 then
            props.TSOD_TALRONDE_HERAGOR_LAUNCH = 1
            W.popups = CFG.noPopup and {} or { "NaturalWonderPopup", "NaturalWonderPopup", "HistoricMoments" }
            W.held = 0
            placeSpaceport(0)
        elseif not CFG.noRetry then
            placeSpaceport(0)
        end
        deliver()
    end
end
local function endTurn()
    if #W.popups > 0 and not CFG.noPopup then
        W.held = W.held + 1
        return
    end
    W.turn = W.turn + 1
    turnStart()
end

-- Closing a popup (by name, or the one on screen) lets the held events through once none is left.
local function closePopup(name)
    for i, open in ipairs(W.popups or {}) do
        if name == nil or open == name then
            table.remove(W.popups, i)
            break
        end
    end
    if W.popups and #W.popups == 0 and W.pending then deliver() end
end

-- ---------------------------------------------------------------- the fake engine
local function byName(rows, key)
    local t = {}
    for i, name in ipairs(rows) do
        local row = { [key] = name, Index = i - 1 }
        t[name], t[i - 1] = row, row
    end
    return t
end

local function environment()
    local env = { pairs = pairs, ipairs = ipairs, string = string, table = table, math = math, tostring = tostring, tonumber = tonumber, select = select,
        pcall = pcall, type = type, error = error }
    function env.print(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
        local line = table.concat(parts, "\t")
        io.write(line, "\n")
        log(line)
    end
    local function members(list) local i = 0 return function() i = i + 1 if list[i] then return i, list[i] end end end

    env.GameInfo = { Terrains = byName({ "TERRAIN_GRASS", "TERRAIN_PLAINS", "TERRAIN_PLAINS_HILLS", "TERRAIN_COAST" }, "TerrainType"),
        Projects = byName({ SATELLITE }, "ProjectType"), Districts = byName({ "DISTRICT_SPACEPORT" }, "DistrictType") }

    local function plot(x, y)
        local i = at(x, y)
        if i == nil then return nil end
        local P = {}
        function P:GetX() return x end
        function P:GetY() return y end
        function P:GetIndex() return i end
        function P:IsWater() return false end
        function P:IsMountain() return false end
        function P:IsImpassable() return false end
        function P:IsNaturalWonder() return false end
        function P:IsCity() return cityAt(x, y) ~= nil end
        function P:GetOwner() return ownerAt(x, y) end
        function P:GetDistrictType() return cityAt(x, y) and 99 or plotData(i).district end
        function P:GetUnitCount()
            local n = 0
            for _, u in ipairs(W.units) do if u.x == x and u.y == y then n = n + 1 end end
            return n
        end
        return P
    end
    env.Map = {
        GetPlot = plot,
        GetGridSize = function() return WIDTH, HEIGHT end,
        GetPlotDistance = dist,
        GetPlotXYWithRangeCheck = function(x, y, dx, dy, r) if dist(0, 0, dx, dy) > r then return nil end return plot(x + dx, y + dy) end,
        GetNeighborPlots = function(x, y)
            local list = {}
            for dy = -1, 1 do
                for dx = -1, 1 do
                    if dx ~= 0 or dy ~= 0 then list[#list + 1] = plot(x + dx, y + dy) end
                end
            end
            return list
        end,
    }
    env.TerrainBuilder = { SetTerrainType = function(p, v) plotData(p:GetIndex()).terrain = v end, SetFeatureType = function(p, v) plotData(p:GetIndex()).feature = v end }
    env.ResourceBuilder = { SetResourceType = function(p, v) plotData(p:GetIndex()).resource = v end }

    local function unit(u)
        local U = {}
        function U:GetID() return u.id end
        function U:GetX() return u.x end
        function U:GetY() return u.y end
        function U:GetDamage() return u.damage end
        function U:SetDamage(v) u.damage = v end
        function U:GetAbility() return { GetAbilityCount = function() return enya(u.owner) and 1 or 0 end } end
        return U
    end
    env.UnitManager = { InitUnit = function(pid, _, x, y)
        W.nextUnit = W.nextUnit + 1
        local u = { id = W.nextUnit, owner = pid, x = x, y = y, damage = 0, fresh = true }
        W.units[#W.units + 1] = u
        return unit(u)
    end }

    local function city(c)
        local C = {}
        function C:GetID() return c.id end
        function C:GetX() return c.x end
        function C:GetY() return c.y end
        function C:GetDistricts() return { HasDistrict = function() return c.spaceport == true end } end
        function C:GetBuildQueue()
            local Q = {}
            function Q:GetSize() return #c.queue end
            function Q:GetAt(slot)
                local item = c.queue[slot + 1]
                if item == nil then return nil end
                if item == SATELLITE then return { Directive = 3, ProjectType = 0 } end
                return { Directive = 0 }
            end
            return Q
        end
        return C
    end

    local function player(pid)
        local p = W.players[pid]
        if p == nil then return nil end
        local P = {}
        function P:GetID() return pid end
        function P:GetProperty(key) return p.props[key] end
        function P:SetProperty(key, value) p.props[key] = value end
        function P:GetCities()
            local list = {}
            for _, c in ipairs(citiesOf(pid)) do list[#list + 1] = city(c) end
            return { GetCapitalCity = function() return list[1] end, GetCount = function() return #list end, Members = function() return members(list) end,
                Create = function(_, x, y) return city(found(pid, x, y)) end }
        end
        function P:GetUnits()
            return {
                FindID = function(_, id) for _, u in ipairs(W.units) do if u.id == id and u.owner == pid then return unit(u) end end end,
                Members = function() return members({}) end,
            }
        end
        function P:GetStats() return { GetNumProjectsAdvanced = function() return p.advanced end } end
        function P:GetCulture() return { GetProgressingCivic = function() return 1 end } end
        function P:GetTechs() return { GetResearchingTech = function() return 1 end } end
        return P
    end
    env.Players = setmetatable({}, { __index = function(_, pid) return player(pid) end })
    env.PlayerConfigurations = setmetatable({}, { __index = function(_, pid)
        return { GetLeaderTypeName = function() return W.players[pid].leader end }
    end })
    env.PlayerManager = { GetAliveMajors = function()
        local list = {}
        for pid = 0, 1 do if W.players[pid] then list[#list + 1] = player(pid) end end
        return list
    end }
    env.Game = {
        GetCurrentGameTurn = function() return W.turn end,
        GetLocalPlayer = function() return 0 end,
        GetProperty = function(_, key) return W.gameProps[key] end,
        SetProperty = function(_, key, value) W.gameProps[key] = value end,
    }
    env.GameEffects = {
        GetModifiers = function() return { 1 } end,
        GetModifierDefinition = function() return { Id = "TSOD_TALRONDE_ENYA_SHIELD_HEAL" } end,
        GetModifierActive = function() return true end,
        GetModifierSubjectCount = function() return CFG.healBug and 0 or 1 end,
    }
    env.ContextPtr = { LookUpControl = function(_, path)
        local name = path:match("([^/]+)$")
        -- the Expansion2 additions sit one level deeper
        if (name == "HistoricMoments") ~= (path:find("AdditionalUserInterfaces", 1, true) ~= nil) then return nil end
        return { IsHidden = function() return W.popups[1] ~= name end }
    end }
    env.DiplomacyManager = { FindOpenSessionID = function() return nil end, CloseSession = function() end }
    env.Events = { ExitToMainMenu = function() W.screen = "menu" end }
    env.ActionTypes = { ACTION_ENDTURN = 1 }
    env.CityProductionDirectives = { UNIT = 0, PROJECT = 3 }
    env.UI = { RequestAction = function() endTurn() end }
    return env
end

-- ---------------------------------------------------------------- commands
local command = arg[1]
if command == "ps" then
    local running = W.screen ~= "none" or CFG.foreign
    if table.concat(arg, " "):find("pid,comm", 1, true) then
        if running then print((CFG.foreign and 999 or PID) .. " CivilizationVI") end
    else
        print("bash bash")
    end
    os.exit(0)
end

local calls = assert(io.open(STATE .. ".calls", "a"))
calls:write(table.concat(arg, " "), "\n")
calls:close()

if command == "states" then
    if W.screen == "menu" then print("  1 MainMenu") end
    if W.screen == "ingame" then
        print("  1 GameCore_Tuner\n  2 InGame")
        for i, name in ipairs(POPUPS) do print("  " .. (i + 2) .. " " .. name) end
    end
elseif command == "devbox" then
    if W.screen == "none" then W.screen = "menu" end
elseif command == "run" then
    local state, what = arg[2], arg[3]
    local code
    if what == "-e" then
        code = arg[4]
    else
        local f = assert(io.open(what, "r"))
        code = f:read("*a")
        f:close()
    end
    if state == "MainMenu" then
        local leaders = {}
        for slot, leader in code:gmatch('PlayerConfigurations%[(%d+)%]:SetLeaderTypeName%("([%w_]+)"%)') do leaders[tonumber(slot)] = leader end
        newGame(leaders)
    elseif state == "InGame" or state == "GameCore_Tuner" then
        if not what:find("x0_found_capitals", 1, true) then
            local chunk = assert(loadstring(code, what))
            setfenv(chunk, environment())
            local ok, err = pcall(chunk)
            if not ok then print("ERR " .. tostring(err)) log("Runtime Error: TsoDTL probe " .. tostring(err)) end
        end
    else
        closePopup(state)
    end
elseif command == "key" then
    if arg[2] == "Escape" then closePopup() end
else
    io.stderr:write("unknown command " .. tostring(command) .. "\n")
    os.exit(1)
end
save()
