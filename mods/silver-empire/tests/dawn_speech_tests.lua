-- Stub tests for UI/TsoDSE_DawnSpeech.lua (the loading-screen era line and Belsetia's narration). Run from the mod root: luajit tests/dawn_speech_tests.lua
-- The stubs follow the calls LoadScreen.lua makes. They do not show that the bank loads, that the events sound, or when the context starts.

local failures, passes = 0, 0
local print_ = print
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local ERA_NAMES = { 'ANCIENT', 'CLASSICAL', 'MEDIEVAL', 'RENAISSANCE', 'INDUSTRIAL', 'MODERN', 'ATOMIC', 'INFORMATION', 'FUTURE' }
local BELSETIA, OTHER = 'LEADER_TSOD_BELSETIA_MORNINGSTAR', 'LEADER_TRAJAN'
local ERA_LINE, NARRATION = 'Play_DawnOfMan_Speech', 'Play_TSOD_SILVER_DAWN_SPEECH'

local W

-- opts: leaders {[slot]=leader}, local_id, startEra (0-based index), language, saved, meta (function or nil),
-- hotseat, taken {[slot]=true}, resync (true / false / 'missing'), challenge, worldBuilder, currentEra, noOptions
local function Run(opts)
    opts = opts or {}
    W = { sounds = {}, switches = {}, log = {}, handlers = {}, removed = 0, groups = {}, seq = {} }
    local leaders = opts.leaders or { [0] = BELSETIA }
    local eras = {}
    for i, name in ipairs(ERA_NAMES) do eras[i - 1] = { EraType = 'ERA_' .. name, Hash = 1000 + i } end
    if opts.customEra then eras[20] = { EraType = 'ERA_CUSTOM', Hash = 2000 } end
    GameInfo = { Eras = eras }
    local startEra = opts.startEra
    if startEra == nil and not opts.noStartEra then startEra = 0 end
    GameConfiguration = {
        GetStartEra = function() return startEra end,
        IsSavedGame = function() return opts.saved == true end,
        IsHotseat = function() return opts.hotseat == true end,
        IsWorldBuilderEditor = function() return opts.worldBuilder == true end,
    }
    MapConfiguration = { GetMaxMajorPlayers = function() return 4 end }
    SlotStatus = { SS_TAKEN = 'taken' }
    PlayerConfigurations = {}
    for slot = 0, 3 do
        local leader = leaders[slot] or OTHER
        PlayerConfigurations[slot] = {
            GetLeaderTypeName = function() return leader end,
            GetLeaderTypeID = function() return 100 + slot end,
            GetSlotStatus = function() return (opts.taken == nil or opts.taken[slot]) and 'taken' or 'closed' end,
        }
    end
    Network = { GetLocalPlayerID = function() return opts.local_id or 0 end }
    Options = (not opts.noOptions) and { GetAppOption = function(section, key)
        W.optionAsked = section .. '/' .. key
        return opts.language
    end } or nil
    Challenges = opts.challenge ~= nil and { IsChallengeActive = function() return opts.challenge end } or nil
    Game = opts.currentEra ~= nil and { GetEras = function() return { GetCurrentEra = function() return opts.currentEra end } end } or nil
    UI = {
        PlaySound = function(name) table.insert(W.sounds, name); table.insert(W.seq, name) end,
        LoadSoundBankGroup = function(n) table.insert(W.groups, 'load' .. n); table.insert(W.seq, 'load' .. n) end,
        UnloadSoundBankGroup = function(n) table.insert(W.groups, 'unload' .. n); table.insert(W.seq, 'unload' .. n) end,
        SetSoundSwitchValue = function(group, value) W.switches[group] = value end,
        GetCivilizationSoundSwitchValueByLeader = function(id) return 'civ:' .. tostring(id) end,
        GetEraSoundSwitchValue = function(hash) return 'era:' .. tostring(hash) end,
        GetSaveGameMetaData = opts.meta,
    }
    if opts.resync ~= 'missing' then UI.IsResyncLoadInProgress = function() return opts.resync == true end end
    local store = {}
    Events = setmetatable({}, { __index = function(_, name)
        local e = {
            Add = function(f) store[name] = store[name] or {}; table.insert(store[name], f); W.handlers[name] = (W.handlers[name] or 0) + 1 end,
            Remove = function(f)
                for i, g in ipairs(store[name] or {}) do if g == f then table.remove(store[name], i); W.removed = W.removed + 1; break end end
            end,
        }
        return e
    end })
    W.raise = function(name) for _, f in ipairs({ unpack(store[name] or {}) }) do f() end end
    W.count = function(name) return #(store[name] or {}) end
    _G.print = function(...) table.insert(W.log, table.concat({ ... }, ' ')) end
    local f = assert(loadfile('src/UI/TsoDSE_DawnSpeech.lua'))
    f()
    return W
end

local function Sounds() return table.concat(W.sounds, ',') end
local function Silent() return #W.sounds == 0 and #W.groups == 0 and next(W.switches) == nil and W.count('LoadScreenClose') == 0 end
local function Logged(text) for _, l in ipairs(W.log) do if l:find(text, 1, true) then return true end end return false end

-- 1. Another leader: nothing plays and nothing listens.
Run({ leaders = { [0] = OTHER }, language = 'English(US)' })
check(Silent(), 'a non-Belsetia player hears nothing from this script')
check(#W.log == 0, 'a non-Belsetia player logs nothing')

-- 2. New game, English(US), Ancient: era line, then the English Ancient variant.
Run({ language = 'English(US)', startEra = 0 })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_ANCIENT', 'English Ancient: era line then variant (' .. Sounds() .. ')')
check(W.switches.Leader_Screen_Civilization == 'civ:100', 'Leader_Screen_Civilization is set from the leader ID')
check(W.switches.Civilization == 'civ:100', 'Civilization is set from the leader ID')
check(W.switches.Era_DawnOfMan == 'era:1001', 'Era_DawnOfMan is set from the era hash')
check(W.optionAsked == 'Language/AudioLanguage', 'the audio language option is read')
check(Logged('narration started era=ANCIENT lang=English(US) event=' .. NARRATION .. '_ENGLISH_US_ANCIENT'), 'the start line names era, language and event')
check(W.count('LoadScreenClose') == 1, 'one LoadScreenClose listener')
check(W.seq[1] == 'load1', 'the Menu bank group loads before any sound (' .. table.concat(W.seq, ',') .. ')')
check(#W.groups == 1, 'the bank group is loaded once')

-- 3. Chinese audio languages and other eras.
Run({ language = 'Chinese(PRC)', startEra = 3 })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_CHINESE_PRC_RENAISSANCE', 'Chinese(PRC) Renaissance (' .. Sounds() .. ')')
check(W.switches.Era_DawnOfMan == 'era:1004', 'Era_DawnOfMan follows the era')
Run({ language = 'Chinese(Taiwan)', startEra = 8 })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_CHINESE_TAIWAN_FUTURE', 'Chinese(Taiwan) Future (' .. Sounds() .. ')')
for i, name in ipairs(ERA_NAMES) do
    Run({ language = 'English(US)', startEra = i - 1 })
    check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_' .. name, 'English ' .. name .. ' variant')
end

-- 4. Other audio languages, a missing option, or a failing option call: only the era line.
for _, language in ipairs({ 'Japanese', 'French(France)', 'Korean' }) do
    Run({ language = language, startEra = 2 })
    check(Sounds() == ERA_LINE, language .. ' hears the era line only (' .. Sounds() .. ')')
    check(Logged('narration started era=MEDIEVAL lang=' .. language .. ' event=nil'), language .. ' logs no event')
end
Run({ language = nil })
check(Sounds() == ERA_LINE, 'an unknown audio language plays the era line only')
Run({ noOptions = true, language = 'English(US)' })
check(Sounds() == ERA_LINE, 'no Options table: the era line only')

-- 5. Saved game: the host era from the save metadata wins over the start era.
Run({ language = 'English(US)', startEra = 0, saved = true, meta = function() return { { HostEra = 5 } } end })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_MODERN', 'a saved game plays its HostEra (' .. Sounds() .. ')')
check(W.switches.Era_DawnOfMan == 'era:1006', 'a saved game sets the era switch from HostEra')
Run({ language = 'English(US)', startEra = 0, saved = false, meta = function() return { { HostEra = 5 } } end })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_ANCIENT', 'a new game ignores the save metadata')

-- 6. Saved game without usable metadata falls back to the start era.
Run({ language = 'English(US)', startEra = 1, saved = true, meta = nil })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_CLASSICAL', 'GetSaveGameMetaData missing: start era (' .. Sounds() .. ')')
Run({ language = 'English(US)', startEra = 1, saved = true, meta = function() error('not ready') end })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_CLASSICAL', 'GetSaveGameMetaData raising: start era')
Run({ language = 'English(US)', startEra = 1, saved = true, meta = function() return {} end })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_CLASSICAL', 'empty metadata: start era')
Run({ language = 'English(US)', startEra = 1, saved = true, meta = function() return { { HostEra = 99 } } end })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_CLASSICAL', 'unknown HostEra: start era')
Run({ language = 'English(US)', startEra = 1, saved = true, meta = function() return { { HostEra = 2 }, { HostEra = 3 } } end })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_CLASSICAL', 'metadata with two entries is not trusted')

-- 7. No start era: the game's current era, and nothing when that is missing too.
Run({ language = 'English(US)', noStartEra = true, currentEra = 4 })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_INDUSTRIAL', 'no start era: the current era (' .. Sounds() .. ')')
Run({ language = 'English(US)', noStartEra = true })
check(Silent(), 'no era at all: nothing plays')
check(Logged('no era found'), 'no era at all: it says so')

-- 8. An era without a variant plays the base event after the era line.
Run({ language = 'English(US)', startEra = 20, customEra = true })
check(Sounds() == ERA_LINE .. ',' .. NARRATION, 'an unknown era plays the base narration (' .. Sounds() .. ')')

-- 9. Resync load: back out before touching anything. A missing resync function does not stop a normal load.
Run({ language = 'English(US)', resync = true })
check(Silent(), 'a resync load plays nothing')
check(W.optionAsked == nil, 'a resync load does not read options')
Run({ language = 'English(US)', resync = 'missing' })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_ANCIENT', 'without UI.IsResyncLoadInProgress the load goes on')

-- 10. World editor and challenge games.
Run({ language = 'English(US)', worldBuilder = true })
check(Silent(), 'the world editor plays nothing')
Run({ language = 'English(US)', challenge = true })
check(W.switches.Leader_Screen_Civilization == 'civ:-1' and W.switches.Civilization == 'civ:-1', 'a challenge game sets the civilization switches to -1')
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_ANCIENT', 'a challenge game still plays')
Run({ language = 'English(US)', challenge = false })
check(W.switches.Civilization == 'civ:100', 'no active challenge: the leader value')

-- 11. LoadScreenClose stops the narration and the era line once, then the listener is gone.
Run({ language = 'English(US)' })
W.sounds = {}
W.raise('LoadScreenClose')
check(Sounds() == 'Stop_TSOD_SILVER_DAWN_SPEECH,Stop_Speech_DawnOfMan', 'LoadScreenClose stops both (' .. Sounds() .. ')')
check(W.removed == 1 and W.count('LoadScreenClose') == 0, 'the LoadScreenClose listener removes itself')
check(W.seq[#W.seq] == 'unload1' and #W.groups == 2, 'the bank group unloads after the stop events')
W.sounds = {}
W.groups = {}
W.raise('LoadScreenClose')
check(#W.sounds == 0 and #W.groups == 0, 'a second LoadScreenClose stops nothing')
Run({ language = 'Japanese' })
W.sounds = {}
W.raise('LoadScreenClose')
check(Sounds() == 'Stop_TSOD_SILVER_DAWN_SPEECH,Stop_Speech_DawnOfMan', 'LoadScreenClose also stops the era line when only it played')

-- 12. Hotseat: the first taken slot is the local player (LoadScreen.lua).
local hot = { [0] = OTHER, [1] = OTHER, [2] = BELSETIA, [3] = BELSETIA }
Run({ language = 'English(US)', hotseat = true, local_id = 0, leaders = hot, taken = { [2] = true, [3] = true } })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_ANCIENT', 'hotseat: the first taken slot is Belsetia')
check(W.switches.Civilization == 'civ:102', 'hotseat: the switch uses that slot\'s leader (' .. tostring(W.switches.Civilization) .. ')')
Run({ language = 'English(US)', hotseat = true, local_id = 3, leaders = hot, taken = { [1] = true, [2] = true, [3] = true } })
check(Silent(), 'hotseat: the first taken slot is not Belsetia, so nothing plays')
Run({ language = 'English(US)', hotseat = false, local_id = 2, leaders = hot, taken = { [0] = true } })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_ANCIENT', 'not hotseat: the network local ID decides')
Run({ language = 'English(US)', hotseat = true, local_id = 2, leaders = hot, taken = {} })
check(Sounds() == ERA_LINE .. ',' .. NARRATION .. '_ENGLISH_US_ANCIENT', 'hotseat without a taken slot: the network local ID')

print_(string.format('dawn_speech: %d checks, %d failures', passes + failures, failures))
os.exit(failures == 0 and 0 or 1)
