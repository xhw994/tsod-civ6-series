-- Extreme Arena: replaces the Arena. Parameters (docs/balance-analysis.md section 6): A_ARENA 0.5 raises the Amenity supply, R_ARENA 6 is the radius.
-- The conversion half of A_ARENA (extra overflow into hatching progress) is applied by Scripts/TsoDTL_Eggs.lua, which reads this building by type.
-- Radiating Amenities come from Buildings.RegionalRange, as on the official Stadium, Zoo and Colosseum. Section 4 holds the property-marker fallback.

-- 1. Types, trait and the building row
INSERT INTO Types (Type, Kind) VALUES
    ('BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'KIND_BUILDING'),
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'KIND_TRAIT');

INSERT INTO Traits (TraitType, Name) VALUES
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME');

INSERT INTO CivilizationTraits (CivilizationType, TraitType) VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA');

-- Every other column is the Arena's: prerequisite civic and district, cost, maintenance, gold purchase.
-- Entertainment = Arena value x (100 + A_ARENA in percent) / 100 = 3; RegionalRange = R_ARENA = 6.
INSERT INTO Buildings
    (BuildingType, Name, PrereqTech, PrereqCivic, Cost, MaxPlayerInstances, MaxWorldInstances, Capital, PrereqDistrict, AdjacentDistrict,
     Description, RequiresPlacement, RequiresRiver, OuterDefenseHitPoints, Housing, Entertainment, AdjacentResource, Coast, EnabledByReligion,
     AllowsHolyCity, PurchaseYield, MustPurchase, Maintenance, IsWonder, TraitType, OuterDefenseStrength, CitizenSlots, MustBeLake, MustNotBeLake,
     RegionalRange, AdjacentToMountain, ObsoleteEra, RequiresReligion, GrantFortification, DefenseModifier, InternalOnly, RequiresAdjacentRiver,
     Quote, QuoteAudio, MustBeAdjacentLand, AdvisorType, AdjacentCapital, AdjacentImprovement, CityAdjacentTerrain, UnlocksGovernmentPolicy,
     GovernmentTierRequirement)
SELECT 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME', PrereqTech, PrereqCivic, Cost, MaxPlayerInstances,
       MaxWorldInstances, Capital, PrereqDistrict, AdjacentDistrict, 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_DESCRIPTION', RequiresPlacement,
       RequiresRiver, OuterDefenseHitPoints, Housing, Entertainment * (100 + 50) / 100, AdjacentResource, Coast, EnabledByReligion,
       AllowsHolyCity, PurchaseYield, MustPurchase, Maintenance, IsWonder, 'TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA',
       OuterDefenseStrength, CitizenSlots, MustBeLake, MustNotBeLake, 6, AdjacentToMountain, ObsoleteEra, RequiresReligion,
       GrantFortification, DefenseModifier, InternalOnly, RequiresAdjacentRiver, Quote, QuoteAudio, MustBeAdjacentLand, AdvisorType,
       AdjacentCapital, AdjacentImprovement, CityAdjacentTerrain, UnlocksGovernmentPolicy, GovernmentTierRequirement
FROM Buildings WHERE BuildingType = 'BUILDING_ARENA';

INSERT INTO BuildingReplaces (CivUniqueBuildingType, ReplacesBuildingType) VALUES
    ('BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'BUILDING_ARENA');

-- 2. The Arena's companion rows: culture and the tourism bomb value.
INSERT INTO Building_YieldChanges (BuildingType, YieldType, YieldChange)
SELECT 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA', YieldType, YieldChange FROM Building_YieldChanges WHERE BuildingType = 'BUILDING_ARENA';

INSERT INTO Building_TourismBombs_XP2 (BuildingType, TourismBombValue)
SELECT 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA', TourismBombValue FROM Building_TourismBombs_XP2 WHERE BuildingType = 'BUILDING_ARENA';

-- 3. First-unique moment illustration
INSERT INTO MomentIllustrations (MomentIllustrationType, MomentDataType, GameDataType, Texture) VALUES
    ('MOMENT_ILLUSTRATION_UNIQUE_BUILDING', 'MOMENT_DATA_BUILDING', 'BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'MOMENT_BUILDING_TSOD_TALRONDE_EXTREME_ARENA');

-- 4. Property-marker fallback for the radius. Scripts/TsoDTL_Mithril.lua writes plot property TSOD_TALRONDE_ARENA_COVER = 1 on the City Center
-- of every Talronde city that lies within RegionalRange of another city's Extreme Arena, only while its ARENA_COVER_MODE is true.
-- The modifier below then adds the building's Entertainment (3, the value of section 1) to that city. With the mode false the property is never set and nothing applies.
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
    ('REQ_TSOD_TALRONDE_ARENA_COVERED', 'REQUIREMENT_PLOT_PROPERTY_MATCHES');

INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
    ('REQ_TSOD_TALRONDE_ARENA_COVERED', 'PropertyName',    'TSOD_TALRONDE_ARENA_COVER'),
    ('REQ_TSOD_TALRONDE_ARENA_COVERED', 'PropertyMinimum', '1');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_TALRONDE_ARENA_COVERED', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_TALRONDE_ARENA_COVERED', 'REQ_TSOD_TALRONDE_ARENA_COVERED');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_TALRONDE_ARENA_COVER_AMENITY', 'MODIFIER_PLAYER_CITIES_ADJUST_TRAIT_AMENITY', 'REQSET_TSOD_TALRONDE_ARENA_COVERED');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_TALRONDE_ARENA_COVER_AMENITY', 'Amount', '3');

INSERT INTO TraitModifiers (TraitType, ModifierId) VALUES
    ('TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 'TSOD_TALRONDE_ARENA_COVER_AMENITY');
