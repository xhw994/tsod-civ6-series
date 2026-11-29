-- WP4 Watchtower improvement and tower sight, plus the WP7 Elder War Cry ability. Data only; the rules are in Scripts/TsoDSE_Watchtower.lua and TsoDSE_Commands.lua.
-- The tower has no builder unit: Scouts place it through the private-charge command, so no Improvement_ValidBuildUnits row and no Units.BuildCharges change.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('IMPROVEMENT_TSOD_SILVER_WATCHTOWER',                    'KIND_IMPROVEMENT'),
    ('TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_WATCHTOWER', 'KIND_TRAIT'),
    ('ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT',                  'KIND_ABILITY'),
    ('ABILITY_TSOD_SILVER_ELDER_WARCRY',                      'KIND_ABILITY');

-- 2. Improvement: not workable, placed in neutral or open-border foreign land by the command (legality is checked in Lua before a charge is spent).
INSERT INTO Improvements
    (ImprovementType, Name, Description, Icon, TraitType,
     Buildable, PlunderType, TilesRequired, SameAdjacentValid, Domain,
     CanBuildOutsideTerritory, OnlyOpenBorders, Workable)
VALUES
    ('IMPROVEMENT_TSOD_SILVER_WATCHTOWER',
     'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME',
     'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     'ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER',
     'TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_WATCHTOWER',
     1, 'NO_PLUNDER', 1, 1, 'DOMAIN_LAND',
     1, 0, 0);

INSERT INTO Improvement_ValidTerrains (ImprovementType, TerrainType)
SELECT 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER', TerrainType
FROM Terrains
WHERE Water != 1 AND Mountain != 1;

-- Land features only: no natural wonders, no coast/ice/reef features, no volcano or fissure.
INSERT INTO Improvement_ValidFeatures (ImprovementType, FeatureType)
SELECT 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER', FeatureType
FROM Features
WHERE NaturalWonder = 0 AND Coast = 0
  AND FeatureType NOT IN (SELECT FeatureType FROM Feature_ValidTerrains WHERE TerrainType IN ('TERRAIN_COAST', 'TERRAIN_OCEAN'))
  AND FeatureType NOT IN ('FEATURE_VOLCANO', 'FEATURE_GEOTHERMAL_FISSURE');

-- 3. Trait: ties the improvement to Silver, and carries the sight grant below. Description is the official loading-screen line for unique improvements.
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_WATCHTOWER',
     'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME',
     'LOC_LOADING_UNIQUE_IMPROVEMENT');

INSERT INTO CivilizationTraits (CivilizationType, TraitType)
VALUES
    ('CIVILIZATION_TSOD_SILVER_EMPIRE', 'TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_WATCHTOWER');

-- 4. Garrison sight (the ability has no name or description, so no unit panel lists it; the improvement text explains it): Silver units standing on a tower see 2 further and through forest and jungle (Sailor watchtower and Joao III patterns).
-- Unit abilities with CLASS_ALL_UNITS are granted by the trait modifier, the plot test is on the unit's own plot.
INSERT INTO Requirements (RequirementId, RequirementType, Inverse)
VALUES
    ('REQ_TSOD_SILVER_PLOT_IS_WATCHTOWER', 'REQUIREMENT_PLOT_IMPROVEMENT_TYPE_MATCHES', 0);

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_SILVER_PLOT_IS_WATCHTOWER', 'ImprovementType', 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_SILVER_ON_WATCHTOWER', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_SILVER_ON_WATCHTOWER', 'REQ_TSOD_SILVER_PLOT_IS_WATCHTOWER');

INSERT INTO TypeTags (Type, Tag)
VALUES
    ('ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT', 'CLASS_ALL_UNITS'),
    ('ABILITY_TSOD_SILVER_ELDER_WARCRY',     'CLASS_ALL_COMBAT_UNITS');

-- Elder War Cry is Inactive: the script attaches it with ChangeAbilityCount, nothing grants it by itself.
INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive)
VALUES
    ('ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT', NULL, NULL, 1),
    ('ABILITY_TSOD_SILVER_ELDER_WARCRY',
     'LOC_ABILITY_TSOD_SILVER_ELDER_WARCRY_NAME',
     'LOC_ABILITY_TSOD_SILVER_ELDER_WARCRY_DESCRIPTION', 1);

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_SILVER_WATCHTOWER_GRANT_SIGHT',   'MODIFIER_PLAYER_UNITS_GRANT_ABILITY',           NULL),
    ('TSOD_SILVER_WATCHTOWER_SIGHT',         'MODIFIER_PLAYER_UNIT_ADJUST_SIGHT',             'REQSET_TSOD_SILVER_ON_WATCHTOWER'),
    ('TSOD_SILVER_WATCHTOWER_SEE_THROUGH',   'MODIFIER_PLAYER_UNIT_ADJUST_SEE_THROUGH_FEATURES', 'REQSET_TSOD_SILVER_ON_WATCHTOWER'),
    ('TSOD_SILVER_ELDER_WARCRY_STRENGTH',    'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',          NULL);

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_WATCHTOWER_GRANT_SIGHT', 'AbilityType', 'ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT'),
    ('TSOD_SILVER_WATCHTOWER_SIGHT',       'Amount',      '2'),
    ('TSOD_SILVER_WATCHTOWER_SEE_THROUGH', 'CanSee',      '1'),
    ('TSOD_SILVER_ELDER_WARCRY_STRENGTH',  'Amount',      '5');

INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId)
VALUES
    ('ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT', 'TSOD_SILVER_WATCHTOWER_SIGHT'),
    ('ABILITY_TSOD_SILVER_WATCHTOWER_SIGHT', 'TSOD_SILVER_WATCHTOWER_SEE_THROUGH'),
    ('ABILITY_TSOD_SILVER_ELDER_WARCRY',     'TSOD_SILVER_ELDER_WARCRY_STRENGTH');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_CIVILIZATION_IMPROVEMENT_TSOD_SILVER_WATCHTOWER', 'TSOD_SILVER_WATCHTOWER_GRANT_SIGHT');

-- Illustration of the first-unique moment.
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES ('MOMENT_ILLUSTRATION_UNIQUE_IMPROVEMENT', 'MOMENT_DATA_IMPROVEMENT', 'IMPROVEMENT_TSOD_SILVER_WATCHTOWER', 'MOMENT_IMPROVEMENT_TSOD_SILVER_WATCHTOWER');
