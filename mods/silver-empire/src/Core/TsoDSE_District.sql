-- WP3 Ancestral Grove (v2.0): replaces the Holy Site (DistrictReplaces) at half cost, with the Holy Site's own rows copied over.
-- Faith comes from 1 per adjacent Woods or Rainforest tile; the Grove city may buy Builders, Settlers and Traders with faith at normal price.
-- Tourism from the Grove's neighbouring woods (Protect the Earth) is kept by the ledger: Scripts/TsoDSE_ForestRegistry.lua and TsoDSE_Accounting.lua.

-- 1. Types, district row, replacement, civ trait
INSERT INTO Types (Type, Kind) VALUES
    ('DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'KIND_DISTRICT'),
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'KIND_TRAIT');

-- Same values as DISTRICT_HOLY_SITE except Cost 54 -> 27 (still scales with game progress); the other columns are carried over.
INSERT INTO Districts
    (DistrictType, Name, Description, PrereqTech, Cost, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter,
     Aqueduct, InternalOnly, ZOC, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount,
     MilitaryDomain, CostProgressionModel, CostProgressionParam1, TraitType, Appeal, Housing, Entertainment, OnePerCity,
     AllowsHolyCity, Maintenance, CityStrengthModifier, AdvisorType)
SELECT 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
       PrereqTech, 27, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter,
       Aqueduct, InternalOnly, ZOC, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount,
       MilitaryDomain, CostProgressionModel, CostProgressionParam1, 'TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', Appeal, Housing, Entertainment, OnePerCity,
       AllowsHolyCity, Maintenance, CityStrengthModifier, AdvisorType
FROM Districts WHERE DistrictType = 'DISTRICT_HOLY_SITE';

INSERT INTO DistrictReplaces (CivUniqueDistrictType, ReplacesDistrictType)
VALUES ('DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'DISTRICT_HOLY_SITE');

INSERT INTO Traits (TraitType, Name)
VALUES ('TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME');

INSERT INTO CivilizationTraits (CivilizationType, TraitType)
VALUES ('CIVILIZATION_TSOD_SILVER_EMPIRE', 'TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE');

-- 2. The Holy Site's other rows: adjacency (all but the woods rule, which the Grove replaces), prophet points, citizen faith, trade-route yields.
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId)
SELECT 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', YieldChangeId FROM District_Adjacencies
WHERE DistrictType = 'DISTRICT_HOLY_SITE' AND YieldChangeId != 'Forest_Faith';

INSERT INTO District_GreatPersonPoints (DistrictType, GreatPersonClassType, PointsPerTurn)
SELECT 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', GreatPersonClassType, PointsPerTurn FROM District_GreatPersonPoints WHERE DistrictType = 'DISTRICT_HOLY_SITE';

INSERT INTO District_CitizenYieldChanges (DistrictType, YieldType, YieldChange)
SELECT 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', YieldType, YieldChange FROM District_CitizenYieldChanges WHERE DistrictType = 'DISTRICT_HOLY_SITE';

INSERT INTO District_TradeRouteYields (DistrictType, YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination)
SELECT 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination
FROM District_TradeRouteYields WHERE DistrictType = 'DISTRICT_HOLY_SITE';

-- 3. +1 faith per adjacent Woods tile and per adjacent Rainforest tile. Ordinary adjacency rows, so the civics and policies that double
-- Holy Site adjacency apply (Description is an existing tooltip line: "+1 faith from adjacent Woods" has no counterpart for rainforest, so both use the district-neutral text).
INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentFeature) VALUES
    ('TSOD_SILVER_GROVE_WOODS_FAITH',      'LOC_TSOD_SILVER_GROVE_WOODS_FAITH',      'YIELD_FAITH', 1, 1, 'FEATURE_FOREST'),
    ('TSOD_SILVER_GROVE_RAINFOREST_FAITH', 'LOC_TSOD_SILVER_GROVE_RAINFOREST_FAITH', 'YIELD_FAITH', 1, 1, 'FEATURE_JUNGLE');

INSERT INTO District_Adjacencies (DistrictType, YieldChangeId) VALUES
    ('DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'TSOD_SILVER_GROVE_WOODS_FAITH'),
    ('DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'TSOD_SILVER_GROVE_RAINFOREST_FAITH');

-- The official Holy Site and Lavra woods rule (1 faith per 2) never reaches the Grove: the replacement takes the Holy Site's adjacency rows above without it.

-- 4. Builders, Settlers and Traders can be bought with faith in every city that has an Ancestral Grove, at the normal faith price (no discount).
-- Player-cities collection with the subject set "city has the Grove", as the official faith-purchase grants (Tag = unit class).
-- REQSET_TSOD_SILVER_CITY_HAS_GROVE: the city has an Ancestral Grove; TsoDSE_StarTemple.sql (loads later) uses it too.
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
    ('REQ_TSOD_SILVER_CITY_HAS_GROVE', 'REQUIREMENT_CITY_HAS_DISTRICT');

INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_SILVER_CITY_HAS_GROVE', 'DistrictType', 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_SILVER_CITY_HAS_GROVE', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_SILVER_CITY_HAS_GROVE', 'REQ_TSOD_SILVER_CITY_HAS_GROVE');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_SILVER_GROVE_FAITH_BUILDER', 'MODIFIER_PLAYER_CITIES_ENABLE_UNIT_FAITH_PURCHASE', 'REQSET_TSOD_SILVER_CITY_HAS_GROVE'),
    ('TSOD_SILVER_GROVE_FAITH_SETTLER', 'MODIFIER_PLAYER_CITIES_ENABLE_UNIT_FAITH_PURCHASE', 'REQSET_TSOD_SILVER_CITY_HAS_GROVE'),
    ('TSOD_SILVER_GROVE_FAITH_TRADER',  'MODIFIER_PLAYER_CITIES_ENABLE_UNIT_FAITH_PURCHASE', 'REQSET_TSOD_SILVER_CITY_HAS_GROVE');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_SILVER_GROVE_FAITH_BUILDER', 'Tag', 'CLASS_BUILDER'),
    ('TSOD_SILVER_GROVE_FAITH_SETTLER', 'Tag', 'CLASS_SETTLER'),
    ('TSOD_SILVER_GROVE_FAITH_TRADER',  'Tag', 'CLASS_TRADER');

INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'TSOD_SILVER_GROVE_FAITH_BUILDER'),
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'TSOD_SILVER_GROVE_FAITH_SETTLER'),
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'TSOD_SILVER_GROVE_FAITH_TRADER');

-- 5. Private type: the yields of one city's districts (official city-districts collection + official district-yield effect).
-- Owned by a city through an attached modifier; Compat/TsoDSE_Compat_Sorin.sql uses it too.
INSERT INTO Types (Type, Kind) VALUES
    ('MODIFIER_TSOD_SILVER_CITY_DISTRICTS_ADJUST_YIELD_CHANGE', 'KIND_MODIFIER');

INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
    ('MODIFIER_TSOD_SILVER_CITY_DISTRICTS_ADJUST_YIELD_CHANGE', 'COLLECTION_CITY_DISTRICTS', 'EFFECT_ADJUST_DISTRICT_YIELD_CHANGE');

-- Illustration of the first-unique moment.
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES ('MOMENT_ILLUSTRATION_UNIQUE_DISTRICT', 'MOMENT_DATA_DISTRICT', 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE', 'MOMENT_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE');
