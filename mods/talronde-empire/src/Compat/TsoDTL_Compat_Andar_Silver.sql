-- Series crossover with Silver (action TsoDTL_IG_Compat_Silver, criteria ModInUse of that mod, LoadOrder 18700): Andar and Belsetia Morningstar.
-- One diplomatic-attitude modifier each way (+3), attached to each side's leader trait; both traits exist whenever this file loads.
-- Basis: an assessment only, vol. 3, ch. 689, line 7664 (Andar notes that the Silver Empire is slowly thawing).
-- No StatementKey: this is not an agenda, so the AI neither praises nor warns because of it. Values are the draft of docs/dialogue-draft.md section 4.3 (D11).
-- Texts: Texts/TsoDTL_Text_Compat_Andar.sql.

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_BELSETIA', 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_ANDAR',   'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_BELSETIA', 'LeaderType', 'LEADER_TSOD_BELSETIA_MORNINGSTAR'),
    ('REQ_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_ANDAR',   'LeaderType', 'LEADER_TSOD_TALRONDE_ANDAR');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_BELSETIA', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_ANDAR',   'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_BELSETIA', 'REQ_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_BELSETIA'),
    ('REQSET_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_ANDAR',   'REQ_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_ANDAR');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_BELSETIA'),
    ('TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_SILVER_ANDAR_OTHER_IS_ANDAR');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA', 'InitialValue',              '3'),
    ('TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA'),
    ('TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR', 'InitialValue',              '3'),
    ('TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL'),
    ('TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA'),
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR',                    'TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR');

-- Greeting this leader says to the other leader at their first meeting; UI/TsoDTL_Greeting.lua reads the registry created in Core/TsoDTL_Greeting.sql.
INSERT OR REPLACE INTO TSOD_TALRONDE_GreetingPairs (SpeakerLeader, OtherLeader, TextTag)
VALUES ('LEADER_TSOD_TALRONDE_ANDAR', 'LEADER_TSOD_BELSETIA_MORNINGSTAR', 'LOC_TSOD_TALRONDE_GREETING_ANDAR_BELSETIA');
