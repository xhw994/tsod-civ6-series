-- Mithril Vault: replaces the Commercial Hub at half cost (27), unlocked by Currency, with the Hub's own rows copied over.
-- Terrain: the Hub has no District_ValidTerrains rows, so the Vault is placeable on Snow and Tundra like any land tile.
-- Each completed Vault is one Mithril Vault Branch share: Scripts/TsoDTL_Mithril.lua counts them into player property TSOD_TALRONDE_BRANCH_SHARES.

-- 1. Types, district row, replacement, civilization trait and the hidden share resource (the luxury copy resources are in Core/TsoDTL_Dynamic.sql)
INSERT INTO Types (Type, Kind) VALUES
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'KIND_DISTRICT'),
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'KIND_TRAIT'),
    ('RESOURCE_TSOD_TALRONDE_BRANCH_SHARE', 'KIND_RESOURCE');

INSERT INTO Districts
    (DistrictType, Name, PrereqTech, PrereqCivic, Coast, Description, Cost, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter,
     Aqueduct, InternalOnly, ZOC, FreeEmbark, HitPoints, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount,
     TradeEmbark, MilitaryDomain, CostProgressionModel, CostProgressionParam1, TraitType, Appeal, Housing, Entertainment, OnePerCity,
     AllowsHolyCity, Maintenance, AirSlots, CitizenSlots, TravelTime, CityStrengthModifier, AdjacentToLand, CanAttack, AdvisorType,
     CaptureRemovesDistrict, MaxPerPlayer)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_NAME', 'TECH_CURRENCY', PrereqCivic, Coast,
       'LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_DESCRIPTION', 27, RequiresPlacement, RequiresPopulation, NoAdjacentCity, CityCenter,
       Aqueduct, InternalOnly, ZOC, FreeEmbark, HitPoints, CaptureRemovesBuildings, CaptureRemovesCityDefenses, PlunderType, PlunderAmount,
       TradeEmbark, MilitaryDomain, CostProgressionModel, CostProgressionParam1, 'TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT',
       Appeal, Housing, Entertainment, OnePerCity, AllowsHolyCity, Maintenance, AirSlots, CitizenSlots, TravelTime, CityStrengthModifier,
       AdjacentToLand, CanAttack, AdvisorType, CaptureRemovesDistrict, MaxPerPlayer
FROM Districts WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';

INSERT INTO DistrictReplaces (CivUniqueDistrictType, ReplacesDistrictType) VALUES
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'DISTRICT_COMMERCIAL_HUB');

INSERT INTO Traits (TraitType, Name) VALUES
    ('TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'LOC_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT_NAME');

INSERT INTO CivilizationTraits (CivilizationType, TraitType) VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'TRAIT_CIVILIZATION_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT');

-- The share resource is a gate only: artifact class, no map placement, so it never reaches the trade list, the top bar or the report screen.
-- The true share count is the player property; the script keeps the stockpile equal to it.
INSERT INTO Resources (ResourceType, Name, ResourceClassType, Happiness, Frequency, Clumped) VALUES
    ('RESOURCE_TSOD_TALRONDE_BRANCH_SHARE', 'LOC_TSOD_TALRONDE_BRANCH_SHARE_NAME', 'RESOURCECLASS_ARTIFACT', 0, 0, 0);

-- 2. The Hub's other rows: all of its adjacency bonuses, merchant points, citizen gold, trade-route yields.
INSERT INTO District_Adjacencies (DistrictType, YieldChangeId)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', YieldChangeId FROM District_Adjacencies WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';

INSERT INTO District_GreatPersonPoints (DistrictType, GreatPersonClassType, PointsPerTurn)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', GreatPersonClassType, PointsPerTurn FROM District_GreatPersonPoints WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';

INSERT INTO District_CitizenYieldChanges (DistrictType, YieldType, YieldChange)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', YieldType, YieldChange FROM District_CitizenYieldChanges WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';

INSERT INTO District_TradeRouteYields (DistrictType, YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination)
SELECT 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', YieldType, YieldChangeAsOrigin, YieldChangeAsDomesticDestination, YieldChangeAsInternationalDestination
FROM District_TradeRouteYields WHERE DistrictType = 'DISTRICT_COMMERCIAL_HUB';

-- 3. New adjacency: +2 Gold for each adjacent Entertainment Complex or Water Park (the official large-adjacency value, as the Harbor's Gold).
INSERT INTO Adjacency_YieldChanges (ID, Description, YieldType, YieldChange, TilesRequired, AdjacentDistrict) VALUES
    ('TSOD_TALRONDE_VAULT_ENTERTAINMENT_GOLD', 'LOC_TSOD_TALRONDE_VAULT_ENTERTAINMENT_GOLD', 'YIELD_GOLD', 2, 1, 'DISTRICT_ENTERTAINMENT_COMPLEX'),
    ('TSOD_TALRONDE_VAULT_WATER_PARK_GOLD',     'LOC_TSOD_TALRONDE_VAULT_WATER_PARK_GOLD',     'YIELD_GOLD', 2, 1, 'DISTRICT_WATER_ENTERTAINMENT_COMPLEX');

INSERT INTO District_Adjacencies (DistrictType, YieldChangeId) VALUES
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'TSOD_TALRONDE_VAULT_ENTERTAINMENT_GOLD'),
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'TSOD_TALRONDE_VAULT_WATER_PARK_GOLD');

-- 4. First-unique moment illustration
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture) VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_DISTRICT', 'MOMENT_DATA_DISTRICT', 'DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 'MOMENT_DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT');
