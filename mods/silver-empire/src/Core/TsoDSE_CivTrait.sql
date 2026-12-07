-- WP2 Lost Legacy of the Primordial Elves (civ ability): modifiers only; the trait shell comes from TsoDSE_Civilization.sql.
-- Heritage package: Scripts/TsoDSE_Heritage.lua. Features kept under districts, wonders and cities: Scripts/TsoDSE_FeatureKeep.lua.

-- 1. Requirements (_PLOT_FOREST and _DISTRICT_NOT_CITY_CENTER are used by Compat/TsoDSE_Compat_Sorin.sql: keep them)
-- "Woods or Rainforest" is one TEST_ANY set nested into TEST_ALL sets (the official nested-set pattern).
INSERT INTO Requirements (RequirementId, RequirementType, Inverse) VALUES
    ('REQ_TSOD_SILVER_PLOT_FOREST',                       'REQUIREMENT_PLOT_FEATURE_TYPE_MATCHES',   0),
    ('REQ_TSOD_SILVER_PLOT_JUNGLE',                       'REQUIREMENT_PLOT_FEATURE_TYPE_MATCHES',   0),
    ('REQ_TSOD_SILVER_PLOT_FOREST_OR_JUNGLE',             'REQUIREMENT_REQUIREMENTSET_IS_MET',       0),
    ('REQ_TSOD_SILVER_DISTRICT_NOT_CITY_CENTER',          'REQUIREMENT_DISTRICT_TYPE_MATCHES',       1),
    ('REQ_TSOD_SILVER_PLOT_IS_CITY_CENTER',               'REQUIREMENT_PLOT_ADJACENT_TO_OWNER',      0),
    ('REQ_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE',  'REQUIREMENT_COLLECTION_COUNT_ATLEAST',    1);

INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_SILVER_PLOT_FOREST',                       'FeatureType',      'FEATURE_FOREST'),
    ('REQ_TSOD_SILVER_PLOT_JUNGLE',                       'FeatureType',      'FEATURE_JUNGLE'),
    ('REQ_TSOD_SILVER_PLOT_FOREST_OR_JUNGLE',             'RequirementSetId', 'REQSET_TSOD_SILVER_FOREST_OR_JUNGLE'),
    ('REQ_TSOD_SILVER_DISTRICT_NOT_CITY_CENTER',          'DistrictType',     'DISTRICT_CITY_CENTER'),
    ('REQ_TSOD_SILVER_PLOT_IS_CITY_CENTER',               'MinDistance',      '0'),
    ('REQ_TSOD_SILVER_PLOT_IS_CITY_CENTER',               'MaxDistance',      '0'),
    ('REQ_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE',  'CollectionType',   'COLLECTION_CITY_PLOT_YIELDS'),
    ('REQ_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE',  'Count',            '1'),
    ('REQ_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE',  'RequirementSetId', 'REQSET_TSOD_SILVER_CITY_CENTER_FOREST_OR_JUNGLE');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_SILVER_FOREST',                                 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_SILVER_FOREST_OR_JUNGLE',                       'REQUIREMENTSET_TEST_ANY'),
    ('REQSET_TSOD_SILVER_DISTRICT_FOREST_OR_JUNGLE',              'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_SILVER_CITY_CENTER_FOREST_OR_JUNGLE',           'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE',       'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_SILVER_FOREST',                                 'REQ_TSOD_SILVER_PLOT_FOREST'),
    ('REQSET_TSOD_SILVER_FOREST_OR_JUNGLE',                       'REQ_TSOD_SILVER_PLOT_FOREST'),
    ('REQSET_TSOD_SILVER_FOREST_OR_JUNGLE',                       'REQ_TSOD_SILVER_PLOT_JUNGLE'),
    ('REQSET_TSOD_SILVER_DISTRICT_FOREST_OR_JUNGLE',              'REQ_TSOD_SILVER_PLOT_FOREST_OR_JUNGLE'),
    ('REQSET_TSOD_SILVER_DISTRICT_FOREST_OR_JUNGLE',              'REQ_TSOD_SILVER_DISTRICT_NOT_CITY_CENTER'),
    ('REQSET_TSOD_SILVER_CITY_CENTER_FOREST_OR_JUNGLE',           'REQ_TSOD_SILVER_PLOT_IS_CITY_CENTER'),
    ('REQSET_TSOD_SILVER_CITY_CENTER_FOREST_OR_JUNGLE',           'REQ_TSOD_SILVER_PLOT_FOREST_OR_JUNGLE'),
    ('REQSET_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE',       'REQ_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE');

-- 2. Woods and Rainforest yields, improved or not: +1 food and +1 culture, with no Appeal condition.
-- Plot version (Maori pattern) for worked tiles and the city centre; a district or wonder tile has no plot yield, so its district gets the same amounts.
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_SILVER_FOREST_JUNGLE_FOOD',             'MODIFIER_PLAYER_ADJUST_PLOT_YIELD',              'REQSET_TSOD_SILVER_FOREST_OR_JUNGLE'),
    ('TSOD_SILVER_FOREST_JUNGLE_CULTURE',          'MODIFIER_PLAYER_ADJUST_PLOT_YIELD',              'REQSET_TSOD_SILVER_FOREST_OR_JUNGLE'),
    ('TSOD_SILVER_DISTRICT_FOREST_JUNGLE_FOOD',    'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_SILVER_DISTRICT_FOREST_OR_JUNGLE'),
    ('TSOD_SILVER_DISTRICT_FOREST_JUNGLE_CULTURE', 'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_SILVER_DISTRICT_FOREST_OR_JUNGLE');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_SILVER_FOREST_JUNGLE_FOOD',             'YieldType', 'YIELD_FOOD'),
    ('TSOD_SILVER_FOREST_JUNGLE_FOOD',             'Amount',    '1'),
    ('TSOD_SILVER_FOREST_JUNGLE_CULTURE',          'YieldType', 'YIELD_CULTURE'),
    ('TSOD_SILVER_FOREST_JUNGLE_CULTURE',          'Amount',    '1'),
    ('TSOD_SILVER_DISTRICT_FOREST_JUNGLE_FOOD',    'YieldType', 'YIELD_FOOD'),
    ('TSOD_SILVER_DISTRICT_FOREST_JUNGLE_FOOD',    'Amount',    '1'),
    ('TSOD_SILVER_DISTRICT_FOREST_JUNGLE_CULTURE', 'YieldType', 'YIELD_CULTURE'),
    ('TSOD_SILVER_DISTRICT_FOREST_JUNGLE_CULTURE', 'Amount',    '1');

-- 3. +1 amenity from every district on Woods, city centres and wonders included; Rainforest does not count.
-- Private type: the official player-districts amenity type ships only with the Great Negotiators pack.
INSERT INTO Types (Type, Kind) VALUES
    ('MODIFIER_TSOD_SILVER_PLAYER_DISTRICTS_ADJUST_AMENITY', 'KIND_MODIFIER');

INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
    ('MODIFIER_TSOD_SILVER_PLAYER_DISTRICTS_ADJUST_AMENITY', 'COLLECTION_PLAYER_DISTRICTS', 'EFFECT_ADJUST_DISTRICT_AMENITY');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_SILVER_FOREST_DISTRICT_AMENITY', 'MODIFIER_TSOD_SILVER_PLAYER_DISTRICTS_ADJUST_AMENITY', 'REQSET_TSOD_SILVER_FOREST');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_SILVER_FOREST_DISTRICT_AMENITY', 'Amount', '1');

-- 4. -30% growth in cities whose centre is not on Woods or Rainforest. Attached to each city so that REQUIREMENT_PLOT_ADJACENT_TO_OWNER
-- at distance 0 finds that city's centre tile; the inverted count passes when the centre tile is neither (suite case housing-count-threshold).
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_SILVER_CITY_GROWTH',        'MODIFIER_SINGLE_CITY_ADJUST_CITY_GROWTH', 'REQSET_TSOD_SILVER_CITY_CENTER_NOT_FOREST_OR_JUNGLE'),
    ('TSOD_SILVER_CITY_GROWTH_ATTACH', 'MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER',  NULL);

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_SILVER_CITY_GROWTH',        'Amount',     '-30'),
    ('TSOD_SILVER_CITY_GROWTH_ATTACH', 'ModifierId', 'TSOD_SILVER_CITY_GROWTH');

-- 5. Early planting (Mysticism instead of Conservation).
-- Private type: MODIFIER_PLAYER_ADJUST_FEATURE_UNLOCK ships only with Vietnam DLC, while EFFECT_ADJUST_FEATURE_PREREQ is in the XP2 DLL.
INSERT INTO Types (Type, Kind) VALUES
    ('MODIFIER_TSOD_SILVER_PLAYER_ADJUST_FEATURE_UNLOCK', 'KIND_MODIFIER');

INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
    ('MODIFIER_TSOD_SILVER_PLAYER_ADJUST_FEATURE_UNLOCK', 'COLLECTION_OWNER', 'EFFECT_ADJUST_FEATURE_PREREQ');

INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_SILVER_PLANT_FOREST_EARLY', 'MODIFIER_TSOD_SILVER_PLAYER_ADJUST_FEATURE_UNLOCK');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_SILVER_PLANT_FOREST_EARLY', 'FeatureType', 'FEATURE_FOREST'),
    ('TSOD_SILVER_PLANT_FOREST_EARLY', 'CivicType',   'CIVIC_MYSTICISM');

INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_FOREST_JUNGLE_FOOD'),
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_FOREST_JUNGLE_CULTURE'),
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_DISTRICT_FOREST_JUNGLE_FOOD'),
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_DISTRICT_FOREST_JUNGLE_CULTURE'),
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_FOREST_DISTRICT_AMENITY'),
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_CITY_GROWTH_ATTACH'),
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_PLANT_FOREST_EARLY');

-- 6. Silver Lumber Mill (#50): the official Lumber Mill as a Silver improvement at Mysticism, on Woods and Rainforest alike.
-- The official one needs Construction (and Mercantilism for Rainforest); neither the player's nor the city's allow-improvement effect lifts that (tested).
INSERT INTO Types (Type, Kind) VALUES
    ('IMPROVEMENT_TSOD_SILVER_LUMBER_MILL',              'KIND_IMPROVEMENT'),
    ('TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_LUMBER', 'KIND_TRAIT');

INSERT INTO Traits (TraitType, Name, Description) VALUES
    ('TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_LUMBER', 'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_NAME', 'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_DESCRIPTION');
INSERT INTO CivilizationTraits (CivilizationType, TraitType) VALUES
    ('CIVILIZATION_TSOD_SILVER_EMPIRE', 'TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_LUMBER');

INSERT INTO Improvements
    (ImprovementType, Name, Description, Icon, TraitType, PrereqCivic, Buildable, PlunderType, PlunderAmount, SameAdjacentValid, Domain)
VALUES
    ('IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', 'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_NAME', 'LOC_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_DESCRIPTION',
     'ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', 'TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_LUMBER', 'CIVIC_MYSTICISM',
     1, 'PLUNDER_GOLD', 50, 1, 'DOMAIN_LAND');

INSERT INTO Improvement_ValidBuildUnits (ImprovementType, UnitType) VALUES
    ('IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', 'UNIT_BUILDER');
INSERT INTO Improvement_ValidFeatures (ImprovementType, FeatureType) VALUES
    ('IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', 'FEATURE_FOREST'),
    ('IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', 'FEATURE_JUNGLE');
-- Yields, the late boosts and the Industrial Zone adjacency are the official Lumber Mill's rows under the new type.
INSERT INTO Improvement_YieldChanges (ImprovementType, YieldType, YieldChange)
    SELECT 'IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', YieldType, YieldChange FROM Improvement_YieldChanges WHERE ImprovementType = 'IMPROVEMENT_LUMBER_MILL';
INSERT INTO Improvement_BonusYieldChanges (Id, ImprovementType, YieldType, BonusYieldChange, PrereqTech, PrereqCivic)
    SELECT 17050 + (SELECT COUNT(*) FROM Improvement_BonusYieldChanges b WHERE b.ImprovementType = 'IMPROVEMENT_LUMBER_MILL' AND b.Id < o.Id),
           'IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', o.YieldType, o.BonusYieldChange, o.PrereqTech, o.PrereqCivic
    FROM Improvement_BonusYieldChanges o WHERE o.ImprovementType = 'IMPROVEMENT_LUMBER_MILL';

INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentImprovement) VALUES
    ('TsoDSE_SilverLumberMill_HalfProduction', 'LOC_DISTRICT_LUMBER_MILL_PRODUCTION', 'YIELD_PRODUCTION', 1, 2, 'IMPROVEMENT_TSOD_SILVER_LUMBER_MILL');
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId) VALUES
    ('DISTRICT_INDUSTRIAL_ZONE', 'TsoDSE_SilverLumberMill_HalfProduction');
