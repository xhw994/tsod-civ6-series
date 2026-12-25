-- Talronde leader Enya: leader, civ-leader link and leader ability.
-- After TsoDTL_Civilization.sql within its action.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('LEADER_TSOD_TALRONDE_ENYA', 'KIND_LEADER'),
    ('TRAIT_LEADER_TSOD_TALRONDE_ENYA', 'KIND_TRAIT');

-- 2. Leader
-- InheritFrom LEADER_DEFAULT brings TRAIT_LEADER_MAJOR_CIV and the other default behavior (official convention).
INSERT INTO Leaders (LeaderType, Name, InheritFrom, Sex)
VALUES
    ('LEADER_TSOD_TALRONDE_ENYA',
     'LOC_LEADER_TSOD_TALRONDE_ENYA_NAME',
     'LEADER_DEFAULT',
     'Female');

-- 3. Civ-leader link; the capital is the first city name
INSERT INTO CivilizationLeaders (CivilizationType, LeaderType, CapitalName)
VALUES
    ('CIVILIZATION_TSOD_TALRONDE',
     'LEADER_TSOD_TALRONDE_ENYA',
     'LOC_CITY_NAME_TSOD_TALRONDE_001');

-- 4. Leader ability
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ENYA',
     'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_NAME',
     'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_DESCRIPTION');

INSERT INTO LeaderTraits (LeaderType, TraitType)
VALUES
    ('LEADER_TSOD_TALRONDE_ENYA', 'TRAIT_LEADER_TSOD_TALRONDE_ENYA');

-- 5. Loading screen and diplomacy background
INSERT INTO LoadingInfo (LeaderType, ForegroundImage, BackgroundImage, PlayDawnOfManAudio, LeaderText)
VALUES
    ('LEADER_TSOD_TALRONDE_ENYA',
     'LEADER_TSOD_TALRONDE_ENYA_LOADING_FOREGROUND',
     'LEADER_TSOD_TALRONDE_ENYA_LOADING_BACKGROUND',
     0,
     'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ENYA');

INSERT INTO DiplomacyInfo (Type, BackgroundImage)
VALUES
    ('LEADER_TSOD_TALRONDE_ENYA',
     'LEADER_TSOD_TALRONDE_ENYA_BACKGROUND');
