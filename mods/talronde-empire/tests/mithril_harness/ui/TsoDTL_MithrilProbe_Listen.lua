-- X4 listener (UI, a mod Context added to InGame). Never shipped; status: probe, not yet run in game.
-- Subscribes to the ledger change categories of impl-plan 2.6 (great works created and moved, city added / removed / transferred / occupied,
-- artifact change, culture change, turn start, load) and prints one row per firing (the first MAX_ROWS per event, the rest only counted).
-- After a trigger it recounts the cities (great works, relics, artifacts by slot content) and, for each city whose triple changed, sends
-- PlayerOperations.EXECUTE_SCRIPT with OnStart = TSOD_TALRONDE_MITHRIL_PROBE_SYNC; Gameplay (TsoDTL_MithrilProbe.lua) writes the city properties.
-- Commands without the tuner: Game property TSODTL_MP_CMD (an increasing number) with TSODTL_MP_CMD_KIND:
--   1 recount all cities and send the changed ones (reason "cmd"),  2 recount all and send every city,  3 print the counts only.
--   The context polls once a second; LuaEvents.TSODTL_MithrilProbe_Cmd(kind) does the same at once when the caller can raise LuaEvents.
-- Output: TSODTL_PROBE x4 part=ui_listen|ui_event|ui_count|ui_send|ui_foreign|ui_summary ...
--   ui_listen   which events could be subscribed (ok=false names the missing event: a gap that the turn-start recount covers)
--   ui_event    name=.. n=.. args=..           an engine event fired (n counts all firings)
--   ui_count    owner city gw relic artifact slots buildings local=true|false   one city after a recount
--   ui_send     owner city gw relic artifact reason seq             one command sent
--   ui_foreign  owner city readable slots   foreign cities: can the UI read the slots of another player's city
--   ui_summary  reason cities sent foreignReadable foreignTotal localIsTalronde
-- Judge: see RUN.txt section X4.

local TAG = 'TSODTL_PROBE'
local PREFIX = 'TSOD_TALRONDE_MITHRIL_PROBE_'
local EVENT_SYNC = PREFIX .. 'SYNC'
local KEY_CALLS = PREFIX .. 'SYNC_CALLS'
local RELIC, ARTIFACT = 'GREATWORKOBJECT_RELIC', 'GREATWORKOBJECT_ARTIFACT'
local MAX_ROWS = 12
local EVENTS = {
    'GreatWorkCreated', 'GreatWorkMoved', 'CityAddedToMap', 'CityRemovedFromMap', 'CityTransfered', 'CityInitialized',
    'CityOccupationChanged', 'UnitArtifactChanged', 'CultureChanged', 'LocalPlayerTurnBegin', 'LoadGameViewStateDone',
}
-- events after which the listener recounts and sends (CultureChanged and the turn begin only count: they fire all the time)
local RECOUNT = {
    GreatWorkCreated = true, GreatWorkMoved = true, CityAddedToMap = true, CityRemovedFromMap = true, CityTransfered = true,
    CityInitialized = true, CityOccupationChanged = true, UnitArtifactChanged = true, LocalPlayerTurnBegin = true, LoadGameViewStateDone = true,
}

local m = { fired = {}, rows = {}, snap = {}, seq = 0, sent = 0, lastCmd = 0, acc = 0, pending = nil, delay = 0 }

local function fmt(v)
    if v == nil then return 'nil' end
    if type(v) == 'number' then
        if v == math.floor(v) then return string.format('%d', v) end
        return string.format('%.4f', v)
    end
    return (tostring(v):gsub('%s', '_'))
end
local function emit(id, ...)
    local a, parts = { ... }, {}
    for i = 1, select('#', ...), 2 do parts[#parts + 1] = a[i] .. '=' .. fmt(a[i + 1]) end
    print(TAG .. ' x4 part=' .. id .. ' ' .. table.concat(parts, ' '))
end
local function gameProp(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end

-- (great works, relics, artifacts, slots, buildings with slots) by slot content; nil when the city cannot be read
local function CountCity(city)
    local b = city:GetBuildings()
    if b == nil then return nil end
    local gw, relic, artifact, slots, withSlots = 0, 0, 0, 0, 0
    for info in GameInfo.Buildings() do
        local okH, has = pcall(b.HasBuilding, b, info.Index)
        if okH and has then
            local okN, n = pcall(b.GetNumGreatWorkSlots, b, info.Index)
            if okN and type(n) == 'number' and n > 0 then
                withSlots = withSlots + 1
                slots = slots + n
                for s = 0, n - 1 do
                    local okW, index = pcall(b.GetGreatWorkInSlot, b, info.Index, s)
                    if okW and type(index) == 'number' and index >= 0 then
                        local okT, gtype = pcall(b.GetGreatWorkTypeFromIndex, b, index)
                        local row = okT and GameInfo.GreatWorks[gtype] or nil
                        local object = row ~= nil and row.GreatWorkObjectType or nil
                        if object == RELIC then relic = relic + 1
                        elseif object == ARTIFACT then artifact = artifact + 1
                        else gw = gw + 1 end
                    end
                end
            end
        end
    end
    return gw, relic, artifact, slots, withSlots
end

local function IsTalronde(playerID)
    local ok, name = pcall(function() return PlayerConfigurations[playerID]:GetCivilizationTypeName() end)
    return ok and tostring(name):find('TALRONDE', 1, true) ~= nil
end

local function SendOne(owner, cityID, gw, relic, artifact, reason)
    m.seq = m.seq + 1
    local ok, err = pcall(UI.RequestPlayerOperation, Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT,
        { OnStart = EVENT_SYNC, CityOwner = owner, CityID = cityID, GW = gw, Relic = relic, Artifact = artifact, Seq = m.seq, Src = 0 })
    m.sent = m.sent + 1
    emit('ui_send', 'owner', owner, 'city', cityID, 'gw', gw, 'relic', relic, 'artifact', artifact, 'reason', reason, 'seq', m.seq,
        'call', ok, 'err', ok and 'none' or tostring(err):sub(1, 60))
end

-- mode "changed": send only cities whose triple differs from the last snapshot; "all": send every city; "print": no sending
local function Recount(reason, mode)
    local local_ = Game.GetLocalPlayer()
    local cities, sent, fTotal, fRead = 0, 0, 0, 0
    for playerID = 0, 62 do
        local okP, player = pcall(function() return Players[playerID] end)
        if okP and player ~= nil and player:IsAlive() and player:IsMajor() then
            for _, city in player:GetCities():Members() do
                cities = cities + 1
                local gw, relic, artifact, slots, withSlots = CountCity(city)
                local own = playerID == local_
                local id = city:GetID()
                if gw ~= nil then
                    emit('ui_count', 'owner', playerID, 'city', id, 'gw', gw, 'relic', relic, 'artifact', artifact, 'slots', slots,
                        'buildings', withSlots, 'local', own, 'reason', reason)
                    if not own then
                        fTotal = fTotal + 1
                        if slots > 0 then fRead = fRead + 1 end
                        emit('ui_foreign', 'owner', playerID, 'city', id, 'readable', slots > 0, 'slots', slots)
                    end
                    local key = playerID .. ':' .. id
                    local last = m.snap[key]
                    local changed = last == nil or last.gw ~= gw or last.relic ~= relic or last.artifact ~= artifact
                    m.snap[key] = { gw = gw, relic = relic, artifact = artifact }
                    if mode == 'all' or (mode == 'changed' and changed) then
                        SendOne(playerID, id, gw, relic, artifact, reason)
                        sent = sent + 1
                    end
                end
            end
        end
    end
    emit('ui_summary', 'reason', reason, 'cities', cities, 'sent', sent, 'foreignReadable', fRead, 'foreignTotal', fTotal,
        'localIsTalronde', IsTalronde(local_), 'calls', gameProp(KEY_CALLS))
end

-- an event only marks a recount for the next update (the engine may still be mid-change when the event fires)
local function Schedule(reason)
    m.pending = reason
    m.delay = 0.5
end

local function OnUpdate(dt)
    if m.pending ~= nil then
        m.delay = m.delay - dt
        if m.delay <= 0 then
            local reason = m.pending
            m.pending = nil
            Recount(reason, 'changed')
        end
    end
    m.acc = m.acc + dt
    if m.acc < 1 then return end
    m.acc = 0
    local cmd = gameProp('TSODTL_MP_CMD')
    if type(cmd) == 'number' and cmd > m.lastCmd then
        m.lastCmd = cmd
        local kind = gameProp('TSODTL_MP_CMD_KIND') or 1
        Recount('cmd' .. kind, kind == 2 and 'all' or (kind == 3 and 'print' or 'changed'))
    end
end

local function Handler(name)
    return function(...)
        local n = (m.fired[name] or 0) + 1
        m.fired[name] = n
        if n <= MAX_ROWS then
            local args, parts = { ... }, {}
            for i = 1, select('#', ...) do parts[#parts + 1] = fmt(args[i]) end
            emit('ui_event', 'name', name, 'n', n, 'args', table.concat(parts, ','))
        end
        if RECOUNT[name] then Schedule(name) end
    end
end

local function Initialize()
    for _, name in ipairs(EVENTS) do
        local ok, err = pcall(function() Events[name].Add(Handler(name)) end)
        emit('ui_listen', 'event', name, 'ok', ok, 'err', ok and 'none' or tostring(err):sub(1, 50))
    end
    pcall(function() LuaEvents.TSODTL_MithrilProbe_Cmd.Add(function(kind)
        Recount('luaevent' .. tostring(kind), kind == 2 and 'all' or (kind == 3 and 'print' or 'changed'))
    end) end)
    -- a mod Context starts hidden and a hidden Context gets no update ticks
    ContextPtr:SetHide(false)
    ContextPtr:SetUpdate(OnUpdate)
    emit('ui_listen', 'event', 'loaded', 'ok', true, 'localPlayer', Game.GetLocalPlayer(), 'localIsTalronde', IsTalronde(Game.GetLocalPlayer()))
end

Initialize()
