-- Stand-ins for the Gameplay Lua engine objects the mod scripts touch.
-- They follow the engine facts the scripts rely on: an unset property returns no value, Members() yields (index, object),
-- Events/GameEvents handlers are delivered only when a test fires them. They do not prove that the engine fires an event
-- or that a modifier applies: only Lua.log from a real game shows that.

local Stub = {}

-- GameInfo table: indexable by key and by Index, and callable as an iterator over the rows.
function Stub.info_table(rows, key)
    local t = {}
    for i, row in ipairs(rows) do
        row.Index = i - 1
        row.Hash = 1000 + i
        if key then t[row[key]] = row end
        t[row.Index] = row
    end
    return setmetatable(t, { __call = function()
        local i = 0
        return function() i = i + 1; return rows[i] end
    end })
end

-- What GetProperty returns for a stored value: the engine hands a text that reads as a number back as that number, and '' as 0 (docs/test-log.md, round 13).
-- props keeps what the script wrote.
function Stub.stored(value)
    if type(value) ~= 'string' then return value end
    if value == '' then return 0 end
    return tonumber(value) or value
end

local function with_properties(obj)
    obj.props = {}
    function obj:GetProperty(k) local v = Stub.stored(self.props[k]); if v == nil then return end; return v end
    function obj:SetProperty(k, v) self.props[k] = v end
    return obj
end

local function members(list)
    return { Members = function() return ipairs(list) end, GetCount = function() return #list end }
end

local function default_gameinfo()
    local civ, leaders = 'CIVILIZATION_TSOD_TALRONDE', { 'ANDAR', 'HERAGOR', 'ENYA' }
    local leader_rows, leader_traits, civ_leaders = {}, {}, {}
    for _, name in ipairs(leaders) do
        local leader = 'LEADER_TSOD_TALRONDE_' .. name
        table.insert(leader_rows, { LeaderType = leader })
        table.insert(leader_traits, { LeaderType = leader, TraitType = 'TRAIT_LEADER_TSOD_TALRONDE_' .. name })
        table.insert(civ_leaders, { CivilizationType = civ, LeaderType = leader, CapitalName = 'LOC_CITY_NAME_TSOD_TALRONDE_001' })
    end
    return {
        Civilizations = Stub.info_table({ { CivilizationType = civ } }, 'CivilizationType'),
        Leaders = Stub.info_table(leader_rows, 'LeaderType'),
        CivilizationLeaders = Stub.info_table(civ_leaders),
        CivilizationTraits = Stub.info_table({ { CivilizationType = civ, TraitType = 'TRAIT_CIVILIZATION_TSOD_TALRONDE' } }),
        LeaderTraits = Stub.info_table(leader_traits),
    }
end

-- Installs fresh globals and returns the world. opts.gameinfo adds or replaces GameInfo tables; opts.turn sets the turn.
function Stub.reset(opts)
    opts = opts or {}
    local W = { handlers = {}, players = {}, config = {}, turn = opts.turn or 1, randCursor = 0, randCalls = 0 }

    local function event_table(prefix)
        return setmetatable({}, { __index = function(t, name)
            local key = prefix .. '.' .. name
            local e = {
                Add = function(f) W.handlers[key] = W.handlers[key] or {}; table.insert(W.handlers[key], f) end,
                Remove = function(f)
                    for i, h in ipairs(W.handlers[key] or {}) do if h == f then table.remove(W.handlers[key], i); return end end
                end,
            }
            rawset(t, name, e)
            return e
        end })
    end
    Events, GameEvents = event_table('Events'), event_table('GameEvents')

    -- Calls every handler subscribed to e.g. 'GameEvents.PlayerTurnStarted'; returns how many ran. As in the engine, a turn
    -- start is followed by PlayerTurnStartComplete for the same player.
    function W.fire(name, ...)
        local list = W.handlers[name] or {}
        for _, f in ipairs(list) do f(...) end
        if name == 'GameEvents.PlayerTurnStarted' then
            for _, f in ipairs(W.handlers['GameEvents.PlayerTurnStartComplete'] or {}) do f(...) end
        end
        return #list
    end

    local gameinfo = default_gameinfo()
    for name, tbl in pairs(opts.gameinfo or {}) do gameinfo[name] = tbl end
    GameInfo = gameinfo

    PlayerConfigurations = W.config
    ExposedMembers = {}
    include = Stub.include
    Players = setmetatable({}, { __index = function(_, id) return W.players[id] end })
    PlayerManager = { GetAliveMajors = function() local l = {}; for i = 0, 63 do local p = W.players[i]; if p and p.alive and p.major then table.insert(l, p) end end; return l end }

    local plots = {}
    local width, height = 12, 12
    for y = 0, height - 1 do
        for x = 0, width - 1 do
            local p = with_properties({ x = x, y = y, index = y * width + x, owner = -1 })
            function p:GetX() return self.x end
            function p:GetY() return self.y end
            function p:GetIndex() return self.index end
            function p:GetOwner() return self.owner end
            plots[p.index] = p
        end
    end
    Map = {
        GetPlot = function(x, y) if x < 0 or y < 0 or x >= width or y >= height then return nil end; return plots[y * width + x] end,
        GetPlotByIndex = function(i) return plots[i] end,
        GetGridSize = function() return width, height end,
    }

    Game = with_properties({
        GetCurrentGameTurn = function() return W.turn end,
        GetLocalPlayer = function() return W.localPlayer or -1 end,
        -- Deterministic stand-in for the synced random draw.
        GetRandNum = function(n) W.randCalls = W.randCalls + 1; local v = W.randCursor % n; W.randCursor = W.randCursor + 7; return v end,
    })

    -- Adds a player; civ and leader are type names. opts: human, major (default true), alive (default true).
    function W.player(id, civ, leader, popts)
        popts = popts or {}
        local p = with_properties({ id = id, civ = civ, leader = leader, cities = {}, human = popts.human == true,
                                    major = popts.major ~= false, alive = popts.alive ~= false })
        function p:GetID() return self.id end
        function p:IsAlive() return self.alive end
        function p:IsMajor() return self.major end
        function p:IsHuman() return self.human end
        function p:GetCities() local c = members(self.cities); c.GetCapitalCity = function() return self.capital end; return c end
        W.players[id] = p
        W.config[id] = { GetCivilizationTypeName = function() return civ end, GetLeaderTypeName = function() return leader end }
        return p
    end

    -- Adds a city to a player and registers it as the capital when it is the first.
    function W.city(player, id, x, y)
        local c = with_properties({ id = id, owner = player, x = x, y = y })
        function c:GetID() return self.id end
        function c:GetOwner() return self.owner.id end
        function c:GetX() return self.x end
        function c:GetY() return self.y end
        table.insert(player.cities, c)
        player.capital = player.capital or c
        return c
    end

    return W
end

-- The engine's include: runs the mod's own file of that base name from src/Lib again for every script that asks; an official file name is ignored.
function Stub.include(name)
    local file = io.open(MOD_ROOT .. '/src/Lib/' .. name .. '.lua', 'r')
    if file then
        file:close()
        assert(loadfile(MOD_ROOT .. '/src/Lib/' .. name .. '.lua'))()
    end
end

-- The Log function of one mod script, the list its print calls fill, and the source that holds the print call: the script itself when it has its own
-- `local function Log(text)`, else the library, whose TsoDTL.Kit(<name>) hands the script its Log (TsoDTL.UI.ActionRow calls Kit with its name).
function Stub.load_log(relpath)
    local function read(path)
        local file = assert(io.open(MOD_ROOT .. '/' .. path, 'r'))
        local text = file:read('*a')
        file:close()
        return text
    end
    local holder = read(relpath)
    local code = holder:match('local function Log%(text%)\n.-\nend')
    if code then
        code = code .. '\nreturn Log'
    else
        local name = holder:match("%.Kit%('([^']+)'%)") or holder:match("%.ActionRow%(%{%s*name = '([^']+)'")
        assert(name, relpath .. ': neither a Log helper nor a Kit call nor an ActionRow')
        holder = read('src/Lib/TsoDTL_Lib.lua')
        code = holder .. "\nreturn (TsoDTL.Kit('" .. name .. "'))"
    end
    local printed = {}
    local env = { print = function(...) table.insert(printed, table.concat({ ... }, ' ')) end, tostring = tostring }
    return setfenv(assert(loadstring(code, '=' .. relpath)), env)(), printed, holder
end

-- The rows one SQL file writes, as lists of { column = value } by table. The fixture is built by tools/build_sql_rows.py; a SQL file edited since then is an error.
local fixture
function Stub.rows(relpath)
    fixture = fixture or dofile(MOD_ROOT .. '/tests/fixtures/sql_rows.lua')
    local entry = assert(fixture[relpath], relpath .. ' is not in tests/fixtures/sql_rows.lua: run tools/build_sql_rows.py')
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'rb'))
    local text = file:read('*a'):gsub('\r', '')
    file:close()
    local a, b = 1, 0
    for i = 1, #text do a = (a + text:byte(i)) % 65521; b = (b + a) % 65521 end
    assert(entry.adler32 == b * 65536 + a, relpath .. ' changed after tests/fixtures/sql_rows.lua was built: run tools/build_sql_rows.py')
    return setmetatable({}, { __index = function(_, name) return entry.rows[name] or {} end })
end

-- The first row of a list whose columns hold the wanted values, or nil.
function Stub.find_row(list, want)
    for _, row in ipairs(list) do
        local same = true
        for column, value in pairs(want) do same = same and row[column] == value end
        if same then return row end
    end
end

-- Runs a mod script (path relative to the mod root) against the installed globals.
function Stub.load_script(relpath)
    local chunk, err = loadfile(MOD_ROOT .. '/' .. relpath)
    if not chunk then error(err, 0) end
    return chunk()
end

return Stub
