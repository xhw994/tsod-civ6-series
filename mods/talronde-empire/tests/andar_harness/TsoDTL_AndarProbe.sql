-- Andar probe data (X11 and T41/T42 support). Test rows only, attached to no trait; the probe scripts attach them with AttachModifierByID and ChangeAbilityCount.
-- Everything is built from official rows (the Contractor purchase modifier, official class tags and requirement types), so the harness does not need the shipped mod.
-- Load order 19300, after the rite probe (19100); all ids carry ANDAR_PROBE.

-- 1. Gold purchase of districts (the prototype of Core/TsoDTL_Andar.sql section 2, gated on the city center that every city has so the test needs no Mithril Vault).
--    ..._PURCHASE        wrapper, attached to every city of the player that passes the requirement set (the city center test, always true)
--    ..._PURCHASE_NEVER  control, the same shape gated on a Spaceport, which no test city has
INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_CC',        'REQUIREMENT_CITY_HAS_DISTRICT'),
    ('REQ_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_SPACEPORT', 'REQUIREMENT_CITY_HAS_DISTRICT');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_CC',        'DistrictType', 'DISTRICT_CITY_CENTER'),
    ('REQ_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_SPACEPORT', 'DistrictType', 'DISTRICT_SPACEPORT');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_CC',        'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_SPACEPORT', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_CC',        'REQ_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_CC'),
    ('REQSET_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_SPACEPORT', 'REQ_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_SPACEPORT');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_ANDAR_PROBE_PURCHASE',          'MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER',      'REQSET_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_CC'),
    ('TSOD_TALRONDE_ANDAR_PROBE_PURCHASE_NEVER',    'MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER',      'REQSET_TSOD_TALRONDE_ANDAR_PROBE_CITY_HAS_SPACEPORT'),
    ('TSOD_TALRONDE_ANDAR_PROBE_PURCHASE_IN_CITY',  'MODIFIER_CITY_ADJUST_CAN_PURCHASE_DISTRICTS', NULL);

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_ANDAR_PROBE_PURCHASE',         'ModifierId',  'TSOD_TALRONDE_ANDAR_PROBE_PURCHASE_IN_CITY'),
    ('TSOD_TALRONDE_ANDAR_PROBE_PURCHASE_NEVER',   'ModifierId',  'TSOD_TALRONDE_ANDAR_PROBE_PURCHASE_IN_CITY'),
    ('TSOD_TALRONDE_ANDAR_PROBE_PURCHASE_IN_CITY', 'CanPurchase', '1');

-- 2. Strength abilities (the Full Recovery bonus, balance symbol ANDAR_DEFAULT_CS = 5), both Inactive and switched by ChangeAbilityCount on a unit:
--    ABILITY_..._PROBE_CS          plain +5, the shape of ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE
--    ABILITY_..._PROBE_CS_ENEMY    +5 only while the unit stands in territory of a player it is at war with, an alternative that follows the war without the script
INSERT INTO Types (Type, Kind)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS',       'KIND_ABILITY'),
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY', 'KIND_ABILITY');

INSERT INTO TypeTags (Type, Tag)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS',       'CLASS_ALL_COMBAT_UNITS'),
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY', 'CLASS_ALL_COMBAT_UNITS');

INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS',       'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_NAME',       'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_DESCRIPTION',       1),
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_NAME', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_DESCRIPTION', 1);

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_ANDAR_PROBE_IN_ENEMY_LAND', 'REQUIREMENT_UNIT_IN_ENEMY_TERRITORY');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_PROBE_IN_ENEMY_LAND', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_PROBE_IN_ENEMY_LAND', 'REQ_TSOD_TALRONDE_ANDAR_PROBE_IN_ENEMY_LAND');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_ANDAR_PROBE_CS_STRENGTH',       'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', NULL),
    ('TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_STRENGTH', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'REQSET_TSOD_TALRONDE_ANDAR_PROBE_IN_ENEMY_LAND');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_ANDAR_PROBE_CS_STRENGTH',       'Amount', '5'),
    ('TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_STRENGTH', 'Amount', '5');

INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS',       'TSOD_TALRONDE_ANDAR_PROBE_CS_STRENGTH'),
    ('ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY', 'TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_STRENGTH');
