-- WP15 Oath Ring world wonder (all civilizations). Cost follows the Renaissance-tier wonders (920); placement follows BUILDING_STONEHENGE.
-- Gathering Storm only: MODIFIER_PLAYER_ADJUST_DIPLOMATIC_VICTORY_POINTS exists in Expansion2 alone.

-- 1. Type registration
INSERT INTO
    Types (Type, Kind)
VALUES
    ('BUILDING_TSOD_SILVER_OATH_RING', 'KIND_BUILDING');

-- 2. Wonder row. ArtDefs/WonderMovie.artdef binds the custom TSOD_OathRingMovie package.
-- The built-wonder popup reads Quote. QuoteAudio stays empty because there is no quote voice.
INSERT INTO
    Buildings (
        BuildingType,
        Name,
        Description,
        PrereqCivic,
        Cost,
        AdvisorType,
        MaxWorldInstances,
        IsWonder,
        RequiresPlacement,
        Quote
    )
VALUES
    (
        'BUILDING_TSOD_SILVER_OATH_RING',
        'LOC_BUILDING_TSOD_SILVER_OATH_RING_NAME',
        'LOC_BUILDING_TSOD_SILVER_OATH_RING_DESCRIPTION',
        'CIVIC_DIPLOMATIC_SERVICE',
        920,
        'ADVISOR_GENERIC',
        1,
        1,
        1,
        'LOC_BUILDING_TSOD_SILVER_OATH_RING_QUOTE'
    );

-- 3. Placement: the five flat land terrains and no Building_ValidFeatures rows, the same shape as Stonehenge
INSERT INTO
    Building_ValidTerrains (BuildingType, TerrainType)
VALUES
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TERRAIN_GRASS'),
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TERRAIN_PLAINS'),
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TERRAIN_TUNDRA'),
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TERRAIN_SNOW'),
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TERRAIN_DESERT');

-- 4. Modifiers on the building. DIPLOVP copies MAHABODHI_DIPLOVP (building mount, RunOnce, Permanent, DVP tooltip).
-- ALLIANCE_POINTS copies ARSENALOFDEMOCRACY_ALLIANCEPOINTS; mount follows GOVCITYSTATES_ADJUST_FAVOR (player-level effect on a building, no RunOnce).
INSERT INTO
    BuildingModifiers (BuildingType, ModifierId)
VALUES
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TSOD_SILVER_OATH_RING_DIPLOVP'),
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TSOD_SILVER_OATH_RING_ALLIANCE_POINTS'),
    ('BUILDING_TSOD_SILVER_OATH_RING', 'TSOD_SILVER_OATH_RING_DIPLO_SLOT');

INSERT INTO
    Modifiers (ModifierId, ModifierType, RunOnce, Permanent)
VALUES
    (
        'TSOD_SILVER_OATH_RING_DIPLOVP',
        'MODIFIER_PLAYER_ADJUST_DIPLOMATIC_VICTORY_POINTS',
        1,
        1
    );

INSERT INTO
    Modifiers (ModifierId, ModifierType)
VALUES
    (
        'TSOD_SILVER_OATH_RING_ALLIANCE_POINTS',
        'MODIFIER_PLAYER_ADJUST_ALLIANCE_POINTS'
    ),
    -- One more diplomatic policy slot, as POTALA_PALACE_DIPLOMATIC_GOVERNMENT_SLOT.
    (
        'TSOD_SILVER_OATH_RING_DIPLO_SLOT',
        'MODIFIER_PLAYER_CULTURE_ADJUST_GOVERNMENT_SLOTS_MODIFIER'
    );

INSERT INTO
    ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_OATH_RING_DIPLOVP', 'Amount', '2'),
    ('TSOD_SILVER_OATH_RING_DIPLOVP', 'Tooltip', 'LOC_DVP_TOOLTIP_OTHER_SOURCES'),
    ('TSOD_SILVER_OATH_RING_ALLIANCE_POINTS', 'Amount', '1'),
    ('TSOD_SILVER_OATH_RING_DIPLO_SLOT', 'GovernmentSlotType', 'SLOT_DIPLOMATIC');

-- 5. +6 opinion of the owner from every leader. Same shape as STANDARD_DIPLOMATIC_DELEGATION: a simple diplomacy
-- modifier on TRAIT_LEADER_MAJOR_CIV, which every major leader holds through LEADER_DEFAULT; the subject set picks
-- the other player who has the wonder (REQUIREMENT_PLAYER_HAS_BUILDING, as PLAYER_HAS_GOV_BUILDING_TALL).
INSERT INTO
    Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_SILVER_PLAYER_HAS_OATH_RING', 'REQUIREMENT_PLAYER_HAS_BUILDING');

INSERT INTO
    RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_SILVER_PLAYER_HAS_OATH_RING', 'BuildingType', 'BUILDING_TSOD_SILVER_OATH_RING');

INSERT INTO
    RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_SILVER_PLAYER_HAS_OATH_RING', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO
    RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_SILVER_PLAYER_HAS_OATH_RING', 'REQ_TSOD_SILVER_PLAYER_HAS_OATH_RING');

INSERT INTO
    Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    (
        'TSOD_SILVER_OATH_RING_OPINION',
        'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER',
        'REQSET_TSOD_SILVER_PLAYER_HAS_OATH_RING'
    );

INSERT INTO
    ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_SILVER_OATH_RING_OPINION', 'InitialValue', '6'),
    ('TSOD_SILVER_OATH_RING_OPINION', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_SILVER_OATH_RING');

INSERT INTO
    TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_LEADER_MAJOR_CIV', 'TSOD_SILVER_OATH_RING_OPINION');
