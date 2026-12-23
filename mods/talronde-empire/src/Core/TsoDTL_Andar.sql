-- Talronde leader Andar (Speaker Andar), leader ability "Power of Credibility" (docs/master-plan.md section 8.1, docs/impl-plan.md section 4.3 WP5).
-- Data part: Gold purchase of districts, the Full Recovery ability, the public agenda and the AI lists.
-- Not here: the keep-fee bonus, the +1 diplomatic visibility and the lending ledger. They are in Scripts/TsoDTL_Andar.lua.
-- Loaded in TsoDTL_IG_Core and first in its alphabetical order: rows of later files (the Mithril Vault district, the Extreme Arena, the envoy unit)
-- are named by string only, nothing here points at them with a foreign key.
-- Balance symbol ANDAR_DEFAULT_CS (docs/balance-analysis.md section 6) is the Amount of TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH below.

-- 1. Types. The leader, its civ link and its trait row are in Core/TsoDTL_Leader_Andar.sql.
INSERT INTO Types (Type, Kind)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE', 'KIND_ABILITY'),
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED', 'KIND_ABILITY'),
    ('TRAIT_AGENDA_TSOD_TALRONDE_ANDAR', 'KIND_TRAIT');

-- 2. Gold purchase of districts in every city that holds a Mithril Vault (T41).
-- The wrapper is attached to every city of the player and carries the per-city test; the inner modifier is the official governor Contractor's effect
-- (CONTRACTOR_ENABLE_DISTRICT_PURCHASE). The grants of Great People purchases are deliberately absent: Andar does not touch Great Person buying.
INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT', 'REQUIREMENT_CITY_HAS_DISTRICT');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT', 'DistrictType', 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT', 'REQ_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS',         'MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER',      'REQSET_TSOD_TALRONDE_ANDAR_CITY_HAS_VAULT'),
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY', 'MODIFIER_CITY_ADJUST_CAN_PURCHASE_DISTRICTS', NULL);

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS',         'ModifierId',  'TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY'),
    ('TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS_IN_CITY', 'CanPurchase', '1');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_ANDAR_PURCHASE_DISTRICTS');

-- 3. Full Recovery: the combat strength of the two sides while a lending default is being collected. Both abilities are inactive; the script switches them on.
-- No requirement names the opponent, but a plot property requirement in a combat modifier reads the defender's plot (melee and ranged): the script marks
-- the plots of each side, and each modifier applies only when its owner attacks a plot of the other side (Scripts/TsoDTL_Andar.lua).
INSERT INTO TypeTags (Type, Tag)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE', 'CLASS_ALL_COMBAT_UNITS'),
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED',  'CLASS_ALL_COMBAT_UNITS');

INSERT INTO UnitAbilities (UnitAbilityType, Name, Description, Inactive)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE',
     'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_NAME',
     'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_DESCRIPTION', 1),
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED',
     'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_NAME',
     'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_DESCRIPTION', 1);

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES
    ('REQ_TSOD_TALRONDE_ANDAR_ATTACKING',     'REQUIREMENT_PLAYER_IS_ATTACKING'),
    ('REQ_TSOD_TALRONDE_ANDAR_DEBTOR_HERE',   'REQUIREMENT_PLOT_PROPERTY_MATCHES'),
    ('REQ_TSOD_TALRONDE_ANDAR_CREDITOR_HERE', 'REQUIREMENT_PLOT_PROPERTY_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES
    ('REQ_TSOD_TALRONDE_ANDAR_DEBTOR_HERE',   'PropertyName',    'TSOD_TALRONDE_ANDAR_DEBTOR_HERE'),
    ('REQ_TSOD_TALRONDE_ANDAR_DEBTOR_HERE',   'PropertyMinimum', '1'),
    ('REQ_TSOD_TALRONDE_ANDAR_CREDITOR_HERE', 'PropertyName',    'TSOD_TALRONDE_ANDAR_CREDITOR_HERE'),
    ('REQ_TSOD_TALRONDE_ANDAR_CREDITOR_HERE', 'PropertyMinimum', '1');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR',   'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
VALUES
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR',   'REQ_TSOD_TALRONDE_ANDAR_ATTACKING'),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR',   'REQ_TSOD_TALRONDE_ANDAR_DEBTOR_HERE'),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR', 'REQ_TSOD_TALRONDE_ANDAR_ATTACKING'),
    ('REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR', 'REQ_TSOD_TALRONDE_ANDAR_CREDITOR_HERE');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH', 'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_DEBTOR'),
    ('TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH',  'MODIFIER_UNIT_ADJUST_COMBAT_STRENGTH', 'REQSET_TSOD_TALRONDE_ANDAR_ATTACKS_CREDITOR');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH', 'Amount', '5');

-- The defaulting side loses the same number, so ANDAR_DEFAULT_CS is written once, above.
INSERT INTO ModifierArguments (ModifierId, Name, Value)
SELECT 'TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH', Name, -Value
FROM ModifierArguments WHERE ModifierId = 'TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH' AND Name = 'Amount';

INSERT INTO UnitAbilityModifiers (UnitAbilityType, ModifierId)
VALUES
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE', 'TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH'),
    ('ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED',  'TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_TALRONDE_ANDAR_FORECLOSURE_STRENGTH', 'Preview', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_PREVIEW'),
    ('TSOD_TALRONDE_ANDAR_FORECLOSED_STRENGTH',  'Preview', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_PREVIEW');

-- 4. Public agenda "Repayment Day" (docs/dialogue-draft.md section 3.4; volume 1, chapter 29, line 1541).
-- Likes civilizations that send trade routes to Andar's cities (the official Billionaire agenda's modifier, same arguments except that it has no
-- penalty for civilizations that do not trade); dislikes civilizations that declare a surprise war (the official Backstab Averse modifier, -10,
-- one point back every 10 turns).
INSERT INTO Traits (TraitType)
VALUES
    ('TRAIT_AGENDA_TSOD_TALRONDE_ANDAR');

INSERT INTO Agendas (AgendaType, Name, Description)
VALUES
    ('AGENDA_TSOD_TALRONDE_ANDAR', 'LOC_AGENDA_TSOD_TALRONDE_ANDAR_NAME', 'LOC_AGENDA_TSOD_TALRONDE_ANDAR_DESCRIPTION');

INSERT INTO AgendaTraits (AgendaType, TraitType)
VALUES
    ('AGENDA_TSOD_TALRONDE_ANDAR', 'TRAIT_AGENDA_TSOD_TALRONDE_ANDAR');

INSERT INTO HistoricalAgendas (LeaderType, AgendaType)
VALUES
    ('LEADER_TSOD_TALRONDE_ANDAR', 'AGENDA_TSOD_TALRONDE_ANDAR');

-- An AI that rolled one of the official agendas this one copies would count the same behavior twice.
INSERT INTO ExclusiveAgendas (AgendaOne, AgendaTwo)
VALUES
    ('AGENDA_TSOD_TALRONDE_ANDAR', 'AGENDA_BILLIONAIRE'),
    ('AGENDA_TSOD_TALRONDE_ANDAR', 'AGENDA_BACKSTAB_AVERSE');

INSERT INTO Modifiers (ModifierId, ModifierType, OwnerRequirementSetId, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'MODIFIER_PLAYER_DIPLOMACY_TRADE_RELATIONS', 'ON_TURN_STARTED', 'PLAYER_IS_MAJOR_CIV_KNOWN_30_TURNS');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId)
VALUES
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'MODIFIER_PLAYER_DIPLOMACY_SIMPLE_MODIFIER', 'PLAYER_DECLARES_SURPRISE_WAR');

INSERT INTO ModifierArguments (ModifierId, Name, Value)
VALUES
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'BonusPerRoute',             '1'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'TradeBonus',                '3'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'NoTradePenalty',            '0'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'OnlyInboundTrade',          '1'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'StatementKey',              'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_TRADE'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'InitialValue',              '-10'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'ReductionTurns',            '10'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'ReductionValue',            '-1'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'StatementKey',              'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'SimpleModifierDescription', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR');

INSERT INTO ModifierStrings (ModifierId, Context, Text)
VALUES
    ('TSOD_TALRONDE_ANDAR_AGENDA_TRADE',        'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'Sample', 'LOC_TOOLTIP_SAMPLE_DIPLOMACY_ALL');

INSERT INTO TraitModifiers (TraitType, ModifierId)
VALUES
    ('TRAIT_AGENDA_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_ANDAR_AGENDA_TRADE'),
    ('TRAIT_AGENDA_TSOD_TALRONDE_ANDAR', 'TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR');

-- 5. AI lists. The agenda list is bound to the agenda trait; the others to Andar's leader trait.
-- Andar leans on gold, trade and the Council's diplomacy: Diplomatic and Cultural victory strategies, the Mithril Vault in place of the Commercial Hub,
-- banks, the Extreme Arena, Traders and the branch envoy. Values follow the official lists: strategy values are negative offsets, the others are 0 or 1.
INSERT INTO AiListTypes (ListType)
VALUES
    ('TSOD_TALRONDE_ANDAR_VICTORIES'),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS'),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS'),
    ('TSOD_TALRONDE_ANDAR_UNITS'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_PSEUDOYIELDS');

INSERT INTO AiLists (ListType, LeaderType, AgendaType, System)
VALUES
    ('TSOD_TALRONDE_ANDAR_VICTORIES',           'TRAIT_LEADER_TSOD_TALRONDE_ANDAR', NULL,                               'Strategies'),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS',           'TRAIT_LEADER_TSOD_TALRONDE_ANDAR', NULL,                               'Districts'),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',           'TRAIT_LEADER_TSOD_TALRONDE_ANDAR', NULL,                               'Buildings'),
    ('TSOD_TALRONDE_ANDAR_UNITS',               'TRAIT_LEADER_TSOD_TALRONDE_ANDAR', NULL,                               'Units'),
    ('TSOD_TALRONDE_ANDAR_AGENDA_PSEUDOYIELDS', NULL,                               'TRAIT_AGENDA_TSOD_TALRONDE_ANDAR', 'PseudoYields');

INSERT INTO AiFavoredItems (ListType, Item, Favored, Value)
VALUES
    ('TSOD_TALRONDE_ANDAR_VICTORIES',           'VICTORY_STRATEGY_DIPLOMATIC_VICTORY',        1, -2),
    ('TSOD_TALRONDE_ANDAR_VICTORIES',           'VICTORY_STRATEGY_CULTURAL_VICTORY',          1, -1),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS',           'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT',       1, 0),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS',           'DISTRICT_COMMERCIAL_HUB',                    1, 0),
    ('TSOD_TALRONDE_ANDAR_DISTRICTS',           'DISTRICT_GOVERNMENT',                        1, 0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',           'BUILDING_TSOD_TALRONDE_EXTREME_ARENA',       1, 0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',           'BUILDING_MARKET',                            1, 0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',           'BUILDING_BANK',                              1, 0),
    ('TSOD_TALRONDE_ANDAR_BUILDINGS',           'BUILDING_STOCK_EXCHANGE',                    1, 0),
    ('TSOD_TALRONDE_ANDAR_UNITS',               'UNIT_TSOD_TALRONDE_MITHRIL_ENVOY',           1, 1),
    ('TSOD_TALRONDE_ANDAR_UNITS',               'UNIT_TRADER',                                1, 1),
    ('TSOD_TALRONDE_ANDAR_AGENDA_PSEUDOYIELDS', 'PSEUDOYIELD_UNIT_TRADE',                     1, 50);
