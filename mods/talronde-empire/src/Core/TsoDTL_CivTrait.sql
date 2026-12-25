-- Talronde civilization ability "Life Suspension": growth stop, food per citizen, snow and tundra yields, ecstatic marker requirement.
-- Parameters (balance-analysis.md section 6): GROWTH_STOP_PCT and FOOD_PER_POP below; the tile yields have no symbol and are +1 each.
-- Egg rules (stock, floor, overflow, claim) are in Scripts/TsoDTL_Eggs.lua. No backup egg resource: nothing here gates on one.

-- 1. Growth stop and food per citizen, attached to the civilization trait (player scope: also covers captured cities).
INSERT INTO Modifiers (ModifierId, ModifierType)
VALUES
    ('TSOD_TALRONDE_STASIS_GROWTH_STOP',   'MODIFIER_PLAYER_CITIES_ADJUST_CITY_GROWTH'),
    ('TSOD_TALRONDE_STASIS_FOOD_PER_POP',  'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_PER_POPULATION');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    -- GROWTH_STOP_PCT = 220: official positive growth sources add up to +115 at worst, and the ecstatic mood adds +20 inside that sum
    ('TSOD_TALRONDE_STASIS_GROWTH_STOP',  'Amount',    '-220'),
    -- FOOD_PER_POP = 2: equals the 2 food each citizen eats, so the surplus no longer depends on population
    ('TSOD_TALRONDE_STASIS_FOOD_PER_POP', 'YieldType', 'YIELD_FOOD'),
    ('TSOD_TALRONDE_STASIS_FOOD_PER_POP', 'Amount',    '2');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_CIVILIZATION_TSOD_TALRONDE', 'TSOD_TALRONDE_STASIS_GROWTH_STOP'),
    ('TRAIT_CIVILIZATION_TSOD_TALRONDE', 'TSOD_TALRONDE_STASIS_FOOD_PER_POP');

-- 2. Snow and tundra tiles next to any district (City Center included): production and gold, no food.
-- The nested sets keep a tile beside two districts at one bonus. Core/TsoDTL_Dynamic.sql fills REQSET_..._NEAR_DISTRICT
-- from the Districts table at a late LoadOrder, so the districts of other mods count.
INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW',         'REQUIREMENT_PLOT_TERRAIN_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW_HILLS',   'REQUIREMENT_PLOT_TERRAIN_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA',       'REQUIREMENT_PLOT_TERRAIN_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA_HILLS', 'REQUIREMENT_PLOT_TERRAIN_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_STASIS_IS_SNOWFIELD',         'REQUIREMENT_REQUIREMENTSET_IS_MET'),
    ('REQ_TSOD_TALRONDE_STASIS_IS_NEAR_DISTRICT',     'REQUIREMENT_REQUIREMENTSET_IS_MET');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW',         'TerrainType',      'TERRAIN_SNOW'),
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW_HILLS',   'TerrainType',      'TERRAIN_SNOW_HILLS'),
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA',       'TerrainType',      'TERRAIN_TUNDRA'),
    ('REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA_HILLS', 'TerrainType',      'TERRAIN_TUNDRA_HILLS'),
    ('REQ_TSOD_TALRONDE_STASIS_IS_SNOWFIELD',         'RequirementSetId', 'REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD'),
    ('REQ_TSOD_TALRONDE_STASIS_IS_NEAR_DISTRICT',     'RequirementSetId', 'REQSET_TSOD_TALRONDE_STASIS_NEAR_DISTRICT');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD',     'REQUIREMENTSET_TEST_ANY'),
    ('REQSET_TSOD_TALRONDE_STASIS_NEAR_DISTRICT', 'REQUIREMENTSET_TEST_ANY'),
    ('REQSET_TSOD_TALRONDE_STASIS_TILE',          'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW'),
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_SNOW_HILLS'),
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA'),
    ('REQSET_TSOD_TALRONDE_STASIS_SNOWFIELD', 'REQ_TSOD_TALRONDE_STASIS_TERRAIN_TUNDRA_HILLS'),
    ('REQSET_TSOD_TALRONDE_STASIS_TILE',      'REQ_TSOD_TALRONDE_STASIS_IS_SNOWFIELD'),
    ('REQSET_TSOD_TALRONDE_STASIS_TILE',      'REQ_TSOD_TALRONDE_STASIS_IS_NEAR_DISTRICT');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_STASIS_SNOW_PRODUCTION', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_TALRONDE_STASIS_TILE'),
    ('TSOD_TALRONDE_STASIS_SNOW_GOLD',       'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_TALRONDE_STASIS_TILE');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_STASIS_SNOW_PRODUCTION', 'YieldType', 'YIELD_PRODUCTION'),
    ('TSOD_TALRONDE_STASIS_SNOW_PRODUCTION', 'Amount',    '1'),
    ('TSOD_TALRONDE_STASIS_SNOW_GOLD',       'YieldType', 'YIELD_GOLD'),
    ('TSOD_TALRONDE_STASIS_SNOW_GOLD',       'Amount',    '1');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_CIVILIZATION_TSOD_TALRONDE', 'TSOD_TALRONDE_STASIS_SNOW_PRODUCTION'),
    ('TRAIT_CIVILIZATION_TSOD_TALRONDE', 'TSOD_TALRONDE_STASIS_SNOW_GOLD');

-- 3. Ecstatic marker. Scripts/TsoDTL_Eggs.lua writes plot property TSOD_TALRONDE_ECSTATIC (1 or 0) on every Talronde City Center plot each turn.
-- A city modifier that reads the plot property sees the City Center plot only; the package #78 modifiers use this set.
INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_CITY_ECSTATIC', 'REQUIREMENT_PLOT_PROPERTY_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_CITY_ECSTATIC', 'PropertyName',    'TSOD_TALRONDE_ECSTATIC'),
    ('REQ_TSOD_TALRONDE_CITY_ECSTATIC', 'PropertyMinimum', '1');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_CITY_ECSTATIC', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_CITY_ECSTATIC', 'REQ_TSOD_TALRONDE_CITY_ECSTATIC');
