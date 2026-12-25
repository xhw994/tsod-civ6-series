-- Talronde leader Andar (Speaker Andar), leader ability "Power of Credibility" (docs/master-plan.md section 8.1, docs/impl-plan.md section 4.3 WP5):
-- Gold purchase of districts and the Full Recovery abilities. His agenda and AI lists are in TsoDTL_LeaderAgendas.sql.
-- The keep-fee bonus, the +1 diplomatic visibility and the lending ledger are in Scripts/TsoDTL_Andar.lua.

INSERT INTO Types (Type, Kind) VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE', 'KIND_ABILITY'),
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED',  'KIND_ABILITY'),
    ('TRAIT_AGENDA_TSOD_TALRONDE_ANDAR',        'KIND_TRAIT');
INSERT INTO Traits (TraitType) VALUES ('TRAIT_AGENDA_TSOD_TALRONDE_ANDAR');

-- 1. Requirement sets, one row per member.
-- CITY_HAS_VAULT names the district by string only: TsoDTL_MithrilVault.sql loads later.
-- ATTACKS_*: no requirement names the opponent, but a plot property requirement in a combat modifier reads the defender's plot (melee and ranged).
-- The script marks the plots of each side of a lending default, and each side's strength applies only when it attacks a plot of the other side.
CREATE TEMPORARY TABLE TsoDTL_AndarSets (SetId TEXT, RequirementId TEXT, RequirementType TEXT, Argument TEXT, Value TEXT);
INSERT INTO TsoDTL_AndarSets VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT', 'REQ_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT',
     'REQUIREMENT_CITY_HAS_DISTRICT', 'DistrictType', 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT'),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR',   'REQ_TSOD_TALRONDE_ANDAR_ATTACKING', 'REQUIREMENT_PLAYER_IS_ATTACKING', NULL, NULL),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR',   'REQ_TSOD_TALRONDE_ANDAR_DEBTOR_HERE',
     'REQUIREMENT_PLOT_PROPERTY_MATCHES', 'PropertyName', 'TSOD_TALRONDE_ANDAR_DEBTOR_HERE'),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR', 'REQ_TSOD_TALRONDE_ANDAR_ATTACKING', 'REQUIREMENT_PLAYER_IS_ATTACKING', NULL, NULL),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR', 'REQ_TSOD_TALRONDE_ANDAR_CREDITOR_HERE',
     'REQUIREMENT_PLOT_PROPERTY_MATCHES', 'PropertyName', 'TSOD_TALRONDE_ANDAR_CREDITOR_HERE');

INSERT INTO Requirements (RequirementId, RequirementType) SELECT DISTINCT RequirementId, RequirementType FROM TsoDTL_AndarSets;
INSERT INTO RequirementArguments (RequirementId, Name, Value)
SELECT RequirementId, Argument, Value FROM TsoDTL_AndarSets WHERE Argument IS NOT NULL
UNION ALL SELECT RequirementId, 'PropertyMinimum', '1' FROM TsoDTL_AndarSets WHERE Argument = 'PropertyName';
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) SELECT DISTINCT SetId, 'REQUIREMENTSET_TEST_ALL' FROM TsoDTL_AndarSets;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) SELECT SetId, RequirementId FROM TsoDTL_AndarSets;

-- 2. Modifiers.
-- PURCHASE_DISTRICTS goes to every city that holds a Mithril Vault (T41) and attaches the official governor Contractor's effect
-- (CONTRACTOR_ENABLE_DISTRICT_PURCHASE). Its Great People purchase is deliberately absent: Andar does not touch Great Person buying.
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS',         'MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER',      'REQSET_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT'),
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY', 'MODIFIER_CITY_ADJUST_CAN_PURCHASE_DISTRICTS', NULL),
    ('TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH',       'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',        'REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR'),
    ('TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH',        'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH',        'REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS',         'ModifierId',  'TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY'),
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY', 'CanPurchase', '1'),
    -- ANDAR_DEFAULT_CS = 5 (docs/balance-analysis.md section 6); the defaulting side loses the same number
    ('TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH',       'Amount',      '5');
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT 'TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH', Name, -Value FROM ModifierArguments WHERE ModifierId = 'TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH';
INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES ('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS');

-- 3. Full Recovery: one ability for each side while a default is being collected, FORECLOSURE for Andar and FORECLOSED for the debtor.
-- Both are Inactive; the script grants them.
CREATE TEMPORARY TABLE TsoDTL_AndarAbilities (Id TEXT);
INSERT INTO TsoDTL_AndarAbilities VALUES ('TSOD_TALRONDE_ANDAR_FORECLOSURE'), ('TSOD_TALRONDE_ANDAR_FORECLOSED');
INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive)
SELECT 'ABILITY_' || Id, 'LOC_ABILITY_' || Id || '_NAME', 'LOC_ABILITY_' || Id || '_DESCRIPTION', 1 FROM TsoDTL_AndarAbilities ORDER BY rowid;
INSERT INTO TypeTags (Type, Tag) SELECT 'ABILITY_' || Id, 'CLASS_ALL_COMBAT_UNITS' FROM TsoDTL_AndarAbilities;
INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId) SELECT 'ABILITY_' || Id, Id || '_STRENGTH' FROM TsoDTL_AndarAbilities;
INSERT INTO ModifierStrings (ModifierId, Context, Text)
SELECT Id || '_STRENGTH', 'Preview', 'LOC_ABILITY_' || Id || '_PREVIEW' FROM TsoDTL_AndarAbilities;

DROP TABLE TsoDTL_AndarSets;
DROP TABLE TsoDTL_AndarAbilities;
