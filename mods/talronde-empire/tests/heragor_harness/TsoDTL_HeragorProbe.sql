-- Heragor probe data (X12 rocket launch, T14 population science, T44 space ladder). Never shipped; the shipped data lives in src/Core/TsoDTL_Heragor.sql.
-- Everything here is a copy of the shipped shape under PROBE ids, so the harness runs without the shipped mod:
--   the proxy launch project of route 1 and its unlock modifier, the map reveal, the five space ladder rungs, a flat +200 production and science per city
--   (one percent then moves a yield by 2 points), and a space race project with a huge cost that never completes (the multiplier is read from its progress).
-- The probe scripts attach the modifiers by id (Player:AttachModifierByID, City:AttachModifierByID); nothing is attached to a trait.

-- 1. Types. The unlock type has the effect that makes a project available to its owner (the shipped type MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT).
INSERT INTO Types (Type, Kind) VALUES
    ('MODIFIER_TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_PROJECT', 'KIND_MODIFIER'),
    ('PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH',         'KIND_PROJECT'),
    ('PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE',          'KIND_PROJECT');

INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
    ('MODIFIER_TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_PROJECT', 'COLLECTION_OWNER', 'EFFECT_ADD_PLAYER_PROJECT_AVAILABILITY');

-- 2. Projects. LAUNCH has the shape of the shipped proxy project (cost 1, one per player, space race, available only through the unlock effect), and completion runs
--    the official map reveal. SPACE costs 100000, has no prerequisite and no unlock effect, so any city can build it and it stays in the queue.
INSERT INTO Projects
    (ProjectType, Name, ShortName, Description, Cost, CostProgressionModel, CostProgressionParam1, SpaceRace, MaxPlayerInstances, AdvisorType, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH',
     'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH_DESCRIPTION',
     1, 'NO_PROGRESSION_MODEL', 0, 1, 1, 'ADVISOR_TECHNOLOGY', 1);

INSERT INTO Projects
    (ProjectType, Name, ShortName, Description, Cost, CostProgressionModel, CostProgressionParam1, SpaceRace, AdvisorType, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE',
     'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE_DESCRIPTION',
     100000, 'NO_PROGRESSION_MODEL', 0, 1, 'ADVISOR_TECHNOLOGY', 0);

INSERT INTO ProjectCompletionModifiers (ProjectType, ModifierId) VALUES
    ('PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH', 'PROJECT_COMPLETION_EXPLORE_ENTIRE_MAP');

-- 3. Modifiers
INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_LAUNCH', 'MODIFIER_TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_PROJECT');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_LAUNCH', 'ProjectType', 'PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH');

INSERT INTO Modifiers (ModifierId, ModifierType, RunOnce, Permanent) VALUES
    ('TSOD_TALRONDE_HERAGOR_PROBE_REVEAL', 'MODIFIER_PLAYER_EXPLORE_ENTIRE_MAP', 1, 1);

-- Flat yields of one city, attached with City:AttachModifierByID
INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_TALRONDE_HERAGOR_PROBE_BASE_PROD', 'MODIFIER_SINGLE_CITY_ADJUST_YIELD_CHANGE'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_BASE_SCI',  'MODIFIER_SINGLE_CITY_ADJUST_YIELD_CHANGE');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_HERAGOR_PROBE_BASE_PROD', 'YieldType', 'YIELD_PRODUCTION'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_BASE_PROD', 'Amount',    '200'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_BASE_SCI',  'YieldType', 'YIELD_SCIENCE'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_BASE_SCI',  'Amount',    '200');

-- Space ladder rungs and science tiers of the shipped shape, attached with Player:AttachModifierByID
INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_1',  'MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_2',  'MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_4',  'MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_8',  'MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_16', 'MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_1',  'Amount', '5'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_2',  'Amount', '10'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_4',  'Amount', '20'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_8',  'Amount', '40'),
    ('TSOD_TALRONDE_HERAGOR_PROBE_SPACE_16', 'Amount', '80');
