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
