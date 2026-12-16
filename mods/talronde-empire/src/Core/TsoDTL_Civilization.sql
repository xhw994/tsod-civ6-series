-- Talronde: civilization, civ ability shell, start bias and capital name.
-- First within its action; the three leaders and CivilizationLeaders are in TsoDTL_Leader_<Name>.sql.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('CIVILIZATION_TSOD_TALRONDE',       'KIND_CIVILIZATION'),
    ('TRAIT_CIVILIZATION_TSOD_TALRONDE', 'KIND_TRAIT');

-- 2. Civilization
INSERT INTO Civilizations
    (CivilizationType, Name, Description, Adjective,
     RandomCityNameDepth, StartingCivilizationLevelType, Ethnicity)
VALUES
    ('CIVILIZATION_TSOD_TALRONDE',
     'LOC_CIVILIZATION_TSOD_TALRONDE_NAME',
     'LOC_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION',
     'LOC_CIVILIZATION_TSOD_TALRONDE_ADJECTIVE',
     5,
     'CIVILIZATION_LEVEL_FULL_CIV',
     'ETHNICITY_EURO');

-- 3. Civ ability
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_CIVILIZATION_TSOD_TALRONDE',
     'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_NAME',
     'LOC_TRAIT_CIVILIZATION_TSOD_TALRONDE_DESCRIPTION');

INSERT INTO CivilizationTraits (CivilizationType, TraitType)
VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'TRAIT_CIVILIZATION_TSOD_TALRONDE');

-- 4. Start bias: snow and tundra, flat and hills (lower Tier = stronger bias)
INSERT INTO StartBiasTerrains (CivilizationType, TerrainType, Tier)
VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'TERRAIN_SNOW',         1),
    ('CIVILIZATION_TSOD_TALRONDE', 'TERRAIN_SNOW_HILLS',   1),
    ('CIVILIZATION_TSOD_TALRONDE', 'TERRAIN_TUNDRA',       1),
    ('CIVILIZATION_TSOD_TALRONDE', 'TERRAIN_TUNDRA_HILLS', 1);

-- 5. City names: the capital. SortIndex fixes the pick order; names 002-020 are in TsoDTL_Cities.sql.
INSERT INTO CityNames (CivilizationType, CityName, SortIndex)
VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'LOC_CITY_NAME_TSOD_TALRONDE_001', 1);
