INSERT INTO
    Types (Type, Kind)
VALUES
    ('UNIT_TSOD_SCOUT_AMBER', 'KIND_UNIT'),
    ('UNIT_TSOD_GORGON_PLATFORM', 'KIND_UNIT'),
    ('ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS', 'KIND_ABILITY');

INSERT INTO
    UnitAiInfos (UnitType, AiType)
VALUES
    ('UNIT_TSOD_SCOUT_AMBER', 'UNITAI_EXPLORE'),
    ('UNIT_TSOD_SCOUT_AMBER', 'UNITTYPE_LAND_COMBAT'),
    ('UNIT_TSOD_GORGON_PLATFORM', 'UNITTYPE_SIEGE_SUPPORT');

INSERT INTO
    Tags (Tag, Vocabulary)
VALUES
    ('CLASS_TSOD_SCOUT_AMBER', 'ABILITY_CLASS'),
    ('CLASS_TSOD_GORGON_PLATFORM', 'ABILITY_CLASS');

INSERT INTO
    TypeTags (Type, Tag)
VALUES
    ('UNIT_TSOD_SCOUT_AMBER', 'CLASS_RECON'),
    ('UNIT_TSOD_SCOUT_AMBER', 'CLASS_TSOD_SCOUT_AMBER'),
    ('UNIT_TSOD_GORGON_PLATFORM', 'CLASS_TSOD_GORGON_PLATFORM'),
    ('UNIT_TSOD_GORGON_PLATFORM', 'CLASS_OBSERVATION'),
    ('UNIT_TSOD_GORGON_PLATFORM', 'CLASS_SUPPORT'),
    ('ABILITY_IGNORE_TERRAIN_COST', 'CLASS_TSOD_GORGON_PLATFORM'),
    ('ABILITY_IGNORE_CROSSING_RIVERS_COST', 'CLASS_TSOD_GORGON_PLATFORM'),
    ('ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS', 'CLASS_SIEGE');

INSERT INTO
    UnitReplaces (CivUniqueUnitType, ReplacesUnitType)
VALUES
    ('UNIT_TSOD_GORGON_PLATFORM', 'UNIT_DRONE');

-- Lifts the unit flag off the raised hull, which it otherwise covers at the default camera.
INSERT INTO
    Units_Presentation (UnitType, UIFlagOffset)
VALUES
    ('UNIT_TSOD_GORGON_PLATFORM', 25);

INSERT INTO
    Units (
        UnitType,
        Name,
        Description,
        TraitType,
        Domain,
        ZoneOfControl,
        FormationClass,
        PromotionClass,
        Combat,
        CanCapture,
        CanRetreatWhenCaptured,
        PseudoYieldType,
        BaseSightRange,
        Cost,
        AdvisorType,
        BaseMoves,
        PurchaseYield,
        CanTrain,
        Maintenance,
        PrereqTech
    )
VALUES
    (
        'UNIT_TSOD_SCOUT_AMBER',
        'LOC_UNIT_TSOD_SCOUT_AMBER_NAME',
        'LOC_UNIT_TSOD_SCOUT_AMBER_DESCRIPTION',
        'TRAIT_UNIT_TSOD_SCOUT_AMBER',
        'DOMAIN_LAND',
        1,
        'FORMATION_CLASS_LAND_COMBAT',
        'PROMOTION_CLASS_TSOD_SCOUT_AMBER',
        5,
        1,
        1,
        'PSEUDOYIELD_UNIT_EXPLORER',
        4,
        66,
        'ADVISOR_GENERIC',
        3,
        NULL,
        0,
        0,
        NULL
    ),
    (
        'UNIT_TSOD_GORGON_PLATFORM',
        'LOC_UNIT_TSOD_GORGON_PLATFORM_NAME',
        'LOC_UNIT_TSOD_GORGON_PLATFORM_DESCRIPTION',
        'TRAIT_UNIT_TSOD_GORGON_PLATFORM',
        'DOMAIN_LAND',
        0,
        'FORMATION_CLASS_SUPPORT',
        'PROMOTION_CLASS_SUPPORT',
        0,
        1,
        0,
        NULL,
        5,
        280,
        'ADVISOR_CONQUEST',
        3,
        'YIELD_GOLD',
        1,
        2,
        'TECH_FLIGHT'
    );

INSERT INTO
    Units_XP2 (UnitType, CanEarnExperience, CanFormMilitaryFormation)
VALUES
    ('UNIT_TSOD_SCOUT_AMBER', 1, 0),
    ('UNIT_TSOD_GORGON_PLATFORM', 0, 0);

INSERT INTO
    UnitRetreats_XP1 (UnitRetreatType, UnitType, BuildingType)
VALUES
    ('UNIT_RETREAT_TSOD_SCOUT_AMBER_TO_CAPITAL', 'UNIT_TSOD_SCOUT_AMBER', 'BUILDING_PALACE');

-- Inactive: Scripts/TsoDCE_Gorgon.lua holds it on the owner's siege units within two plots of a Combat Fire Control platform.
INSERT INTO
    UnitAbilities (UnitAbilityType, Inactive)
VALUES
    ('ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS', 1);

INSERT INTO
    TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_UNIT_TSOD_SCOUT_AMBER', 'GRANT_TSOD_SCOUT_AMBER');

INSERT INTO
    UnitAbilityModifiers (UnitAbilityType, ModifierId)
VALUES
    ('ABILITY_RECEIVE_TSOD_GORGON_PLATFORM_SIEGE_BONUS', 'TSOD_GORGON_PLATFORM_SIEGE_BONUS');

INSERT INTO
    Modifiers (ModifierId, ModifierType, OwnerRequirementSetId)
VALUES
    ('GRANT_TSOD_SCOUT_AMBER', 'MODIFIER_PLAYER_GRANT_UNIT_IN_CAPITAL', 'TSOD_CE_PLAYER_HAS_CITY_CENTER_DISTRICT_REQUIREMENTS'),
    ('TSOD_GORGON_PLATFORM_SIEGE_BONUS', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', NULL);

INSERT INTO
    ModifierArguments (ModifierId, Name, VALUE)
VALUES
    ('GRANT_TSOD_SCOUT_AMBER', 'AllowUniqueOverride', '0'),
    ('GRANT_TSOD_SCOUT_AMBER', 'Amount', '1'),
    ('GRANT_TSOD_SCOUT_AMBER', 'UnitType', 'UNIT_TSOD_SCOUT_AMBER'),
    ('TSOD_GORGON_PLATFORM_SIEGE_BONUS', 'Amount', '5');

INSERT
OR REPLACE INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('TSOD_CE_PLAYER_HAS_CITY_CENTER_DISTRICT_REQUIREMENTS', 'REQUIREMENTSET_TEST_ALL');

INSERT
OR REPLACE INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('TSOD_CE_PLAYER_HAS_CITY_CENTER_DISTRICT_REQUIREMENTS', 'TSOD_CE_PLAYER_HAS_CITY_CENTER_DISTRICT_REQUIREMENT');

INSERT
OR REPLACE INTO Requirements (RequirementId, RequirementType)
VALUES
    ('TSOD_CE_PLAYER_HAS_CITY_CENTER_DISTRICT_REQUIREMENT', 'REQUIREMENT_PLAYER_HAS_DISTRICT');

INSERT
OR REPLACE INTO RequirementArguments (RequirementId, Name, VALUE)
VALUES
    ('TSOD_CE_PLAYER_HAS_CITY_CENTER_DISTRICT_REQUIREMENT', 'DistrictType', 'DISTRICT_CITY_CENTER');

INSERT INTO
    ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_GORGON_PLATFORM_SIEGE_BONUS', 'Summary', 'LOC_TSOD_GORGON_PLATFORM_SIEGE_BONUS_DESCRIPTION'),
    ('TSOD_GORGON_PLATFORM_SIEGE_BONUS', 'Preview', 'LOC_TSOD_GORGON_PLATFORM_SIEGE_BONUS_MODIFIER');

INSERT INTO
    MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_UNIT', 'MOMENT_DATA_UNIT', 'UNIT_TSOD_SCOUT_AMBER', 'MOMENT_UNIT_TSOD_SCOUT_AMBER'),
    ('MOMENT_ILLUSTRATION_UNIQUE_UNIT', 'MOMENT_DATA_UNIT', 'UNIT_TSOD_GORGON_PLATFORM', 'MOMENT_UNIT_TSOD_GORGON_PLATFORM');

-- Gorgon Platform rework (#81). Scripts/TsoDCE_Gorgon.lua switches the three module abilities with ChangeAbilityCount, writes the
-- TSOD_CE_GORGON_AURA_M1 / _M2 plot properties and switches the per-unit receivers (module 1, both siege abilities) with ChangeAbilityCount.
-- The module 2 receivers read the AURA_M2 plot property. The ledger modifiers are in TsoDCE_GorgonAccounting.sql.

-- 1. Base numbers not in the Units row above: one air slot (a land unit as rebase target) and light anti-air.
UPDATE Units SET AirSlots = 1 WHERE UnitType = 'UNIT_TSOD_GORGON_PLATFORM';
UPDATE Units SET AntiAirCombat = 75 WHERE UnitType = 'UNIT_TSOD_GORGON_PLATFORM';

-- 2. Module abilities (Inactive, on the platform only) and aura receivers (Inactive):
-- M1 land and M1 air (+5 strength each, no requirement: the script holds the ability on exactly the owner's units within the aura),
-- M2 heal per turn and after action, and M2 defense (+5 strength when defending; granted by the trait below, read the plot property),
-- AURA_RANGE (+1 siege range inside the M1 / M2 aura or beside an own observation unit; script-switched, Cecil's only source of that +1).
-- The receivers have no name or description: the module abilities and the combat preview lines carry the text, and the aircraft pages stay clean.
-- Which units a receiver reaches is decided by its TypeTags (the way the official combat strength abilities pick their unit classes).
INSERT INTO Types (Type, Kind) VALUES
    ('ABILITY_TSOD_CE_GORGON_MOD_COMBAT',  'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_MOD_SUPPORT', 'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_MOD_FARM',    'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_DAWN_LINKED', 'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1_AIR', 'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2',     'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2_DEFENSE', 'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_RANGE',  'KIND_ABILITY');

INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive) VALUES
    ('ABILITY_TSOD_CE_GORGON_MOD_COMBAT',
     'LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_NAME', 'LOC_ABILITY_TSOD_CE_GORGON_MOD_COMBAT_DESCRIPTION', 1),
    ('ABILITY_TSOD_CE_GORGON_MOD_SUPPORT',
     'LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_NAME', 'LOC_ABILITY_TSOD_CE_GORGON_MOD_SUPPORT_DESCRIPTION', 1),
    ('ABILITY_TSOD_CE_GORGON_MOD_FARM',
     'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_NAME', 'LOC_ABILITY_TSOD_CE_GORGON_MOD_FARM_DESCRIPTION', 1),
    ('ABILITY_TSOD_CE_GORGON_DAWN_LINKED', NULL, NULL, 1),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',         NULL, NULL, 1),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1_AIR',     NULL, NULL, 1),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2',         NULL, NULL, 1),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2_DEFENSE', NULL, NULL, 1),
    ('ABILITY_TSOD_CE_GORGON_AURA_RANGE',      NULL, NULL, 1);

INSERT INTO TypeTags (Type, Tag) VALUES
    ('ABILITY_TSOD_CE_GORGON_MOD_COMBAT',  'CLASS_TSOD_GORGON_PLATFORM'),
    ('ABILITY_TSOD_CE_GORGON_MOD_SUPPORT', 'CLASS_TSOD_GORGON_PLATFORM'),
    ('ABILITY_TSOD_CE_GORGON_MOD_FARM',    'CLASS_TSOD_GORGON_PLATFORM'),
    ('ABILITY_TSOD_CE_GORGON_DAWN_LINKED', 'CLASS_TSOD_GORGON_PLATFORM'),
    -- M1 land: every land combat class except CLASS_SIEGE (siege units get the published bonus below). Each land unit with a combat strength carries
    -- at least one of these tags and no siege unit carries any of them; CLASS_WARRIOR_MONK and CLASS_GIANT_DEATH_ROBOT are the classes of units that have no other class tag.
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_MELEE'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_RANGED'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_ANTI_CAVALRY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_LIGHT_CAVALRY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_HEAVY_CAVALRY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_RANGED_CAVALRY'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_LIGHT_CHARIOT'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_HEAVY_CHARIOT'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_RECON'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_WARRIOR_MONK'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'CLASS_GIANT_DEATH_ROBOT'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1_AIR', 'CLASS_AIRCRAFT'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2',     'CLASS_ALL_UNITS'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2_DEFENSE', 'CLASS_ALL_COMBAT_UNITS'),
    -- the class the official RECEIVE_RANGE_BONUS (adjacent CLASS_OBSERVATION, +1 range) is attached to, which ours stands in for
    ('ABILITY_TSOD_CE_GORGON_AURA_RANGE',  'CLASS_FORWARD_OBSERVER');

-- 3. Requirements. The AURA_M2 plot property (value 1) is what the script writes around a platform in the support module.
-- A plot requirement in the subject set of a combat strength modifier is read on the defending unit's plot, so the combat module receivers have no
-- requirement (the script switches them per unit) and the module 2 defense receiver is the one combat strength set that reads a property.
INSERT INTO Requirements (RequirementId, RequirementType, Inverse) VALUES
    ('REQ_TSOD_CE_GORGON_AURA_M2',      'REQUIREMENT_PLOT_PROPERTY_MATCHES', 0),
    ('REQ_TSOD_CE_GORGON_IS_DEFENDING', 'REQUIREMENT_PLAYER_IS_ATTACKING',   1);

INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_CE_GORGON_AURA_M2',      'PropertyName',    'TSOD_CE_GORGON_AURA_M2'),
    ('REQ_TSOD_CE_GORGON_AURA_M2',      'PropertyMinimum', '1');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_CE_GORGON_AURA_M2',         'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_CE_GORGON_AURA_M2_DEFENSE', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_CE_GORGON_AURA_M2', 'REQ_TSOD_CE_GORGON_AURA_M2'),
    ('REQSET_TSOD_CE_GORGON_AURA_M2_DEFENSE', 'REQ_TSOD_CE_GORGON_AURA_M2'),
    ('REQSET_TSOD_CE_GORGON_AURA_M2_DEFENSE', 'REQ_TSOD_CE_GORGON_IS_DEFENDING');

-- 4. Modifiers. Module 1: anti-air. Module 2: anti-air, sight and see-hidden; its heal (+35 per turn) sits on the receiver, so it never stacks.
-- The farm module and the dawn link carry no static modifier. The module 2 receivers read the aura property through their subject requirement sets.
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_CE_GORGON_MOD_COMBAT_ANTIAIR',          'MODIFIER_SINGLE_UNIT_ADJUST_ANTI_AIR_STRENGTH_MODIFIER', NULL),
    ('TSOD_CE_GORGON_MOD_SUPPORT_ANTIAIR',         'MODIFIER_SINGLE_UNIT_ADJUST_ANTI_AIR_STRENGTH_MODIFIER', NULL),
    ('TSOD_CE_GORGON_MOD_SUPPORT_SIGHT',           'MODIFIER_PLAYER_UNIT_ADJUST_SIGHT',      NULL),
    ('TSOD_CE_GORGON_MOD_SUPPORT_SEE_HIDDEN',      'MODIFIER_PLAYER_UNIT_ADJUST_SEE_HIDDEN', NULL),
    ('TSOD_CE_GORGON_AURA_M1_STRENGTH',            'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',   NULL),
    ('TSOD_CE_GORGON_AURA_M1_AIR_STRENGTH',        'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',   NULL),
    ('TSOD_CE_GORGON_AURA_M2_HEAL',                'MODIFIER_PLAYER_UNIT_ADJUST_HEAL_PER_TURN',    'REQSET_TSOD_CE_GORGON_AURA_M2'),
    ('TSOD_CE_GORGON_AURA_M2_HEAL_AFTER_ACTION',   'MODIFIER_PLAYER_UNIT_GRANT_HEAL_AFTER_ACTION', 'REQSET_TSOD_CE_GORGON_AURA_M2'),
    ('TSOD_CE_GORGON_AURA_RANGE_BONUS',            'MODIFIER_UNIT_ADJUST_ATTACK_RANGE',      NULL),
    ('TSOD_CE_GORGON_AURA_M2_DEFENSE_STRENGTH',    'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',   'REQSET_TSOD_CE_GORGON_AURA_M2_DEFENSE'),
    ('TSOD_CE_GORGON_GRANT_AURA_M2',               'MODIFIER_PLAYER_UNITS_GRANT_ABILITY',    NULL),
    ('TSOD_CE_GORGON_GRANT_AURA_M2_DEFENSE',       'MODIFIER_PLAYER_UNITS_GRANT_ABILITY',    NULL);

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_CE_GORGON_MOD_COMBAT_ANTIAIR',          'Amount',      '15'),
    ('TSOD_CE_GORGON_MOD_SUPPORT_ANTIAIR',         'Amount',      '25'),
    ('TSOD_CE_GORGON_MOD_SUPPORT_SIGHT',           'Amount',      '2'),
    ('TSOD_CE_GORGON_MOD_SUPPORT_SEE_HIDDEN',      'SeeHidden',   '1'),
    ('TSOD_CE_GORGON_AURA_M1_STRENGTH',            'Amount',      '5'),
    ('TSOD_CE_GORGON_AURA_M1_AIR_STRENGTH',        'Amount',      '5'),
    ('TSOD_CE_GORGON_AURA_M2_DEFENSE_STRENGTH',    'Amount',      '5'),
    ('TSOD_CE_GORGON_AURA_M2_HEAL',                'Amount',      '35'),
    ('TSOD_CE_GORGON_AURA_M2_HEAL',                'Type',        'ALL'),
    ('TSOD_CE_GORGON_AURA_RANGE_BONUS',            'Amount',      '1'),
    ('TSOD_CE_GORGON_GRANT_AURA_M2',               'AbilityType', 'ABILITY_TSOD_CE_GORGON_AURA_M2'),
    ('TSOD_CE_GORGON_GRANT_AURA_M2_DEFENSE',       'AbilityType', 'ABILITY_TSOD_CE_GORGON_AURA_M2_DEFENSE');

INSERT INTO ModifierStrings (ModifierId, Context, Text) VALUES
    ('TSOD_CE_GORGON_AURA_M1_STRENGTH',         'Preview', 'LOC_TSOD_CE_GORGON_AURA_M1_MODIFIER'),
    ('TSOD_CE_GORGON_AURA_M1_AIR_STRENGTH',     'Preview', 'LOC_TSOD_CE_GORGON_AURA_M1_AIR_MODIFIER'),
    ('TSOD_CE_GORGON_AURA_M2_DEFENSE_STRENGTH', 'Preview', 'LOC_TSOD_CE_GORGON_AURA_M2_DEFENSE_MODIFIER');

INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) VALUES
    ('ABILITY_TSOD_CE_GORGON_MOD_COMBAT',  'TSOD_CE_GORGON_MOD_COMBAT_ANTIAIR'),
    ('ABILITY_TSOD_CE_GORGON_MOD_SUPPORT', 'TSOD_CE_GORGON_MOD_SUPPORT_ANTIAIR'),
    ('ABILITY_TSOD_CE_GORGON_MOD_SUPPORT', 'TSOD_CE_GORGON_MOD_SUPPORT_SIGHT'),
    ('ABILITY_TSOD_CE_GORGON_MOD_SUPPORT', 'TSOD_CE_GORGON_MOD_SUPPORT_SEE_HIDDEN'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1',     'TSOD_CE_GORGON_AURA_M1_STRENGTH'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M1_AIR', 'TSOD_CE_GORGON_AURA_M1_AIR_STRENGTH'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2',     'TSOD_CE_GORGON_AURA_M2_HEAL'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2',     'TSOD_CE_GORGON_AURA_M2_HEAL_AFTER_ACTION'),
    ('ABILITY_TSOD_CE_GORGON_AURA_RANGE',  'TSOD_CE_GORGON_AURA_RANGE_BONUS'),
    ('ABILITY_TSOD_CE_GORGON_AURA_M2_DEFENSE', 'TSOD_CE_GORGON_AURA_M2_DEFENSE_STRENGTH');

-- 5. The Cecil trait grants the two module 2 receivers to every unit of its owner, so no other civilization's unit can read the aura plots.
-- The module 1 receivers are not granted: only the script switches them on, and it only touches the owner's units.
INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES
    ('TRAIT_UNIT_TSOD_GORGON_PLATFORM', 'TSOD_CE_GORGON_GRANT_AURA_M2'),
    ('TRAIT_UNIT_TSOD_GORGON_PLATFORM', 'TSOD_CE_GORGON_GRANT_AURA_M2_DEFENSE');

-- The official observer +1 outlives a deleted observer until the siege unit moves, so a script +1 beside it would read +2: Cecil is taken out of
-- the official set and Scripts/TsoDCE_Gorgon.lua gives its observer and aura +1 as one ability.
-- PLAYER_HAS_CIVILIZATION_OR_LEADER_TRAIT is never met here (measured: Inverse is always true); PLAYER_TYPE_MATCHES reads the unit's owner.
INSERT INTO Requirements (RequirementId, RequirementType, Inverse) VALUES
    ('REQ_TSOD_CE_GORGON_NOT_CECIL', 'REQUIREMENT_PLAYER_TYPE_MATCHES', 1);

INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_CE_GORGON_NOT_CECIL', 'CivilizationType', 'CIVILIZATION_TSOD_CECIL_EMPIRE');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('RANGE_BONUS_REQUIREMENTS', 'REQ_TSOD_CE_GORGON_NOT_CECIL');

-- 6. Project 115 (#82): Dawn of the Mortal World.
-- ABILITY_TSOD_CE_GORGON_DAWN_LINKED (already declared Inactive=1 above) grants +1 AirSlot (verified variant B from #81 Step 0).
-- Three binary bit abilities carry +1/+2/+4 Combat Strength for CLASS_AIRCRAFT and CLASS_SIEGE (= floor(min(active, 12) / 2), max +6).
UPDATE UnitAbilities
SET Name = 'LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_NAME',
    Description = 'LOC_ABILITY_TSOD_CE_GORGON_DAWN_LINKED_DESCRIPTION'
WHERE UnitAbilityType = 'ABILITY_TSOD_CE_GORGON_DAWN_LINKED';

INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_CE_GORGON_DAWN_AIR_SLOT', 'MODIFIER_PLAYER_UNIT_GRANT_AIR_SLOTS');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_CE_GORGON_DAWN_AIR_SLOT', 'Amount', '1');

INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) VALUES
    ('ABILITY_TSOD_CE_GORGON_DAWN_LINKED', 'TSOD_CE_GORGON_DAWN_AIR_SLOT');

INSERT INTO Types (Type, Kind) VALUES
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_0', 'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_1', 'KIND_ABILITY'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_2', 'KIND_ABILITY');

INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive) VALUES
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_0', NULL, NULL, 1),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_1', NULL, NULL, 1),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_2', NULL, NULL, 1);

INSERT INTO TypeTags (Type, Tag) VALUES
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_0', 'CLASS_AIRCRAFT'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_0', 'CLASS_SIEGE'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_1', 'CLASS_AIRCRAFT'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_1', 'CLASS_SIEGE'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_2', 'CLASS_AIRCRAFT'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_2', 'CLASS_SIEGE');

INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_CE_GORGON_FLEET_STR_0_BONUS', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH'),
    ('TSOD_CE_GORGON_FLEET_STR_1_BONUS', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH'),
    ('TSOD_CE_GORGON_FLEET_STR_2_BONUS', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_CE_GORGON_FLEET_STR_0_BONUS', 'Amount', '1'),
    ('TSOD_CE_GORGON_FLEET_STR_1_BONUS', 'Amount', '2'),
    ('TSOD_CE_GORGON_FLEET_STR_2_BONUS', 'Amount', '4');

INSERT INTO ModifierStrings (ModifierId, Context, Text) VALUES
    ('TSOD_CE_GORGON_FLEET_STR_0_BONUS', 'Preview', 'LOC_TSOD_CE_GORGON_FLEET_STR_MODIFIER'),
    ('TSOD_CE_GORGON_FLEET_STR_1_BONUS', 'Preview', 'LOC_TSOD_CE_GORGON_FLEET_STR_MODIFIER'),
    ('TSOD_CE_GORGON_FLEET_STR_2_BONUS', 'Preview', 'LOC_TSOD_CE_GORGON_FLEET_STR_MODIFIER');

INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) VALUES
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_0', 'TSOD_CE_GORGON_FLEET_STR_0_BONUS'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_1', 'TSOD_CE_GORGON_FLEET_STR_1_BONUS'),
    ('ABILITY_TSOD_CE_GORGON_FLEET_STR_2', 'TSOD_CE_GORGON_FLEET_STR_2_BONUS');
