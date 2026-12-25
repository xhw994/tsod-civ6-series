-- Extreme Arena: replaces the Arena. Parameters (docs/balance-analysis.md section 6): A_ARENA 0.5 raises the Amenity supply, R_ARENA 6 is the radius.
-- The conversion half of A_ARENA (extra overflow into hatching progress) is applied by Scripts/TsoDTL_Eggs.lua, which reads this building by type.
-- Radiating Amenities come from Buildings.RegionalRange, as on the official Stadium, Zoo and Colosseum. Section 4 is a fallback for them.

-- 1. The building: the Arena's row and tourism bomb value, without the Arena's flat culture yield (section 3 gives the culture).
INSERT INTO Types (Type, Kind) VALUES
    ('BUILDING_TSOD_TALRONDE_EXTREME_ARENA',                    'KIND_BUILDING'),
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'KIND_TRAIT');
INSERT INTO Traits (TraitType, Name) VALUES
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME');
INSERT INTO CivilizationTraits (CivilizationType, TraitType) VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA');

CREATE TEMPORARY TABLE TsoDTL_ArenaRow AS SELECT * FROM Buildings WHERE BuildingType = 'BUILDING_ARENA';
UPDATE TsoDTL_ArenaRow SET
    BuildingType  = 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA',
    Name          = 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME',
    Description   = 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_DESCRIPTION',
    TraitType     = 'TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA',
    Entertainment = Entertainment * (100 + 50) / 100,  -- A_ARENA in percent: 2 becomes 3
    RegionalRange = 6;                                 -- R_ARENA
INSERT INTO Buildings SELECT * FROM TsoDTL_ArenaRow;
DROP TABLE TsoDTL_ArenaRow;

INSERT INTO BuildingReplaces (CivUniqueBuildingType, ReplacesBuildingType) VALUES ('BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'BUILDING_ARENA');
INSERT INTO Building_TourismBombs_XP2 (BuildingType, TourismBombValue)
SELECT 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA', TourismBombValue FROM Building_TourismBombs_XP2 WHERE BuildingType = 'BUILDING_ARENA';
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture) VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING', 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA');

-- 2. The requirement sets of the two modifier groups below.
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
    ('REQ_TSOD_TALRONDE_CITY_HAS_ARENA', 'REQUIREMENT_CITY_HAS_BUILDING'),
    ('REQ_TSOD_TALRONDE_ARENA_COVERED',  'REQUIREMENT_PLOT_PROPERTY_MATCHES');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_TALRONDE_CITY_HAS_ARENA', 'BuildingType',    'BUILDING_TSOD_TALRONDE_EXTREME_ARENA'),
    ('REQ_TSOD_TALRONDE_ARENA_COVERED',  'PropertyName',    'TSOD_TALRONDE_ARENA_COVER'),
    ('REQ_TSOD_TALRONDE_ARENA_COVERED',  'PropertyMinimum', '1');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_TALRONDE_CITY_HAS_ARENA', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_ARENA_COVERED',  'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_TALRONDE_CITY_HAS_ARENA', 'REQ_TSOD_TALRONDE_CITY_HAS_ARENA'),
    ('REQSET_TSOD_TALRONDE_ARENA_COVERED',  'REQ_TSOD_TALRONDE_ARENA_COVERED');

-- 3. Culture adjacency: the Entertainment Complex of a city with the Extreme Arena gets +1 Culture per 2 adjacent tiles of one
-- snow or tundra terrain (the engine counts each TerrainType by itself, as for the official "minor" bonuses).
CREATE TEMPORARY TABLE TsoDTL_ArenaCulture AS
SELECT 'TSOD_TALRONDE_ARENA_CULTURE_' || substr(TerrainType, 9) AS ModifierId, TerrainType
FROM Terrains WHERE TerrainType IN ('TERRAIN_SNOW', 'TERRAIN_SNOW_HILLS', 'TERRAIN_TUNDRA', 'TERRAIN_TUNDRA_HILLS');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
SELECT ModifierId, 'MODIFIER_PLAYER_CITIES_TERRAIN_ADJACENCY', 'REQSET_TSOD_TALRONDE_CITY_HAS_ARENA' FROM TsoDTL_ArenaCulture;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
WITH Shared(Name, Value) AS (VALUES
    ('DistrictType',  'DISTRICT_ENTERTAINMENT_COMPLEX'),
    ('YieldType',     'YIELD_CULTURE'),
    ('Amount',        '1'),
    ('TilesRequired', '2'),
    ('Description',   'LOC_TSOD_TALRONDE_ARENA_ADJACENCY_CULTURE'))
SELECT ModifierId, Name, Value FROM TsoDTL_ArenaCulture, Shared
UNION ALL SELECT ModifierId, 'TerrainType', TerrainType FROM TsoDTL_ArenaCulture;
DROP TABLE TsoDTL_ArenaCulture;

-- 4. Property-marker fallback for the radius. Scripts/TsoDTL_Mithril.lua writes plot property TSOD_TALRONDE_ARENA_COVER = 1 on the City Center
-- of every Talronde city that lies within RegionalRange of another city's Extreme Arena, only while its ARENA_COVER_MODE is true.
-- The modifier then adds the building's Entertainment (3, the value of section 1) to that city. With the mode false nothing applies.
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_TALRONDE_ARENA_COVER_AMENITY', 'MODIFIER_PLAYER_CITIES_ADJUST_TRAIT_AMENITY', 'REQSET_TSOD_TALRONDE_ARENA_COVERED');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES ('TSOD_TALRONDE_ARENA_COVER_AMENITY', 'Amount', '3');

-- Both groups hang on the building's trait.
INSERT INTO TraitModifiers (TraitType, ModifierId)
SELECT 'TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA', ModifierId FROM Modifiers WHERE ModifierId GLOB 'TSOD_TALRONDE_ARENA_*';
