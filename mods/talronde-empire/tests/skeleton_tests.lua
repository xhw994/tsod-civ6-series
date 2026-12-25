-- Checks the stub engine itself and the Phase 0 skeleton: IDs, project file and Lua syntax.

local Stub = require('stub_engine')

local function read(rel)
    local fh = assert(io.open(MOD_ROOT .. '/' .. rel, 'rb'))
    local text = fh:read('*a')
    fh:close()
    return text
end

local PROJECT = 'src/TSODTalrondeEmpire.civ6proj'
local LEADERS = { 'ANDAR', 'HERAGOR', 'ENYA' }
local LEADER_FILES = { ANDAR = 'Andar', HERAGOR = 'Heragor', ENYA = 'Enya' }

local function content_files()
    local list = {}
    for path in read(PROJECT):gmatch('<Content Include="([^"]+)"') do table.insert(list, 'src/' .. path:gsub('\\', '/')) end
    return list
end

test('events: handlers are captured and delivered in subscription order', function()
    local W = Stub.reset()
    local seen = {}
    Events.PlayerTurnActivated.Add(function(id) table.insert(seen, 'E' .. id) end)
    GameEvents.PlayerTurnStarted.Add(function(id) table.insert(seen, 'G1:' .. id) end)
    GameEvents.PlayerTurnStarted.Add(function(id) table.insert(seen, 'G2:' .. id) end)
    check_eq(W.fire('GameEvents.PlayerTurnStarted', 3), 2, 'two GameEvents handlers ran')
    check_eq(W.fire('Events.PlayerTurnActivated', 3), 1, 'one Events handler ran')
    check_eq(W.fire('Events.Unsubscribed', 3), 0, 'an event nobody subscribed to runs nothing')
    check_eq(table.concat(seen, ','), 'G1:3,G2:3,E3', 'delivery order')
end)

test('events: Remove drops one handler', function()
    local W = Stub.reset()
    local calls = 0
    local function handler() calls = calls + 1 end
    GameEvents.CityBuilt.Add(handler)
    GameEvents.CityBuilt.Remove(handler)
    W.fire('GameEvents.CityBuilt')
    check_eq(calls, 0, 'removed handler is not called')
end)

test('properties: unset returns no value, each object keeps its own', function()
    local W = Stub.reset()
    local a = W.player(0, 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR')
    local b = W.player(1, 'CIVILIZATION_ROME', 'LEADER_TRAJAN')
    check_eq(select('#', a:GetProperty('TSOD_TALRONDE_X')), 0, 'unset property yields no value')
    a:SetProperty('TSOD_TALRONDE_X', 5)
    check_eq(a:GetProperty('TSOD_TALRONDE_X'), 5, 'set value is read back')
    check_eq(b:GetProperty('TSOD_TALRONDE_X'), nil, 'another player does not share it')
    Game.SetProperty(Game, 'TSOD_TALRONDE_TURN', 9)
    check_eq(Game.GetProperty(Game, 'TSOD_TALRONDE_TURN'), 9, 'game property round trip')
end)

test('properties: an empty text reads back as 0 and a numeric text as a number; GetText returns the text', function()
    local W = Stub.reset()
    include = Stub.include
    include('TsoDTL_Lib')
    local player = W.player(0, 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR')
    for _, text in ipairs({ '', '5', '196608', '5,6', '5:1:3:3:-1', 'PROJECT_X', ';' }) do
        player:SetProperty('K', text)
        check_eq(TsoDTL.GetText(player, 'K'), text, 'text [' .. text .. ']')
    end
    player:SetProperty('K', '')
    check_eq(player:GetProperty('K'), 0, 'empty text')
    player:SetProperty('K', '196608')
    check_eq(player:GetProperty('K'), 196608, 'digits')
    check_eq(TsoDTL.GetText(player, 'UNSET'), '', 'unset')
    check_eq(TsoDTL.GetText(nil, 'K'), '', 'no object')
end)

test('players and cities: Members yields index then object, first city is the capital', function()
    local W = Stub.reset()
    local p = W.player(0, 'CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ENYA', { human = true })
    local first, second = W.city(p, 10, 2, 3), W.city(p, 11, 5, 6)
    local ids = {}
    for index, city in p:GetCities():Members() do ids[index] = city:GetID() end
    check_eq(ids[1], 10, 'first member')
    check_eq(ids[2], 11, 'second member')
    check(p:GetCities():GetCapitalCity() == first, 'capital is the first city')
    check(second:GetOwner() == 0, 'city owner id')
    check_eq(PlayerConfigurations[0]:GetLeaderTypeName(), 'LEADER_TSOD_TALRONDE_ENYA', 'configuration leader')
    check(Players[0]:IsHuman() and Players[7] == nil, 'Players lookup')
end)

test('map and game: plots, synced random draw, turn', function()
    local W = Stub.reset({ turn = 12 })
    check_eq(Map.GetPlot(3, 4):GetIndex(), Map.GetPlotByIndex(Map.GetPlot(3, 4):GetIndex()):GetIndex(), 'index round trip')
    check_eq(Map.GetPlot(-1, 0), nil, 'off-map plot is nil')
    check_eq(Game.GetCurrentGameTurn(), 12, 'turn')
    local draws = { Game.GetRandNum(10), Game.GetRandNum(10) }
    check(draws[1] ~= draws[2] and W.randCalls == 2, 'draws advance and are counted')
end)

test('GameInfo: rows by key, by Index and by iteration', function()
    Stub.reset()
    check(GameInfo.Leaders['LEADER_TSOD_TALRONDE_HERAGOR'] ~= nil, 'by key')
    check_eq(GameInfo.Leaders[0].LeaderType, 'LEADER_TSOD_TALRONDE_ANDAR', 'by Index')
    local n = 0
    for _ in GameInfo.LeaderTraits() do n = n + 1 end
    check_eq(n, 3, 'iteration over the leader traits')
end)

test('GameInfo defaults match the Core SQL', function()
    Stub.reset()
    local civ_sql = read('src/Core/TsoDTL_Civilization.sql')
    check(civ_sql:find("'CIVILIZATION_TSOD_TALRONDE'", 1, true), 'civilization type in TsoDTL_Civilization.sql')
    check(civ_sql:find("'TRAIT_CIVILIZATION_TSOD_TALRONDE'", 1, true), 'civilization trait in TsoDTL_Civilization.sql')
    for _, key in ipairs(LEADERS) do
        local sql = read('src/Core/TsoDTL_Leader_' .. LEADER_FILES[key] .. '.sql')
        check(sql:find("'LEADER_TSOD_TALRONDE_" .. key .. "'", 1, true), 'leader ' .. key)
        check(sql:find("'TRAIT_LEADER_TSOD_TALRONDE_" .. key .. "'", 1, true), 'leader trait ' .. key)
        check(sql:find("'LOC_CITY_NAME_TSOD_TALRONDE_001'", 1, true), 'capital name of ' .. key)
        check(GameInfo.Leaders['LEADER_TSOD_TALRONDE_' .. key], 'stub leader ' .. key)
    end
end)

test('every identifier that names TSOD content carries TALRONDE', function()
    local checked = 0
    -- Compat files name other series mods' own leaders and traits.
    local function check_name(path, name)
        local foreign = path:find('/Compat/', 1, true)
            and (name:find('GAWAIN_CECIL', 1, true) or name:find('ROSETTA_AUGUSTUS', 1, true) or name:find('BELSETIA_MORNINGSTAR', 1, true))
        if name:find('TSOD', 1, true) and not foreign then
            checked = checked + 1
            check(name:find('TALRONDE', 1, true), path .. ': ' .. name)
        end
    end
    for _, path in ipairs(content_files()) do
        if path:match('%.sql$') then
            for literal in read(path):gmatch("'([%u%d_]+)'") do check_name(path, literal) end
        end
    end
    -- The names a file puts together are only in its rows. Stub.rows stops at a fixture older than the SQL file.
    for path, entry in pairs(dofile(MOD_ROOT .. '/tests/fixtures/sql_rows.lua')) do
        Stub.rows(path)
        for _, list in pairs(entry.rows) do
            for _, row in ipairs(list) do
                for _, value in pairs(row) do check_name(path, tostring(value)) end
            end
        end
    end
    check(checked > 0, 'some identifiers were checked')
end)

test('project file: GUIDs, LoadOrder range, no UI replacement', function()
    local proj = read(PROJECT)
    local mod_guid, project_guid = proj:match('<Guid>([%x%-]+)</Guid>'), proj:match('<ProjectGuid>([%x%-]+)</ProjectGuid>')
    check(mod_guid and #mod_guid == 36 and project_guid and #project_guid == 36, 'both GUIDs are present')
    check(mod_guid ~= project_guid, 'Mod GUID and ProjectGuid differ')
    for order in proj:gmatch('<LoadOrder>(%d+)</LoadOrder>') do
        local n = tonumber(order)
        check((n >= 18000 and n <= 18700) or n == 100000, 'LoadOrder ' .. order .. ' is inside 18000-18700 or the late 100000')
    end
    check(not proj:find('ReplaceUIScript', 1, true), 'no ReplaceUIScript action')
    check(not proj:find('<LuaReplace>', 1, true), 'no LuaReplace property')
end)

test('every Lua file in the project compiles', function()
    local count = 0
    for _, path in ipairs(content_files()) do
        if path:match('%.lua$') then
            count = count + 1
            local chunk, err = loadfile(MOD_ROOT .. '/' .. path)
            check(chunk, path .. ': ' .. tostring(err))
        end
    end
    check(count >= 0, 'counted ' .. count .. ' Lua files')
end)
