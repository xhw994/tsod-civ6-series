-- Historical agendas and AI preferences of Andar, Enya and Heragor. The Types and Traits rows of the agenda traits are in each leader's
-- own file, which loads before this one. Names, sources and values of the agendas: docs/dialogue-draft.md section 3.4.

-- 1. The agendas. ExclusiveAgendas: an AI that rolled one of the official agendas a leader's own agenda resembles would count the same behavior twice.
CREATE TEMPORARY TABLE TsoDTL_AgendaLeaders (Id TEXT);
INSERT INTO TsoDTL_AgendaLeaders VALUES ('TSOD_TALRONDE_ANDAR'), ('TSOD_TALRONDE_ENYA'), ('TSOD_TALRONDE_HERAGOR');

INSERT INTO Agendas (AgendaType, Name, Description)
SELECT 'AGENDA_' || Id, 'LOC_AGENDA_' || Id || '_NAME', 'LOC_AGENDA_' || Id || '_DESCRIPTION' FROM TsoDTL_AgendaLeaders ORDER BY rowid;
INSERT INTO AgendaTraits (AgendaType, TraitType) SELECT 'AGENDA_' || Id, 'TRAIT_AGENDA_' || Id FROM TsoDTL_AgendaLeaders ORDER BY rowid;
INSERT INTO HistoricalAgendas (LeaderType, AgendaType) SELECT 'LEADER_' || Id, 'AGENDA_' || Id FROM TsoDTL_AgendaLeaders ORDER BY rowid;
INSERT INTO ExclusiveAgendas (AgendaOne, AgendaTwo) VALUES
    ('AGENDA_TSOD_TALRONDE_ANDAR',   'AGENDA_BILLIONAIRE'),
    ('AGENDA_TSOD_TALRONDE_ANDAR',   'AGENDA_BACKSTAB_AVERSE'),
    ('AGENDA_TSOD_TALRONDE_ENYA',    'AGENDA_DARWINIST'),
    ('AGENDA_TSOD_TALRONDE_HERAGOR', 'AGENDA_TECHNOPHILE'),
    ('AGENDA_TSOD_TALRONDE_HERAGOR', 'AGENDA_FLAT_EARTHER');

-- 2. What each leader likes and dislikes, with the attitude it gives. TRADE has no InitialValue: it counts trade routes, see its arguments below.
CREATE TEMPORARY TABLE TsoDTL_AgendaModifiers (Id TEXT, ModifierId TEXT, SubjectSet TEXT, InitialValue INTEGER);
INSERT INTO TsoDTL_AgendaModifiers VALUES
    -- Andar, "Repayment Day" (volume 1, chapter 29, line 1541): the official Billionaire modifier without its penalty for civilizations that do not
    -- trade, and the official Backstab Averse modifier.
    ('TSOD_TALRONDE_ANDAR',   'TSOD_TALRONDE_ANDAR_AGENDA_TRADE',          'PLAYER_IS_MAJOR_CIV_KNOWN_30_TURNS', NULL),
    ('TSOD_TALRONDE_ANDAR',   'TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR',   'PLAYER_DECLARES_SURPRISE_WAR', -10),
    -- Enya, "Choices and Trial and Error": after Gandhi's AGENDA_PEACEKEEPER.
    ('TSOD_TALRONDE_ENYA',    'TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER',   'PLAYER_NOT_WARMONGER_SUBJECT', 5),
    ('TSOD_TALRONDE_ENYA',    'TSOD_TALRONDE_ENYA_AGENDA_WARMONGER',       'PLAYER_IS_WARMONGER_SUBJECT', -8),
    -- Heragor, "Reaching for the Stars": after Seondeok's Cheomseongdae.
    ('TSOD_TALRONDE_HERAGOR', 'TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE', 'PLAYER_HAS_HIGH_SCIENCE', 8),
    ('TSOD_TALRONDE_HERAGOR', 'TSOD_TALRONDE_HERAGOR_AGENDA_LOW_SCIENCE',  'PLAYER_HAS_LOW_SCIENCE', -8);

INSERT INTO Modifiers (ModifierId, ModifierType, OwnerRequirementSetId, SubjectRequirementSetId)
SELECT ModifierId, CASE WHEN InitialValue IS NULL THEN 'MODIFIER_PLAYER_DIPLOMACY_TRADE_RELATIONS' ELSE 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER' END,
       CASE WHEN InitialValue IS NULL THEN 'ON_TURN_STARTED' END, SubjectSet
FROM TsoDTL_AgendaModifiers;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT ModifierId, 'InitialValue', InitialValue FROM TsoDTL_AgendaModifiers WHERE InitialValue IS NOT NULL
UNION ALL SELECT ModifierId, 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_' || ModifierId FROM TsoDTL_AgendaModifiers
UNION ALL SELECT ModifierId, 'StatementKey', 'LOC_DIPLO_' || CASE WHEN InitialValue < 0 THEN 'WARNING' ELSE 'KUDO' END || '_LEADER_ANY_REASON_AGENDA_' || Id
          FROM TsoDTL_AgendaModifiers;
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'BonusPerRoute',    '1'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'TradeBonus',       '3'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'NoTradePenalty',   '0'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'OnlyInboundTrade', '1'),
    -- one point back every 10 turns
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'ReductionTurns', '10'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'ReductionValue', '-1');
INSERT INTO ModifierStrings (ModifierId, Context, Text) SELECT ModifierId, 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL' FROM TsoDTL_AgendaModifiers;
INSERT INTO TraitModifiers (TraitType, ModifierId) SELECT 'TRAIT_AGENDA_' || Id, ModifierId FROM TsoDTL_AgendaModifiers;

-- 3. AI preferences, one row per favored item; the lists follow from the items. A PseudoYields list hangs on the agenda trait, the others on the leader
-- trait (AiLists.LeaderType holds the trait: no official row fills in LEADER_*).
-- Values: for Strategies a lower one is a stronger preference (official AlexanderPreferWar -2, FavorScienceVictory -1), for Units it is the build
-- priority. Items of the mod are named by string only; a unique district or building is listed next to the one it replaces, so the match works
-- whichever of the two the AI scores.
CREATE TEMPORARY TABLE TsoDTL_AgendaItems (ListType TEXT, System TEXT, Item TEXT, Value INTEGER);
INSERT INTO TsoDTL_AgendaItems VALUES
    -- Andar leans on gold, trade and the Council's diplomacy.
    ('TSOD_TALRONDE_ANDAR_VICTORIES',             'Strategies',   'VICTORY_STRATEGY_DIPLOMATIC_VICTORY',  -2),
    ('TSOD_TALRONDE_ANDAR_VICTORIES',             'Strategies',   'VICTORY_STRATEGY_CULTURAL_VICTORY',    -1),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS',             'Districts',    'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT',  0),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS',             'Districts',    'DISTRICT_COMMERCIAL_HUB',               0),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS',             'Districts',    'DISTRICT_GOVERNMENT',                   0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',             'Buildings',    'BUILDING_TSOD_TALRONDE_EXTREME_ARENA',  0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',             'Buildings',    'BUILDING_MARKET',                       0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',             'Buildings',    'BUILDING_BANK',                         0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',             'Buildings',    'BUILDING_STOCK_EXCHANGE',               0),
    ('TSOD_TALRONDE_ANDAR_UNITS',                 'Units',        'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY',      1),
    ('TSOD_TALRONDE_ANDAR_UNITS',                 'Units',        'UNIT_TRADER',                           1),
    ('TSOD_TALRONDE_ANDAR_AGENDA_PSEUDOYIELDS',   'PseudoYields', 'PSEUDOYIELD_UNIT_TRADE',               50),
    -- Culture and tourism are Enya's win condition (CultureVictoryPseudoYields tourism 75, Laurier 20); Amenities feed the overflow.
    ('TSOD_TALRONDE_ENYA_VICTORIES',              'Strategies',   'VICTORY_STRATEGY_CULTURAL_VICTORY',    -2),
    ('TSOD_TALRONDE_ENYA_DISTRICTS',              'Districts',    'DISTRICT_ENTERTAINMENT_COMPLEX',        0),
    ('TSOD_TALRONDE_ENYA_DISTRICTS',              'Districts',    'DISTRICT_WATER_ENTERTAINMENT_COMPLEX',  0),
    ('TSOD_TALRONDE_ENYA_DISTRICTS',              'Districts',    'DISTRICT_THEATER',                      0),
    ('TSOD_TALRONDE_ENYA_DISTRICTS',              'Districts',    'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT',  0),
    ('TSOD_TALRONDE_ENYA_BUILDINGS',              'Buildings',    'BUILDING_TSOD_TALRONDE_EXTREME_ARENA',  0),
    ('TSOD_TALRONDE_ENYA_BUILDINGS',              'Buildings',    'BUILDING_ARENA',                        0),
    ('TSOD_TALRONDE_ENYA_BUILDINGS',              'Buildings',    'BUILDING_ZOO',                          0),
    ('TSOD_TALRONDE_ENYA_BUILDINGS',              'Buildings',    'BUILDING_STADIUM',                      0),
    ('TSOD_TALRONDE_ENYA_UNITS',                  'Units',        'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY',      1),
    ('TSOD_TALRONDE_ENYA_AGENDA_PSEUDOYIELDS',    'PseudoYields', 'PSEUDOYIELD_TOURISM',                  20),
    ('TSOD_TALRONDE_ENYA_AGENDA_PSEUDOYIELDS',    'PseudoYields', 'PSEUDOYIELD_HAPPINESS',                20),
    -- The Earth Satellite is favored so that an AI Heragor queues it as soon as it can, as the official science-victory project list does.
    ('TSOD_TALRONDE_HERAGOR_VICTORIES',           'Strategies',   'VICTORY_STRATEGY_SCIENCE_VICTORY',     -1),
    ('TSOD_TALRONDE_HERAGOR_DISTRICTS',           'Districts',    'DISTRICT_CAMPUS',                       0),
    ('TSOD_TALRONDE_HERAGOR_DISTRICTS',           'Districts',    'DISTRICT_SPACEPORT',                    0),
    ('TSOD_TALRONDE_HERAGOR_BUILDINGS',           'Buildings',    'BUILDING_LIBRARY',                      0),
    ('TSOD_TALRONDE_HERAGOR_BUILDINGS',           'Buildings',    'BUILDING_UNIVERSITY',                   0),
    ('TSOD_TALRONDE_HERAGOR_BUILDINGS',           'Buildings',    'BUILDING_RESEARCH_LAB',                 0),
    ('TSOD_TALRONDE_HERAGOR_PROJECTS',            'Projects',     'PROJECT_LAUNCH_EARTH_SATELLITE',        0),
    ('TSOD_TALRONDE_HERAGOR_AGENDA_PSEUDOYIELDS', 'PseudoYields', 'PSEUDOYIELD_TECHNOLOGY',               25),
    ('TSOD_TALRONDE_HERAGOR_AGENDA_PSEUDOYIELDS', 'PseudoYields', 'PSEUDOYIELD_SPACE_RACE',               50);

INSERT INTO AiListTypes (ListType) SELECT ListType FROM TsoDTL_AgendaItems GROUP BY ListType ORDER BY MIN(rowid);
INSERT INTO AiLists (ListType, LeaderType, AgendaType, System)
SELECT i.ListType, CASE WHEN i.System <> 'PseudoYields' THEN 'TRAIT_LEADER_' || l.Id END,
       CASE WHEN i.System = 'PseudoYields' THEN 'TRAIT_AGENDA_' || l.Id END, i.System
FROM TsoDTL_AgendaItems AS i JOIN TsoDTL_AgendaLeaders AS l ON i.ListType GLOB l.Id || '_*'
GROUP BY i.ListType, i.System, l.Id ORDER BY MIN(i.rowid);
INSERT INTO AiFavoredItems (ListType, Item, Favored, Value) SELECT ListType, Item, 1, Value FROM TsoDTL_AgendaItems ORDER BY rowid;

DROP TABLE TsoDTL_AgendaLeaders;
DROP TABLE TsoDTL_AgendaModifiers;
DROP TABLE TsoDTL_AgendaItems;
