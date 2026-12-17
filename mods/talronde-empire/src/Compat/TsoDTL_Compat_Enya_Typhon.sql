-- Series crossover: Enya and Rosetta Augustus (criteria TsoDTL_ModTyphon, LoadOrder 18700; the leader trait of Typhon exists when this file runs).
-- One diplomatic-attitude modifier each way, +3 (docs/dialogue-draft.md 4.3, "comment only"): Enya's remarks on gods that cannot talk to one another
-- (E34, Ch. 951 [9868]) and on the Augustus house that lived two centuries beside a self-proclaimed god (Ch. 1084 [2969], Rosetta's own account).
-- No direct exchange between the two exists in the novel, hence the low value. No StatementKey, so the AI does not praise or warn because of it.

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ROSETTA', 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ENYA',    'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ROSETTA', 'LeaderType', 'LEADER_TSOD_ROSETTA_AUGUSTUS'),
    ('REQ_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ENYA',    'LeaderType', 'LEADER_TSOD_TALRONDE_ENYA');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ROSETTA', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ENYA',    'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ROSETTA', 'REQ_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ROSETTA'),
    ('REQSET_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ENYA',    'REQ_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ENYA');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ROSETTA'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_TYPHON_ENYA_OTHER_IS_ENYA');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', 'InitialValue',              '3'),
    ('TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', 'InitialValue',              '3'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ENYA',   'TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA'),
    ('TRAIT_LEADER_TSOD_ROSETTA_AUGUSTUS', 'TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA');

-- Greeting registry read by the pair-greeting UI script (UI/TsoDTL_Greeting.lua); same table definition in every Compat file.
CREATE TABLE IF NOT EXISTS TsoDTL_GreetingPairs (
    SpeakerLeader TEXT NOT NULL,
    OtherLeader   TEXT NOT NULL,
    TextTag       TEXT NOT NULL,
    PRIMARY KEY (SpeakerLeader, OtherLeader));

INSERT OR REPLACE INTO TsoDTL_GreetingPairs (SpeakerLeader, OtherLeader, TextTag)
VALUES ('LEADER_TSOD_TALRONDE_ENYA', 'LEADER_TSOD_ROSETTA_AUGUSTUS', 'LOC_TSOD_TALRONDE_GREETING_ENYA_ROSETTA');
