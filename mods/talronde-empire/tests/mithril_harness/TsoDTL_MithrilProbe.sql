-- Mithril probe data (X4 relic staging, X6 arena copies and ARENA_COVER fallback, X7 resource copies). Never shipped: the probe scripts attach
-- and create everything on demand. Types and argument names copy official rows:
--   GOODY_CULTURE_GRANT_ONE_RELIC  MODIFIER_PLAYER_GRANT_RELIC  Amount 1, RelicSource RELIC_SOURCE_TRIBAL_VILLAGE, RunOnce 1, Permanent 1
--   BUILDING_ZOO                   Entertainment 1, RegionalRange 6, PrereqDistrict DISTRICT_ENTERTAINMENT_COMPLEX (the official regional entertainment building)
--   CLASSICAL_REPUBLIC_AMENITY     MODIFIER_PLAYER_CITIES_ADJUST_POLICY_AMENITY, Amount 1 (a per-city amenity row with a subject requirement set)
--   RESOURCE_WINE (luxury, Happiness 4), RESOURCE_IRON (strategic), the two artifact-class rows of the base game: class and Happiness are the columns varied in X7.
--   BUILDING_PALACE slot rows (Building_GreatWorks) for the slot building of X4.

-- 1. X4: four relic grants, one per official relic (a modifier with RunOnce is spent after one use, so each probe step attaches the next).
INSERT INTO Modifiers (ModifierId, ModifierType, RunOnce, Permanent) VALUES
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_1', 'MODIFIER_PLAYER_GRANT_RELIC', 1, 1),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_2', 'MODIFIER_PLAYER_GRANT_RELIC', 1, 1),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_3', 'MODIFIER_PLAYER_GRANT_RELIC', 1, 1),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_4', 'MODIFIER_PLAYER_GRANT_RELIC', 1, 1);

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_1', 'Amount',      '1'),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_1', 'RelicSource', 'RELIC_SOURCE_TRIBAL_VILLAGE'),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_2', 'Amount',      '1'),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_2', 'RelicSource', 'RELIC_SOURCE_TRIBAL_VILLAGE'),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_3', 'Amount',      '1'),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_3', 'RelicSource', 'RELIC_SOURCE_TRIBAL_VILLAGE'),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_4', 'Amount',      '1'),
    ('TSOD_TALRONDE_MITHRIL_PROBE_GRANT_RELIC_4', 'RelicSource', 'RELIC_SOURCE_TRIBAL_VILLAGE');

-- 1b. X4: one slot building on the city center (Serene Garden precedent: CreateBuilding works for a city-center prerequisite), so any probe city
--     holds relics and great works without districts. Slot types follow BUILDING_TEMPLE (relic), the museums (art, artifact), the amphitheater (writing).
INSERT INTO Types (Type, Kind) VALUES
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC', 'KIND_BUILDING');

INSERT INTO Buildings (BuildingType, Name, Cost, PrereqDistrict, Description) VALUES
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC', 'LOC_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC_NAME', 9999, 'DISTRICT_CITY_CENTER', 'LOC_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC_DESCRIPTION');

INSERT INTO Building_GreatWorks (BuildingType, GreatWorkSlotType, NumSlots) VALUES
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC', 'GREATWORKSLOT_RELIC',    2),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC', 'GREATWORKSLOT_ARTIFACT', 2),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC', 'GREATWORKSLOT_WRITING',  2),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC', 'GREATWORKSLOT_ART',      2),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_SLOTS_CC', 'GREATWORKSLOT_MUSIC',    1);

-- 2. X6: arena copies. ARENA_CC sits on the city center so CreateBuilding works without an Entertainment Complex; R0 is the control with no range;
--    ARENA_EC is the official placement (needs the district; x6_build.lua tries it only when the district exists).
INSERT INTO Types (Type, Kind) VALUES
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_CC',    'KIND_BUILDING'),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_R0_CC', 'KIND_BUILDING'),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_EC',    'KIND_BUILDING');

INSERT INTO Buildings (BuildingType, Name, Cost, PrereqDistrict, Entertainment, RegionalRange, Description) VALUES
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_CC',    'LOC_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_CC_NAME',    9999, 'DISTRICT_CITY_CENTER',            2, 6, 'LOC_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_DESCRIPTION'),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_R0_CC', 'LOC_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_R0_CC_NAME', 9999, 'DISTRICT_CITY_CENTER',            2, 0, 'LOC_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_DESCRIPTION'),
    ('BUILDING_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_EC',    'LOC_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_EC_NAME',    9999, 'DISTRICT_ENTERTAINMENT_COMPLEX', 2, 6, 'LOC_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_DESCRIPTION');

-- 3. X6 fallback ARENA_COVER: a plot property on the covered city's center plot, read by a per-city +1 amenity row (player-scope collection,
--    one subject set per city). x6_cover.lua writes the property from the arena city's distance rule and attaches the modifier to the player.
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
    ('REQ_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER', 'REQUIREMENT_PLOT_PROPERTY_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER', 'PropertyName',    'TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER'),
    ('REQ_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER', 'PropertyMinimum', '1');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER', 'REQ_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER_AMENITY', 'MODIFIER_PLAYER_CITIES_ADJUST_POLICY_AMENITY', 'REQSET_TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_MITHRIL_PROBE_ARENA_COVER_AMENITY', 'Amount', '2');

-- 4. X7: resource copies and the share resource. Frequency 0, so none is placed on the map. The official Resources table has no tradeable column;
--    the class decides what the deal screen lists (silver-empire test-log #58: only LUXURY and STRATEGIC), so the matrix varies class and Happiness.
INSERT INTO Types (Type, Kind) VALUES
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_SHARE',      'KIND_RESOURCE'),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_LUX',   'KIND_RESOURCE'),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_ART',   'KIND_RESOURCE'),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_BONUS', 'KIND_RESOURCE'),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_STRAT', 'KIND_RESOURCE');

INSERT INTO Resources (ResourceType, Name, ResourceClassType, Happiness, Frequency) VALUES
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_SHARE',      'LOC_RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_SHARE_NAME',      'RESOURCECLASS_ARTIFACT',  0, 0),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_LUX',   'LOC_RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_LUX_NAME',   'RESOURCECLASS_LUXURY',    4, 0),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_ART',   'LOC_RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_ART_NAME',   'RESOURCECLASS_ARTIFACT',  4, 0),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_BONUS', 'LOC_RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_BONUS_NAME', 'RESOURCECLASS_BONUS',     4, 0),
    ('RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_STRAT', 'LOC_RESOURCE_TSOD_TALRONDE_MITHRIL_PROBE_COPY_STRAT_NAME', 'RESOURCECLASS_STRATEGIC', 0, 0);
