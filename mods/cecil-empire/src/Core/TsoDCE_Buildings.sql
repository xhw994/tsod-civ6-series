INSERT INTO
    Types (Type, Kind)
VALUES
    ('BUILDING_TSOD_MANA_OBELISK', 'KIND_BUILDING');

INSERT INTO
    BuildingReplaces (CivUniqueBuildingType, ReplacesBuildingType)
VALUES
    ('BUILDING_TSOD_MANA_OBELISK', 'BUILDING_MONUMENT');

INSERT INTO
    Buildings (BuildingType, Name, Description, PrereqDistrict, PurchaseYield, Cost, AdvisorType, PrereqTech, TraitType, Entertainment)
VALUES
    (
        'BUILDING_TSOD_MANA_OBELISK',
        'LOC_BUILDING_TSOD_MANA_OBELISK_NAME',
        'LOC_BUILDING_TSOD_MANA_OBELISK_DESCRIPTION',
        'DISTRICT_CITY_CENTER',
        'YIELD_GOLD',
        60,
        'ADVISOR_CULTURE',
        'TECH_MATHEMATICS',
        'TRAIT_BUILDING_TSOD_MANA_OBELISK',
        1
    );

INSERT INTO
    Building_YieldChanges (BuildingType, YieldType, YieldChange)
VALUES
    ('BUILDING_TSOD_MANA_OBELISK', 'YIELD_SCIENCE', 2),
    ('BUILDING_TSOD_MANA_OBELISK', 'YIELD_PRODUCTION', 2),
    -- Same as BUILDING_MONUMENT under Gathering Storm.
    ('BUILDING_TSOD_MANA_OBELISK', 'YIELD_CULTURE', 1);

-- The Monument's own modifiers, as the official Old God Obelisk reuses them.
INSERT INTO
    BuildingModifiers (BuildingType, ModifierId)
VALUES
    ('BUILDING_TSOD_MANA_OBELISK', 'MONUMENT_LOYALTY'),
    ('BUILDING_TSOD_MANA_OBELISK', 'MONUMENT_CULTURE_AT_FULL_LOYALTY');

-- District adjacency bonus
CREATE TEMPORARY TABLE TsoDDistrictYields (District TEXT NOT NULL, YieldType TEXT NOT NULL, PRIMARY KEY (District));

INSERT INTO
    TsoDDistrictYields (District, YieldType)
VALUES
    ('HOLY_SITE', 'FAITH'),
    ('CAMPUS', 'SCIENCE'),
    ('HARBOR', 'GOLD'),
    ('COMMERCIAL_HUB', 'GOLD'),
    ('THEATER', 'CULTURE'),
    ('INDUSTRIAL_ZONE', 'PRODUCTION'),
    ('ENCAMPMENT', 'PRODUCTION'),
    ('PRESERVE', 'FOOD');

INSERT INTO
    BuildingModifiers (BuildingType, ModifierId)
SELECT
    'BUILDING_TSOD_MANA_OBELISK',
    'TSOD_MANA_OBELISK_' || District || '_ADJACENCY'
FROM
    TsoDDistrictYields;

INSERT INTO
    Modifiers (ModifierId, ModifierType, RunOnce, Permanent, SubjectRequirementSetId, SubjectStackLimit)
SELECT
    'TSOD_MANA_OBELISK_' || District ||         '_ADJACENCY',
    'MODIFIER_PLAYER_CITIES_DISTRICT_ADJACENCY',
    1,
    1,
    'CITY_HAS_TSOD_MANA_OBELISK_REQS',
    1
FROM
    TsoDDistrictYields;

INSERT INTO
    ModifierArguments (ModifierId, Name, VALUE)
SELECT
    'TSOD_MANA_OBELISK_' || t.District || '_ADJACENCY' AS ModifierId,
    x.Name,
    CASE
        WHEN x.Name = 'Amount' THEN '1'
        WHEN x.Name = 'Description' THEN 'LOC_DISTRICT_DISTRICT_1_' || t.YieldType
        WHEN x.Name = 'DistrictType' THEN 'DISTRICT_' || t.District
        WHEN x.Name = 'YieldType' THEN 'YIELD_' || t.YieldType
    END AS VALUE
FROM
    TsoDDistrictYields t,
    (
        SELECT
            'Amount' AS Name
        UNION ALL
        SELECT
            'Description'
        UNION ALL
        SELECT
            'DistrictType'
        UNION ALL
        SELECT
            'YieldType'
    ) x;

-- Building double yield
-- No Monument row: the engine applies it to the Obelisk, its replacement, on top of the Obelisk's own.
INSERT INTO
    BuildingModifiers (BuildingType, ModifierId)
SELECT
    'BUILDING_TSOD_MANA_OBELISK',
    'TSOD_MANA_OBELISK_DOUBLE_YIELD_' || BuildingType || '_' || YieldType
FROM
    Building_YieldChanges
WHERE
    BuildingType <> 'BUILDING_MONUMENT';

INSERT INTO
    Modifiers (ModifierId, ModifierType, OwnerRequirementSetId, SubjectStackLimit)
SELECT
    'TSOD_MANA_OBELISK_DOUBLE_YIELD_' || BuildingType || '_' || YieldType,
    'MODIFIER_PLAYER_CITIES_ADJUST_BUILDING_YIELD_CHANGE',
    'TSOD_CE_PLAYER_HAS_TECH_ELECTRICITY_REQUIREMENTS',
    1
FROM
    Building_YieldChanges
WHERE
    BuildingType <> 'BUILDING_MONUMENT';

INSERT INTO
    ModifierArguments (ModifierId, Name, VALUE)
SELECT
    'TSOD_MANA_OBELISK_DOUBLE_YIELD_' || BuildingType || '_' || YieldType,
    'YieldType',
    YieldType
FROM
    Building_YieldChanges
WHERE
    BuildingType <> 'BUILDING_MONUMENT'
UNION
SELECT
    'TSOD_MANA_OBELISK_DOUBLE_YIELD_' || BuildingType || '_' || YieldType,
    'BuildingType',
    BuildingType
FROM
    Building_YieldChanges
WHERE
    BuildingType <> 'BUILDING_MONUMENT'
UNION
SELECT
    'TSOD_MANA_OBELISK_DOUBLE_YIELD_' || BuildingType || '_' || YieldType,
    'Amount',
    YieldChange
FROM
    Building_YieldChanges
WHERE
    BuildingType <> 'BUILDING_MONUMENT';

INSERT INTO
    RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('CITY_HAS_TSOD_MANA_OBELISK_REQS', 'REQUIREMENTSET_TEST_ALL'),
    ('TSOD_CE_PLAYER_HAS_TECH_ELECTRICITY_REQUIREMENTS', 'REQUIREMENTSET_TEST_ALL'),
    ('TSOD_CE_PLAYER_HAS_TECH_MATHEMATICS_REQUIREMENTS', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO
    RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('CITY_HAS_TSOD_MANA_OBELISK_REQS', 'CITY_HAS_TSOD_MANA_OBELISK_REQ'),
    ('TSOD_CE_PLAYER_HAS_TECH_ELECTRICITY_REQUIREMENTS', 'TSOD_CE_PLAYER_HAS_TECH_ELECTRICITY_REQUIREMENT'),
    ('TSOD_CE_PLAYER_HAS_TECH_MATHEMATICS_REQUIREMENTS', 'TSOD_CE_PLAYER_HAS_TECH_MATHEMATICS_REQUIREMENT');

INSERT INTO
    Requirements (RequirementId, RequirementType)
VALUES
    ('CITY_HAS_TSOD_MANA_OBELISK_REQ', 'REQUIREMENT_CITY_HAS_BUILDING'),
    ('TSOD_CE_PLAYER_HAS_TECH_ELECTRICITY_REQUIREMENT', 'REQUIREMENT_PLAYER_HAS_TECHNOLOGY'),
    ('TSOD_CE_PLAYER_HAS_TECH_MATHEMATICS_REQUIREMENT', 'REQUIREMENT_PLAYER_HAS_TECHNOLOGY');

INSERT INTO
    RequirementArguments (RequirementId, Name, VALUE)
VALUES
    ('CITY_HAS_TSOD_MANA_OBELISK_REQ', 'BuildingType', 'BUILDING_TSOD_MANA_OBELISK'),
    ('TSOD_CE_PLAYER_HAS_TECH_ELECTRICITY_REQUIREMENT', 'TechnologyType', 'TECH_ELECTRICITY'),
    ('TSOD_CE_PLAYER_HAS_TECH_MATHEMATICS_REQUIREMENT', 'TechnologyType', 'TECH_MATHEMATICS');

-- City project: rebuild an existing Monument as a Magic Obelisk.
-- Built like the official PROJECT_CONVERT_REACTOR_TO_*: consume one building, create another.
INSERT INTO
    Types (Type, Kind)
VALUES
    ('PROJECT_TSOD_CE_CONVERT_MONUMENT', 'KIND_PROJECT'),
    ('MODIFIER_TSOD_CE_PLAYER_ALLOW_PROJECT', 'KIND_MODIFIER');

-- Cost is 2/3 of the building, the ratio the official conversions use.
-- No PrereqTech: the tech tree would then list the project for every civilization.
INSERT INTO
    Projects (ProjectType, Name, ShortName, Description, Cost, PrereqDistrict, AdvisorType)
SELECT
    'PROJECT_TSOD_CE_CONVERT_MONUMENT',
    'LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_NAME',
    'LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_SHORT_NAME',
    'LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_DESCRIPTION',
    Cost * 2 / 3,
    PrereqDistrict,
    'ADVISOR_CULTURE'
FROM
    Buildings
WHERE
    BuildingType = 'BUILDING_TSOD_MANA_OBELISK';

INSERT INTO
    Projects_XP2 (ProjectType, CreateBuilding, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_CE_CONVERT_MONUMENT', 'BUILDING_TSOD_MANA_OBELISK', 1);

INSERT INTO
    Project_BuildingCosts (ProjectType, ConsumedBuildingType)
VALUES
    ('PROJECT_TSOD_CE_CONVERT_MONUMENT', 'BUILDING_MONUMENT');

INSERT INTO
    DynamicModifiers (ModifierType, CollectionType, EffectType)
VALUES
    ('MODIFIER_TSOD_CE_PLAYER_ALLOW_PROJECT', 'COLLECTION_OWNER', 'EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY');

INSERT INTO
    TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_BUILDING_TSOD_MANA_OBELISK', 'TSOD_CE_ALLOW_CONVERT_MONUMENT');

INSERT INTO
    Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_CE_ALLOW_CONVERT_MONUMENT', 'MODIFIER_TSOD_CE_PLAYER_ALLOW_PROJECT', 'TSOD_CE_PLAYER_HAS_TECH_MATHEMATICS_REQUIREMENTS');

INSERT INTO
    ModifierArguments (ModifierId, Name, VALUE)
VALUES
    ('TSOD_CE_ALLOW_CONVERT_MONUMENT', 'ProjectType', 'PROJECT_TSOD_CE_CONVERT_MONUMENT');

INSERT INTO
    MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING', 'BUILDING_TSOD_MANA_OBELISK', 'MOMENT_BUILDING_TSOD_MANA_OBELISK');