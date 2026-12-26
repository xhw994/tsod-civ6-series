-- Stand-in of the loan drive's dry run (loan_dryrun.lua): tuner, devbox, ps and xdotool in one file, over a small world that runs the shipped
-- TsoDTL_Andar.lua and the real probes. It models what round 10 saw of a deal (working deal with both sides, active deals with the per-turn item only,
-- payments gone a turn after a declaration of war) and proves no engine behaviour.
--   luajit loan_standin.lua states | run <state> <file | -e code> [--timeout N] | devbox | key k | ps <args..>
--   STANDIN_STATE world file, LUALOG log file, SAVE_DIR save folder, MOD mod root, STANDIN_CFG Lua table of faults:
--   noWorkingDeal, aiAdjusts (the AI answers without enacting), expiryShift (turns, -1 early or 1 late), noPillageEvent
local STATE, LUALOG, SAVE_DIR, MOD = os.getenv("STANDIN_STATE"), os.getenv("LUALOG"), os.getenv("SAVE_DIR"), os.getenv("MOD")
local CFG = assert(loadstring("return " .. (os.getenv("STANDIN_CFG") or "{}")))()
assert(STATE and LUALOG and SAVE_DIR and MOD, "STANDIN_STATE, LUALOG, SAVE_DIR and MOD must be set")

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
    else
        out[#out + 1] = type(v) == "string" and string.format("%q", v) or tostring(v)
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
local function log(text)
    local f = assert(io.open(LUALOG, "a"))
    f:write("[0] Stub: " .. text .. "\n")
    f:close()
end

-- ---------------------------------------------------------------- the engine objects
local env, handlers = {}, {}
local function fire(name, ...)
    if W.listener and name:find("^Events%.Diplomacy") then log("TSODTL_PROBE ax11 part=event ctx=gp kind=Events name=" .. name:sub(8)) end
    local ui = env.UI
    env.UI = nil                                            -- the handlers are Gameplay ones
    for _, f in ipairs(handlers[name] or {}) do f(...) end
    env.UI = ui
end
local function eventTable(prefix)
    return setmetatable({}, { __index = function(t, name)
        local e = { Add = function(f) handlers[prefix .. name] = handlers[prefix .. name] or {}; table.insert(handlers[prefix .. name], f) end, Remove = function() end }
        rawset(t, name, e)
        return e
    end })
end

local function infoTable(rows, key)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index, row.Hash = i - 1, 1000 + i
        t[row.Index], t[row[key]] = row, row
    end
    return t
end
local GameInfo = {
    Units = infoTable({ { UnitType = "UNIT_WARRIOR", Combat = 20 }, { UnitType = "UNIT_SETTLER", Combat = 0 } }, "UnitType"),
    Districts = infoTable({ { DistrictType = "DISTRICT_CITY_CENTER", HitPoints = 200 } }, "DistrictType"),
    Improvements = infoTable({ { ImprovementType = "IMPROVEMENT_GOODY_HUT" }, { ImprovementType = "IMPROVEMENT_FARM" } }, "ImprovementType"),
    UnitOperations = {},
}

local function war(a, b) return W.war[math.min(a, b) .. ":" .. math.max(a, b)] == true end
-- The shipped script reads properties here, so a text comes back as in the game (tests/stub_engine.lua).
local stored = dofile(MOD .. "/tests/stub_engine.lua").stored
local function withProps(o, props)
    o.GetProperty = function(_, k) return stored(props[k]) end
    o.SetProperty = function(_, k, v) props[k] = v end
    return o
end

local function plotObject(index)
    local x, y = index % 40, math.floor(index / 40)
    local data = W.plots[index] or { props = {} }
    W.plots[index] = data
    return withProps({
        GetX = function() return x end, GetY = function() return y end, GetIndex = function() return index end,
        GetOwner = function()
            for id, p in pairs(W.players) do
                if math.abs(x - p.cx) <= 2 and math.abs(y - p.cy) <= 2 then return id end
            end
            return -1
        end,
        IsWater = function() return false end, IsMountain = function() return false end,
        IsCity = function() for _, p in pairs(W.players) do if p.cx == x and p.cy == y then return true end end return false end,
        GetUnitCount = function() local n = 0; for _, u in pairs(W.units) do if u.x == x and u.y == y then n = n + 1 end end return n end,
        GetDistrictType = function() return -1 end,
        GetImprovementType = function() return data.improvement or -1 end,
        data = data,
    }, data.props)
end

local function unitObject(u)
    return withProps({
        GetID = function() return u.id end, GetOwner = function() return u.owner end, GetX = function() return u.x end, GetY = function() return u.y end,
        GetType = function() return GameInfo.Units[u.type].Index end, IsDead = function() return false end, IsDelayedDeath = function() return false end,
        GetAbility = function() return { GetAbilityCount = function(_, n) return u.abilities[n] or 0 end,
            ChangeAbilityCount = function(_, n, d) u.abilities[n] = (u.abilities[n] or 0) + d end } end,
    }, u.props)
end
local function unitsOf(pid)
    local list = {}
    for _, u in pairs(W.units) do if u.owner == pid then list[#list + 1] = unitObject(u) end end
    return list
end

local declare
local function playerObject(id)
    local p = W.players[id]
    if p == nil then return nil end
    local city = { GetX = function() return p.cx end, GetY = function() return p.cy end, GetOwner = function() return id end }
    return withProps({
        GetID = function() return id end, IsAlive = function() return true end, IsMajor = function() return true end, IsHuman = function() return id == 0 end,
        GetCities = function() return { Members = function() return ipairs({ city }) end, GetCapitalCity = function() return city end } end,
        GetDistricts = function() return { Members = function() return ipairs({}) end } end,
        GetUnits = function() return { Members = function() return ipairs(unitsOf(id)) end,
            FindID = function(_, unitID) return W.units[unitID] and unitObject(W.units[unitID]) or nil end } end,
        GetTreasury = function() return { GetGoldBalance = function() return p.gold end, GetGoldYield = function() return p.yield end,
            ChangeGoldBalance = function(_, d) p.gold = p.gold + d end } end,
        GetDiplomacy = function() return {
            IsAtWarWith = function(_, o) return war(id, o) end, SetHasMet = function() end,
            GetVisibilityOn = function(_, o) return p.vis[o] or 0 end, SetVisibilityOn = function(_, o, v) p.vis[o] = v end,
            DeclareWarOn = function(_, o) declare(id, o) end,
        } end,
    }, p.props)
end

declare = function(by, other)
    W.war[math.min(by, other) .. ":" .. math.max(by, other)] = true
    fire("Events.DiplomacyDeclareWar", by, other)
end

-- a deal is a list of { from, amount, duration, enacted }
local function itemObject(list, spec)
    return {
        GetID = function() return spec.id end, GetAmount = function() return spec.amount end, GetDuration = function() return spec.duration end,
        GetEnactedTurn = function() return spec.enacted or -1 end,
        SetAmount = function(_, v) spec.amount = v end, SetDuration = function(_, v) spec.duration = v end,
        GetMaxAmount = function()
            local p = W.players[spec.from]
            if spec.duration == 0 then return math.floor(p.gold) end
            return math.floor(p.yield)
        end,
    }
end
local function dealObject(items)
    return {
        FindItemsByType = function(_, _, _, from)
            local list = {}
            for _, spec in ipairs(items) do if spec.from == from then list[#list + 1] = itemObject(items, spec) end end
            return list
        end,
        AddItemOfType = function(_, _, from)
            W.nextItem = W.nextItem + 1
            local spec = { id = W.nextItem, from = from, amount = 0, duration = 0 }
            items[#items + 1] = spec
            return itemObject(items, spec)
        end,
        RemoveItemByID = function(_, id) for i, spec in ipairs(items) do if spec.id == id then table.remove(items, i); return end end end,
        GetItemCount = function() return #items end, IsValid = function() return true end,
    }
end
local function slot(direction, a, b) return direction .. ":" .. a .. "-" .. b end

local function enact(a, b)
    local items = W.working[slot(0, a, b)] or {}
    local copy, payments = {}, {}
    for _, spec in ipairs(items) do
        copy[#copy + 1] = { id = spec.id, from = spec.from, amount = spec.amount, duration = spec.duration }
        local receiver = spec.from == a and b or a
        if spec.duration == 0 then
            W.players[spec.from].gold = W.players[spec.from].gold - spec.amount
            W.players[receiver].gold = W.players[receiver].gold + spec.amount
        else
            payments[#payments + 1] = { id = spec.id, from = spec.from, amount = spec.amount, duration = spec.duration, enacted = W.turn }
        end
    end
    for _, key in ipairs({ slot(0, a, b), slot(1, a, b), slot(0, b, a), slot(1, b, a) }) do W.working[key] = copy end
    W.deals[#W.deals + 1] = { a = a, b = b, items = payments }
    fire("Events.DiplomacyDealEnacted", b, a)
end

env.DealManager = {
    GetPlayerDeals = function(a, b)
        local list = {}
        for _, deal in ipairs(W.deals) do
            if (deal.a == a and deal.b == b) or (deal.a == b and deal.b == a) then list[#list + 1] = dealObject(deal.items) end
        end
        return #list > 0 and list or nil
    end,
    GetWorkingDeal = function(direction, a, b)
        if CFG.noWorkingDeal and env.UI == nil then return nil end
        local key = slot(direction, a, b)
        if W.working[key] == nil then
            if env.UI == nil then return nil end
            W.working[key] = {}
        end
        return dealObject(W.working[key])
    end,
    SendWorkingDeal = function(action, a, b)
        if action == env.DealProposalAction.PROPOSED and CFG.aiAdjusts then return end
        enact(a, b)
    end,
    HasPendingDeal = function() return false end, AreWorkingDealsEqual = function() return true end,
}

local function setupEnv(state)
    for k, v in pairs({ pairs = pairs, ipairs = ipairs, next = next, type = type, tostring = tostring, tonumber = tonumber, select = select, pcall = pcall,
        error = error, math = math, table = table, string = string, unpack = unpack, GameInfo = GameInfo }) do env[k] = v end
    env.print = function(...)
        local text = table.concat({ ... }, " ")
        log(text)
        if text:find("TSODTL_", 1, true) then io.write(text .. "\n") end
    end
    env.UI = state == "InGame" and {} or nil
    env.DealItemTypes, env.DealItemSubTypes = { GOLD = "GOLD" }, { NONE = "NONE" }
    env.DealDirection = { OUTGOING = 0, INCOMING = 1 }
    env.DealProposalAction = { PROPOSED = 4, ACCEPTED = 1, ADJUSTED = 3, REJECTED = 2, PENDING = 9, INSPECT = 7 }
    env.WarTypes = { SURPRISE_WAR = 1 }
    env.Events, env.GameEvents = eventTable("Events."), eventTable("GameEvents.")
    env.Players = setmetatable({}, { __index = function(_, id) return playerObject(id) end })
    env.PlayerConfigurations = setmetatable({}, { __index = function(_, id)
        return { GetLeaderTypeName = function() return W.players[id] and W.players[id].leader end,
                 SetLeaderTypeName = function(_, leader) W.leaders[id] = leader end }
    end })
    local function majors()
        local list, i = {}, 0
        while W.players[i] do list[#list + 1] = playerObject(i); i = i + 1 end
        return list
    end
    env.PlayerManager = {
        GetAliveMajors = majors,
        GetAliveMajorIDs = function() local ids = {}; for _, p in ipairs(majors()) do ids[#ids + 1] = p:GetID() end return ids end,
        GetWasEverAliveIDs = function() local ids = {}; for _, p in ipairs(majors()) do ids[#ids + 1] = p:GetID() end return ids end,
    }
    env.Game = {
        GetCurrentGameTurn = function() return W.turn end, GetLocalPlayer = function() return 0 end,
        GetProperty = function(self, k) return k ~= nil and W.gameProps[k] or nil end,
        SetProperty = function(_, k, v) W.gameProps[k] = v end,
    }
    env.GameConfiguration = { SetToDefaults = function() W.leaders = {} end, SetRuleSet = function() end, SetGameSpeedType = function(s) W.speed = s end,
        GetGameSpeedType = function() return W.speed end }
    env.MapConfiguration = { SetScript = function() end, SetMapSize = function() end }
    env.ServerType = { SERVER_TYPE_NONE = 0 }
    env.Map = {
        GetPlot = function(x, y) return plotObject(y * 40 + x) end, GetPlotByIndex = plotObject,
        GetNeighborPlots = function(cx, cy, r)
            local list = {}
            for dy = -r, r do for dx = -r, r do list[#list + 1] = plotObject((cy + dy) * 40 + cx + dx) end end
            return list
        end,
    }
    env.Units = { GetUnitsInPlot = function() return {} end }
    env.ImprovementBuilder = { SetImprovementType = function(plot, index) plot.data.improvement = index end }
    env.UnitOperationTypes = { PILLAGE = 1 }
    env.UnitManager = {
        InitUnit = function(pid, unitType, x, y)
            W.nextUnit = W.nextUnit + 1
            W.units[W.nextUnit] = { id = W.nextUnit, owner = pid, type = unitType, x = x, y = y, props = {}, abilities = {} }
            return unitObject(W.units[W.nextUnit])
        end,
        CanStartOperation = function() return true end,
        RequestOperation = function(unit)
            local plot = plotObject(unit:GetY() * 40 + unit:GetX())
            if not CFG.noPillageEvent then fire("GameEvents.OnPillage", unit:GetOwner(), unit:GetID(), plot:GetImprovementType(), -1, -1, plot:GetIndex()) end
        end,
    }
    env.Network = {
        HostGame = function()
            W.turn, W.players, W.units, W.plots, W.deals, W.working, W.war, W.gameProps = 1, {}, {}, {}, {}, {}, {}, {}
            W.nextItem, W.nextUnit, W.listener = 0, 100, false
            local i = 0
            while W.leaders[i] do
                W.players[i] = { leader = W.leaders[i], gold = 0, yield = 8, props = {}, vis = {}, cx = 5 + 10 * i, cy = 5 }
                i = i + 1
            end
            W.screen = "loading"
            log("LoadScreen: OnLoadGameViewStateDone")
            log("[TsoDTL] Andar: script loaded")                  -- the game prints it once; loadMod keeps the later loads quiet
        end,
        SaveGame = function(info) writeFile(SAVE_DIR .. "/" .. info.Name .. ".Civ6Save", W) end,
        LoadGame = function(info)
            local saved = assert(readFile(SAVE_DIR .. "/" .. info.Name .. ".Civ6Save"), "no save")
            saved.screen, saved.listener = "loading", false
            W = saved
            log("LoadScreen: OnLoadGameViewStateDone")
            return true
        end,
    }
    env.SaveLocations, env.SaveTypes = { LOCAL_STORAGE = 0 }, { SINGLE_PLAYER = 0 }
    env.Events.ExitToMainMenu = function() W.screen = "MainMenu" end
end

-- the mod's Gameplay script, listening in every state: what a UI request does reaches it as an engine event would
local function loadMod()
    local ui = env.UI
    env.UI = nil
    env.include = function(name) setfenv(assert(loadfile(MOD .. "/src/Lib/" .. name .. ".lua")), env)() end
    local chunk = assert(loadfile(MOD .. "/src/Scripts/TsoDTL_Andar.lua"))
    setfenv(chunk, env)
    local quiet = env.print
    env.print = function(text) if not tostring(text):find("script loaded", 1, true) then quiet(text) end end
    chunk()
    env.print = quiet
    env.UI = ui
end

local function endTurn()
    W.turn = W.turn + 1
    local kept = {}
    for _, deal in ipairs(W.deals) do
        local first = deal.items[1]
        if war(deal.a, deal.b) or first == nil then                                  -- cancelled by the war
        elseif W.turn - first.enacted >= first.duration + (CFG.expiryShift or 0) then
            fire("Events.DiplomacyDealExpired", deal.a, deal.b)
        else
            kept[#kept + 1] = deal
            for _, item in ipairs(deal.items) do
                local receiver = item.from == deal.a and deal.b or deal.a
                W.players[item.from].gold = W.players[item.from].gold - item.amount
                W.players[receiver].gold = W.players[receiver].gold + item.amount
            end
        end
    end
    W.deals = kept
    local ui = env.UI
    env.UI = nil
    local i = 0
    while W.players[i] do fire("GameEvents.PlayerTurnStarted", i); i = i + 1 end
    env.UI = ui
end

local function runChunk(state, source, name)
    setupEnv(state)
    if W.players ~= nil and state ~= "MainMenu" then loadMod() end
    if name:find("x0_found_capitals", 1, true) then return end
    if name:find("andar_x11_listen", 1, true) then W.listener = true return end
    if name:find("retest_popups", 1, true) then env.print("TSODTL_PROBE rtpop visible=none") return end
    if name:find("retest_ui.lua", 1, true) then env.print("TSODTL_PROBE rtu part=close closed=0") env.print("TSODTL_PROBE rtu part=done cmd=close ok=true why=-") return end
    if source:find("part=endturn", 1, true) then endTurn() return end        -- the drivers copy the probe under another name
    local chunk = assert(loadstring(source, name))
    setfenv(chunk, env)
    local ok, err = pcall(chunk)
    if not ok then env.print("Runtime Error: " .. tostring(err) .. " (TSODTL stand-in)") end
end

local mode = arg[1]
if mode == "states" then
    if W.screen == "MainMenu" then print("1 MainMenu")
    elseif W.screen == "InGame" or W.screen == "loading" then print("2 GameCore_Tuner") print("3 InGame") end
elseif mode == "run" then
    if arg[3] == "-e" then
        runChunk(arg[2], arg[4], "-e")
    else
        local f = assert(io.open(arg[3], "r"))
        local source = f:read("*a")
        f:close()
        runChunk(arg[2], source, arg[3])
    end
elseif mode == "devbox" then
    if W.screen == "none" then W.screen, W.leaders = "MainMenu", {} end
elseif mode == "key" then
    if W.screen == "loading" and arg[2] == "Escape" then
        W.screen = "InGame"
        setupEnv("GameCore_Tuner")
        loadMod()
        fire("Events.LoadScreenClose")
    end
elseif mode == "ps" then
    if W.screen ~= "none" then
        local args = table.concat(arg, " ", 2)
        print(args:find("pid", 1, true) and "4242 CivilizationVI" or "CivilizationVI CivilizationVI")
    end
end
if mode == "run" or mode == "devbox" or mode == "key" then writeFile(STATE, W) end
