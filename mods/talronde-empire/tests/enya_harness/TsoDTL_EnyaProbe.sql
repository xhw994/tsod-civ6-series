-- Enya probe data (tourism target, plot-property gate, Amenity source). Never shipped. Defines modifiers only; the probe scripts attach them with AttachModifierByID.
-- Types and argument names are those of Core/TsoDTL_Enya.sql (official rows: Computers and Environmentalism MODIFIER_PLAYER_ADJUST_TOURISM, the official
-- district tourism modifiers, Great Person Amenities). LoadOrder 19200; every ID has ENYA_PROBE in it, so it never collides with the main mod.
--   BASE_TOURISM  every City Center of the owner makes +40 tourism: gives each player the same measurable base, the percent modifiers then show as 25% of it.
--   PCT_25        +25% of the owner's own outgoing tourism, no condition: the one-way question without the gate (attach to one foreign player).
--   GATE_PCT      the same +25%, switched by the plot property TSOD_TALRONDE_ENYA_PROBE_GATE on a City Center through COUNT_ATLEAST over the owner's districts,
--                 the form of the branch ledger in Core/TsoDTL_Enya.sql, but attached to a player instead of the leader trait (isolates trait attachment).
--   AMENITY_10    +10 Amenities in the city it is attached to (once), the source of the overflow that Scripts/TsoDTL_Enya.lua turns into culture and tourism.

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_CC',          'REQUIREMENT_DISTRICT_TYPE_MATCHES'),
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_BIT',    'REQUIREMENT_PLOT_PROPERTY_MATCHES'),
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER', 'REQUIREMENT_COLLECTION_COUNT_ATLEAST');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_CC',          'DistrictType',     'DISTRICT_CITY_CENTER'),
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_BIT',    'PropertyName',     'TSOD_TALRONDE_ENYA_PROBE_GATE'),
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_BIT',    'PropertyMinimum',  '1'),
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER', 'CollectionType',   'COLLECTION_PLAYER_DISTRICTS'),
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER', 'Count',            '1'),
    ('REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER', 'RequirementSetId', 'REQSET_TSOD_TALRONDE_ENYA_PROBE_GATE_DISTRICT');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_ENYA_PROBE_CC',            'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_ENYA_PROBE_GATE_DISTRICT', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER',   'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_ENYA_PROBE_CC',            'REQ_TSOD_TALRONDE_ENYA_PROBE_CC'),
    ('REQSET_TSOD_TALRONDE_ENYA_PROBE_GATE_DISTRICT', 'REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_BIT'),
    ('REQSET_TSOD_TALRONDE_ENYA_PROBE_GATE_DISTRICT', 'REQ_TSOD_TALRONDE_ENYA_PROBE_CC'),
    ('REQSET_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER',   'REQ_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER');

INSERT INTO Modifiers (ModifierId, ModifierType, RunOnce, Permanent, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_ENYA_PROBE_BASE_TOURISM', 'MODIFIER_PLAYER_DISTRICTS_ADJUST_TOURISM_CHANGE',     0, 0, 'REQSET_TSOD_TALRONDE_ENYA_PROBE_CC'),
    ('TSOD_TALRONDE_ENYA_PROBE_PCT_25',       'MODIFIER_PLAYER_ADJUST_TOURISM',                      0, 0, NULL),
    ('TSOD_TALRONDE_ENYA_PROBE_GATE_PCT',     'MODIFIER_PLAYER_ADJUST_TOURISM',                      0, 0, 'REQSET_TSOD_TALRONDE_ENYA_PROBE_GATE_PLAYER'),
    ('TSOD_TALRONDE_ENYA_PROBE_AMENITY_10',   'MODIFIER_SINGLE_CITY_ADJUST_CITY_AMENITIES_FROM_GREAT_PEOPLE', 1, 1, NULL);

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_ENYA_PROBE_BASE_TOURISM', 'Amount', '40'),
    ('TSOD_TALRONDE_ENYA_PROBE_PCT_25',       'Amount', '25'),
    ('TSOD_TALRONDE_ENYA_PROBE_GATE_PCT',     'Amount', '25'),
    ('TSOD_TALRONDE_ENYA_PROBE_AMENITY_10',   'Amount', '10');
