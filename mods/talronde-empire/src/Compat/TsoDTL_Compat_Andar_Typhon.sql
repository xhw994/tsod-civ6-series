-- Series crossover with Typhon (action TsoDTL_IG_Compat_Typhon, criteria ModInUse of that mod, LoadOrder 18700): Andar and Rosetta Augustus.
-- One diplomatic-attitude modifier each way (+3), attached to each side's leader trait; both traits exist whenever this file loads.
-- Basis: an assessment only, vol. 3, ch. 689, line 7664 (Andar notes the great changes inside the Typhon Empire).
-- No StatementKey: this is not an agenda, so the AI neither praises nor warns because of it. Values are the draft of docs/dialogue-draft.md section 4.3 (D11).
-- Texts: Texts/TsoDTL_Text_Compat_Andar.sql.

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ROSETTA', 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ANDAR',   'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ROSETTA', 'LeaderType', 'LEADER_TSOD_ROSETTA_AUGUSTUS'),
    ('REQ_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ANDAR',   'LeaderType', 'LEADER_TSOD_TALRONDE_ANDAR');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ROSETTA', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ANDAR',   'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ROSETTA', 'REQ_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ROSETTA'),
    ('REQSET_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ANDAR',   'REQ_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ANDAR');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ROSETTA'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_TYPHON_ANDAR_OTHER_IS_ANDAR');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA', 'InitialValue',              '3'),
    ('TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR', 'InitialValue',              '3'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL'),
    ('TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA'),
    ('TRAIT_LEADER_TSOD_ROSETTA_AUGUSTUS',                    'TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR');

-- Greeting this leader says to the other leader at their first meeting; UI/TsoDTL_Greeting.lua reads the registry created in Core/TsoDTL_Greeting.sql.
INSERT OR REPLACE INTO TSOD_TALRONDE_GreetingPairs (SpeakerLeader, OtherLeader, TextTag)
VALUES ('LEADER_TSOD_TALRONDE_ANDAR', 'LEADER_TSOD_ROSETTA_AUGUSTUS', 'LOC_TSOD_TALRONDE_GREETING_ANDAR_ROSETTA');
