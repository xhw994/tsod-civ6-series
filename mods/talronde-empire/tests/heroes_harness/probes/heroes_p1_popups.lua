-- P1 (#79): the hero popups with and without the HeroesPopup replacement (configs A-D). Lists the local player's hero notifications and activates
-- Melita's one of the kind in CMD, which is what a click on it does. State: InGame. CMD: list (default), discovered, expired.
-- The death popup opens by itself when the human-form hero takes lethal damage (heroes_p3_gp.lua lethal). Judge: screenshot the popup, then
-- grep -n "HeroesPopup" Lua.log. Expect A, B: nil index errors at lines 169 (discovered), 230 (expired), 287 (killed); C, D: none, portrait shown.
local cmd = CMD or 'list'
CMD = nil
local me = Game.GetLocalPlayer()
local melita = GameInfo.HeroClasses['HEROCLASS_TSOD_TALRONDE_MELITA']
local kinds = { [NotificationTypes.HERO_DISCOVERED] = 'discovered', [NotificationTypes.HERO_EXPIRED] = 'expired' }
local found = 0
for _, id in ipairs(NotificationManager.GetList(me) or {}) do
    local n = NotificationManager.Find(me, id)
    local kind = n ~= nil and kinds[n:GetType()] or nil
    if kind ~= nil then
        local class = n:GetValue(kind == 'discovered' and 'HERO_CLASS' or 'PARAM_TARGET0')
        local mine = melita ~= nil and class == melita.Index
        print('TSODTL_PROBE heroes p1 notification=' .. id .. ' kind=' .. kind .. ' class=' .. tostring(class) .. ' melita=' .. tostring(mine))
        if mine and cmd == kind then
            n:Activate(true)
            found = found + 1
        end
    end
end
print('TSODTL_PROBE heroes p1 cmd=' .. cmd .. ' activated=' .. found)
