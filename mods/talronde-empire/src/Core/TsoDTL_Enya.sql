-- Talronde leader Enya (#77): leader ability "Eternal Cradle". Her agenda and AI lists are in TsoDTL_LeaderAgendas.sql.
-- Symbols (docs/balance-analysis.md section 6): ENYA_TOURISM_PER_OVERFLOW and ENYA_BRANCH_TOURISM_PCT live in Scripts/TsoDTL_Enya.lua; the ledgers
-- below only hold binary digits of the script's results. Tuning values without a balance-analysis row are at the TUNING lines.
-- The Coming-of-Age block is not here: REQSET_TSOD_TALRONDE_NOT_ENYA in TsoDTL_Rite.sql keeps the project locked, and nothing below unlocks it.

INSERT INTO Types (Type, Kind) VALUES
    ('ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD', 'KIND_ABILITY'),
    ('TRAIT_AGENDA_TSOD_TALRONDE_ENYA',         'KIND_TRAIT');
INSERT INTO Traits (TraitType) VALUES ('TRAIT_AGENDA_TSOD_TALRONDE_ENYA');

-- 1. The two ledgers. A modifier cannot be detached, so a variable amount is one fixed modifier of 2^Digit per binary digit, switched by a plot
-- property: the script writes TSOD_TALRONDE_ENYA_<Ledger>_<Digit> = 1 on City Center plots.
-- SANCT ("Sanctuary Gaze", every city): overflow Amenities x ENYA_TOURISM_PER_OVERFLOW, as culture (a city modifier) and as tourism (a modifier on
-- the City Center district).
-- BRANCH (the capital): ENYA_BRANCH_TOURISM_PCT x the share of foreign majors that host a Mithril Vault Branch, as a percent of the owner's own
-- outgoing tourism (official Computers +25, Environmentalism +25). It acts one way by construction and needs no Open Borders and no trade route.
CREATE TEMPORARY TABLE TsoDTL_EnyaDigits (Ledger TEXT, Digit INTEGER);
INSERT INTO TsoDTL_EnyaDigits VALUES
    ('SANCT', 0), ('SANCT', 1), ('SANCT', 2), ('SANCT', 3), ('SANCT', 4), ('SANCT', 5), ('SANCT', 6),
    ('BRANCH', 0), ('BRANCH', 1), ('BRANCH', 2), ('BRANCH', 3), ('BRANCH', 4);

-- 2. Requirement sets: one row per member, with the argument that tells the requirement's type. An official requirement has no argument here.
CREATE TEMPORARY TABLE TsoDTL_EnyaSets (SetId TEXT, RequirementId TEXT, Argument TEXT, Value TEXT);
INSERT INTO TsoDTL_EnyaSets VALUES
    ('REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', 'REQ_TSOD_TALRONDE_ENYA_TERRAIN_SNOW',         'TerrainType', 'TERRAIN_SNOW'),
    ('REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', 'REQ_TSOD_TALRONDE_ENYA_TERRAIN_SNOW_HILLS',   'TerrainType', 'TERRAIN_SNOW_HILLS'),
    ('REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', 'REQ_TSOD_TALRONDE_ENYA_TERRAIN_TUNDRA',       'TerrainType', 'TERRAIN_TUNDRA'),
    ('REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', 'REQ_TSOD_TALRONDE_ENYA_TERRAIN_TUNDRA_HILLS', 'TerrainType', 'TERRAIN_TUNDRA_HILLS'),
    -- the script writes this property for cities founded on snow or tundra
    ('REQSET_TSOD_TALRONDE_ENYA_COLD_CITY',    'REQ_TSOD_TALRONDE_ENYA_COLD_CITY',            'PropertyName', 'TSOD_TALRONDE_ENYA_COLD'),
    ('REQSET_TSOD_TALRONDE_ENYA_UNIT_IN_OWN_TERRITORY', 'UNIT_IN_OWNER_TERRITORY_REQUIREMENT', NULL, NULL);

-- A player-level subject cannot read a plot property, so a BRANCH digit asks "does the player own at least one City Center whose plot holds the
-- digit": its PLAYER set counts the player's districts that pass its DISTRICT set (the Silver Accounting shape).
INSERT INTO TsoDTL_EnyaSets
WITH Digits(Id, Ledger, Digit) AS (SELECT 'TSOD_TALRONDE_ENYA_' || Ledger, Ledger, Digit FROM TsoDTL_EnyaDigits)
SELECT 'REQSET_' || Id || '_DISTRICT_' || Digit, 'REQ_' || Id || '_BIT_' || Digit, 'PropertyName', Id || '_' || Digit FROM Digits
UNION ALL SELECT 'REQSET_' || Id || '_DISTRICT_' || Digit, 'REQ_TSOD_TALRONDE_ENYA_CITY_CENTER', 'DistrictType', 'DISTRICT_CITY_CENTER' FROM Digits
UNION ALL SELECT 'REQSET_' || Id || '_CITY_' || Digit, 'REQ_' || Id || '_BIT_' || Digit, 'PropertyName', Id || '_' || Digit
          FROM Digits WHERE Ledger = 'SANCT'
UNION ALL SELECT 'REQSET_' || Id || '_PLAYER_' || Digit, 'REQ_' || Id || '_PLAYER_' || Digit, 'RequirementSetId', 'REQSET_' || Id || '_DISTRICT_' || Digit
          FROM Digits WHERE Ledger = 'BRANCH';

INSERT INTO Requirements (RequirementId, RequirementType)
SELECT DISTINCT RequirementId, CASE Argument
    WHEN 'TerrainType'      THEN 'REQUIREMENT_PLOT_TERRAIN_TYPE_MATCHES'
    WHEN 'PropertyName'     THEN 'REQUIREMENT_PLOT_PROPERTY_MATCHES'
    WHEN 'DistrictType'     THEN 'REQUIREMENT_DISTRICT_TYPE_MATCHES'
    WHEN 'RequirementSetId' THEN 'REQUIREMENT_COLLECTION_COUNT_ATLEAST' END
FROM TsoDTL_EnyaSets WHERE Argument IS NOT NULL;

INSERT INTO RequirementArguments (RequirementId, Name, Value)
SELECT RequirementId, Argument, Value FROM TsoDTL_EnyaSets WHERE Argument IS NOT NULL
UNION SELECT RequirementId, 'PropertyMinimum', '1' FROM TsoDTL_EnyaSets WHERE Argument = 'PropertyName'
UNION SELECT RequirementId, 'CollectionType', 'COLLECTION_PLAYER_DISTRICTS' FROM TsoDTL_EnyaSets WHERE Argument = 'RequirementSetId'
UNION SELECT RequirementId, 'Count', '1' FROM TsoDTL_EnyaSets WHERE Argument = 'RequirementSetId';

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
SELECT DISTINCT SetId, CASE Argument WHEN 'TerrainType' THEN 'REQUIREMENTSET_TEST_ANY' ELSE 'REQUIREMENTSET_TEST_ALL' END FROM TsoDTL_EnyaSets;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) SELECT SetId, RequirementId FROM TsoDTL_EnyaSets;

-- 3. Modifiers, one row each. All hang on the leader trait except SHIELD_STRENGTH, which hangs on the Great Shield ability.
CREATE TEMPORARY TABLE TsoDTL_EnyaModifiers (ModifierId TEXT, ModifierType TEXT, SubjectSet TEXT, Amount INTEGER, Argument TEXT, Value TEXT);
INSERT INTO TsoDTL_EnyaModifiers VALUES
    -- TUNING: ENYA_COLD_YIELD = 1 culture and 1 production on every owned snow or tundra plot.
    ('TSOD_TALRONDE_ENYA_COLD_CULTURE',    'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', 1, 'YieldType', 'YIELD_CULTURE'),
    ('TSOD_TALRONDE_ENYA_COLD_PRODUCTION', 'MODIFIER_PLAYER_ADJUST_PLOT_YIELD', 'REQSET_TSOD_TALRONDE_ENYA_COLD_TERRAIN', 1, 'YieldType', 'YIELD_PRODUCTION'),
    -- TUNING: ENYA_COLD_APPEAL = 2 (the Eiffel Tower value; snow and tundra plots start at 0), on every plot of the city: appeal has no per-plot effect.
    ('TSOD_TALRONDE_ENYA_COLD_APPEAL',     'MODIFIER_PLAYER_CITIES_ADJUST_CITY_APPEAL', 'REQSET_TSOD_TALRONDE_ENYA_COLD_CITY', 2, NULL, NULL),
    -- TUNING: ENYA_SHIELD_CS = 5 (official Cossack and Digger local bonuses). Strength comes from an ability, as in official ABILITY_TRIEU_FEATURES.
    ('TSOD_TALRONDE_ENYA_GRANT_SHIELD',    'MODIFIER_PLAYER_UNITS_GRANT_ABILITY', NULL, NULL, 'AbilityType', 'ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD'),
    ('TSOD_TALRONDE_ENYA_SHIELD_STRENGTH', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'REQSET_TSOD_TALRONDE_ENYA_UNIT_IN_OWN_TERRITORY', 5, NULL, NULL),
    -- TUNING: ENYA_SHIELD_HEAL = 10 (official Water of Life value). Healing is player-wide and picks the territory with its Type argument, as official
    -- COTHON_HEALFRIENDLY does; an in-owner-territory requirement heals nothing.
    ('TSOD_TALRONDE_ENYA_SHIELD_HEAL',     'MODIFIER_PLAYER_UNITS_ADJUST_HEAL_PER_TURN', NULL, 10, 'Type', 'FRIENDLY');

INSERT INTO TsoDTL_EnyaModifiers
SELECT 'TSOD_TALRONDE_ENYA_SANCT_CULTURE_' || Digit, 'MODIFIER_PLAYER_CITIES_ADJUST_CITY_YIELD_CHANGE',
       'REQSET_TSOD_TALRONDE_ENYA_SANCT_CITY_' || Digit, 1 << Digit, 'YieldType', 'YIELD_CULTURE' FROM TsoDTL_EnyaDigits WHERE Ledger = 'SANCT'
UNION ALL SELECT 'TSOD_TALRONDE_ENYA_SANCT_TOURISM_' || Digit, 'MODIFIER_PLAYER_DISTRICTS_ADJUST_TOURISM_CHANGE',
       'REQSET_TSOD_TALRONDE_ENYA_SANCT_DISTRICT_' || Digit, 1 << Digit, NULL, NULL FROM TsoDTL_EnyaDigits WHERE Ledger = 'SANCT'
UNION ALL SELECT 'TSOD_TALRONDE_ENYA_BRANCH_TOURISM_' || Digit, 'MODIFIER_PLAYER_ADJUST_TOURISM',
       'REQSET_TSOD_TALRONDE_ENYA_BRANCH_PLAYER_' || Digit, 1 << Digit, NULL, NULL FROM TsoDTL_EnyaDigits WHERE Ledger = 'BRANCH';

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) SELECT ModifierId, ModifierType, SubjectSet FROM TsoDTL_EnyaModifiers;
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT ModifierId, 'Amount', Amount FROM TsoDTL_EnyaModifiers WHERE Amount IS NOT NULL
UNION ALL SELECT ModifierId, Argument, Value FROM TsoDTL_EnyaModifiers WHERE Argument IS NOT NULL;
INSERT INTO TraitModifiers (TraitType, ModifierId)
SELECT 'TRAIT_LEADER_TSOD_TALRONDE_ENYA', ModifierId FROM TsoDTL_EnyaModifiers WHERE ModifierId <> 'TSOD_TALRONDE_ENYA_SHIELD_STRENGTH';

-- Inactive: only GRANT_SHIELD gives the ability. No name and description, so the unit panel does not list it.
INSERT INTO UnitAbilities (UnitAbilityType, Inactive) VALUES ('ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD', 1);
INSERT INTO TypeTags (Type, Tag) VALUES ('ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD', 'CLASS_ALL_COMBAT_UNITS');
INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) VALUES
    ('ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD', 'TSOD_TALRONDE_ENYA_SHIELD_STRENGTH');

DROP TABLE TsoDTL_EnyaDigits;
DROP TABLE TsoDTL_EnyaSets;
DROP TABLE TsoDTL_EnyaModifiers;
