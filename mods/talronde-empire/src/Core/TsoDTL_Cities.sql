-- Talronde: city names 002-020 and citizen names 001-015 (capital 001 is in TsoDTL_Civilization.sql).
-- Names come from the novel only; sources and the English choices are in docs/names.md. The text is in TsoDTL_Text_Cities.sql.

-- City names, in the order the game picks them (SortIndex). 020 stays last because Typhon has a city of the same name.
INSERT INTO CityNames (CivilizationType, CityName, SortIndex)
WITH Numbers(n) AS (VALUES (2), (3), (4), (5), (6), (7), (8), (9), (10), (11), (12), (13), (14), (15), (16), (17), (18), (19), (20))
SELECT 'CIVILIZATION_TSOD_TALRONDE', printf('LOC_CITY_NAME_TSOD_TALRONDE_%03d', n), n FROM Numbers ORDER BY n;

-- Citizen names: Female 1 = female, after the novel's text. Names 001-008 are pureblood dragons, 009-015 are dragonkin of the Holy Dragon Duchy.
INSERT INTO CivilizationCitizenNames (CivilizationType, CitizenName, Female)
WITH Citizens(n, Female) AS (VALUES
    (1, 1), (2, 0), (3, 0), (4, 1), (5, 1), (6, 0), (7, 0), (8, 0), (9, 1), (10, 1), (11, 0), (12, 0), (13, 0), (14, 1), (15, 0))
SELECT 'CIVILIZATION_TSOD_TALRONDE', printf('LOC_CITIZEN_NAME_TSOD_TALRONDE_%03d', n), Female FROM Citizens ORDER BY n;
