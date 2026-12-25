-- Mithril Dragon Envoy and Pureblood Dragon: the two unique units, the dragon class tag, the form, era and Enhancer abilities, the first-built moment.
-- Form switching, era steps and the Enhancer are run by Scripts/TsoDTL_Dragon.lua; every ability below is Inactive and the script grants it.
-- FORM_MODE 'TYPE' (the default): the Envoy is trained, and the form switch swaps it for the Dragon, which cannot be trained. FORM_MODE 'ABILITY'
-- uses the Dragon unit alone, so its CanTrain must be 1 there. Parameters (docs/balance-analysis.md section 6) are at the rows that hold them.

-- 1. The two units. Both unlock with Currency, like the Mithril Vault whose branches the Envoy opens, and cost a Knight.
CREATE TEMPORARY TABLE TsoDTL_DragonUnits (UnitType TEXT);
INSERT INTO TsoDTL_DragonUnits VALUES ('UNIT_TSOD_TALRONDE_MITHRIL_ENVOY'), ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON');

INSERT INTO Types (Type, Kind)
SELECT UnitType, 'KIND_UNIT' FROM TsoDTL_DragonUnits UNION ALL SELECT 'TRAIT_CIVILIZATION_' || UnitType, 'KIND_TRAIT' FROM TsoDTL_DragonUnits;
INSERT INTO Traits (TraitType, Name, Description)
SELECT 'TRAIT_CIVILIZATION_' || UnitType, 'LOC_' || UnitType || '_NAME', 'LOC_' || UnitType || '_DESCRIPTION' FROM TsoDTL_DragonUnits ORDER BY rowid;
INSERT INTO CivilizationTraits (CivilizationType, TraitType)
SELECT 'CIVILIZATION_TSOD_TALRONDE', 'TRAIT_CIVILIZATION_' || UnitType FROM TsoDTL_DragonUnits ORDER BY rowid;
DROP TABLE TsoDTL_DragonUnits;

-- Envoy: civilian, upkeep 1, trained. Dragon: not trained (CanTrain 0, it comes from the form switch), the Knight's upkeep, 3 moves (+2 from the Dragon
-- form ability), melee promotions, the Warrior's Combat + CS_DRAGON_DELTA = 8. Each type pays its own upkeep, so a switch needs no refund.
INSERT INTO Units
    (UnitType, Name, Description, TraitType, Cost, Maintenance, BaseMoves, BaseSightRange, ZoneOfControl, CanCapture,
     Domain, Combat, FormationClass, PromotionClass, AdvisorType, PrereqTech, CanTrain, MustPurchase, PurchaseYield)
SELECT 'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY', 'LOC_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY_NAME', 'LOC_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY_DESCRIPTION',
       'TRAIT_CIVILIZATION_UNIT_TSOD_TALRONDE_MITHRIL_ENVOY', Cost, 1, 3, 2, 0, 0,
       'DOMAIN_LAND', 0, 'FORMATION_CLASS_CIVILIAN', NULL, 'ADVISOR_GENERIC', 'TECH_CURRENCY', 1, 0, 'YIELD_GOLD'
FROM Units WHERE UnitType = 'UNIT_KNIGHT'
UNION ALL
SELECT 'UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 'LOC_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_NAME', 'LOC_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON_DESCRIPTION',
       'TRAIT_CIVILIZATION_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', Cost, Maintenance, 3, 3, 1, 1,
       'DOMAIN_LAND', (SELECT Combat FROM Units WHERE UnitType = 'UNIT_WARRIOR') + 8, 'FORMATION_CLASS_LAND_COMBAT', 'PROMOTION_CLASS_MELEE',
       'ADVISOR_CONQUEST', 'TECH_CURRENCY', 0, 0, 'YIELD_GOLD'
FROM Units WHERE UnitType = 'UNIT_KNIGHT';

INSERT INTO Units_XP2 (UnitType, CanEarnExperience, CanFormMilitaryFormation) VALUES
    ('UNIT_TSOD_TALRONDE_MITHRIL_ENVOY',    0, 0),
    ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 1, 1);
INSERT INTO UnitAiInfos (UnitType, AiType) VALUES
    ('UNIT_TSOD_TALRONDE_MITHRIL_ENVOY',    'UNITTYPE_CIVILIAN'),
    ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 'UNITAI_COMBAT'),
    ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 'UNITTYPE_LAND_COMBAT'),
    ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 'UNITTYPE_MELEE');
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture) VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_UNIT', 'MOMENT_DATA_UNIT', 'UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 'MOMENT_UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON');

-- The tag is shared by the Dragon unit and its abilities, which lets the script grant the Inactive abilities to that unit.
INSERT INTO Tags (Tag, Vocabulary) VALUES ('CLASS_TSOD_TALRONDE_DRAGON', 'ABILITY_CLASS');
INSERT INTO TypeTags (Type, Tag) VALUES
    ('UNIT_TSOD_TALRONDE_MITHRIL_ENVOY',    'CLASS_LANDCIVILIAN'),
    ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 'CLASS_MELEE'),
    ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON', 'CLASS_TSOD_TALRONDE_DRAGON');

-- 2. The abilities: one row per modifier; the abilities themselves follow from the rows.
CREATE TEMPORARY TABLE TsoDTL_DragonAbilities (AbilityType TEXT, ModifierId TEXT, ModifierType TEXT, Argument TEXT, Value TEXT);

-- FORM_DRAGON, on every Dragon unit: no terrain cost of any kind (the official Ignore-terrain ability) and +2 movement.
-- FORM_ENVOY is for FORM_MODE 'ABILITY' only, where the Dragon unit holds one of the two at a time (the script swaps them): no attack, foreign land open
-- (the official Archaeologist and religious-unit modifiers). In 'TYPE' mode the Envoy is a civilian unit and needs neither.
INSERT INTO TsoDTL_DragonAbilities VALUES
    ('ABILITY_TSOD_TALRONDE_DRAGON_FORM_ENVOY',  'TSOD_TALRONDE_DRAGON_ENVOY_NO_ATTACK',     'MODIFIER_PLAYER_UNIT_ADJUST_CANNOT_ATTACK',       'Disable', '1'),
    ('ABILITY_TSOD_TALRONDE_DRAGON_FORM_ENVOY',  'TSOD_TALRONDE_DRAGON_ENVOY_ENTER_LANDS',   'MODIFIER_PLAYER_UNIT_ADJUST_ENTER_FOREIGN_LANDS', 'Enter',   '1'),
    ('ABILITY_TSOD_TALRONDE_DRAGON_FORM_DRAGON', 'TSOD_TALRONDE_DRAGON_FORM_IGNORE_TERRAIN', 'MODIFIER_PLAYER_UNIT_ADJUST_IGNORE_TERRAIN_COST', 'Ignore',  '1'),
    ('ABILITY_TSOD_TALRONDE_DRAGON_FORM_DRAGON', 'TSOD_TALRONDE_DRAGON_FORM_MOVE',           'MODIFIER_PLAYER_UNIT_ADJUST_MOVEMENT',            'Amount',  '2');

-- Era steps (docs/impl-plan.md section 2.7): strength = the benchmark melee unit's Combat + the unit's delta over the Warrior. Each step adds the gap
-- between two benchmark rows, so the active steps sum to benchmark(era) - Warrior. Atomic and Future have no benchmark and add no step.
-- TsoDTL_Rite.sql copies these steps for the monsters.
INSERT INTO TsoDTL_DragonAbilities
WITH Steps(Era, PrevUnit, NextUnit) AS (VALUES
    ('CLASSICAL',   'UNIT_WARRIOR',       'UNIT_SWORDSMAN'),
    ('MEDIEVAL',    'UNIT_SWORDSMAN',     'UNIT_MAN_AT_ARMS'),
    ('RENAISSANCE', 'UNIT_MAN_AT_ARMS',   'UNIT_MUSKETMAN'),
    ('INDUSTRIAL',  'UNIT_MUSKETMAN',     'UNIT_LINE_INFANTRY'),
    ('MODERN',      'UNIT_LINE_INFANTRY', 'UNIT_INFANTRY'),
    ('INFORMATION', 'UNIT_INFANTRY',      'UNIT_MECHANIZED_INFANTRY'))
SELECT 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_' || Era, 'TSOD_TALRONDE_DRAGON_ERA_' || Era || '_STRENGTH',
       'MODIFIER_UNIT_ADJUST_BASE_COMBAT_STRENGTH', 'Amount', hi.Combat - lo.Combat
FROM Steps JOIN Units AS lo ON lo.UnitType = PrevUnit JOIN Units AS hi ON hi.UnitType = NextUnit ORDER BY hi.Combat;

-- The Enhancer, on units the script marks while it lasts: STIM_CS = 7 (a combat modifier, so the combat preview lists it) and STIM_MOVE = 1.
INSERT INTO TsoDTL_DragonAbilities VALUES
    ('ABILITY_TSOD_TALRONDE_STIMULANT', 'TSOD_TALRONDE_STIM_STRENGTH', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'Amount', '7'),
    ('ABILITY_TSOD_TALRONDE_STIMULANT', 'TSOD_TALRONDE_STIM_MOVE',     'MODIFIER_PLAYER_UNIT_ADJUST_MOVEMENT', 'Amount', '1');
INSERT INTO ModifierStrings (ModifierId, Context, Text) VALUES
    ('TSOD_TALRONDE_STIM_STRENGTH', 'Preview', 'LOC_ABILITY_TSOD_TALRONDE_STIMULANT_PREVIEW');

INSERT INTO Types (Type, Kind) SELECT DISTINCT AbilityType, 'KIND_ABILITY' FROM TsoDTL_DragonAbilities;
INSERT INTO TypeTags (Type, Tag) SELECT DISTINCT AbilityType, 'CLASS_TSOD_TALRONDE_DRAGON' FROM TsoDTL_DragonAbilities;
-- The era steps have no name and description, so the unit panel does not list them.
INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive)
SELECT AbilityType, CASE WHEN AbilityType NOT GLOB '*_ERA_*' THEN 'LOC_' || AbilityType || '_NAME' END,
       CASE WHEN AbilityType NOT GLOB '*_ERA_*' THEN 'LOC_' || AbilityType || '_DESCRIPTION' END, 1
FROM TsoDTL_DragonAbilities GROUP BY AbilityType ORDER BY MIN(rowid);
INSERT INTO Modifiers (ModifierId, ModifierType) SELECT ModifierId, ModifierType FROM TsoDTL_DragonAbilities;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT ModifierId, Argument, Value FROM TsoDTL_DragonAbilities UNION ALL SELECT 'TSOD_TALRONDE_DRAGON_FORM_IGNORE_TERRAIN', 'Type', 'ALL';
INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) SELECT AbilityType, ModifierId FROM TsoDTL_DragonAbilities;
DROP TABLE TsoDTL_DragonAbilities;
