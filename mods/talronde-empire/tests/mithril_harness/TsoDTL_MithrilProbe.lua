-- Mithril probe, Gameplay side (X4). Never shipped.
-- Handles the simplified ledger command the UI listener (ui/TsoDTL_MithrilProbe_Listen.lua) sends with PlayerOperations.EXECUTE_SCRIPT:
-- it validates the city and the three counts, then overwrites the per-city properties and the player's turn stamp (same value written again, never added).
-- Property keys follow ids.md 3.11 with the probe prefix: city LEDGER_GW / LEDGER_RELIC / LEDGER_ARTIFACT, player LEDGER_TURN.

local PREFIX = 'TSOD_TALRONDE_MITHRIL_PROBE_'
local EVENT_SYNC = PREFIX .. 'SYNC'
local KEY_GW = PREFIX .. 'LEDGER_GW'
local KEY_RELIC = PREFIX .. 'LEDGER_RELIC'
local KEY_ARTIFACT = PREFIX .. 'LEDGER_ARTIFACT'
local KEY_TURN = PREFIX .. 'LEDGER_TURN'
local KEY_CALLS = PREFIX .. 'SYNC_CALLS'

local function IsCount(v)
    return type(v) == 'number' and v >= 0 and v == math.floor(v)
end

local function Row(part, ...)
    local parts = {}
    local args = { ... }
    for i = 1, select('#', ...), 2 do
        parts[#parts + 1] = tostring(args[i]) .. '=' .. tostring(args[i + 1])
    end
    print('TSODTL_PROBE x4 part=' .. part .. ' ' .. table.concat(parts, ' '))
end

local function OnSync(playerID, params)
    local calls = (Game:GetProperty(KEY_CALLS) or 0) + 1
    Game:SetProperty(KEY_CALLS, calls)
    if type(params) ~= 'table' then
        Row('gp_sync', 'call', calls, 'player', playerID, 'ok', false, 'why', 'no_params')
        return
    end
    local owner, cityID = params.CityOwner, params.CityID
    local gw, relic, artifact = params.GW, params.Relic, params.Artifact
    local city = nil
    if type(owner) == 'number' and type(cityID) == 'number' and Players[owner] ~= nil then
        city = Players[owner]:GetCities():FindID(cityID)
    end
    local valid = city ~= nil and IsCount(gw) and IsCount(relic) and IsCount(artifact)
    if valid then
        city:SetProperty(KEY_GW, gw)
        city:SetProperty(KEY_RELIC, relic)
        city:SetProperty(KEY_ARTIFACT, artifact)
        Players[playerID]:SetProperty(KEY_TURN, Game.GetCurrentGameTurn())
    end
    Row('gp_sync', 'call', calls, 'player', playerID, 'owner', owner, 'city', cityID, 'gw', gw, 'relic', relic, 'artifact', artifact,
        'src', params.Src, 'seq', params.Seq, 'turn', Game.GetCurrentGameTurn(), 'ok', valid)
end

local ok, err = pcall(function() GameEvents[EVENT_SYNC].Add(OnSync) end)
print('TSODTL_PROBE x4 part=gp_loaded handler=' .. tostring(ok) .. ' err=' .. tostring(err))
