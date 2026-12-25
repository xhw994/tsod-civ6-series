-- Mithril Vault: replaces the Commercial Hub at half cost, unlocked by Currency, with the Hub's own rows copied over.
-- Terrain: the Hub has no District_ValidTerrains rows, so the Vault is placeable on Snow and Tundra like any land tile.
-- Each completed Vault is one Mithril Vault Branch share: Scripts/TsoDTL_Mithril.lua counts them into player property TSOD_TALRONDE_BRANCH_SHARES.

-- 1. The district: the Hub's row with its own names, trait, tech and cost.
INSERT INTO Types (Type, Kind) VALUES
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT',                    'KIND_DISTRICT'),
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'KIND_TRAIT');
INSERT INTO Traits (TraitType, Name) VALUES
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_NAME');
INSERT INTO CivilizationTraits (CivilizationType, TraitType) VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT');

CREATE TEMPORARY TABLE TsoDTL_VaultRow AS SELECT * FROM Districts WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';
UPDATE TsoDTL_VaultRow SET
    DistrictType = 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT',
    Name         = 'LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_NAME',
    Description  = 'LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_DESCRIPTION',
    TraitType    = 'TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT',
    PrereqTech   = 'TECH_CURRENCY',
    Cost         = 27;  -- half the Hub's 54
INSERT INTO Districts SELECT * FROM TsoDTL_VaultRow;
DROP TABLE TsoDTL_VaultRow;

INSERT INTO DistrictReplaces (CivUniqueDistrictType, ReplacesDistrictType) VALUES ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'DISTRICT_COMMERCIAL_HUB');
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture) VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_DISTRICT', 'MOMENT_DATA_DISTRICT', 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT');

-- 2. The Hub's other rows: all of its adjacency bonuses, merchant points, citizen gold, trade-route yields.
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', YieldChangeId FROM District_Adjacencies WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';
INSERT INTO District_GreatPersonPoints (DistrictType, GreatPersonClassType, PointsPerTurn)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', GreatPersonClassType, PointsPerTurn
FROM District_GreatPersonPoints WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';
INSERT INTO District_CitizenYieldChanges (DistrictType, YieldType, YieldChange)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', YieldType, YieldChange FROM District_CitizenYieldChanges WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';
INSERT INTO District_TradeRouteYields (DistrictType, YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination
FROM District_TradeRouteYields WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';

-- 3. New adjacency: +2 Gold for each adjacent Entertainment Complex or Water Park (the official large-adjacency value, as the Harbor's Gold).
INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentDistrict) VALUES
    ('TSOD_TALRONDE_VAULT_ENTERTAINMENT_GOLD', 'LOC_TSOD_TALRONDE_VAULT_ENTERTAINMENT_GOLD', 'YIELD_GOLD', 2, 1, 'DISTRICT_ENTERTAINMENT_COMPLEX'),
    ('TSOD_TALRONDE_VAULT_WATER_PARK_GOLD',    'LOC_TSOD_TALRONDE_VAULT_WATER_PARK_GOLD',    'YIELD_GOLD', 2, 1, 'DISTRICT_WATER_ENTERTAINMENT_COMPLEX');
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId) VALUES
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'TSOD_TALRONDE_VAULT_ENTERTAINMENT_GOLD'),
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'TSOD_TALRONDE_VAULT_WATER_PARK_GOLD');

-- 4. The hidden share resource (the luxury copy resources are in TsoDTL_Dynamic.sql). It is a gate only: artifact class, no map placement, so it never
-- reaches the trade list, the top bar or the report screen. The true share count is the player property; the script keeps the stockpile equal to it.
INSERT INTO Types (Type, Kind) VALUES ('RESOURCE_TSOD_TALRONDE_BRANCH_SHARE', 'KIND_RESOURCE');
INSERT INTO Resources (ResourceType, Name, ResourceClassType, Happiness, Frequency, Clumped) VALUES
    ('RESOURCE_TSOD_TALRONDE_BRANCH_SHARE', 'LOC_TSOD_TALRONDE_BRANCH_SHARE_NAME', 'RESOURCECLASS_ARTIFACT', 0, 0, 0);
