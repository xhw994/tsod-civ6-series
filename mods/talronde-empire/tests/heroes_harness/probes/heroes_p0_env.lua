-- P0 (#79): with the mode off nothing of Melita loads; with it on her rows exist and only Talronde and Cecil majors hold the patron resource.
-- State: GameCore_Tuner. Run: tuner_client.py run GameCore_Tuner <this file>. start_game.sh runs it at the start of every game.
-- Judge, mode off: hero, dragon, class, project, resource all false. Mode on: all true, patron=1 for Talronde and Cecil, 0 for the rest, claimed=nil.
local function emit(...)
    local parts = { 'TSODTL_PROBE heroes p0' }
    for i = 1, select('#', ...), 2 do parts[#parts + 1] = tostring((select(i, ...))) .. '=' .. tostring((select(i + 1, ...))) end
    print(table.concat(parts, ' '))
end
local function row(t, k) return GameInfo[t] ~= nil and GameInfo[t][k] ~= nil end
emit('ruleset', GameConfiguration.GetValue('RULESET'), 'heroesMode', GameConfiguration.GetValue('GAMEMODE_HEROES'))
emit('hero', row('Units', 'UNIT_TSOD_TALRONDE_HERO_MELITA'), 'dragon', row('Units', 'UNIT_TSOD_TALRONDE_MELITA_DRAGON'),
    'class', row('HeroClasses', 'HEROCLASS_TSOD_TALRONDE_MELITA'), 'project', row('Projects', 'PROJECT_CREATE_HERO_TSOD_TALRONDE_MELITA'),
    'resource', row('Resources', 'RESOURCE_TSOD_TALRONDE_MELITA_PATRON'))
local patron = row('Resources', 'RESOURCE_TSOD_TALRONDE_MELITA_PATRON') and GameInfo.Resources['RESOURCE_TSOD_TALRONDE_MELITA_PATRON'].Index
for _, p in ipairs(PlayerManager.GetAliveMajors()) do
    local amount = patron and p:GetResources():GetResourceAmount(patron) or 'na'
    emit('player', p:GetID(), 'civ', PlayerConfigurations[p:GetID()]:GetCivilizationTypeName(), 'patron', amount)
end
emit('claimed', Game:GetProperty('TSOD_TALRONDE_MELITA_CLAIMED'))
