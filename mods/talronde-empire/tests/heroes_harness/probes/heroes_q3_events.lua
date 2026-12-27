-- Q3 probe C (#79): a line per Gameplay event of the local player, with the body, hero and BX/BY at that moment. State: GameCore_Tuner.
-- gp <this> [install|mark "'text'"|off]. Listeners stay until the game is left; their lines go to Lua.log. The mod's handlers run first.
local cmd, arg = CMD or 'install', ARG
CMD, ARG = nil, nil
local function say(text) print('TSODTL_PROBE heroes q3ev ' .. text) end

if cmd == 'off' then
    if TSODTL_Q3EV ~= nil then TSODTL_Q3EV.on = false end
    return say('off')
end
if cmd == 'mark' then return say('mark after n=' .. (TSODTL_Q3EV and TSODTL_Q3EV.n or 0) .. ' ' .. tostring(arg)) end
if TSODTL_Q3EV ~= nil then
    TSODTL_Q3EV.on = true
    return say('already installed, on')
end
local S = { n = 0, on = true, pid = Game.GetLocalPlayer() }
TSODTL_Q3EV = S

-- The record is cleared when the body falls, so the last ids are kept.
local function tile(player, key)
    local id = player:GetProperty('TSOD_TALRONDE_MELITA_' .. key)
    if id == nil then id = S[key] else S[key] = id end
    if id == nil then return 'none' end
    local unit = player:GetUnits():FindID(id)
    return id .. '@' .. (unit ~= nil and (unit:GetX() .. ',' .. unit:GetY()) or 'gone')
end

local function emit(name, ...)
    if not S.on then return end
    S.n = S.n + 1
    local args = {}
    for i = 1, select('#', ...) do args[i] = tostring((select(i, ...))) end
    local player = Players[S.pid]
    say('n=' .. S.n .. ' turn=' .. Game.GetCurrentGameTurn() .. ' ' .. name .. '(' .. table.concat(args, ',') .. ') body=' .. tile(player, 'BODY')
        .. ' hero=' .. tile(player, 'HERO') .. ' bx=' .. tostring((player:GetProperty('TSOD_TALRONDE_MELITA_BX'))) .. ','
        .. tostring((player:GetProperty('TSOD_TALRONDE_MELITA_BY'))))
end

-- Table, event, and the argument positions that hold a player id: a line only when one of them is the local player.
local EVENTS = {
    { 'Events', 'UnitMoved', 1 }, { 'Events', 'UnitTeleported', 1 }, { 'Events', 'UnitMoveComplete', 1 },
    { 'Events', 'UnitMovementPointsChanged', 1 }, { 'Events', 'UnitDamageChanged', 1 }, { 'Events', 'UnitAddedToMap', 1 },
    { 'Events', 'UnitRemovedFromMap', 1 }, { 'Events', 'UnitKilledInCombat', 1, 3 }, { 'GameEvents', 'OnCombatOccurred', 1, 3 },
    { 'GameEvents', 'CityConquered', 1, 2 }, { 'GameEvents', 'PlayerTurnStarted', 1 }, { 'Events', 'PlayerTurnDeactivated', 1 },
}
for _, spec in ipairs(EVENTS) do
    local scope, name, first, second = spec[1], spec[2], spec[3], spec[4]
    local ok, err = pcall(function()
        local owner = scope == 'Events' and Events or GameEvents
        owner[name].Add(function(...)
            local args = { ... }
            if args[first] ~= S.pid and (second == nil or args[second] ~= S.pid) then return end
            local good, why = pcall(emit, name, ...)
            if not good then say(name .. ' listener error ' .. tostring(why)) end
        end)
    end)
    say((ok and 'hooked ' or 'unavailable ') .. scope .. '.' .. name .. (ok and '' or ' ' .. tostring(err)))
end
say('installed for player ' .. S.pid)
