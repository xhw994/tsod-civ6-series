-- Heragor: leader ability "The Ultimate Defiance". His agenda and AI lists are in TsoDTL_LeaderAgendas.sql.
-- Parameters (docs/balance-analysis.md section 6) are at the rows that hold them; HERAGOR_SPACE_CAP 100 is in Scripts/TsoDTL_Heragor.lua.
-- The modifier type and the project of section 2 belong to TsoDTL_Rite.sql, which loads later (foreign keys are checked after every action has loaded).

INSERT INTO Types (Type, Kind) VALUES
    ('TRAIT_AGENDA_TSOD_TALRONDE_HERAGOR',   'KIND_TRAIT'),
    ('PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH', 'KIND_PROJECT');
INSERT INTO Traits (TraitType) VALUES ('TRAIT_AGENDA_TSOD_TALRONDE_HERAGOR');

-- 1. Population science: tier n is worth HERAGOR_SCI_PER_POP_STEP = 4 percent, ten tiers make HERAGOR_SCI_CAP = 40. The script writes plot property
-- TSOD_TALRONDE_HERAGOR_SCI_<n> = 1 on every City Center plot whose nation has at least n population steps (one per 10 population). Tier n reads
-- its own property, so a falling population lowers the bonus without any modifier being detached.
CREATE TEMPORARY TABLE TsoDTL_HeragorTiers (Id TEXT);  -- the name of both the property and the modifier
INSERT INTO TsoDTL_HeragorTiers
WITH Tiers(n) AS (VALUES (1), (2), (3), (4), (5), (6), (7), (8), (9), (10)) SELECT 'TSOD_TALRONDE_HERAGOR_SCI_' || n FROM Tiers;

INSERT INTO Requirements (RequirementId, RequirementType) SELECT 'REQ_' || Id, 'REQUIREMENT_PLOT_PROPERTY_MATCHES' FROM TsoDTL_HeragorTiers;
INSERT INTO RequirementArguments (RequirementId, Name, Value)
SELECT 'REQ_' || Id, 'PropertyName', Id FROM TsoDTL_HeragorTiers UNION ALL SELECT 'REQ_' || Id, 'PropertyMinimum', '1' FROM TsoDTL_HeragorTiers;
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) SELECT 'REQSET_' || Id, 'REQUIREMENTSET_TEST_ALL' FROM TsoDTL_HeragorTiers;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) SELECT 'REQSET_' || Id, 'REQ_' || Id FROM TsoDTL_HeragorTiers;
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
SELECT Id, 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_MODIFIER', 'REQSET_' || Id FROM TsoDTL_HeragorTiers;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT Id, 'YieldType', 'YIELD_SCIENCE' FROM TsoDTL_HeragorTiers UNION ALL SELECT Id, 'Amount', 4 FROM TsoDTL_HeragorTiers;
INSERT INTO TraitModifiers (TraitType, ModifierId) SELECT 'TRAIT_LEADER_TSOD_TALRONDE_HERAGOR', Id FROM TsoDTL_HeragorTiers;
DROP TABLE TsoDTL_HeragorTiers;

-- 2. Earlier Coming-of-Age Ceremony: the civilization trait unlocks the project at TECH_INDUSTRIALIZATION, this leader trait at the tech below.
INSERT INTO Requirements (RequirementId, RequirementType) VALUES ('REQ_TSOD_TALRONDE_HERAGOR_UNLOCK_TECH', 'REQUIREMENT_PLAYER_HAS_TECHNOLOGY');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES ('REQ_TSOD_TALRONDE_HERAGOR_UNLOCK_TECH', 'TechnologyType', 'TECH_PRINTING');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES ('REQSET_TSOD_TALRONDE_HERAGOR_UNLOCK', 'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_TALRONDE_HERAGOR_UNLOCK', 'REQ_TSOD_TALRONDE_HERAGOR_UNLOCK_TECH');
INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES ('TRAIT_LEADER_TSOD_TALRONDE_HERAGOR', 'TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW');

-- 3. The launch project of the PROXY route, used only when LAUNCH_ROUTE in the script is PROXY: one per player, cost 1, no district and no tech.
-- The script unlocks it; completing it runs the official map reveal.
INSERT INTO Projects
    (ProjectType, Name, ShortName, Description,
     Cost, CostProgressionModel, CostProgressionParam1, SpaceRace, MaxPlayerInstances, AdvisorType, UnlocksFromEffect)
VALUES
    ('PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_NAME', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_SHORT_NAME',
     'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_DESCRIPTION', 1, 'NO_PROGRESSION_MODEL', 0, 1, 1, 'ADVISOR_TECHNOLOGY', 1);
INSERT INTO ProjectCompletionModifiers (ProjectType, ModifierId) VALUES ('PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH', 'PROJECT_COMPLETION_EXPLORE_ENTIRE_MAP');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW', 'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT', 'REQSET_TSOD_TALRONDE_HERAGOR_UNLOCK'),
    ('TSOD_TALRONDE_HERAGOR_LAUNCH_ALLOW',        'MODIFIER_TSOD_TALRONDE_PLAYER_ALLOW_PROJECT', NULL);
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_HERAGOR_COMING_OF_AGE_ALLOW', 'ProjectType', 'PROJECT_TSOD_TALRONDE_COMING_OF_AGE'),
    ('TSOD_TALRONDE_HERAGOR_LAUNCH_ALLOW',        'ProjectType', 'PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH');

-- 4. Rocket launch reward, attached by the script once RITE_STATE reads 2: the official map reveal of the Earth Satellite, and the space ladder,
-- whose rung n adds n x HERAGOR_SPACE_PER_EGG = 5 percent (the script attaches the rungs that add up to the eggs).
INSERT INTO Modifiers (ModifierId, ModifierType, RunOnce, Permanent) VALUES
    ('TSOD_TALRONDE_HERAGOR_REVEAL_MAP', 'MODIFIER_PLAYER_EXPLORE_ENTIRE_MAP', 1, 1);
CREATE TEMPORARY TABLE TsoDTL_HeragorRungs (n INTEGER);
INSERT INTO TsoDTL_HeragorRungs VALUES (1), (2), (4), (8), (16);
INSERT INTO Modifiers (ModifierId, ModifierType)
SELECT 'TSOD_TALRONDE_HERAGOR_SPACE_' || n, 'MODIFIER_PLAYER_CITIES_ADJUST_SPACE_RACE_PROJECTS_PRODUCTION' FROM TsoDTL_HeragorRungs;
INSERT INTO ModifierArguments (ModifierId, Name, Value) SELECT 'TSOD_TALRONDE_HERAGOR_SPACE_' || n, 'Amount', n * 5 FROM TsoDTL_HeragorRungs;
DROP TABLE TsoDTL_HeragorRungs;
