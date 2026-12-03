-- WP1 Belsetia Morningstar (female empress): the leader, civ-leader link, leader ability shell, loading screen and diplomacy background.
-- Second within its action, after TsoDSE_Civilization.sql; the art names are delivered by WP12.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('LEADER_TSOD_BELSETIA_MORNINGSTAR',       'KIND_LEADER'),
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'KIND_TRAIT');

-- 2. Leader
-- InheritFrom LEADER_DEFAULT brings TRAIT_LEADER_MAJOR_CIV and the other default behavior (official convention).
INSERT INTO Leaders (LeaderType, Name, InheritFrom, Sex)
VALUES
    ('LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LOC_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME',
     'LEADER_DEFAULT',
     'Female');

-- 3. Civ-leader link; capital is the first city name
INSERT INTO CivilizationLeaders (CivilizationType, LeaderType, CapitalName)
VALUES
    ('CIVILIZATION_TSOD_SILVER_EMPIRE',
     'LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LOC_CITY_NAME_TSOD_SILVER_001');

-- 4. Shell of the leader ability (modifiers attached by WP5)
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME',
     'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION');

INSERT INTO LeaderTraits (LeaderType, TraitType)
VALUES
    ('LEADER_TSOD_BELSETIA_MORNINGSTAR', 'TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR');

-- 5. Loading screen: texture names only, no LeaderText (the UI skips a null LeaderText).
-- PlayDawnOfManAudio 0: the shared Play_DawnOfMan_Speech picks its civilization line by a switch that has no value for
-- a mod civilization, so it would play only the era line. UI/TsoDSE_DawnSpeech.lua plays Belsetia's own narration.
INSERT INTO LoadingInfo (LeaderType, ForegroundImage, BackgroundImage, PlayDawnOfManAudio)
VALUES
    ('LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LEADER_TSOD_BELSETIA_MORNINGSTAR_LOADING_FOREGROUND',
     'LEADER_TSOD_BELSETIA_MORNINGSTAR_LOADING_BACKGROUND',
     0);

-- 6. Diplomacy screen background
INSERT INTO DiplomacyInfo (Type, BackgroundImage)
VALUES
    ('LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LEADER_TSOD_BELSETIA_MORNINGSTAR_DIPLOMACY_BACKGROUND');

-- 7. Sacred Covenant, war law: the empress never starts an aggressive war. Same shape as TRAIT_NO_SUPRISE_WAR_FOR_CANADA
-- (MODIFIER_PLAYER_ADJUST_BANNED_DIPLOMATIC_ACTION, Banned = 1). The just wars stay open: protectorate, liberation, reconquest, retribution,
-- and every war that is declared on her or that an alliance or an emergency brings her into.
INSERT INTO Modifiers (ModifierId, ModifierType) VALUES
    ('TSOD_SILVER_BAN_SURPRISE_WAR',    'MODIFIER_PLAYER_ADJUST_BANNED_DIPLOMATIC_ACTION'),
    ('TSOD_SILVER_BAN_FORMAL_WAR',      'MODIFIER_PLAYER_ADJUST_BANNED_DIPLOMATIC_ACTION'),
    ('TSOD_SILVER_BAN_TERRITORIAL_WAR', 'MODIFIER_PLAYER_ADJUST_BANNED_DIPLOMATIC_ACTION'),
    ('TSOD_SILVER_BAN_COLONIAL_WAR',    'MODIFIER_PLAYER_ADJUST_BANNED_DIPLOMATIC_ACTION'),
    ('TSOD_SILVER_BAN_JOINT_WAR',       'MODIFIER_PLAYER_ADJUST_BANNED_DIPLOMATIC_ACTION'),
    ('TSOD_SILVER_BAN_THIRD_PARTY_WAR', 'MODIFIER_PLAYER_ADJUST_BANNED_DIPLOMATIC_ACTION');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_SILVER_BAN_SURPRISE_WAR',    'DiplomaticActionType', 'DIPLOACTION_DECLARE_SURPRISE_WAR'),
    ('TSOD_SILVER_BAN_SURPRISE_WAR',    'Banned',               '1'),
    ('TSOD_SILVER_BAN_FORMAL_WAR',      'DiplomaticActionType', 'DIPLOACTION_DECLARE_FORMAL_WAR'),
    ('TSOD_SILVER_BAN_FORMAL_WAR',      'Banned',               '1'),
    ('TSOD_SILVER_BAN_TERRITORIAL_WAR', 'DiplomaticActionType', 'DIPLOACTION_DECLARE_TERRITORIAL_WAR'),
    ('TSOD_SILVER_BAN_TERRITORIAL_WAR', 'Banned',               '1'),
    ('TSOD_SILVER_BAN_COLONIAL_WAR',    'DiplomaticActionType', 'DIPLOACTION_DECLARE_COLONIAL_WAR'),
    ('TSOD_SILVER_BAN_COLONIAL_WAR',    'Banned',               '1'),
    ('TSOD_SILVER_BAN_JOINT_WAR',       'DiplomaticActionType', 'DIPLOACTION_JOINT_WAR'),
    ('TSOD_SILVER_BAN_JOINT_WAR',       'Banned',               '1'),
    ('TSOD_SILVER_BAN_THIRD_PARTY_WAR', 'DiplomaticActionType', 'DIPLOACTION_THIRD_PARTY_WAR'),
    ('TSOD_SILVER_BAN_THIRD_PARTY_WAR', 'Banned',               '1');

INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'TSOD_SILVER_BAN_SURPRISE_WAR'),
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'TSOD_SILVER_BAN_FORMAL_WAR'),
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'TSOD_SILVER_BAN_TERRITORIAL_WAR'),
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'TSOD_SILVER_BAN_COLONIAL_WAR'),
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'TSOD_SILVER_BAN_JOINT_WAR'),
    ('TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'TSOD_SILVER_BAN_THIRD_PARTY_WAR');
