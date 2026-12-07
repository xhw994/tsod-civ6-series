-- Loaded only in the Secret Societies mode: joining the Voidsingers turns Magic Obelisks into Old God Obelisks.
-- A project's CreateBuilding hands a member the Old God Obelisk, so in this mode the conversion projects only
-- consume a building and the gameplay script creates the Magic Obelisk.
UPDATE Projects_XP2
SET
    CreateBuilding = NULL
WHERE
    ProjectType = 'PROJECT_TSOD_CE_CONVERT_MONUMENT';

-- City project back to a Magic Obelisk from the Old God Obelisk.
INSERT INTO
    Types (Type, Kind)
VALUES
    ('PROJECT_TSOD_CE_CONVERT_OBELISK', 'KIND_PROJECT');

INSERT INTO
    Projects (ProjectType, Name, ShortName, Description, Cost, PrereqDistrict, AdvisorType)
SELECT
    'PROJECT_TSOD_CE_CONVERT_OBELISK',
    'LOC_PROJECT_TSOD_CE_CONVERT_OBELISK_NAME',
    'LOC_PROJECT_TSOD_CE_CONVERT_OBELISK_NAME',
    'LOC_PROJECT_TSOD_CE_CONVERT_OBELISK_DESCRIPTION',
    Cost * 2 / 3,
    PrereqDistrict,
    'ADVISOR_CULTURE'
FROM
    Buildings
WHERE
    BuildingType = 'BUILDING_TSOD_MANA_OBELISK';

INSERT INTO
    Projects_XP2 (ProjectType, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_CE_CONVERT_OBELISK', 1);

INSERT INTO
    Project_BuildingCosts (ProjectType, ConsumedBuildingType)
VALUES
    ('PROJECT_TSOD_CE_CONVERT_OBELISK', 'BUILDING_OLD_GOD_OBELISK');

INSERT INTO
    TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_BUILDING_TSOD_MANA_OBELISK', 'TSOD_CE_ALLOW_CONVERT_OBELISK');

INSERT INTO
    Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_CE_ALLOW_CONVERT_OBELISK', 'MODIFIER_TSOD_CE_PLAYER_ALLOW_PROJECT', 'TSOD_CE_PLAYER_HAS_TECH_MATHEMATICS_REQUIREMENTS');

INSERT INTO
    ModifierArguments (ModifierId, Name, VALUE)
VALUES
    ('TSOD_CE_ALLOW_CONVERT_OBELISK', 'ProjectType', 'PROJECT_TSOD_CE_CONVERT_OBELISK');
