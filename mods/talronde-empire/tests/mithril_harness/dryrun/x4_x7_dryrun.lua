-- Stub-environment dry run of the X4-X7 probes and the harness scripts. Run from the mod root (mods/talronde-empire):
--   luajit tests/mithril_harness/dryrun/x4_x7_dryrun.lua [-v]
-- It checks that every file loads, calls only what the stubs model, prints the rows the drive scripts and RUN.txt judge on, and that the judging logic
-- (counts, match, deltas, listing) gives the expected values on a hand-made world. It does NOT prove engine behaviour: events, regional range,
-- the deal listing and the LaunchBar layout are only answered by the game's Lua.log (impl-plan 0.4).
local VERBOSE = arg and arg[1] == "-v"
local PROBES = "tests/probes/"
local HARNESS = "tests/mithril_harness/"
local checks, fails = 0, 0
local function check(cond, msg)
    checks = checks + 1
    if not cond then fails = fails + 1 print("FAIL  " .. msg) elseif VERBOSE then print("ok    " .. msg) end
end

local function newWorld()
    local W = { turn = 5, props = {}, lines = {}, cities = {}, relicN = 0, ops = {}, ev = {}, gpEvents = {}, luaEvents = {}, update = nil }
    local OBJ = { [0] = "GREATWORKOBJECT_WRITING", [1] = "GREATWORKOBJECT_RELIC", [2] = "GREATWORKOBJECT_ARTIFACT" }
    local BUILDINGS = {
        { BuildingType = "BUILDING_PALACE", Index = 0, slots = { 1 } },
        { BuildingType = "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC", Index = 1, slots = { "RELIC", "RELIC", "ARTIFACT", "ARTIFACT", "WRITING", "WRITING", "ART", "ART", "MUSIC" } },
        { BuildingType = "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_CC", Index = 2, ent = 2, range = 6 },
        { BuildingType = "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_R0_CC", Index = 3, ent = 2, range = 0 },
        { BuildingType = "BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_EC", Index = 4, ent = 2, range = 6 },
    }
    local SLOTTYPE = { RELIC = 0, ARTIFACT = 1, WRITING = 2, ART = 3, MUSIC = 4 }
    local function dist(x1, y1, x2, y2) return math.max(math.abs(x1 - x2), math.abs(y1 - y2)) end
    local function addCity(owner, x, y)
        local id = #W.cities + 1 + owner * 65536
        local c = { id = id, owner = owner, x = x, y = y, has = {}, slots = {}, props = {} }
        W.cities[#W.cities + 1] = c
        return c
    end
    local function giveBuilding(c, idx)
        c.has[idx] = true
        local def = BUILDINGS[idx + 1]
        if def.slots and not c.slots[idx] then
            c.slots[idx] = {}
            for s, t in ipairs(def.slots) do c.slots[idx][s - 1] = { type = SLOTTYPE[t] or 5, work = -1 } end
        end
    end
    local function amenities(c)
        local a = 2
        for idx in pairs(c.has) do
            local d = BUILDINGS[idx + 1]
            if d.ent then a = a + d.ent end
        end
        for _, o in ipairs(W.cities) do
            if o ~= c and o.owner == c.owner then
                for idx in pairs(o.has) do
                    local d = BUILDINGS[idx + 1]
                    if d.ent and d.range and d.range > 0 and dist(o.x, o.y, c.x, c.y) <= d.range then a = a + d.ent end
                end
            end
        end
        if c.coverMarker and W.coverOn then a = a + 2 end
        return a
    end
    W.addCity, W.giveBuilding = addCity, giveBuilding

    local greatWorks = {}          -- index -> object type index; the work index is global, as in the engine
    local function newWork(objType) greatWorks[#greatWorks + 1] = objType return #greatWorks - 1 end
    local function fire(name, ...) for _, f in ipairs(W.ev[name] or {}) do f(...) end end
    W.fire = fire

    local function place(c, kind)       -- kind: slot type name; returns the work index placed or nil
        for idx, list in pairs(c.slots) do
            for s = 0, #BUILDINGS[idx + 1].slots - 1 do
                local slot = list[s]
                if slot and slot.work == -1 and slot.type == SLOTTYPE[kind] then
                    slot.work = newWork(kind == "RELIC" and 1 or (kind == "ARTIFACT" and 2 or 0))
                    return slot.work
                end
            end
        end
    end

    local function cityView(c, state)
        local v, b, g, q = {}, {}, {}, {}
        function v:GetID() return c.id end
        function v:GetX() return c.x end
        function v:GetY() return c.y end
        function v:GetOwner() return c.owner end
        function v:GetProperty(k) return c.props[k] end
        function v:GetBuildings() return b end
        function v:GetGrowth() return g end
        function v:GetBuildQueue() return q end
        function b:HasBuilding(i) return c.has[i] == true end
        function b:GetNumGreatWorkSlots(i) local d = BUILDINGS[i + 1] return d.slots and #d.slots or 0 end
        function b:GetGreatWorkInSlot(i, s) local sl = c.slots[i] and c.slots[i][s] return sl and sl.work or -1 end
        function b:GetGreatWorkSlotType(i, s) return c.slots[i][s].type end
        function b:GetGreatWorkTypeFromIndex(w) return w end
        function g:GetAmenities() return amenities(c) end
        function g:GetAmenitiesFromEntertainment() return amenities(c) - 2 end
        function g:GetAmenitiesFromLuxuries() return 0 end
        function q:GetSize() return 1 end
        function q:CanProduce() return false end
        if state == "gp" then
            function v:SetProperty(k, val) c.props[k] = val end
            function q:CreateBuilding(i) giveBuilding(c, i) end
            function q:CreateIncompleteDistrict() end
        else
            function g:GetAmenitiesNeeded() return 1 end
        end
        return v
    end
    W.cityView = cityView

    local players = {}
    local function playerView(pid, state)
        W.stock = W.stock or {}
        W.stock[pid] = W.stock[pid] or {}
        local p, pc = { stock = W.stock[pid] }, {}
        local function list() local l = {} for _, c in ipairs(W.cities) do if c.owner == pid then l[#l + 1] = cityView(c, state) end end return l end
        function pc:Members() local l = list() local i = 0 return function() i = i + 1 if l[i] then return i, l[i] end end end
        function pc:FindID(id) for _, c in ipairs(W.cities) do if c.id == id and c.owner == pid then return cityView(c, state) end end end
        function pc:GetCapitalCity() return list()[1] end
        function pc:GetCount() return #list() end
        function pc:IsValidFoundLocation(x, y) for _, c in ipairs(W.cities) do if dist(c.x, c.y, x, y) < 3 then return false end end return true end
        function pc:Create(x, y) if not self:IsValidFoundLocation(x, y) then return nil end local c = addCity(pid, x, y) giveBuilding(c, 0) return cityView(c, state) end
        function p:GetCities() return pc end
        function p:IsAlive() return true end
        function p:IsMajor() return true end
        function p:GetProperty(k) return W.props["P" .. pid .. k] end
        function p:SetProperty(k, v) W.props["P" .. pid .. k] = v end
        function p:AttachModifierByID(id)
            local n = id:match("GRANT_RELIC_(%d)$")
            if n then
                local cap = pc:GetCapitalCity()
                for _, c in ipairs(W.cities) do
                    if c.id == cap:GetID() then
                        if place(c, "RELIC") then fire("GreatWorkCreated", pid, -1, c.x, c.y, 1, 0) end
                    end
                end
            elseif id == "TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER_AMENITY" then W.coverOn = true
            elseif not id:find("MITHRIL_PROBE", 1, true) then error("unknown modifier " .. id) end
        end
        function p:GetDiplomacy() return { SetHasMet = function() W.met = true end, HasMet = function() return W.met == true end } end
        function p:GetResources()
            local r = {}
            function r:ChangeResourceAmount(i, n) p.stock[i] = (p.stock[i] or 0) + n end
            function r:GetResourceAmount(i) return p.stock[i] or 0 end
            function r:HasResource(i) return (p.stock[i] or 0) > 0 end
            return r
        end
        function p:GetUnits()
            local u = {}
            function u:Members() local l = {} for _, x in ipairs(W.units or {}) do if x.owner == pid then l[#l + 1] = x.view end end local i = 0 return function() i = i + 1 if l[i] then return i, l[i] end end end
            function u:Create(t, x, y) W.units = W.units or {} local unit = { owner = pid, t = t, x = x, y = y } unit.view = { GetType = function() return t end, GetID = function() return 1 end, GetX = function() return x end, GetY = function() return y end } W.units[#W.units + 1] = unit end
            return u
        end
        function p:GetCulture() return { GetProgressingCivic = function() return 1 end, CanProgress = function() return false end } end
        function p:GetTechs() return { GetResearchingTech = function() return 1 end, CanResearch = function() return false end } end
        return p
    end

    local function iterator(rows) local i = 0 return function() i = i + 1 return rows[i] end end
    local function infoTable(rows, key)
        local t = {}
        for i, row in ipairs(rows) do row.Index = row.Index or (i - 1) t[row[key]] = row t[row.Index] = row end
        return setmetatable(t, { __call = function() return iterator(rows) end })
    end
    local RES = {
        { ResourceType = "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_SHARE", ResourceClassType = "RESOURCECLASS_ARTIFACT", Happiness = 0 },
        { ResourceType = "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_LUX", ResourceClassType = "RESOURCECLASS_LUXURY", Happiness = 4 },
        { ResourceType = "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_ART", ResourceClassType = "RESOURCECLASS_ARTIFACT", Happiness = 4 },
        { ResourceType = "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_BONUS", ResourceClassType = "RESOURCECLASS_BONUS", Happiness = 4 },
        { ResourceType = "RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_STRAT", ResourceClassType = "RESOURCECLASS_STRATEGIC", Happiness = 0 },
        { ResourceType = "RESOURCE_WINE", ResourceClassType = "RESOURCECLASS_LUXURY", Happiness = 4 },
        { ResourceType = "RESOURCE_IRON", ResourceClassType = "RESOURCECLASS_STRATEGIC", Happiness = 0 },
    }
    local gameInfo = {
        Buildings = infoTable(BUILDINGS, "BuildingType"),
        GreatWorks = setmetatable({}, { __index = function(_, i) if greatWorks[i + 1] ~= nil then return { GreatWorkObjectType = OBJ[greatWorks[i + 1]] } end end }),
        Resources = infoTable(RES, "ResourceType"),
        Units = infoTable({ { UnitType = "UNIT_ARCHAEOLOGIST", Hash = 9, Index = 9 }, { UnitType = "UNIT_GREAT_WRITER", Hash = 8, Index = 8 } }, "UnitType"),
        Districts = infoTable({ { DistrictType = "DISTRICT_ENTERTAINMENT_COMPLEX", Hash = 77 } }, "DistrictType"),
        GreatPersonIndividuals = function() return iterator({ { GreatPersonIndividualType = "GREAT_PERSON_INDIVIDUAL_HOMER", GreatPersonClassType = "GREAT_PERSON_CLASS_WRITER", EraType = "ERA_CLASSICAL", Hash = 5 } }) end,
        GreatPersonClasses = { GREAT_PERSON_CLASS_WRITER = { Hash = 6 } },
        Eras = { ERA_CLASSICAL = { Hash = 7 } },
        Civics = function() return iterator({}) end, Technologies = function() return iterator({}) end,
    }
    gameInfo.Resources["RESOURCE_ANTIQUITY_SITE"] = { Index = 20, ResourceType = "RESOURCE_ANTIQUITY_SITE" }

    local function print_(...)
        local parts = {}
        for i = 1, select("#", ...) do parts[i] = tostring((select(i, ...))) end
        local line = table.concat(parts, "\t")
        W.lines[#W.lines + 1] = line
        if VERBOSE then print("    | " .. line) end
    end

    local function newEnv(state)
        local E = setmetatable({}, { __index = _G })
        E.print = print_
        local gm = {}
        function gm.GetLocalPlayer() return 0 end
        function gm.GetCurrentGameTurn() return W.turn end
        function gm.GetProperty(a, b) local k = type(a) == "table" and b or a return W.props[k] end
        function gm.SetProperty(a, b, c) if state ~= "gp" then error("UI cannot set properties") end local k, v = b, c if type(a) ~= "table" then k, v = a, b end W.props[k] = v end
        function gm.GetGreatPeople() return { GrantPerson = function() W.units = W.units or {} W.units[#W.units + 1] = { owner = 0, t = 8, view = { GetType = function() return 8 end, GetID = function() return 2 end, GetX = function() return 10 end, GetY = function() return 10 end } } end } end
        E.Game = gm
        E.Players = {}
        for pid = 0, 1 do E.Players[pid] = playerView(pid, state) end
        E.PlayerConfigurations = { [0] = { GetCivilizationTypeName = function() return "CIVILIZATION_AMERICA" end }, [1] = { GetCivilizationTypeName = function() return "CIVILIZATION_ENGLAND" end } }
        E.GameInfo = gameInfo
        E.Map = { GetPlotCount = function() return 400 end,
            GetPlotByIndex = function(i) local x, y = i % 20, math.floor(i / 20) local pl = {} function pl:GetX() return x end function pl:GetY() return y end function pl:GetIndex() return i end
                function pl:IsWater() return false end function pl:GetOwner() return (x == 10 and y == 10) and 0 or -1 end function pl:GetResourceType() return -1 end return pl end,
            GetPlot = function(x, y) local key = x .. "," .. y W.plots = W.plots or {} W.plots[key] = W.plots[key] or { props = {} }
                local pl = W.plots[key] function pl:SetProperty(k, v) self.props[k] = v end function pl:GetProperty(k) return self.props[k] end return pl end,
            GetPlotDistance = dist }
        E.ResourceBuilder = { SetResourceType = function() end }
        if state == "gp" then
            E.GameEvents = setmetatable({}, { __index = function(t, name) local e = { fns = {} } function e.Add(f) e.fns[#e.fns + 1] = f end rawset(t, name, e) W.gpEvents[name] = e return e end })
            E.CityManager = {}
            E.CityTransferTypes = { BY_GIFT = 1, BY_CONQUEST = 2 }
        else
            E.Events = setmetatable({}, { __index = function(t, name) local e = {} function e.Add(f) W.ev[name] = W.ev[name] or {} table.insert(W.ev[name], f) end function e.Remove() end rawset(t, name, e) return e end })
            E.LuaEvents = setmetatable({}, { __index = function(t, name) local e = { fns = {} } function e.Add(f) e.fns[#e.fns + 1] = f end
                setmetatable(e, { __call = function(self, ...) for _, f in ipairs(self.fns) do f(...) end end }) rawset(t, name, e) W.luaEvents[name] = e return e end })
            E.PlayerOperations = { EXECUTE_SCRIPT = 1, MOVE_GREAT_WORK = 2, PARAM_PLAYER_ONE = "p1", PARAM_CITY_SRC = "cs", PARAM_CITY_DEST = "cd", PARAM_BUILDING_SRC = "bs",
                PARAM_BUILDING_DEST = "bd", PARAM_GREAT_WORK_INDEX = "gi", PARAM_SLOT = "sl", PARAM_CIVIC_TYPE = "ct", PARAM_TECH_TYPE = "tt", PARAM_INSERT_MODE = "im", VALUE_EXCLUSIVE = 1,
                PROGRESS_CIVIC = 3, RESEARCH = 4 }
            E.UI = { RequestPlayerOperation = function(pid, op, params)
                if op == 1 then
                    W.sent = (W.sent or 0) + 1
                    local handler = W.gpEvents[params.OnStart]
                    if handler then for _, f in ipairs(handler.fns) do f(pid, params) end end
                elseif op == 2 then
                    W.moves = W.moves or {}
                    W.moves[#W.moves + 1] = params
                    local from, to
                    for _, c in ipairs(W.cities) do if c.id == params.cs then from = c end if c.id == params.cd then to = c end end
                    local slot = from.slots[params.bs][-1] -- not used: find the slot holding the work
                    for s, sl in pairs(from.slots[params.bs]) do if sl.work == params.gi then from.slots[params.bs][s].work = -1 to.slots[params.bd][params.sl].work = params.gi end end
                    fire("GreatWorkMoved", from.owner, from.id, to.owner, to.id, params.bd, params.gi)
                end
                W.ops[#W.ops + 1] = op
            end, RequestAction = function() end }
            E.UnitManager = { CanStartCommand = function() return true end, RequestCommand = function(u)
                for _, c in ipairs(W.cities) do if c.owner == 0 and place(c, "WRITING") then fire("GreatWorkCreated", 0, 2, c.x, c.y, 1, 0) break end end
            end, CanStartOperation = function() return true end, RequestOperation = function() end }
            E.UnitCommandTypes = { ACTIVATE_GREAT_PERSON = 1 }
            E.UnitOperationTypes = { EXCAVATE = 1 }
            E.ActionTypes = { ACTION_ENDTURN = 1 }
            E.CityOperationTypes = {}
            E.CityManager = {}
            E.DealDirection = { OUTGOING = 1, INCOMING = 2 }
            E.DealItemTypes = { RESOURCES = 1 }
            E.DealManager = { GetWorkingDeal = function() return {} end, GetPossibleDealItems = function(from, to)
                local l = {}
                for i, row in ipairs(RES) do
                    if row.ResourceClassType == "RESOURCECLASS_LUXURY" or row.ResourceClassType == "RESOURCECLASS_STRATEGIC" then
                        if (players[from] or E.Players[from]):GetResources():GetResourceAmount(row.Index) > 0 then l[#l + 1] = { ForType = row.Index, MaxAmount = 2, IsValid = true } end
                    end
                end
                return l
            end }
            E.Mouse = { eLClick = 1 }
            E.Network = { SaveGame = function() end }
            E.SaveLocations, E.SaveTypes = { LOCAL_STORAGE = 1 }, { SINGLE_PLAYER = 1 }
            -- LaunchBar and the controls of the X5 context
            local stackKids = {}
            local stack = { id = "ButtonStack" }
            local function control(id, w)
                local c = { id = id, hidden = false, w = w or 49, parent = nil, cbs = {} }
                function c:GetID() return self.id end
                function c:IsHidden() return self.hidden end
                function c:SetHide(h) self.hidden = h end
                function c:GetSizeX() return self.w end
                function c:SetSizeX(x) self.w = x end
                function c:GetParent() return self.parent or { GetID = function() return "Root" end } end
                function c:ChangeParent(p) self.parent = p table.insert(p.kids, self) end
                function c:RegisterCallback(_, f) self.cbs[1] = f end
                function c:SetText() end
                return c
            end
            stack.kids = {}
            function stack:GetID() return "ButtonStack" end
            function stack:CalculateSize() end
            function stack:GetSizeX() local w = 0 for _, k in ipairs(self.kids) do if not k.hidden then w = w + k.w end end return w end
            function stack:GetNumChildren() return #self.kids end
            function stack:GetChildByIndex(i) return self.kids[i + 1] end
            for _, id in ipairs({ "CultureButton", "ReligionButton", "GreatPeopleButton", "GreatWorksButton" }) do local k = control(id) k.parent = stack table.insert(stack.kids, k) end
            local backing, tile, shadow = control("LaunchBacking", 350), control("LaunchBackingTile", 200), control("LaunchBarDropShadow", 310)
            local hud = { id = "HUD", kids = {} } function hud:GetID() return "HUD" end
            W.stack, W.backing = stack, backing
            E.ContextPtr = { LookUpControl = function(_, path)
                if path == "/InGame/LaunchBar/ButtonStack" then return stack end
                if path == "/InGame/LaunchBar/LaunchBacking" then return backing end
                if path == "/InGame/LaunchBar/LaunchBackingTile" then return tile end
                if path == "/InGame/LaunchBar/LaunchBarDropShadow" then return shadow end
                if path == "/InGame/HUD" then return hud end
            end, SetUpdate = function(_, f) W.update = f end, SetHide = function() end }
            E.Controls = { LedgerButton = control("LedgerButton"), LedgerBolt = control("LedgerBolt", 7), HudButton = control("HudButton"), Window = control("Window", 400),
                StateLabel = control("StateLabel"), CloseButton = control("CloseButton") }
            E.Controls.LedgerButton.hidden, E.Controls.LedgerBolt.hidden, E.Controls.HudButton.hidden, E.Controls.Window.hidden = true, true, true, true
            E.Controls.LedgerButton.parent, E.Controls.HudButton.parent = nil, nil
            W.controls = E.Controls
        end
        return E
    end
    W.gp, W.ui = newEnv("gp"), newEnv("ui")
    function W.load(file, state)
        local chunk, err = loadfile(file)
        assert(chunk, err)
        setfenv(chunk, state == "gp" and W.gp or W.ui)
        return chunk
    end
    function W.run(file, state) W.lines = {} local chunk = W.load(file, state) chunk() return W.lines end
    function W.find(part, pred)
        local rows = {}
        for _, line in ipairs(W.lines) do
            local f = {}
            for k, v in line:gmatch("(%w+)=(%S+)") do f[k] = v end
            if f.part == part and (pred == nil or pred(f)) then rows[#rows + 1] = f end
        end
        return rows
    end
    function W.tick(dt) if W.update then W.update(dt) end end
    -- a world with a capital, a second city and a foreign capital
    W.capital = addCity(0, 10, 10) giveBuilding(W.capital, 0)
    W.foreign = addCity(1, 30, 10) giveBuilding(W.foreign, 0)
    return W
end

-- X4 -------------------------------------------------------------------------------------------------------------------------------
print("== X4")
do
    local W = newWorld()
    -- Gameplay script and listener load in their own states
    W.lines = {}
    W.load(HARNESS .. "TsoDTL_MithrilProbe.lua", "gp")()
    check(#W.find("gp_loaded") == 1 and W.find("gp_loaded")[1].handler == "true", "Gameplay script registers the SYNC handler")
    W.load(HARNESS .. "ui/TsoDTL_MithrilProbe_Listen.lua", "ui")()
    local listen = W.find("ui_listen")
    check(#listen >= 11, "listener subscribes to its events (" .. #listen .. " rows)")
    local loaded = W.find("ui_listen", function(f) return f.event == "loaded" end)[1]
    check(loaded and loaded.localIsTalronde == "false", "listener reports localIsTalronde=false for the stub local player")

    W.run(PROBES .. "x4_setup.lua", "gp")
    local setup = W.find("setup")
    local allSlots = true
    for _, r in ipairs(setup) do if r.hasSlots == "false" then allSlots = false end end
    check(#W.find("setup", function(f) return f.what == "own_b" end) == 1 and allSlots, "x4_setup: second city founded, slot building in A, B and the foreign capital")
    check(W.props.TSODTL_X4_A ~= nil and W.props.TSODTL_X4_B ~= nil and W.props.TSODTL_X4_FC ~= nil, "x4_setup stores the city ids")

    -- baseline: command kind 2 sends every city
    W.run(PROBES .. "x4_cmd.lua", "gp")
    W.lines = {}
    W.tick(1.5)
    check(W.sent == 3, "baseline recount (kind 1, first time) sends all 3 cities (sent " .. tostring(W.sent) .. ")")
    check(W.capital.props.TSOD_TALRONDE_MITHRIL_PROBE_LEDGER_GW == 0 and W.capital.props.TSOD_TALRONDE_MITHRIL_PROBE_LEDGER_RELIC == 0, "Gameplay wrote zeros to the capital")

    -- relic -> event -> recount -> property
    W.run(PROBES .. "x4_relic.lua", "gp")
    W.lines = {}
    W.tick(0.1)
    W.tick(0.6)
    check(W.find("ui_send", function(f) return f.relic == "1" and f.reason == "GreatWorkCreated" end)[1] ~= nil, "relic: GreatWorkCreated -> recount -> ui_send relic=1")
    check(W.capital.props.TSOD_TALRONDE_MITHRIL_PROBE_LEDGER_RELIC == 1, "relic: Gameplay property LEDGER_RELIC = 1")
    check(W.find("gp_sync", function(f) return f.ok == "true" end)[1] ~= nil, "Gameplay handler prints gp_sync ok=true")

    -- great person -> activate -> work
    W.run(PROBES .. "x4_person.lua", "gp")
    check(#W.find("person_units") == 1, "x4_person grants a great person unit")
    W.run(PROBES .. "x4_activate.lua", "ui")
    W.tick(0.6)
    check(W.capital.props.TSOD_TALRONDE_MITHRIL_PROBE_LEDGER_GW == 1, "great work: LEDGER_GW = 1 after activation")

    -- move relic A -> B (event GreatWorkMoved)
    W.props.TSODTL_X4_MOVE_RELIC = 1
    W.run(PROBES .. "x4_move.lua", "ui")
    check(#W.find("move", function(f) return f.requested == "true" end) == 1, "x4_move requests MOVE_GREAT_WORK")
    W.tick(0.6)
    local B
    for _, c in ipairs(W.cities) do if c.id == W.props.TSODTL_X4_B then B = c end end
    check(B.props.TSOD_TALRONDE_MITHRIL_PROBE_LEDGER_RELIC == 1 and W.capital.props.TSOD_TALRONDE_MITHRIL_PROBE_LEDGER_RELIC == 0, "move: relic count A 0, B 1 through GreatWorkMoved")

    -- readers
    local ui = W.run(PROBES .. "x4_read_ui.lua", "ui")
    local sum = W.find("ui_summary")[1]
    check(sum and sum.own == "2" and sum.ownMatch == "2", "x4_read_ui: both own cities match their properties")
    check(sum and sum.foreignReadable == "1" and sum.foreign == "1", "x4_read_ui: foreign capital slots readable")
    check(sum and sum.localIsTalronde == "false", "x4_read_ui: localIsTalronde=false (T7 condition)")
    W.run(PROBES .. "x4_read_gp.lua", "gp")
    check(#W.find("gp_read") == 3 and W.find("gp_calls")[1].n ~= "0", "x4_read_gp prints every city and the call count")

    -- the guard of the transfer
    W.run(PROBES .. "x4_transfer.lua", "gp")
    check(W.find("transfer")[1].err == "guard_not_set", "x4_transfer does nothing without the guard property")
    W.run(PROBES .. "x4_artifact.lua", "gp")
    check(#W.find("artifact") == 1, "x4_artifact runs (siteOk " .. tostring(W.find("artifact")[1] and W.find("artifact")[1].siteOk) .. ")")
    W.run(PROBES .. "x4_save.lua", "ui")
    check(#W.find("save") == 1, "x4_save prints its row")
    -- a command with no change sends nothing for kind 1 and everything for kind 2
    W.sent = 0
    W.props.TSODTL_MP_CMD_KIND = 1
    W.run(PROBES .. "x4_cmd.lua", "gp")
    W.tick(1.5)
    check(W.sent == 0, "kind 1 with no change sends nothing (" .. tostring(W.sent) .. ")")
    W.props.TSODTL_MP_CMD_KIND = 2
    W.run(PROBES .. "x4_cmd.lua", "gp")
    W.tick(1.5)
    check(W.sent == 3, "kind 2 sends every city (" .. tostring(W.sent) .. ")")
    -- the Gameplay handler rejects bad input
    W.lines = {}
    for _, f in ipairs(W.gpEvents.TSOD_TALRONDE_MITHRIL_PROBE_SYNC.fns) do f(0, { CityOwner = 0, CityID = 999999, GW = 1, Relic = 0, Artifact = 0 }) f(0, { CityOwner = 0, CityID = W.capital.id, GW = -1, Relic = 0, Artifact = 0 }) end
    check(#W.find("gp_sync", function(f) return f.ok == "false" end) == 2, "Gameplay handler rejects an unknown city and a negative count")
end

-- X5 -------------------------------------------------------------------------------------------------------------------------------
print("== X5")
do
    local W = newWorld()
    W.load(HARNESS .. "ui/TsoDTL_MithrilProbe_Launch.lua", "ui")()
    W.lines = {}
    W.tick(0.1)
    local place = W.find("place", function(f) return f.mode == "launchbar" end)[1]
    check(place and place.parent == "ButtonStack" and place.found == "true", "X5: button moved into ButtonStack")
    check(place and tonumber(place.backing) == tonumber(place.stackAfter) + 116 and tonumber(place.tile) == tonumber(place.stackAfter) - 20, "X5: the three backing widths follow the stack width")
    check(W.stack.kids[#W.stack.kids].id == "LedgerBolt" and W.stack.kids[#W.stack.kids - 1].id == "LedgerButton", "X5: button and pip are at the end of the stack")
    W.run(PROBES .. "x5_read.lua", "ui")
    check(#W.find("child") == 7 and W.find("bar")[1] ~= nil, "x5_read prints the bar and 7 named children")
    W.props.TSODTL_X5_CMD_KIND = 2
    W.run(PROBES .. "x5_cmd.lua", "gp")
    W.lines = {}
    W.tick(1.5)
    check(W.find("click", function(f) return f.open == "true" end)[1] ~= nil and W.controls.Window.hidden == false, "X5: command 2 opens the panel")
    W.props.TSODTL_X5_CMD_KIND = 5
    W.run(PROBES .. "x5_cmd.lua", "gp")
    W.lines = {}
    W.tick(1.5)
    check(#W.find("layout") >= 7, "X5: command 5 prints the stack layout")
    -- the official RealizeBacking raises LaunchBar_Resize; the probe reports the state
    W.lines = {}
    W.luaEvents.LaunchBar_Resize(W.stack:GetSizeX())
    local rz = W.find("resize")[1]
    check(rz and rz.parent == "ButtonStack" and tonumber(rz.backing) >= tonumber(rz.stack) + 116, "X5: LaunchBar_Resize row keeps the button in the stack with the backing wide enough")
    -- fallback mode
    local W2 = newWorld()
    W2.props.TSODTL_X5_MODE = 1
    W2.load(HARNESS .. "ui/TsoDTL_MithrilProbe_Launch.lua", "ui")()
    W2.lines = {}
    W2.tick(0.1)
    check(W2.find("place", function(f) return f.mode == "hud" end)[1] ~= nil and W2.controls.HudButton.hidden == false, "X5 fallback: independent HUD button placed")
end

-- X6 -------------------------------------------------------------------------------------------------------------------------------
print("== X6")
do
    local W = newWorld()
    W.run(PROBES .. "x6_setup.lua", "gp")
    check(#W.find("setup", function(f) return f.ok == "true" end) == 3, "x6_setup: A, B and C exist")
    local function read(label)
        W.props.TSODTL_X6_LABEL = label
        W.run(PROBES .. "x6_read.lua", "gp")
        local rows = {}
        for _, r in ipairs(W.find("read")) do rows[r.city] = r end
        W.run(PROBES .. "x6_read_ui.lua", "ui")
        for _, r in ipairs(W.find("read")) do rows["ui" .. r.city] = r end
        return rows
    end
    read("base")
    W.props.TSODTL_X6_STAGE = "r0"; W.run(PROBES .. "x6_build.lua", "gp")
    local r0 = read("r0")
    check(r0.A.dAmenities == "2" and r0.B.dAmenities == "0" and r0.C.dAmenities == "0", "X6 control (range 0): only A rises")
    W.props.TSODTL_X6_STAGE = "r6"; W.run(PROBES .. "x6_build.lua", "gp")
    local r6 = read("r6")
    check(tonumber(r6.B.dAmenities) > 0 and r6.C.dAmenities == "0", "X6 range 6: B rises, C (outside the range) stays")
    check(r6.uiB.dAmenities == r6.B.dAmenities and r6.uiB.needed ~= nil, "X6: the UI read agrees with the Gameplay read and adds needed")
    W.props.TSODTL_X6_STAGE = "ec"; W.run(PROBES .. "x6_build.lua", "gp")
    check(#W.find("build") == 1, "x6_build stage ec runs")
    W.props.TSODTL_X6_LABEL = "cover"
    W.run(PROBES .. "x6_cover.lua", "gp")
    check(#W.find("cover") == 3, "x6_cover marks B and C and attaches the modifier")
    check(W.find("cover", function(f) return f.city == "B" end)[1].marked == "1" and W.find("cover", function(f) return f.city == "C" end)[1].marked == "0", "x6_cover: inside = 1, outside = 0")
end

-- X7 -------------------------------------------------------------------------------------------------------------------------------
print("== X7")
do
    local W = newWorld()
    W.run(PROBES .. "x7_grant.lua", "gp")
    check(#W.find("grant", function(f) return f.ok == "true" and f.stock == "2" end) == 14, "x7_grant: 7 resources x 2 players, stock 2")
    W.run(PROBES .. "x7_deal_items.lua", "ui")
    local sum = W.find("summary")[1]
    check(sum and sum.valid == "true", "x7: the controls are listed in both directions (valid)")
    local listed = {}
    for _, r in ipairs(W.find("item", function(f) return f.listed == "true" end)) do listed[r.res .. r.dir] = true end
    check(listed["RESOURCE_WINEout"] and listed["RESOURCE_IRONin"], "x7: WINE and IRON listed (stub follows silver #58: luxury and strategic only)")
    check(not listed["RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_SHAREout"] and not listed["RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_ARTout"]
        and not listed["RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_BONUSout"], "x7: share, artifact and bonus classes are not listed in the stub")
    check(sum and sum.harnessListed == "4", "x7: the stub lists the luxury and strategic copies in both directions (harnessListed 4)")
end

-- the turn pass probe only has to load and run once
do
    local W = newWorld()
    W.run(PROBES .. "x6_endturn.lua", "ui")
    check(#W.find("endturn") == 1, "x6_endturn prints its row")
end

print(string.format("%d checks, %d failed", checks, fails))
os.exit(fails == 0 and 0 or 1)
