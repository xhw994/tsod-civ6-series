-- P5 (and P6, LOOSE_DDS=1) (#79): whether each icon name resolves, and to which texture, then the screenshots. State: InGame.
-- Judge: every name resolves at one size or more (sheet not nil); on screen none is blank: unit flag, unit panel, hero list, summon project, Great
-- Works page, four buttons. Database.log has no foreign-key error of IconAliases. P6: the sheets name the .dds files and they show.
local names = { 'ICON_UNIT_TSOD_TALRONDE_HERO_MELITA', 'ICON_UNIT_TSOD_TALRONDE_HERO_MELITA_PORTRAIT', 'ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON',
    'ICON_UNIT_TSOD_TALRONDE_MELITA_DRAGON_PORTRAIT', 'ICON_HEROCLASS_TSOD_TALRONDE_MELITA_PORTRAIT', 'ICON_PROJECT_CREATE_HERO_TSOD_TALRONDE_MELITA',
    'ICON_RESOURCE_TSOD_TALRONDE_MELITA_PATRON', 'ICON_GREATWORK_HERO_SYMBOL_TSOD_TALRONDE_MELITA', 'ICON_GREATWORK_HERO_EPIC_TSOD_TALRONDE_MELITA',
    'ICON_TSOD_TALRONDE_MELITA_COMMISSION', 'ICON_TSOD_TALRONDE_MELITA_HEART_OVERLOAD', 'ICON_TSOD_TALRONDE_MELITA_TRANSFORM' }
for _, name in ipairs(names) do
    local hits = {}
    for _, size in ipairs({ 22, 30, 32, 38, 45, 50, 64, 70, 80, 95, 105, 200, 256 }) do
        local x, y, sheet = IconManager:FindIconAtlas(name, size)
        if sheet ~= nil then hits[#hits + 1] = size .. ':' .. sheet end
    end
    print('TSODTL_PROBE heroes p5 ' .. name .. ' ' .. (#hits > 0 and table.concat(hits, ' ') or 'MISSING'))
end
