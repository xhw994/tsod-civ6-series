-- Talronde civilization ability "Life Suspension": growth stop, food per citizen, snow and tundra yields, ecstatic marker requirement.
-- Egg rules (stock, floor, overflow, claim) are in Scripts/TsoDTL_Eggs.lua. No backup egg resource: nothing here gates on one.

-- 1. The modifiers, attached to the civilization trait (player scope: also covers captured cities). Parameters: docs/balance-analysis.md section 6.
CREATE TEMPORARY TABLE TsoDTL_StasisModifiers (ModifierId TEXT, ModifierType TEXT, SubjectSet TEXT, YieldType TEXT, Amount INTEGER);
INSERT INTO TsoDTL_StasisModifiers VALUES
    -- GROWTH_STOP_PCT = 220: official positive growth sources add up to +115 at worst, and the ecstatic mood adds +20 inside that sum
    ('TSOD_TALRONDE_STASIS_GROWTH_STOP',     'MODIFIER_PLAYER_CITIES_ADJUST_CITY_GROWTH', NULL, NULL, -220),
    -- FOOD_PER_POP = 2: equals the 2 food each citizen eats, so the surplus no longer depends on population
    ('TSOD_TALRONDE_STASIS_FOOD_PER_POP',    'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_PER_POPULATION', NULL, 'YIELD_FOOD', 2),
    -- snow and tundra, no food; the values have no symbol. Tiles next to a district and holding none take the plot modifiers; district tiles,
    -- City Center included, take the district ones (a city collects no plot yield from its other district tiles), so each tile counts once
    ('TSOD_TALRONDE_STASIS_SNOW_PRODUCTION', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_TALRONDE_STASIS_TILE', 'YIELD_PRODUCTION', 1),
    ('TSOD_TALRONDE_STASIS_SNOW_GOLD',       'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_TALRONDE_STASIS_TILE', 'YIELD_GOLD', 2),
    ('TSOD_TALRONDE_STASIS_DISTRICT_PRODUCTION', 'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_TALRONDE_STASIS_DISTRICT', 'YIELD_PRODUCTION', 1),
    ('TSOD_TALRONDE_STASIS_DISTRICT_GOLD',       'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_TALRONDE_STASIS_DISTRICT', 'YIELD_GOLD', 2);

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) SELECT ModifierId, ModifierType, SubjectSet FROM TsoDTL_StasisModifiers;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT ModifierId, 'Amount', Amount FROM TsoDTL_StasisModifiers
UNION ALL SELECT ModifierId, 'YieldType', YieldType FROM TsoDTL_StasisModifiers WHERE YieldType IS NOT NULL;
INSERT INTO TraitModifiers (TraitType, ModifierId) SELECT 'TRAIT_CIVILIZATION_TSOD_TALRONDE', ModifierId FROM TsoDTL_StasisModifiers;
DROP TABLE TsoDTL_StasisModifiers;

-- 2. The requirement sets, one row per member.
-- TILE nests SNOWFIELD and NEAR_DISTRICT, which keeps a tile beside two districts at one bonus. TsoDTL_Dynamic.sql fills NEAR_DISTRICT from
-- the Districts table at a late LoadOrder, so the districts of other mods count.
-- CITY_ECSTATIC: Scripts/TsoDTL_Eggs.lua writes plot property TSOD_TALRONDE_ECSTATIC (1 or 0) on every Talronde City Center plot each turn.
-- A city modifier that reads the plot property sees the City Center plot only; the package #78 modifiers use this set.
CREATE TEMPORARY TABLE TsoDTL_StasisSets (SetId TEXT, RequirementId TEXT, Argument TEXT, Value TEXT);
INSERT INTO TsoDTL_StasisSets VALUES
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW',         'TerrainType',      'TERRAIN_SNOW'),
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW_HILLS',   'TerrainType',      'TERRAIN_SNOW_HILLS'),
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA',       'TerrainType',      'TERRAIN_TUNDRA'),
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA_HILLS', 'TerrainType',      'TERRAIN_TUNDRA_HILLS'),
    ('REQSET_TSOD_TALRONDE_STASIS_TILE',      'REQ_TSOD_TALRONDE_STASIS_IS_SNOWFIELD',         'RequirementSetId', 'REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD'),
    ('REQSET_TSOD_TALRONDE_STASIS_TILE',      'REQ_TSOD_TALRONDE_STASIS_IS_NEAR_DISTRICT',     'RequirementSetId', 'REQSET_TSOD_TALRONDE_STASIS_NEAR_DISTRICT'),
    ('REQSET_TSOD_TALRONDE_CITY_ECSTATIC',    'REQ_TSOD_TALRONDE_CITY_ECSTATIC',               'PropertyName',     'TSOD_TALRONDE_ECSTATIC');

INSERT INTO Requirements (RequirementId, RequirementType)
SELECT RequirementId, CASE Argument
    WHEN 'TerrainType'      THEN 'REQUIREMENT_PLOT_TERRAIN_TYPE_MATCHES'
    WHEN 'RequirementSetId' THEN 'REQUIREMENT_REQUIREMENTSET_IS_MET'
    WHEN 'PropertyName'     THEN 'REQUIREMENT_PLOT_PROPERTY_MATCHES' END
FROM TsoDTL_StasisSets;
INSERT INTO RequirementArguments (RequirementId, Name, Value)
SELECT RequirementId, Argument, Value FROM TsoDTL_StasisSets
UNION ALL SELECT RequirementId, 'PropertyMinimum', '1' FROM TsoDTL_StasisSets WHERE Argument = 'PropertyName';
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD',     'REQUIREMENTSET_TEST_ANY'),
    ('REQSET_TSOD_TALRONDE_STASIS_NEAR_DISTRICT', 'REQUIREMENTSET_TEST_ANY'),
    ('REQSET_TSOD_TALRONDE_STASIS_TILE',          'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_STASIS_DISTRICT',      'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_CITY_ECSTATIC',        'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) SELECT SetId, RequirementId FROM TsoDTL_StasisSets;
DROP TABLE TsoDTL_StasisSets;

-- 3. The inverse requirements. TILE also leaves out district tiles; DISTRICT, the subject set of the district modifiers, is a snowfield under
-- any district except a World Wonder.
INSERT INTO Requirements (RequirementId, RequirementType, Inverse) VALUES
    ('REQ_TSOD_TALRONDE_STASIS_NO_DISTRICT', 'REQUIREMENT_PLOT_HAS_ANY_DISTRICT', 1),
    ('REQ_TSOD_TALRONDE_STASIS_NOT_WONDER',  'REQUIREMENT_DISTRICT_TYPE_MATCHES', 1);
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES ('REQ_TSOD_TALRONDE_STASIS_NOT_WONDER', 'DistrictType', 'DISTRICT_WONDER');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_TALRONDE_STASIS_TILE',     'REQ_TSOD_TALRONDE_STASIS_NO_DISTRICT'),
    ('REQSET_TSOD_TALRONDE_STASIS_DISTRICT', 'REQ_TSOD_TALRONDE_STASIS_IS_SNOWFIELD'),
    ('REQSET_TSOD_TALRONDE_STASIS_DISTRICT', 'REQ_TSOD_TALRONDE_STASIS_NOT_WONDER');
