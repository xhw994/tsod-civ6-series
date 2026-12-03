-- WP6 Star Temple: the unit, its two growth steps, the Refit project that grants it once, and the 5/10/15% faith carriers. Rules are in Scripts/TsoDSE_StarTemple.lua.
-- Needs TsoDSE_Civilization.sql (civ trait, civilization row) and TsoDSE_District.sql (Ancestral Grove district) loaded first.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('UNIT_TSOD_SILVER_STAR_TEMPLE',                      'KIND_UNIT'),
    ('TRAIT_CIVILIZATION_UNIT_TSOD_SILVER_STAR_TEMPLE',   'KIND_TRAIT'),
    ('ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS',             'KIND_ABILITY'),
    ('ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS',         'KIND_ABILITY'),
    ('PROJECT_TSOD_SILVER_REFIT_TEMPLE',                  'KIND_PROJECT'),
    ('MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_TEMPLE',  'KIND_MODIFIER'),
    ('WMD_TSOD_SILVER_STAR_FALL',                         'KIND_WMD'),
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5',               'KIND_BUILDING'),
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10',              'KIND_BUILDING'),
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15',              'KIND_BUILDING');

-- 2. Unit trait, then the unit. CanTrain=0 and no PurchaseYield: the only way in is the Refit project, which Lua turns into one unit.
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_CIVILIZATION_UNIT_TSOD_SILVER_STAR_TEMPLE',
     'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_NAME',
     'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_DESCRIPTION');

INSERT INTO CivilizationTraits (CivilizationType, TraitType)
VALUES
    ('CIVILIZATION_TSOD_SILVER_EMPIRE', 'TRAIT_CIVILIZATION_UNIT_TSOD_SILVER_STAR_TEMPLE');

-- Plain ranged attack (not bombard): melee 50 is the Combat column, ranged 60 is RangedCombat. Cost/PrereqTech are inert with CanTrain=0.
INSERT INTO Units
    (UnitType, Name, Description, TraitType, Cost, Maintenance, BaseMoves, BaseSightRange, ZoneOfControl,
     Domain, Combat, RangedCombat, Range, FormationClass, PromotionClass, AdvisorType, CanTrain, MustPurchase, WMDCapable)
VALUES
    ('UNIT_TSOD_SILVER_STAR_TEMPLE',
     'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_NAME',
     'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_DESCRIPTION',
     'TRAIT_CIVILIZATION_UNIT_TSOD_SILVER_STAR_TEMPLE',
     500, 6, 1, 3, 0,
     'DOMAIN_LAND', 50, 60, 2, 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_RANGED', 'ADVISOR_CONQUEST', 0, 0, 1);

-- One giant platform must not join a corps or army (the Giant Death Robot has the same row).
INSERT INTO Units_XP2 (UnitType, CanFormMilitaryFormation)
VALUES
    ('UNIT_TSOD_SILVER_STAR_TEMPLE', 0);

INSERT INTO UnitAiInfos (UnitType, AiType)
VALUES
    ('UNIT_TSOD_SILVER_STAR_TEMPLE', 'UNITAI_COMBAT'),
    ('UNIT_TSOD_SILVER_STAR_TEMPLE', 'UNITTYPE_RANGED'),
    ('UNIT_TSOD_SILVER_STAR_TEMPLE', 'UNITTYPE_LAND_COMBAT');

-- Illustration of the first-unique-unit moment.
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
VALUES ('MOMENT_ILLUSTRATION_UNIQUE_UNIT', 'MOMENT_DATA_UNIT', 'UNIT_TSOD_SILVER_STAR_TEMPLE', 'MOMENT_UNIT_TSOD_SILVER_STAR_TEMPLE');

-- 3. Tags: the unit class tag keeps the two growth abilities on this unit only, and gives it the Helicopter's two movement abilities.
-- With 1 movement point the floating temple could not enter woods, rainforest or hills at all; mountains and water stay closed to it.
INSERT INTO Tags (Tag, Vocabulary)
VALUES
    ('CLASS_TSOD_SILVER_STAR_TEMPLE', 'ABILITY_CLASS');

INSERT INTO TypeTags (Type, Tag)
VALUES
    ('UNIT_TSOD_SILVER_STAR_TEMPLE',              'CLASS_RANGED'),
    ('UNIT_TSOD_SILVER_STAR_TEMPLE',              'CLASS_TSOD_SILVER_STAR_TEMPLE'),
    ('ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS',     'CLASS_TSOD_SILVER_STAR_TEMPLE'),
    ('ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS', 'CLASS_TSOD_SILVER_STAR_TEMPLE'),
    ('ABILITY_IGNORE_TERRAIN_COST',               'CLASS_TSOD_SILVER_STAR_TEMPLE'),
    ('ABILITY_IGNORE_CROSSING_RIVERS_COST',       'CLASS_TSOD_SILVER_STAR_TEMPLE');

-- 4. Growth 50/60 -> 70/85 (Ballistics) -> 100/90 (Advanced Ballistics), melee/ranged; the trait grants each Inactive ability once the tech is known.
-- Base-strength modifiers move only the melee number, so ranged growth is a combat-strength modifier while attacking at range (Typhon Battle Mage, in game).
INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive)
VALUES
    ('ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS',
     'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_NAME',
     'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_DESCRIPTION', 1),
    ('ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS',
     'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_NAME',
     'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_DESCRIPTION', 1);

INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId)
VALUES
    ('ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS',     'TSOD_SILVER_TEMPLE_BALLISTICS_MELEE'),
    ('ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS',     'TSOD_SILVER_TEMPLE_BALLISTICS_RANGED'),
    ('ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS', 'TSOD_SILVER_TEMPLE_ADV_BALLISTICS_MELEE'),
    ('ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS', 'TSOD_SILVER_TEMPLE_ADV_BALLISTICS_RANGED');

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_SILVER_PLAYER_HAS_BALLISTICS',     'REQUIREMENT_PLAYER_HAS_TECHNOLOGY'),
    ('REQ_TSOD_SILVER_PLAYER_HAS_ADV_BALLISTICS', 'REQUIREMENT_PLAYER_HAS_TECHNOLOGY'),
    ('REQ_TSOD_SILVER_TEMPLE_IS_ATTACKING',       'REQUIREMENT_PLAYER_IS_ATTACKING'),
    ('REQ_TSOD_SILVER_TEMPLE_COMBAT_IS_RANGED',   'REQUIREMENT_COMBAT_TYPE_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_SILVER_PLAYER_HAS_BALLISTICS',     'TechnologyType', 'TECH_BALLISTICS'),
    ('REQ_TSOD_SILVER_PLAYER_HAS_ADV_BALLISTICS', 'TechnologyType', 'TECH_ADVANCED_BALLISTICS'),
    ('REQ_TSOD_SILVER_TEMPLE_COMBAT_IS_RANGED',   'CombatType',     'COMBAT_RANGED');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_SILVER_PLAYER_HAS_BALLISTICS',     'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_SILVER_PLAYER_HAS_ADV_BALLISTICS', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_SILVER_TEMPLE_RANGED_ATTACK',      'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_SILVER_PLAYER_HAS_BALLISTICS',     'REQ_TSOD_SILVER_PLAYER_HAS_BALLISTICS'),
    ('REQSET_TSOD_SILVER_PLAYER_HAS_ADV_BALLISTICS', 'REQ_TSOD_SILVER_PLAYER_HAS_ADV_BALLISTICS'),
    ('REQSET_TSOD_SILVER_TEMPLE_RANGED_ATTACK',      'REQ_TSOD_SILVER_TEMPLE_IS_ATTACKING'),
    ('REQSET_TSOD_SILVER_TEMPLE_RANGED_ATTACK',      'REQ_TSOD_SILVER_TEMPLE_COMBAT_IS_RANGED');

INSERT INTO Modifiers (ModifierId, ModifierType, OwnerRequirementSetId, SubjectRequirementSetId)
VALUES
    ('TSOD_SILVER_TEMPLE_GRANT_BALLISTICS',     'MODIFIER_PLAYER_UNITS_GRANT_ABILITY',  'REQSET_TSOD_SILVER_PLAYER_HAS_BALLISTICS',     NULL),
    ('TSOD_SILVER_TEMPLE_GRANT_ADV_BALLISTICS', 'MODIFIER_PLAYER_UNITS_GRANT_ABILITY',  'REQSET_TSOD_SILVER_PLAYER_HAS_ADV_BALLISTICS', NULL),
    ('TSOD_SILVER_TEMPLE_BALLISTICS_MELEE',     'MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH', NULL, NULL),
    ('TSOD_SILVER_TEMPLE_BALLISTICS_RANGED',    'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',      NULL, 'REQSET_TSOD_SILVER_TEMPLE_RANGED_ATTACK'),
    ('TSOD_SILVER_TEMPLE_ADV_BALLISTICS_MELEE', 'MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH', NULL, NULL),
    ('TSOD_SILVER_TEMPLE_ADV_BALLISTICS_RANGED','MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',      NULL, 'REQSET_TSOD_SILVER_TEMPLE_RANGED_ATTACK');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_TEMPLE_GRANT_BALLISTICS',      'AbilityType', 'ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS'),
    ('TSOD_SILVER_TEMPLE_GRANT_ADV_BALLISTICS',  'AbilityType', 'ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS'),
    ('TSOD_SILVER_TEMPLE_BALLISTICS_MELEE',      'Amount', '20'),
    ('TSOD_SILVER_TEMPLE_BALLISTICS_RANGED',     'Amount', '25'),
    ('TSOD_SILVER_TEMPLE_ADV_BALLISTICS_MELEE',  'Amount', '30'),
    ('TSOD_SILVER_TEMPLE_ADV_BALLISTICS_RANGED', 'Amount', '5');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_CIVILIZATION_UNIT_TSOD_SILVER_STAR_TEMPLE', 'TSOD_SILVER_TEMPLE_GRANT_BALLISTICS'),
    ('TRAIT_CIVILIZATION_UNIT_TSOD_SILVER_STAR_TEMPLE', 'TSOD_SILVER_TEMPLE_GRANT_ADV_BALLISTICS');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_SILVER_TEMPLE_BALLISTICS_RANGED',     'Preview', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_BALLISTICS_PREVIEW'),
    ('TSOD_SILVER_TEMPLE_ADV_BALLISTICS_RANGED', 'Preview', 'LOC_ABILITY_TSOD_SILVER_TEMPLE_ADV_BALLISTICS_PREVIEW');

-- 5. Refit project: fixed 500, once per player (MaxPlayerInstances=1; the Lua state is the second guard). Opened by the civ trait once Machinery is known.
-- No PrereqTech: the project would show on every civ's tech tree (Projects has no TraitType), so the tech is a requirement on the unlock modifier instead.
INSERT INTO Projects
    (ProjectType, Name, ShortName, Description, Cost, CostProgressionModel, CostProgressionParam1,
     AdvisorType, MaxPlayerInstances, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_SILVER_REFIT_TEMPLE',
     'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_NAME',
     'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_SHORT_NAME',
     'LOC_PROJECT_TSOD_SILVER_REFIT_TEMPLE_DESCRIPTION',
     500, 'NO_PROGRESSION_MODEL', 0,
     'ADVISOR_CONQUEST', 1, 1);

INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType)
VALUES
    ('MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_TEMPLE', 'COLLECTION_OWNER', 'EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY');

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_SILVER_HAS_MACHINERY', 'REQUIREMENT_PLAYER_HAS_TECHNOLOGY');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_SILVER_HAS_MACHINERY', 'TechnologyType', 'TECH_MACHINERY');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_SILVER_HAS_MACHINERY', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_SILVER_HAS_MACHINERY', 'REQ_TSOD_SILVER_HAS_MACHINERY');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_SILVER_REFIT_TEMPLE_ALLOW', 'MODIFIER_PLAYER_ALLOW_PROJECT_TSOD_SILVER_TEMPLE', 'REQSET_TSOD_SILVER_HAS_MACHINERY');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_REFIT_TEMPLE_ALLOW', 'ProjectType', 'PROJECT_TSOD_SILVER_REFIT_TEMPLE');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE', 'TSOD_SILVER_REFIT_TEMPLE_ALLOW');

-- 6. Faith +5% / +10% / +15% while the temple lives (repair stage 1 / 2 / 3), in cities with a finished Ancestral Grove: one internal building per stage,
-- of which Lua keeps exactly the current one in the owner's capital (none when the temple is gone).
INSERT INTO Buildings (BuildingType, Name, Cost, PrereqDistrict, InternalOnly)
VALUES
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5',  'LOC_BUILDING_TSOD_SILVER_TEMPLE_ALIVE_NAME', 1, 'DISTRICT_CITY_CENTER', 1),
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10', 'LOC_BUILDING_TSOD_SILVER_TEMPLE_ALIVE_NAME', 1, 'DISTRICT_CITY_CENTER', 1),
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15', 'LOC_BUILDING_TSOD_SILVER_TEMPLE_ALIVE_NAME', 1, 'DISTRICT_CITY_CENTER', 1);

INSERT INTO CivilopediaPageExcludes (SectionId, PageId)
VALUES
    ('BUILDINGS', 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5'),
    ('BUILDINGS', 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10'),
    ('BUILDINGS', 'BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_SILVER_TEMPLE_FAITH_5',  'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER', 'REQSET_TSOD_SILVER_CITY_HAS_GROVE'),
    ('TSOD_SILVER_TEMPLE_FAITH_10', 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER', 'REQSET_TSOD_SILVER_CITY_HAS_GROVE'),
    ('TSOD_SILVER_TEMPLE_FAITH_15', 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER', 'REQSET_TSOD_SILVER_CITY_HAS_GROVE');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_TEMPLE_FAITH_5',  'YieldType', 'YIELD_FAITH'),
    ('TSOD_SILVER_TEMPLE_FAITH_5',  'Amount',    '5'),
    ('TSOD_SILVER_TEMPLE_FAITH_10', 'YieldType', 'YIELD_FAITH'),
    ('TSOD_SILVER_TEMPLE_FAITH_10', 'Amount',    '10'),
    ('TSOD_SILVER_TEMPLE_FAITH_15', 'YieldType', 'YIELD_FAITH'),
    ('TSOD_SILVER_TEMPLE_FAITH_15', 'Amount',    '15');

INSERT INTO BuildingModifiers (BuildingType, ModifierId)
VALUES
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_5',  'TSOD_SILVER_TEMPLE_FAITH_5'),
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_10', 'TSOD_SILVER_TEMPLE_FAITH_10'),
    ('BUILDING_TSOD_SILVER_TEMPLE_ALIVE_15', 'TSOD_SILVER_TEMPLE_FAITH_15');

-- 7. The crash weapon (Twilight of the Stars): a one-tile special WMD with no fallout. Weapon stock is 0 except during a crash:
-- Lua adds one weapon when the crash starts and removes it afterwards (Scripts/TsoDSE_Commands.lua). Values copy Typhon's Annihilation Scar
-- (WMD_TSOD_ANNIHILATION_SCAR) except that it also hits improvements, routes and population, and ICBMStrikeRange 1 lets the temple strike its own tile.
INSERT INTO WMDs
    (WeaponType, Name, BlastRadius, FalloutDuration, AffectPopulation, AffectImprovements, AffectBuildings,
     AffectUnits, AffectResources, AffectRoutes, ICBMStrikeRange, Maintenance)
VALUES
    ('WMD_TSOD_SILVER_STAR_FALL', 'LOC_WMD_TSOD_SILVER_STAR_FALL_NAME', 1, 0, 1, 1, 1, 1, 0, 1, 1, 0);
