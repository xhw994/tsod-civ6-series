-- WP8 Serene Garden (v2.0): a civilization wonder, placed on a tile, that opens once the Sacred Stars Temple has ended (crashed or killed in battle).
-- Data only; the opening gate is in Scripts/TsoDSE_SereneGarden.lua. Loads before TsoDSE_StarTemple.sql (same action, file-name order), so nothing here may depend on that file's rows.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN',                   'KIND_BUILDING'),
    ('BUILDING_TSOD_SILVER_GARDEN_RIGHT',                    'KIND_BUILDING'),
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN', 'KIND_TRAIT');

-- 2. The wonder. Silver only (the civilization trait); one per player (MaxPlayerInstances) and not one per world, so mirrored Silver games do not block each other.
-- Placed on a tile of the city: flat land or hills, woods and rainforest allowed (the Silver feature script keeps them). Cost 60 production. The opening gate is
-- the internal carrier BUILDING_TSOD_SILVER_GARDEN_RIGHT, which Lua puts in every Silver city while the garden is open and takes away when it is built.
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION');

INSERT INTO CivilizationTraits (CivilizationType, TraitType)
VALUES
    ('CIVILIZATION_TSOD_SILVER_EMPIRE', 'TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN');

INSERT INTO Buildings
    (BuildingType, Name, Description, Cost, MaxPlayerInstances, MaxWorldInstances, IsWonder, RequiresPlacement, TraitType, AdvisorType, Quote, Maintenance)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION',
     60, 1, -1, 1, 1, 'TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN', 'ADVISOR_CULTURE',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_QUOTE', 0);

INSERT INTO Buildings
    (BuildingType, Name, Description, Cost, PrereqDistrict, MustPurchase, Maintenance, InternalOnly, TraitType)
VALUES
    ('BUILDING_TSOD_SILVER_GARDEN_RIGHT',
     'LOC_BUILDING_TSOD_SILVER_GARDEN_CARRIER_NAME', NULL,
     1, 'DISTRICT_CITY_CENTER', 0, 0, 1, NULL);

INSERT INTO BuildingPrereqs (Building, PrereqBuilding)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'BUILDING_TSOD_SILVER_GARDEN_RIGHT');

INSERT INTO CivilopediaPageExcludes (SectionId, PageId)
VALUES
    ('BUILDINGS', 'BUILDING_TSOD_SILVER_GARDEN_RIGHT');

-- Placement: the five flat land terrains and their hills, plus Woods and Rainforest on them; no lake, river or coast needed, so no map can leave it unplaceable.
INSERT INTO Building_ValidTerrains (BuildingType, TerrainType)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_GRASS'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_PLAINS'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_DESERT'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_TUNDRA'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_SNOW'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_GRASS_HILLS'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_PLAINS_HILLS'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_DESERT_HILLS'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_TUNDRA_HILLS'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TERRAIN_SNOW_HILLS');

INSERT INTO Building_ValidFeatures (BuildingType, FeatureType)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'FEATURE_FOREST'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'FEATURE_JUNGLE');

-- Wonder yields: culture of its own (below the faith and eureka of a living temple, so nobody crashes it for the garden).
INSERT INTO Building_YieldChanges (BuildingType, YieldType, YieldChange)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'YIELD_CULTURE', 4);

-- 3. Permanent bonus for every Ancestral Forest: +2 culture and +2 faith, while the wonder stands (a building modifier, so it follows the wonder).
INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_SILVER_GARDEN_DISTRICT_IS_GROVE', 'REQUIREMENT_DISTRICT_TYPE_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_SILVER_GARDEN_DISTRICT_IS_GROVE', 'DistrictType', 'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_SILVER_GARDEN_GROVE', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_SILVER_GARDEN_GROVE', 'REQ_TSOD_SILVER_GARDEN_DISTRICT_IS_GROVE');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_SILVER_GARDEN_LEGACY_CULTURE', 'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_SILVER_GARDEN_GROVE'),
    ('TSOD_SILVER_GARDEN_LEGACY_FAITH',   'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_SILVER_GARDEN_GROVE');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_GARDEN_LEGACY_CULTURE', 'YieldType', 'YIELD_CULTURE'),
    ('TSOD_SILVER_GARDEN_LEGACY_CULTURE', 'Amount',    '2'),
    ('TSOD_SILVER_GARDEN_LEGACY_FAITH',   'YieldType', 'YIELD_FAITH'),
    ('TSOD_SILVER_GARDEN_LEGACY_FAITH',   'Amount',    '2');

INSERT INTO BuildingModifiers (BuildingType, ModifierId)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TSOD_SILVER_GARDEN_LEGACY_CULTURE'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN', 'TSOD_SILVER_GARDEN_LEGACY_FAITH');

-- Illustration of the first-unique moment (kept: the wonder is also a unique building of the civilization).
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING', 'BUILDING_TSOD_SILVER_SERENE_GARDEN', 'MOMENT_BUILDING_TSOD_SILVER_SERENE_GARDEN');
