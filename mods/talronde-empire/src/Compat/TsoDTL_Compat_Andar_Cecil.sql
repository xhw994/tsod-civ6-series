-- Series crossover with Cecil (action TsoDTL_IG_Compat_Cecil, criteria ModInUse of that mod, LoadOrder 18700): Andar and Gawain Cecil.
-- One diplomatic-attitude modifier each way (+6), attached to each side's leader trait; both traits exist whenever this file loads.
-- Basis: direct dealings, vol. 3, ch. 689, lines 7666 and 7668 (Andar calls Gawain a different "variable"; the Mithril Vault accepts his commission) and vol. 1, ch. 29, line 1551 (Gawain is an old customer of the Vault).
-- No StatementKey: this is not an agenda, so the AI neither praises nor warns because of it. Values are the draft of docs/dialogue-draft.md section 4.3 (D11).
-- Texts: Texts/TsoDTL_Text_Compat_Andar.sql.

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_GAWAIN', 'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_ANDAR',   'REQUIREMENT_PLAYER_LEADER_TYPE_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_GAWAIN', 'LeaderType', 'LEADER_TSOD_GAWAIN_CECIL'),
    ('REQ_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_ANDAR',   'LeaderType', 'LEADER_TSOD_TALRONDE_ANDAR');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_GAWAIN', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_ANDAR',   'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_GAWAIN', 'REQ_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_GAWAIN'),
    ('REQSET_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_ANDAR',   'REQ_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_ANDAR');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_GAWAIN'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'REQSET_TSOD_TALRONDE_CECIL_ANDAR_OTHER_IS_ANDAR');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN', 'InitialValue',              '6'),
    ('TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR', 'InitialValue',              '6'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL'),
    ('TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN'),
    ('TRAIT_LEADER_TSOD_GAWAIN_CECIL',                    'TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR');

-- Greeting this leader says to the other leader at their first meeting; UI/TsoDTL_Greeting.lua reads the registry created in Core/TsoDTL_Greeting.sql.
INSERT OR REPLACE INTO TSOD_TALRONDE_GreetingPairs (SpeakerLeader, OtherLeader, TextTag)
VALUES ('LEADER_TSOD_TALRONDE_ANDAR', 'LEADER_TSOD_GAWAIN_CECIL', 'LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN');
