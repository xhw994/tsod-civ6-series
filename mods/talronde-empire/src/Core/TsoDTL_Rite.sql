-- Coming-of-Age Ceremony: the national project and its unlock, the monsters and Boss phases, the Ordeal abilities, the end-game burst, moment carriers.
-- Rules (start, blackout, waves, Boss phases, end) and the other parameters (docs/balance-analysis.md section 6) are in Scripts/TsoDTL_Rite.lua.
-- Every ability below is Inactive: the script grants them, except the Discipline offset, which the policy grants.

-- 1. The project and its unlock.
INSERT INTO Types (Type, Kind) VALUES
    ('PROJECT_TSOD_TALRONDE_COMING_OF_AGE',         'KIND_PROJECT'),
    ('MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT', 'KIND_MODIFIER');

-- No PrereqTech: Projects has no trait column, so a tech there would list the project in every civilization's tech tree. The unlock modifier requires it.
-- MaxPlayerInstances 1 makes it a once-per-player national project. Cost matches the other series national project (the Silver Star Temple refit).
INSERT INTO Projects
    (ProjectType, Name, ShortName, Description, Cost, CostProgressionModel, CostProgressionParam1, AdvisorType, MaxPlayerInstances, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_TALRONDE_COMING_OF_AGE', 'LOC_PROJECT_TSOD_TALRONDE_COMING_OF_AGE_NAME', 'LOC_PROJECT_TSOD_TALRONDE_COMING_OF_AGE_SHORT_NAME',
     'LOC_PROJECT_TSOD_TALRONDE_COMING_OF_AGE_DESCRIPTION', 500, 'NO_PROGRESSION_MODEL', 0, 'ADVISOR_CONQUEST', 1, 1);

-- The type makes a project available to its owner. Heragor's earlier unlock and the Sacred Festival belief reuse it by type string.
INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
    ('MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT', 'COLLECTION_OWNER', 'EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY');
INSERT INTO Requirements (RequirementId, RequirementType, Inverse) VALUES
    ('REQ_TSOD_TALRONDE_NOT_ENYA',           'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES', 1),
    ('REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH', 'REQUIREMENT_PLAYER_HAS_TECHNOLOGY',      0);
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_TALRONDE_NOT_ENYA',           'LeaderType',     'LEADER_TSOD_TALRONDE_ENYA'),
    ('REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH', 'TechnologyType', 'TECH_INDUSTRIALIZATION');
-- NOT_ENYA is the exclusion other packages combine with their own conditions; the UNLOCK set is the default gate.
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_TALRONDE_NOT_ENYA',             'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_COMING_OF_AGE_UNLOCK', 'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_TALRONDE_NOT_ENYA',             'REQ_TSOD_TALRONDE_NOT_ENYA'),
    ('REQSET_TSOD_TALRONDE_COMING_OF_AGE_UNLOCK', 'REQ_TSOD_TALRONDE_NOT_ENYA'),
    ('REQSET_TSOD_TALRONDE_COMING_OF_AGE_UNLOCK', 'REQ_TSOD_TALRONDE_COMING_OF_AGE_TECH');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_TALRONDE_COMING_OF_AGE_ALLOW', 'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT', 'REQSET_TSOD_TALRONDE_COMING_OF_AGE_UNLOCK');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES ('TSOD_TALRONDE_COMING_OF_AGE_ALLOW', 'ProjectType', 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE');
INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES ('TRAIT_CIVILIZATION_TSOD_TALRONDE', 'TSOD_TALRONDE_COMING_OF_AGE_ALLOW');

-- 2. The two monster types and three Boss phases: not trainable, no experience, cannot capture cities (a lost fight freezes the nation, it does not
-- end the game). Cost, moves, sight and base Combat are the Warrior's; the era steps of section 3 raise Combat to the era benchmark.
CREATE TEMPORARY TABLE TsoDTL_RiteUnits (UnitType TEXT);
INSERT INTO TsoDTL_RiteUnits VALUES
    ('UNIT_TSOD_TALRONDE_RAMPANT_GUARDIAN'), ('UNIT_TSOD_TALRONDE_ELEMENTAL_ABERRATION'),
    ('UNIT_TSOD_TALRONDE_DERANGED_DRAGON_1'), ('UNIT_TSOD_TALRONDE_DERANGED_DRAGON_2'), ('UNIT_TSOD_TALRONDE_DERANGED_DRAGON_3');

INSERT INTO Types (Type, Kind) SELECT UnitType, 'KIND_UNIT' FROM TsoDTL_RiteUnits;
INSERT INTO Units
    (UnitType, Name, Description, Cost, Maintenance, BaseMoves, BaseSightRange, ZoneOfControl, CanCapture, Domain, Combat, FormationClass,
     PromotionClass, AdvisorType, PrereqTech, CanTrain, MustPurchase, PurchaseYield)
SELECT u.UnitType, 'LOC_' || u.UnitType || '_NAME', 'LOC_' || u.UnitType || '_DESCRIPTION', w.Cost, 0, w.BaseMoves, w.BaseSightRange, 1, 0, 'DOMAIN_LAND',
       -- docs/balance-analysis.md section 6: BOSS_CS_DELTA = 19, MONSTER_CS_DELTA = 0
       w.Combat + CASE WHEN u.UnitType GLOB '*_DERANGED_DRAGON_*' THEN 19 ELSE 0 END,
       'FORMATION_CLASS_LAND_COMBAT', NULL, 'ADVISOR_CONQUEST', NULL, 0, 0, 'YIELD_GOLD'
FROM TsoDTL_RiteUnits AS u JOIN Units AS w ON w.UnitType = 'UNIT_WARRIOR' ORDER BY u.rowid;
INSERT INTO Units_XP2 (UnitType, CanEarnExperience, CanFormMilitaryFormation) SELECT UnitType, 0, 0 FROM TsoDTL_RiteUnits ORDER BY rowid;
INSERT INTO UnitAiInfos (UnitType, AiType)
WITH Roles(AiType) AS (VALUES ('UNITAI_COMBAT'), ('UNITTYPE_LAND_COMBAT'), ('UNITTYPE_MELEE'))
SELECT u.UnitType, AiType FROM TsoDTL_RiteUnits AS u, Roles ORDER BY u.rowid, AiType;

-- The tag is shared by the monsters, the Boss phases and their abilities, which lets the script grant the Inactive abilities to those units only.
INSERT INTO Tags (Tag, Vocabulary) VALUES ('CLASS_TSOD_TALRONDE_ORDEAL', 'ABILITY_CLASS');
INSERT INTO TypeTags (Type, Tag)
SELECT UnitType, 'CLASS_MELEE' FROM TsoDTL_RiteUnits UNION ALL SELECT UnitType, 'CLASS_TSOD_TALRONDE_ORDEAL' FROM TsoDTL_RiteUnits;
DROP TABLE TsoDTL_RiteUnits;

-- 3. Abilities.
-- ORDEAL marks a unit as a monster or a Boss phase: the script reads it to recognise a unit another player took over, and its text lists the immunities.
-- ORDEAL_WARD stops Heathen Conversion; the script grants it to an apostle while one stands beside a monster of a running ceremony.
CREATE TEMPORARY TABLE TsoDTL_RiteAbilities (AbilityType TEXT, Tag TEXT);
INSERT INTO TsoDTL_RiteAbilities VALUES
    ('ABILITY_TSOD_TALRONDE_ORDEAL',            'CLASS_TSOD_TALRONDE_ORDEAL'),
    ('ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET', 'CLASS_ALL_COMBAT_UNITS'),
    ('ABILITY_TSOD_TALRONDE_ORDEAL_WARD',       'CLASS_RELIGIOUS_SPREAD');
INSERT INTO Types (Type, Kind) SELECT AbilityType, 'KIND_ABILITY' FROM TsoDTL_RiteAbilities;
INSERT INTO TypeTags (Type, Tag) SELECT AbilityType, Tag FROM TsoDTL_RiteAbilities;
INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive)
SELECT AbilityType, 'LOC_' || AbilityType || '_NAME', 'LOC_' || AbilityType || '_DESCRIPTION', 1 FROM TsoDTL_RiteAbilities ORDER BY rowid;
DROP TABLE TsoDTL_RiteAbilities;

-- Immunity to the Discipline policy sits on the holder's side: the policy grants its combat units an ability that takes back the policy's own bonus
-- (the official amount, negated) against a barbarian Ordeal unit only.
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
    ('REQ_TSOD_TALRONDE_OPPONENT_IS_ORDEAL',    'REQUIREMENT_OPPONENT_UNIT_TAG_MATCHES'),
    ('REQ_TSOD_TALRONDE_OPPONENT_IS_BARBARIAN', 'REQUIREMENT_OPPONENT_IS_BARBARIAN');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES ('REQ_TSOD_TALRONDE_OPPONENT_IS_ORDEAL', 'Tag', 'CLASS_TSOD_TALRONDE_ORDEAL');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES ('REQSET_TSOD_TALRONDE_BARBARIAN_ORDEAL_OPPONENT', 'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_TALRONDE_BARBARIAN_ORDEAL_OPPONENT', 'REQ_TSOD_TALRONDE_OPPONENT_IS_ORDEAL'),
    ('REQSET_TSOD_TALRONDE_BARBARIAN_ORDEAL_OPPONENT', 'REQ_TSOD_TALRONDE_OPPONENT_IS_BARBARIAN');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET',    'MODIFIER_PLAYER_UNITS_GRANT_ABILITY',             NULL),
    ('TSOD_TALRONDE_DISCIPLINE_OFFSET_STRENGTH', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',            'REQSET_TSOD_TALRONDE_BARBARIAN_ORDEAL_OPPONENT'),
    ('TSOD_TALRONDE_ORDEAL_WARD_NO_CONVERSION',  'MODIFIER_PLAYER_UNIT_ADJUST_CONVERTS_BARBARIANS', NULL);
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET',   'AbilityType', 'ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET'),
    ('TSOD_TALRONDE_ORDEAL_WARD_NO_CONVERSION', 'Converts',    '0');
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT 'TSOD_TALRONDE_DISCIPLINE_OFFSET_STRENGTH', Name, -Value FROM ModifierArguments WHERE ModifierId = 'DISCIPLINE_BARBARIANCOMBAT' AND Name = 'Amount';
INSERT INTO ModifierStrings (ModifierId, Context, Text) VALUES
    ('TSOD_TALRONDE_DISCIPLINE_OFFSET_STRENGTH', 'Preview', 'LOC_ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET_PREVIEW');
INSERT INTO PolicyModifiers (PolicyType, ModifierId) VALUES ('POLICY_DISCIPLINE', 'TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET');
INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) VALUES
    ('ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET', 'TSOD_TALRONDE_DISCIPLINE_OFFSET_STRENGTH'),
    ('ABILITY_TSOD_TALRONDE_ORDEAL_WARD',       'TSOD_TALRONDE_ORDEAL_WARD_NO_CONVERSION');

-- Era steps ABILITY_TSOD_TALRONDE_ORDEAL_ERA_<Era>: copies of the Dragon's (TsoDTL_Dragon.sql, loaded before this file), so both follow the same benchmark
-- units.
INSERT INTO Types (Type, Kind) SELECT replace(Type, '_DRAGON_', '_ORDEAL_'), Kind FROM Types WHERE Type GLOB 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_*';
INSERT INTO TypeTags (Type, Tag)
SELECT replace(Type, '_DRAGON_', '_ORDEAL_'), 'CLASS_TSOD_TALRONDE_ORDEAL' FROM TypeTags WHERE Type GLOB 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_*';
INSERT INTO UnitAbilities (UnitAbilityType, Inactive)
SELECT replace(UnitAbilityType, '_DRAGON_', '_ORDEAL_'), Inactive FROM UnitAbilities
WHERE UnitAbilityType GLOB 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_*' ORDER BY rowid;
INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId)
SELECT replace(UnitAbilityType, '_DRAGON_', '_ORDEAL_'), replace(ModifierId, '_DRAGON_', '_ORDEAL_') FROM UnitAbilityModifiers
WHERE UnitAbilityType GLOB 'ABILITY_TSOD_TALRONDE_DRAGON_ERA_*';
INSERT INTO Modifiers (ModifierId, ModifierType)
SELECT replace(ModifierId, '_DRAGON_', '_ORDEAL_'), ModifierType FROM Modifiers WHERE ModifierId GLOB 'TSOD_TALRONDE_DRAGON_ERA_*';
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT replace(ModifierId, '_DRAGON_', '_ORDEAL_'), Name, Value FROM ModifierArguments WHERE ModifierId GLOB 'TSOD_TALRONDE_DRAGON_ERA_*';

-- 4. End-game burst: a permanent percentage of production and science in every city, sized by the sacrifice. The script attaches the bit modifiers
-- TSOD_TALRONDE_AWAKENING_<yield>_<percent> that add up to it (up to 127), each once and behind a property guard: a modifier cannot be detached.
CREATE TEMPORARY TABLE TsoDTL_RiteBurst (ModifierId TEXT, YieldType TEXT, Amount INTEGER);
INSERT INTO TsoDTL_RiteBurst
WITH Yields(Yield) AS (VALUES ('PRODUCTION'), ('SCIENCE')), Bits(Amount) AS (VALUES (1), (2), (4), (8), (16), (32), (64))
SELECT 'TSOD_TALRONDE_AWAKENING_' || Yield || '_' || Amount, 'YIELD_' || Yield, Amount FROM Yields, Bits;
INSERT INTO Modifiers (ModifierId, ModifierType) SELECT ModifierId, 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER' FROM TsoDTL_RiteBurst;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT ModifierId, 'YieldType', YieldType FROM TsoDTL_RiteBurst UNION ALL SELECT ModifierId, 'Amount', Amount FROM TsoDTL_RiteBurst;
DROP TABLE TsoDTL_RiteBurst;

-- 5. Historic-moment carriers: the script creates and removes each in the capital, which records the official first-unique-building moment (once per type,
-- so one carrier for each end). The trait must belong to the civilization, otherwise no moment is recorded. The Quote is the timeline entry's narrative and
-- shows on the carrier's Civilopedia page.
CREATE TEMPORARY TABLE TsoDTL_RiteCarriers (Id TEXT);
INSERT INTO TsoDTL_RiteCarriers VALUES
    ('BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_START'), ('BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_END');
INSERT INTO Types (Type, Kind)
SELECT Id, 'KIND_BUILDING' FROM TsoDTL_RiteCarriers UNION ALL SELECT 'TRAIT_CIVILIZATION_' || Id, 'KIND_TRAIT' FROM TsoDTL_RiteCarriers;
INSERT INTO Traits (TraitType, Name, Description)
SELECT 'TRAIT_CIVILIZATION_' || Id, 'LOC_TRAIT_CIVILIZATION_' || Id || '_NAME', 'LOC_' || Id || '_DESCRIPTION' FROM TsoDTL_RiteCarriers ORDER BY rowid;
INSERT INTO CivilizationTraits (CivilizationType, TraitType)
SELECT 'CIVILIZATION_TSOD_TALRONDE', 'TRAIT_CIVILIZATION_' || Id FROM TsoDTL_RiteCarriers ORDER BY rowid;
INSERT INTO Buildings (BuildingType, Name, Description, Quote, Cost, PrereqDistrict, MustPurchase, Maintenance, InternalOnly, TraitType)
SELECT Id, 'LOC_' || Id || '_NAME', 'LOC_' || Id || '_DESCRIPTION', 'LOC_' || Id || '_QUOTE', 1, 'DISTRICT_CITY_CENTER', 1, 0, 1, 'TRAIT_CIVILIZATION_' || Id
FROM TsoDTL_RiteCarriers ORDER BY rowid;
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture)
SELECT 'MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING', Id, 'MOMENT_' || Id FROM TsoDTL_RiteCarriers ORDER BY rowid;
DROP TABLE TsoDTL_RiteCarriers;
