-- Tests for the pair greetings: the registry table and its rows in Core and Compat, the texts, and src/UI/TsoDTL_Greeting.lua against stub controls and events.
-- They prove the logic and the data only; whether the engine sends the first-meet statements and shows the label needs Lua.log and a screenshot from a game.

local Stub = require('stub_engine')

local real_print = print

local TABLE = 'TSOD_TALRONDE_GreetingPairs'
local LABEL = '/InGame/DiplomacyActionView/LeaderResponseText'
local ANDAR, HERAGOR, ENYA = 'LEADER_TSOD_TALRONDE_ANDAR', 'LEADER_TSOD_TALRONDE_HERAGOR', 'LEADER_TSOD_TALRONDE_ENYA'
local GAWAIN, ROSETTA, BELSETIA = 'LEADER_TSOD_GAWAIN_CECIL', 'LEADER_TSOD_ROSETTA_AUGUSTUS', 'LEADER_TSOD_BELSETIA_MORNINGSTAR'

-- The six pairs with a basis in the novel (docs/dialogue-draft.md 4.1), by Compat file.
local EXPECTED = {
    { file = 'Andar_Cecil',    speaker = ANDAR,   other = GAWAIN,    tag = 'LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN',    text = 'Andar' },
    { file = 'Andar_Typhon',   speaker = ANDAR,   other = ROSETTA,   tag = 'LOC_TSOD_TALRONDE_GREETING_ANDAR_ROSETTA',   text = 'Andar' },
    { file = 'Andar_Silver',   speaker = ANDAR,   other = BELSETIA,  tag = 'LOC_TSOD_TALRONDE_GREETING_ANDAR_BELSETIA',  text = 'Andar' },
    { file = 'Heragor_Cecil',  speaker = HERAGOR, other = GAWAIN,    tag = 'LOC_TSOD_TALRONDE_GREETING_HERAGOR_GAWAIN',  text = 'Heragor' },
    { file = 'Enya_Cecil',     speaker = ENYA,    other = GAWAIN,    tag = 'LOC_TSOD_TALRONDE_GREETING_ENYA_GAWAIN',     text = 'Enya' },
    { file = 'Enya_Typhon',    speaker = ENYA,    other = ROSETTA,   tag = 'LOC_TSOD_TALRONDE_GREETING_ENYA_ROSETTA',    text = 'Enya' },
}
local OTHER_BY_SUFFIX = { Cecil = GAWAIN, Typhon = ROSETTA, Silver = BELSETIA }
local OPENERS = { 'FIRST_MEET_NEAR_RECIPIENT', 'FIRST_MEET_VISIT_RECIPIENT', 'FIRST_MEET_NEAR_INITIATOR', 'FIRST_MEET_NO_MANS' }

local function read(rel)
    local fh = assert(io.open(MOD_ROOT .. '/' .. rel, 'rb'))
    local text = fh:read('*a')
    fh:close()
    return text
end

local function compat_path(file) return 'src/Compat/TsoDTL_Compat_' .. file .. '.sql' end

-- Every (speaker, other, tag) row an INSERT into the registry writes.
local function registered_rows(sql)
    local rows = {}
    for statement in sql:gmatch('INSERT OR REPLACE INTO ' .. TABLE .. '[^;]*;') do
        for speaker, other, tag in statement:gmatch("%('([%w_]+)',%s*'([%w_]+)',%s*'([%w_]+)'%)") do
            table.insert(rows, { speaker = speaker, other = other, tag = tag })
        end
    end
    return rows
end

test('data: Core creates the registry once, the name carries TALRONDE, and no Compat file creates it', function()
    local core = read('src/Core/TsoDTL_Greeting.sql')
    check(core:find('CREATE TABLE IF NOT EXISTS ' .. TABLE .. ' (', 1, true) ~= nil, 'Core creates the table, idempotently')
    check(TABLE:find('TALRONDE', 1, true) ~= nil, 'the table name carries TALRONDE')
    for _, column in ipairs({ 'SpeakerLeader TEXT NOT NULL', 'OtherLeader   TEXT NOT NULL', 'TextTag       TEXT NOT NULL', 'PRIMARY KEY (SpeakerLeader, OtherLeader)' }) do
        check(core:find(column, 1, true) ~= nil, 'Core declares ' .. column)
    end
    check(select(2, core:gsub('CREATE TABLE', '')) == 1, 'one table only')
    check(core:find('INSERT', 1, true) == nil, 'Core adds no rows: they belong to the mods that are in use')
    for _, e in ipairs(EXPECTED) do
        local sql = read(compat_path(e.file))
        check(sql:find('CREATE TABLE', 1, true) == nil, e.file .. ' does not create a table')
        check(sql:find('TsoDTL_GreetingPairs', 1, true) == nil, e.file .. ' has no trace of the old table name')
    end
end)

test('data: each Compat file registers its own leader only, toward the other mod of its suffix, and the six pairs are complete', function()
    local seen, total = {}, 0
    for _, e in ipairs(EXPECTED) do
        local rows = registered_rows(read(compat_path(e.file)))
        check_eq(#rows, 1, e.file .. ' registers one row')
        local row = rows[1] or {}
        check_eq(row.speaker, e.speaker, e.file .. ' speaker')
        check_eq(row.other, e.other, e.file .. ' other leader')
        check_eq(row.tag, e.tag, e.file .. ' tag')
        check_eq(OTHER_BY_SUFFIX[e.file:match('_(%a+)$')], row.other, e.file .. ' other leader matches the mod the file is loaded for')
        check(e.speaker:find('TALRONDE', 1, true) ~= nil, e.file .. ' speaker is a Talronde leader')
        check(e.file:sub(1, #e.text) == e.text and e.speaker:sub(-#e.text):lower() == e.text:lower(), e.file .. ' is the speaker\'s own file')
        check(seen[(row.speaker or '') .. '|' .. (row.other or '')] == nil, e.file .. ' pair is not registered twice')
        seen[(row.speaker or '') .. '|' .. (row.other or '')] = true
        total = total + 1
    end
    check_eq(total, 6, 'six pairs')
    -- The gaps the design leaves empty (dialogue-draft 4.2) have no row.
    check(seen[HERAGOR .. '|' .. ROSETTA] == nil, 'no Heragor to Rosetta row')
    check(seen[HERAGOR .. '|' .. BELSETIA] == nil, 'no Heragor to Belsetia row')
    check(seen[ENYA .. '|' .. BELSETIA] == nil, 'no Enya to Belsetia row')
end)

test('data: every greeting tag has zh_Hans_CN and en_US text in its leader\'s Compat text file and is not written twice', function()
    for _, e in ipairs(EXPECTED) do
        local text = read('src/Texts/TsoDTL_Text_Compat_' .. e.text .. '.sql')
        for _, language in ipairs({ 'zh_Hans_CN', 'en_US' }) do
            local count = select(2, text:gsub("'" .. language .. "',%s*'" .. e.tag .. "'", ''))
            check_eq(count, 1, e.tag .. ' is written once in ' .. language)
        end
    end
end)

test('files: the UI pair is an empty Context with a Lua of the same name, compiled, and no official script is replaced', function()
    local xml = read('src/UI/TsoDTL_Greeting.xml')
    check(xml:find('<Context/>', 1, true) ~= nil, 'xml is an empty Context')
    local lua = read('src/UI/TsoDTL_Greeting.lua')
    check(loadfile(MOD_ROOT .. '/src/UI/TsoDTL_Greeting.lua') ~= nil, 'lua compiles')
    check(lua:find('ReplaceUIScript', 1, true) == nil and lua:find('LuaReplace', 1, true) == nil, 'nothing is replaced')
    check(lua:find(TABLE, 1, true) ~= nil, 'the script reads the registry by its Talronde name')
    check(lua:find('TsoDTL_GreetingPairs', 1, true) == nil, 'the script has no trace of the old table name')
end)

-- opts.rows: registry rows (default: the six pairs read from the Compat files); opts.noTable: the table does not exist;
-- opts.noLabel: the base view's label is missing; opts.texts: tags that have text (default: all pair tags).
local function world(opts)
    opts = opts or {}
    local W = Stub.reset()
    W.log, W.label = {}, { texts = {} }
    function W.label:SetText(text) table.insert(self.texts, text) end
    print = function(...) table.insert(W.log, table.concat({ ... }, ' ')) end

    -- Players: 0 Gawain (local), 1 Andar, 2 Heragor, 3 Enya, 4 Rosetta, 5 Belsetia, 6 Trajan (another leader), 7 second Gawain.
    local leaders = { [0] = GAWAIN, ANDAR, HERAGOR, ENYA, ROSETTA, BELSETIA, 'LEADER_TRAJAN', GAWAIN }
    for id = 0, 7 do W.player(id, id >= 1 and id <= 3 and 'CIVILIZATION_TSOD_TALRONDE' or 'CIVILIZATION_ROME', leaders[id], { human = id == 0 }) end
    W.localPlayer = 0

    local rows = opts.rows
    if rows == nil then
        rows = {}
        for _, e in ipairs(EXPECTED) do table.insert(rows, { SpeakerLeader = e.speaker, OtherLeader = e.other, TextTag = e.tag }) end
    end
    if not opts.noTable then GameInfo[TABLE] = Stub.info_table(rows) end

    local texts = opts.texts
    if texts == nil then
        texts = {}
        for _, e in ipairs(EXPECTED) do texts[e.tag] = true end
    end
    DiplomacyManager = { GetKeyName = function(key) return key end }
    Locale = { Lookup = function(tag) return texts[tag] and ('<' .. tag .. '>') or tag end }
    ContextPtr = { LookUpControl = function(_, path) return (path == LABEL and not opts.noLabel) and W.label or nil end }
    Stub.load_script('src/UI/TsoDTL_Greeting.lua')
    return W
end

-- Fires one DiplomacyStatement as the engine does: (from, to, variants) with the speaker in FromPlayer.
local function say(W, from, to, speaker, statement, subtype)
    W.fire('Events.DiplomacyStatement', from, to, { FromPlayer = speaker, StatementType = statement, StatementSubType = subtype or 'NONE' })
    return W.label.texts[#W.label.texts]
end

local function restore() print = real_print end

test('ui: the script subscribes once and reports how many pairs it found', function()
    local W = world()
    check_eq(#(W.handlers['Events.DiplomacyStatement'] or {}), 1, 'one DiplomacyStatement handler')
    check(W.log[#W.log]:find('6 pair(s) registered', 1, true) ~= nil, 'the ready line counts the six pairs: ' .. tostring(W.log[#W.log]))
    restore()
end)

test('ui: a Talronde leader\'s opening first-meet statement writes the pair line, for every opener and every pair', function()
    for _, opener in ipairs(OPENERS) do
        local W = world()
        for index, e in ipairs(EXPECTED) do
            local other = ({ [GAWAIN] = 0, [ROSETTA] = 4, [BELSETIA] = 5 })[e.other]
            local speaker = ({ [ANDAR] = 1, [HERAGOR] = 2, [ENYA] = 3 })[e.speaker]
            W.localPlayer = other
            local shown = say(W, speaker, other, speaker, opener)
            check_eq(shown, '<' .. e.tag .. '>', opener .. ': ' .. e.speaker .. ' to ' .. e.other)
            check_eq(#W.label.texts, index, opener .. ': one write per pair so far')
        end
        restore()
    end
end)

test('ui: it works whichever side the session is opened from (to or from the local player)', function()
    local W = world()
    check_eq(say(W, 0, 1, 1, 'FIRST_MEET_NEAR_RECIPIENT'), '<LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN>', 'local player opened the session')
    W = world()
    check_eq(say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT'), '<LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN>', 'the Talronde leader opened the session')
    restore()
end)

test('ui: a pair is greeted once; each pair and each local player have their own greeting', function()
    local W = world()
    check_eq(say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT'), '<LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN>', 'first time')
    check_eq(#W.label.texts, 1, 'one write')
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    say(W, 0, 1, 1, 'FIRST_MEET_NO_MANS')
    check_eq(#W.label.texts, 1, 'the same pair is not greeted again')
    check_eq(say(W, 2, 0, 2, 'FIRST_MEET_NEAR_RECIPIENT'), '<LOC_TSOD_TALRONDE_GREETING_HERAGOR_GAWAIN>', 'another speaker has its own greeting')
    check_eq(#W.label.texts, 2, 'two writes')
    W.localPlayer = 7
    check_eq(say(W, 1, 7, 1, 'FIRST_MEET_NEAR_RECIPIENT'), '<LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN>', 'a second Gawain player is greeted too')
    check_eq(#W.label.texts, 3, 'three writes')
    restore()
end)

test('ui: follow-up and ordinary statements keep the leader\'s usual line', function()
    local W = world()
    for _, statement in ipairs({ 'GREETING', 'FIRST_MEET_NO_MANS_INFO_EXCHANGE', 'DECLARE_SURPRISE_WAR', 'DECLARE_FRIEND', 'MAKE_DEAL', 'FIRST_MEET' }) do
        say(W, 1, 0, 1, statement)
    end
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_INITIATOR', 'POSITIVE')
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT', 'AI_ACCEPT')
    check_eq(#W.label.texts, 0, 'nothing written')
    check_eq(say(W, 1, 0, 1, 'FIRST_MEET_NEAR_INITIATOR'), '<LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN>', 'the opening statement afterwards still greets: the ignored statements did not use it up')
    restore()
end)

test('ui: only the other leader\'s player sees a greeting, and only from the Talronde speaker', function()
    local W = world()
    W.localPlayer = 6
    say(W, 1, 6, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'a leader with no pair keeps the usual line')
    W.localPlayer = 1
    say(W, 0, 1, 0, 'FIRST_MEET_NEAR_RECIPIENT')
    say(W, 0, 1, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'the Talronde player is never greeted by the other leader nor by itself')
    W.localPlayer = 0
    say(W, 1, 6, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    say(W, 6, 1, 6, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'conversations that do not involve the local player are ignored')
    say(W, 4, 0, 4, 'FIRST_MEET_NEAR_RECIPIENT')
    say(W, 0, 4, 0, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'a speaker that is not a Talronde leader writes nothing')
    W.localPlayer = -1
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'an observer sees nothing')
    restore()
end)

test('ui: no row means no greeting and no error (other mod absent, empty table, missing table, partial rows)', function()
    local cases = {
        { name = 'empty table', opts = { rows = {} }, count = 0 },
        { name = 'missing table', opts = { noTable = true }, count = 0 },
        { name = 'only an unrelated pair', opts = { rows = { { SpeakerLeader = ENYA, OtherLeader = BELSETIA, TextTag = 'LOC_TSOD_TALRONDE_GREETING_ENYA_ROSETTA' } } }, count = 1 },
    }
    for _, c in ipairs(cases) do
        local W = world(c.opts)
        local ok, err = pcall(say, W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT')
        check(ok, c.name .. ' raises nothing: ' .. tostring(err))
        check_eq(#W.label.texts, 0, c.name .. ': nothing written')
        check(W.log[1] ~= nil and W.log[1]:find(c.count .. ' pair(s) registered', 1, true) ~= nil, c.name .. ' reports ' .. c.count .. ' pair(s)')
    end
    local W = world({ rows = { { SpeakerLeader = ANDAR, OtherLeader = ROSETTA, TextTag = 'LOC_TSOD_TALRONDE_GREETING_ANDAR_ROSETTA' } } })
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'Typhon-only registry: Gawain gets nothing from Andar')
    W.localPlayer = 4
    check_eq(say(W, 1, 4, 1, 'FIRST_MEET_NEAR_RECIPIENT'), '<LOC_TSOD_TALRONDE_GREETING_ANDAR_ROSETTA>', 'Typhon-only registry: Rosetta is greeted')
    restore()
end)

test('ui: a missing label or missing text writes nothing and does not use up the greeting', function()
    local W = world({ noLabel = true })
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'no label, no write')
    ContextPtr = { LookUpControl = function(_, path) return path == LABEL and W.label or nil end }
    check_eq(say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT'), '<LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN>', 'the label appears: the greeting is still due')
    W = world({ texts = {} })
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.label.texts, 0, 'a tag without text keeps the usual line instead of showing the raw tag')
    restore()
end)

test('ui: a log line is written for a shown greeting only', function()
    local W = world()
    local before = #W.log
    say(W, 1, 0, 1, 'GREETING')
    check_eq(#W.log, before, 'an ignored statement logs nothing')
    say(W, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT')
    check_eq(#W.log, before + 1, 'a written greeting logs one line')
    check(W.log[#W.log]:find('LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN', 1, true) ~= nil, 'the line names the tag')
    check(W.log[#W.log]:find('%%') == nil, 'no percent sign in a printed line')
    restore()
end)
