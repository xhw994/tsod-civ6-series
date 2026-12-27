-- P1 (#79): the hero popups, configs A-D. State: HeroesPopup. CMD: list (default), discovered, expired; ARG: HeroClassType (default Melita).
-- A script grant sends no discovery notification and Activate(true) opens nothing, so the popup's own handler gets a stand-in notification.
-- The death popup opens by itself (heroes_p3_gp.lua lethal). Judge: screenshot, then grep -n HeroesPopup Lua.log (RUN.txt).
local cmd, arg = CMD or 'list', ARG
CMD, ARG = nil, nil
local function say(text) print('TSODTL_PROBE heroes p1 ' .. text) end
local me = Game.GetLocalPlayer()
if cmd == 'list' then
    for _, id in ipairs(NotificationManager.GetList(me) or {}) do
        local n = NotificationManager.Find(me, id)
        if n ~= nil then say('notification=' .. id .. ' type=' .. tostring(n:GetTypeName()) .. ' class=' .. tostring((n:GetValue('HERO_CLASS')))) end
    end
    return
end
local class = GameInfo.HeroClasses[arg or 'HEROCLASS_TSOD_TALRONDE_MELITA'].Index
local values = { HERO_CLASS = class, PARAM_X0 = 10, PARAM_Y0 = 10, PARAM_TARGET0 = cmd == 'expired' and class or nil }
local stand = { GetPlayerID = function() return me end, GetValue = function(_, key) return values[key] or 0 end }
say('cmd=' .. cmd .. ' class=' .. class)
UIManager:DequeuePopup(ContextPtr)
if cmd == 'expired' then NotificationHeroLifespanExpired(stand) else NotificationPlayerDiscoveredHero(stand) end
say('handler returned')
