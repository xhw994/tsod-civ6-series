-- Gorgon engine probes (issue #81 step 0), never shipped. Defines rows only; the scripts in tests/probes/gorgon_*.lua attach the
-- modifiers with Player:AttachModifierByID and switch them with plot properties. Needs the Cecil mod enabled (the unit and its class tag).
-- Types, effects and argument names copy official rows: UnitPromotions (FLIGHT_DECK_BONUS_AIRCRAFT_SLOT), Leaders (MINOR_CIV_ZANZIBAR_CINNAMON_RESOURCE_BONUS,
-- MINOR_CIV_SCIENTIFIC_YIELD_FOR_CAMPUS), Policies (URBAN_PLANNING_ALLCITYPRODUCTION), Expansion2_Leaders (MINOR_CIV_HATTUSA_IRON_RESOURCE_XP2).

-- 1. Base numbers of the rework on the shipped unit: Flight, 280, upkeep 2, 3 moves, one air slot, 75 anti-air
UPDATE Units
SET PrereqTech = 'TECH_FLIGHT', Cost = 280, Maintenance = 2, BaseMoves = 3, AirSlots = 1, AntiAirCombat = 75
WHERE UnitType = 'UNIT_TSOD_GORGON_PLATFORM';

-- 2. P1 variant B: an Inactive ability that grants one air slot (the carrier promotions use the same modifier type)
-- The tag row is a no-op in a game (the Cecil mod inserts it at LoadOrder 100); it keeps db_load_test clean after a TSOD prefix purge.
INSERT OR IGNORE INTO Tags (Tag, Vocabulary) VALUES
    ('CLASS_TSOD_GORGON_PLATFORM', 'ABILITY_CLASS');
INSERT INTO Types (Type, Kind) VALUES
    ('ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT', 'KIND_ABILITY');
INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive) VALUES
    ('ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT', NULL, NULL, 1);
INSERT INTO TypeTags (Type, Tag) VALUES
    ('ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT', 'CLASS_TSOD_GORGON_PLATFORM');
INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_CE_GORGON_PROBE_AIRSLOT_GRANT', 'MODIFIER_PLAYER_UNIT_GRANT_AIR_SLOTS');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_CE_GORGON_PROBE_AIRSLOT_GRANT', 'Amount', '1');
INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) VALUES
    ('ABILITY_TSOD_CE_GORGON_PROBE_AIRSLOT', 'TSOD_CE_GORGON_PROBE_AIRSLOT_GRANT');

-- 3. P3 food and production: each modifier waits for its own plot property (>= 1) on the plot it is read from
--    DIST: district yield of the City Center (the district plot of the capital)   PLOT: plot yield of the City Center plot
--    CITY: city-level yield of the capital                                        PROD: plot yield of a worked plot (P3b)
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
    ('REQ_TSOD_CE_GORGON_PROBE_P3_DIST', 'REQUIREMENT_PLOT_PROPERTY_MATCHES'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3A_PLOT', 'REQUIREMENT_PLOT_PROPERTY_MATCHES'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3C_CITY', 'REQUIREMENT_PLOT_PROPERTY_MATCHES'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3B_PROD', 'REQUIREMENT_PLOT_PROPERTY_MATCHES');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_CE_GORGON_PROBE_P3_DIST', 'PropertyName', 'TSOD_CE_GORGON_PROBE_P3_DIST'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3_DIST', 'PropertyMinimum', '1'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3A_PLOT', 'PropertyName', 'TSOD_CE_GORGON_PROBE_P3A_PLOT'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3A_PLOT', 'PropertyMinimum', '1'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3C_CITY', 'PropertyName', 'TSOD_CE_GORGON_PROBE_P3C_CITY'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3C_CITY', 'PropertyMinimum', '1'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3B_PROD', 'PropertyName', 'TSOD_CE_GORGON_PROBE_P3B_PROD'),
    ('REQ_TSOD_CE_GORGON_PROBE_P3B_PROD', 'PropertyMinimum', '1');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_CE_GORGON_PROBE_P3_DIST', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_CE_GORGON_PROBE_P3A_PLOT', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_CE_GORGON_PROBE_P3C_CITY', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_CE_GORGON_PROBE_P3B_PROD', 'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_CE_GORGON_PROBE_P3_DIST', 'REQ_TSOD_CE_GORGON_PROBE_P3_DIST'),
    ('REQSET_TSOD_CE_GORGON_PROBE_P3_DIST', 'REQUIRES_DISTRICT_IS_CITY_CENTER'),
    ('REQSET_TSOD_CE_GORGON_PROBE_P3A_PLOT', 'REQ_TSOD_CE_GORGON_PROBE_P3A_PLOT'),
    ('REQSET_TSOD_CE_GORGON_PROBE_P3C_CITY', 'REQ_TSOD_CE_GORGON_PROBE_P3C_CITY'),
    ('REQSET_TSOD_CE_GORGON_PROBE_P3B_PROD', 'REQ_TSOD_CE_GORGON_PROBE_P3B_PROD');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_CE_GORGON_PROBE_P3_DIST_FOOD', 'MODIFIER_PLAYER_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_CE_GORGON_PROBE_P3_DIST'),
    ('TSOD_CE_GORGON_PROBE_P3A_PLOT_FOOD', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_CE_GORGON_PROBE_P3A_PLOT'),
    ('TSOD_CE_GORGON_PROBE_P3C_CITY_FOOD', 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_CHANGE', 'REQSET_TSOD_CE_GORGON_PROBE_P3C_CITY'),
    ('TSOD_CE_GORGON_PROBE_P3B_PLOT_PROD', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_CE_GORGON_PROBE_P3B_PROD');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_CE_GORGON_PROBE_P3_DIST_FOOD', 'YieldType', 'YIELD_FOOD'),
    ('TSOD_CE_GORGON_PROBE_P3_DIST_FOOD', 'Amount', '4'),
    ('TSOD_CE_GORGON_PROBE_P3A_PLOT_FOOD', 'YieldType', 'YIELD_FOOD'),
    ('TSOD_CE_GORGON_PROBE_P3A_PLOT_FOOD', 'Amount', '4'),
    ('TSOD_CE_GORGON_PROBE_P3C_CITY_FOOD', 'YieldType', 'YIELD_FOOD'),
    ('TSOD_CE_GORGON_PROBE_P3C_CITY_FOOD', 'Amount', '4'),
    ('TSOD_CE_GORGON_PROBE_P3B_PLOT_PROD', 'YieldType', 'YIELD_PRODUCTION'),
    ('TSOD_CE_GORGON_PROBE_P3B_PLOT_PROD', 'Amount', '2');

-- 4. P4 resource import: the official import effects mounted on the player's cities (the Silver ledger mounts a player effect on a
--    city collection the same way), each opened by a property on the capital's City Center plot
INSERT INTO Types (Type, Kind) VALUES
    ('MODIFIER_TSOD_CE_GORGON_PROBE_CITIES_FREE_IMPORT', 'KIND_MODIFIER'),
    ('MODIFIER_TSOD_CE_GORGON_PROBE_CITIES_FREE_IMPORT_EXTRACTION', 'KIND_MODIFIER');
INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
    ('MODIFIER_TSOD_CE_GORGON_PROBE_CITIES_FREE_IMPORT', 'COLLECTION_PLAYER_CITIES', 'EFFECT_ADJUST_PLAYER_FREE_RESOURCE_IMPORT'),
    ('MODIFIER_TSOD_CE_GORGON_PROBE_CITIES_FREE_IMPORT_EXTRACTION', 'COLLECTION_PLAYER_CITIES', 'EFFECT_ADJUST_PLAYER_FREE_RESOURCE_IMPORT_EXTRACTION');
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_SILK', 'REQUIREMENT_PLOT_PROPERTY_MATCHES'),
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_WINE', 'REQUIREMENT_PLOT_PROPERTY_MATCHES'),
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_IRON', 'REQUIREMENT_PLOT_PROPERTY_MATCHES');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_SILK', 'PropertyName', 'TSOD_CE_GORGON_PROBE_IMP_SILK'),
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_SILK', 'PropertyMinimum', '1'),
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_WINE', 'PropertyName', 'TSOD_CE_GORGON_PROBE_IMP_WINE'),
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_WINE', 'PropertyMinimum', '1'),
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_IRON', 'PropertyName', 'TSOD_CE_GORGON_PROBE_IMP_IRON'),
    ('REQ_TSOD_CE_GORGON_PROBE_IMP_IRON', 'PropertyMinimum', '1');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_CE_GORGON_PROBE_IMP_SILK', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_CE_GORGON_PROBE_IMP_WINE', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_CE_GORGON_PROBE_IMP_IRON', 'REQUIREMENTSET_TEST_ALL');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_CE_GORGON_PROBE_IMP_SILK', 'REQ_TSOD_CE_GORGON_PROBE_IMP_SILK'),
    ('REQSET_TSOD_CE_GORGON_PROBE_IMP_WINE', 'REQ_TSOD_CE_GORGON_PROBE_IMP_WINE'),
    ('REQSET_TSOD_CE_GORGON_PROBE_IMP_IRON', 'REQ_TSOD_CE_GORGON_PROBE_IMP_IRON');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_CE_GORGON_PROBE_IMPORT_SILK', 'MODIFIER_TSOD_CE_GORGON_PROBE_CITIES_FREE_IMPORT', 'REQSET_TSOD_CE_GORGON_PROBE_IMP_SILK'),
    ('TSOD_CE_GORGON_PROBE_IMPORT_WINE', 'MODIFIER_TSOD_CE_GORGON_PROBE_CITIES_FREE_IMPORT', 'REQSET_TSOD_CE_GORGON_PROBE_IMP_WINE'),
    ('TSOD_CE_GORGON_PROBE_EXTRACT_IRON', 'MODIFIER_TSOD_CE_GORGON_PROBE_CITIES_FREE_IMPORT_EXTRACTION', 'REQSET_TSOD_CE_GORGON_PROBE_IMP_IRON');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_CE_GORGON_PROBE_IMPORT_SILK', 'ResourceType', 'RESOURCE_SILK'),
    ('TSOD_CE_GORGON_PROBE_IMPORT_SILK', 'Amount', '1'),
    ('TSOD_CE_GORGON_PROBE_IMPORT_WINE', 'ResourceType', 'RESOURCE_WINE'),
    ('TSOD_CE_GORGON_PROBE_IMPORT_WINE', 'Amount', '1'),
    ('TSOD_CE_GORGON_PROBE_EXTRACT_IRON', 'ResourceType', 'RESOURCE_IRON'),
    ('TSOD_CE_GORGON_PROBE_EXTRACT_IRON', 'Amount', '2');

-- 5. P4 control: the official owner-mounted import type with no requirement, one coffee (the official Zanzibar rows import cinnamon and cloves this way)
INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_CE_GORGON_PROBE_IMPORT_CTRL_COFFEE', 'MODIFIER_PLAYER_ADJUST_FREE_RESOURCE_IMPORT');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_CE_GORGON_PROBE_IMPORT_CTRL_COFFEE', 'ResourceType', 'RESOURCE_COFFEE'),
    ('TSOD_CE_GORGON_PROBE_IMPORT_CTRL_COFFEE', 'Amount', '1');
