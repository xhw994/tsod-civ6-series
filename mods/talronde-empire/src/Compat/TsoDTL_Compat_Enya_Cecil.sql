-- Series crossover: Enya and Gawain Cecil (criteria TsoDTL_ModCecil, LoadOrder 18700; the leader trait of Cecil exists when this file runs).
-- One diplomatic-attitude modifier each way, +8 (docs/dialogue-draft.md 4.3, "appreciation"): she calls him almost one of the most interesting humans
-- she has ever seen (E09 / E33, Ch. 951 [9864]) and shakes his hand (E02, Ch. 950 [9817]).
-- Written after the Silver Compat_Cecil.sql pattern: no StatementKey, so the AI does not praise or warn because of it.

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_GAWAIN', 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_ENYA',   'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_GAWAIN', 'LeaderType', 'LEADER_TSOD_GAWAIN_CECIL'),
    ('REQ_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_ENYA',   'LeaderType', 'LEADER_TSOD_TALRONDE_ENYA');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_GAWAIN', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_ENYA',   'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_GAWAIN', 'REQ_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_GAWAIN'),
    ('REQSET_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_ENYA',   'REQ_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_ENYA');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_GAWAIN'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_CECIL_ENYA_OTHER_IS_ENYA');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', 'InitialValue',              '8'),
    ('TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', 'InitialValue',              '8'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ENYA', 'TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN'),
    ('TRAIT_LEADER_TSOD_GAWAIN_CECIL',  'TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA');

-- Greeting registry read by the pair-greeting UI script (UI/TsoDTL_Greeting.lua): the speaker, the other leader and the line the speaker says.
-- Every Compat file of the three leader packages creates the table with this same definition, so the order they load in does not matter.
CREATE TABLE IF NOT EXISTS TsoDTL_GreetingPairs (
    SpeakerLeader TEXT NOT NULL,
    OtherLeader   TEXT NOT NULL,
    TextTag       TEXT NOT NULL,
    PRIMARY KEY (SpeakerLeader, OtherLeader));

INSERT OR REPLACE INTO TsoDTL_GreetingPairs (SpeakerLeader, OtherLeader, TextTag)
VALUES ('LEADER_TSOD_TALRONDE_ENYA', 'LEADER_TSOD_GAWAIN_CECIL', 'LOC_TSOD_TALRONDE_GREETING_ENYA_GAWAIN');
