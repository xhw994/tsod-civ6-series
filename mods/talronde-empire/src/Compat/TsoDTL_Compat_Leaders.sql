-- Crossover with the leaders of the other series mods (Cecil, Typhon, Silver): one diplomatic-attitude modifier each way on both leaders' traits, and the
-- line our leader says at their first meeting. Loaded always, at 18700, after those mods (100 to 16000): a pair counts when its leader exists.
-- The modifiers have no StatementKey: they are not an agenda, so the AI neither praises nor warns because of them.

-- 1. The pairs and their attitude; the values are those of docs/dialogue-draft.md section 4.3.
CREATE TEMPORARY TABLE TsoDTL_CompatPairs (Mod TEXT, Ours TEXT, Theirs TEXT, OtherLeader TEXT, Attitude INTEGER);
INSERT INTO TsoDTL_CompatPairs VALUES
    -- direct dealings: Andar calls Gawain a different "variable", the Mithril Vault accepts his commission (vol. 3, ch. 689, lines 7666 and 7668), and
    -- Gawain is an old customer of the Vault (vol. 1, ch. 29, line 1551)
    ('CECIL',  'ANDAR',   'GAWAIN',   'LEADER_TSOD_GAWAIN_CECIL',         6),
    -- appreciation: she calls him almost one of the most interesting humans she has ever seen (E09 / E33, ch. 951 [9864]) and shakes his hand
    -- (E02, ch. 950 [9817])
    ('CECIL',  'ENYA',    'GAWAIN',   'LEADER_TSOD_GAWAIN_CECIL',         8),
    -- Heragor owes Gawain a great favor (vol. 5, ch. 1120, line 4977) and guided him to the Upper Sanctum (vol. 4, ch. 949, line 9776)
    ('CECIL',  'HERAGOR', 'GAWAIN',   'LEADER_TSOD_GAWAIN_CECIL',         8),
    -- an assessment only: Andar notes the great changes inside the Typhon Empire (vol. 3, ch. 689, line 7664)
    ('TYPHON', 'ANDAR',   'ROSETTA',  'LEADER_TSOD_ROSETTA_AUGUSTUS',     3),
    -- comment only, no direct exchange: her remarks on gods that cannot talk to one another (E34, ch. 951 [9868]) and on the Augustus house that lived two
    -- centuries beside a self-proclaimed god (ch. 1084 [2969], Rosetta's own account)
    ('TYPHON', 'ENYA',    'ROSETTA',  'LEADER_TSOD_ROSETTA_AUGUSTUS',     3),
    -- an assessment only: Andar notes that the Silver Empire is slowly thawing (vol. 3, ch. 689, line 7664)
    ('SILVER', 'ANDAR',   'BELSETIA', 'LEADER_TSOD_BELSETIA_MORNINGSTAR', 3);
DELETE FROM TsoDTL_CompatPairs WHERE OtherLeader NOT IN (SELECT LeaderType FROM Leaders);

-- 2. The two directions of each pair: who holds the modifier (Trait), and the requirement (Condition) that the player met is the leader Target.
CREATE TEMPORARY TABLE TsoDTL_CompatSides (ModifierId TEXT, Trait TEXT, Condition TEXT, Target TEXT, Attitude INTEGER);
INSERT INTO TsoDTL_CompatSides
WITH Pairs(Prefix, Ours, Theirs, OurLeader, OtherLeader, Attitude) AS (
    SELECT 'TSOD_TALRONDE_' || Mod || '_', Ours, Theirs, 'LEADER_TSOD_TALRONDE_' || Ours, OtherLeader, Attitude FROM TsoDTL_CompatPairs)
SELECT Prefix || Ours || '_TO_' || Theirs, 'TRAIT_' || OurLeader, Prefix || Ours || '_OTHER_IS_' || Theirs, OtherLeader, Attitude FROM Pairs
UNION ALL SELECT Prefix || Theirs || '_TO_' || Ours, 'TRAIT_' || OtherLeader, Prefix || Ours || '_OTHER_IS_' || Ours, OurLeader, Attitude FROM Pairs;

INSERT INTO Requirements (RequirementId, RequirementType) SELECT 'REQ_' || Condition, 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES' FROM TsoDTL_CompatSides;
INSERT INTO RequirementArguments (RequirementId, Name, Value) SELECT 'REQ_' || Condition, 'LeaderType', Target FROM TsoDTL_CompatSides;
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) SELECT 'REQSET_' || Condition, 'REQUIREMENTSET_TEST_ALL' FROM TsoDTL_CompatSides;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) SELECT 'REQSET_' || Condition, 'REQ_' || Condition FROM TsoDTL_CompatSides;
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
SELECT ModifierId, 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_' || Condition FROM TsoDTL_CompatSides;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT ModifierId, 'InitialValue', Attitude FROM TsoDTL_CompatSides
UNION ALL SELECT ModifierId, 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_' || ModifierId FROM TsoDTL_CompatSides;
INSERT INTO ModifierStrings (ModifierId, Context, Text) SELECT ModifierId, 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL' FROM TsoDTL_CompatSides;
INSERT INTO TraitModifiers (TraitType, ModifierId) SELECT Trait, ModifierId FROM TsoDTL_CompatSides;

-- 3. The greetings, in the registry that Core/TsoDTL_Greeting.sql creates for UI/TsoDTL_Greeting.lua.
INSERT OR REPLACE INTO TSOD_TALRONDE_GreetingPairs (SpeakerLeader, OtherLeader, TextTag)
SELECT 'LEADER_TSOD_TALRONDE_' || Ours, OtherLeader, 'LOC_TSOD_TALRONDE_GREETING_' || Ours || '_' || Theirs FROM TsoDTL_CompatPairs ORDER BY rowid;

DROP TABLE TsoDTL_CompatPairs;
DROP TABLE TsoDTL_CompatSides;
