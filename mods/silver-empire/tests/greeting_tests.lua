-- luajit tests/greeting_tests.lua (from the repo root)
local failures, count = 0, 0
local function check(cond, msg) count = count + 1 if not cond then failures = failures + 1 print('FAIL ' .. msg) end end

local leaders = { [0] = 'LEADER_TSOD_GAWAIN_CECIL', [1] = 'LEADER_TSOD_BELSETIA_MORNINGSTAR', [2] = 'LEADER_TRAJAN' }
local local_player, shown, handler = 0, nil, nil
Game = { GetLocalPlayer = function() return local_player end }
PlayerConfigurations = {}
for i, name in pairs(leaders) do PlayerConfigurations[i] = { GetLeaderTypeName = function() return name end } end
DiplomacyManager = { GetKeyName = function(k) return k end }
Locale = { Lookup = function(tag) return tag end }
ContextPtr = { LookUpControl = function() return { SetText = function(_, text) shown = text end } end }
Events = { DiplomacyStatement = { Add = function(f) handler = f end } }
print_ = print
dofile('src/UI/TsoDSE_Greeting.lua')

local function run(iLocal, iFrom, iTo, iSpeaker, sType, sSub)
    local_player, shown = iLocal, nil
    handler(iFrom, iTo, { FromPlayer = iSpeaker, StatementType = sType, StatementSubType = sSub or 'NONE' })
    return shown
end

check(run(0, 1, 0, 1, 'FIRST_MEET_NEAR_RECIPIENT') == 'LOC_TSOD_SILVER_GREETING_GAWAIN', 'first meet')
check(run(0, 0, 1, 1, 'GREETING') == 'LOC_TSOD_SILVER_GREETING_GAWAIN', 'greeting when Gawain opens talks')
check(run(0, 1, 0, 1, 'DECLARE_SURPRISE_WAR') == 'LOC_TSOD_SILVER_SURPRISE_WAR_GAWAIN', 'Belsetia declares a surprise war')
check(run(0, 0, 1, 0, 'DECLARE_SURPRISE_WAR') == 'LOC_TSOD_SILVER_SURPRISE_WAR_GAWAIN', 'Gawain declares a surprise war')
check(run(0, 2, 0, 2, 'DECLARE_SURPRISE_WAR') == nil, 'a surprise war with another leader keeps its line')
for _, t in ipairs({ 'DECLARE_FORMAL_WAR', 'DECLARE_HOLY_WAR', 'DECLARE_GOLDEN_WAR', 'DECLARE_WAR_OF_RETRIBUTION' }) do
    check(run(0, 0, 1, 1, t) == 'LOC_TSOD_SILVER_WAR_GAWAIN', t .. ' uses the war line')
end
check(run(0, 1, 0, 1, 'DECLARE_FRIEND') == nil, 'a friendship declaration keeps its line')
check(run(0, 1, 0, 1, 'GREETING', 'AI_ACCEPT') == nil, 'sub-statements keep their line')
check(run(0, 2, 0, 2, 'GREETING') == nil, 'other leaders keep their line')
check(run(2, 1, 2, 1, 'GREETING') == nil, 'only a Gawain player sees it')
check(run(0, 1, 2, 1, 'GREETING') == nil, 'conversations not involving the local player are ignored')

print_(string.format('greeting: %d checks, %d failures', count, failures))
os.exit(failures == 0 and 0 or 1)
