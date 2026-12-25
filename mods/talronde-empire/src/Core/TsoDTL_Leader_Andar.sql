-- Talronde leader Andar: leader, civ-leader link and leader ability.
-- After TsoDTL_Civilization.sql within its action.

-- 1. Types
INSERT INTO Types (Type, Kind)
VALUES
    ('LEADER_TSOD_TALRONDE_ANDAR', 'KIND_LEADER'),
    ('TRAIT_LEADER_TSOD_TALRONDE_ANDAR', 'KIND_TRAIT');

-- 2. Leader
-- InheritFrom LEADER_DEFAULT brings TRAIT_LEADER_MAJOR_CIV and the other default behavior (official convention).
INSERT INTO Leaders (LeaderType, Name, InheritFrom, Sex)
VALUES
    ('LEADER_TSOD_TALRONDE_ANDAR',
     'LOC_LEADER_TSOD_TALRONDE_ANDAR_NAME',
     'LEADER_DEFAULT',
     'Male');

-- 3. Civ-leader link; the capital is the first city name
INSERT INTO CivilizationLeaders (CivilizationType, LeaderType, CapitalName)
VALUES
    ('CIVILIZATION_TSOD_TALRONDE',
     'LEADER_TSOD_TALRONDE_ANDAR',
     'LOC_CITY_NAME_TSOD_TALRONDE_001');

-- 4. Leader ability
INSERT INTO Traits (TraitType, Name, Description)
VALUES
    ('TRAIT_LEADER_TSOD_TALRONDE_ANDAR',
     'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME',
     'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_DESCRIPTION');

INSERT INTO LeaderTraits (LeaderType, TraitType)
VALUES
    ('LEADER_TSOD_TALRONDE_ANDAR', 'TRAIT_LEADER_TSOD_TALRONDE_ANDAR');

-- 5. Loading screen and diplomacy background
INSERT INTO LoadingInfo (LeaderType, ForegroundImage, BackgroundImage, PlayDawnOfManAudio, LeaderText)
VALUES
    ('LEADER_TSOD_TALRONDE_ANDAR',
     'LEADER_TSOD_TALRONDE_ANDAR_LOADING_FOREGROUND',
     'LEADER_TSOD_TALRONDE_ANDAR_BACKGROUND',
     0,
     'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ANDAR');

INSERT INTO DiplomacyInfo (Type, BackgroundImage)
VALUES
    ('LEADER_TSOD_TALRONDE_ANDAR',
     'LEADER_TSOD_TALRONDE_ANDAR_BACKGROUND');
