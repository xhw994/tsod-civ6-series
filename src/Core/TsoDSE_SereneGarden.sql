-- WP8 Serene Garden: national project, display building and the permanent Grove bonus. Data only; the claim lock and the carrier sync are in Scripts/TsoDSE_SereneGarden.lua.
-- Loads before TsoDSE_StarTemple.sql (same action, file-name order), so nothing here may depend on that file's rows.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('PROJECT_TSOD_SILVER_SETTLE_GARDEN',              'KIND_PROJECT'),
    ('MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_GARDEN', 'KIND_MODIFIER'),
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN',              'KIND_BUILDING'),
    ('BUILDING_TSOD_SILVER_GARDEN_RIGHT',              'KIND_BUILDING'),
    ('BUILDING_TSOD_SILVER_GARDEN_LEGACY',             'KIND_BUILDING'),
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN', 'KIND_TRAIT');

-- 2. Project: fixed 30 (no progression model, scales with game speed only), once per player. No PrereqCivic/PrereqTech/PrereqDistrict: the other civs' trees would list it.
INSERT INTO Projects
    (ProjectType, Name, ShortName, Description, Cost, CostProgressionModel, CostProgressionParam1,
     AdvisorType, MaxPlayerInstances, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_SILVER_SETTLE_GARDEN',
     'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_NAME',
     'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_SHORT_NAME',
     'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_DESCRIPTION',
     30, 'NO_PROGRESSION_MODEL', 0,
     'ADVISOR_CULTURE', 1, 1);

-- 3. Buildings. The display building is the visible module of the finishing city: zero upkeep, no production and no purchase (MustPurchase without PurchaseYield).
-- RIGHT and LEGACY are internal carriers kept by Lua from the saved state: RIGHT opens the project, LEGACY holds the national Grove bonus.
-- The display building carries a civilization trait so that the official unique-building historic moment (MOMENT_BUILDING_CONSTRUCTED_FIRST_UNIQUE) can fire when it is placed.
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION');

INSERT INTO CivilizationTraits (CivilizationType, TraitType)
VALUES
    ('CIVILIZATION_TSOD_SILVER_EMPIRE', 'TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN');

INSERT INTO Buildings
    (BuildingType, Name, Description, Cost, PrereqDistrict, MustPurchase, Maintenance, InternalOnly, TraitType)
VALUES
    ('BUILDING_TSOD_SILVER_SERENE_GARDEN',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME',
     'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION',
     1, 'DISTRICT_CITY_CENTER', 1, 0, 0, 'TRAIT_CIVILIZATION_BUILDING_TSOD_SILVER_SERENE_GARDEN'),
    ('BUILDING_TSOD_SILVER_GARDEN_RIGHT',
     'LOC_BUILDING_TSOD_SILVER_GARDEN_CARRIER_NAME', NULL,
     1, 'DISTRICT_CITY_CENTER', 0, 0, 1, NULL),
    ('BUILDING_TSOD_SILVER_GARDEN_LEGACY',
     'LOC_BUILDING_TSOD_SILVER_GARDEN_CARRIER_NAME', NULL,
     1, 'DISTRICT_CITY_CENTER', 0, 0, 1, NULL);

-- Placeholder illustration for the unique-building moment (an official picture) until a Silver one is cooked.
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING', 'BUILDING_TSOD_SILVER_SERENE_GARDEN', 'Moment_Infrastructure_Georgia.dds');

INSERT INTO CivilopediaPageExcludes (SectionId, PageId)
VALUES
    ('BUILDINGS', 'BUILDING_TSOD_SILVER_GARDEN_RIGHT'),
    ('BUILDINGS', 'BUILDING_TSOD_SILVER_GARDEN_LEGACY');

-- 4. Permanent bonus: every Grove (the preserve's own building) in every city, including ones built later. Fixed per building, not per forest.
INSERT INTO Modifiers (ModifierId, ModifierType)
VALUES
    ('TSOD_SILVER_GARDEN_LEGACY_CULTURE', 'MODIFIER_PLAYER_CITIES_ADJUST_BUILDING_YIELD_CHANGE'),
    ('TSOD_SILVER_GARDEN_LEGACY_FAITH',   'MODIFIER_PLAYER_CITIES_ADJUST_BUILDING_YIELD_CHANGE');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_GARDEN_LEGACY_CULTURE', 'BuildingType', 'BUILDING_GROVE'),
    ('TSOD_SILVER_GARDEN_LEGACY_CULTURE', 'YieldType',    'YIELD_CULTURE'),
    ('TSOD_SILVER_GARDEN_LEGACY_CULTURE', 'Amount',       '2'),
    ('TSOD_SILVER_GARDEN_LEGACY_FAITH',   'BuildingType', 'BUILDING_GROVE'),
    ('TSOD_SILVER_GARDEN_LEGACY_FAITH',   'YieldType',    'YIELD_FAITH'),
    ('TSOD_SILVER_GARDEN_LEGACY_FAITH',   'Amount',       '2');

INSERT INTO BuildingModifiers (BuildingType, ModifierId)
VALUES
    ('BUILDING_TSOD_SILVER_GARDEN_LEGACY', 'TSOD_SILVER_GARDEN_LEGACY_CULTURE'),
    ('BUILDING_TSOD_SILVER_GARDEN_LEGACY', 'TSOD_SILVER_GARDEN_LEGACY_FAITH');

-- 5. Unlock: private type (the official MODIFIER_PLAYER_ALLOW_PROJECT exists only in the Secret Societies mode), same structure as the Catherine and China types.
-- Gate A: the civ trait attaches it while the player holds the RIGHT carrier. Gate B: Lua attaches the ungated twin with AttachModifierByID once the temple has ended.
INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType)
VALUES
    ('MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_GARDEN', 'COLLECTION_OWNER', 'EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY');

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_SILVER_HAS_GARDEN_RIGHT', 'REQUIREMENT_PLAYER_HAS_BUILDING');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_SILVER_HAS_GARDEN_RIGHT', 'BuildingType', 'BUILDING_TSOD_SILVER_GARDEN_RIGHT');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_SILVER_HAS_GARDEN_RIGHT', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_SILVER_HAS_GARDEN_RIGHT', 'REQ_TSOD_SILVER_HAS_GARDEN_RIGHT');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_SILVER_GARDEN_PROJECT_ALLOW',          'MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_GARDEN', 'REQSET_TSOD_SILVER_HAS_GARDEN_RIGHT'),
    ('TSOD_SILVER_GARDEN_PROJECT_ALLOW_ATTACHED', 'MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_GARDEN', NULL);

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_GARDEN_PROJECT_ALLOW',          'ProjectType', 'PROJECT_TSOD_SILVER_SETTLE_GARDEN'),
    ('TSOD_SILVER_GARDEN_PROJECT_ALLOW_ATTACHED', 'ProjectType', 'PROJECT_TSOD_SILVER_SETTLE_GARDEN');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_GARDEN_PROJECT_ALLOW');
