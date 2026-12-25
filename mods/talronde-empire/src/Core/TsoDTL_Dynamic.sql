-- Rows generated from the tables as they stand when this file runs. Its action has a late LoadOrder, so the rows of other mods are in.

-- 1. Life Suspension: one "beside this district" requirement per district, in the set TsoDTL_CivTrait.sql declares.
CREATE TEMPORARY TABLE TsoDTL_NearDistricts AS
SELECT 'REQ_TSOD_TALRONDE_STASIS_NEAR_' || DistrictType AS RequirementId, DistrictType FROM Districts WHERE InternalOnly = 0;
INSERT INTO Requirements (RequirementId, RequirementType) SELECT RequirementId, 'REQUIREMENT_PLOT_ADJACENT_DISTRICT_TYPE_MATCHES' FROM TsoDTL_NearDistricts;
INSERT INTO RequirementArguments (RequirementId, Name, Value) SELECT RequirementId, 'DistrictType', DistrictType FROM TsoDTL_NearDistricts;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
SELECT 'REQSET_TSOD_TALRONDE_STASIS_NEAR_DISTRICT', RequirementId FROM TsoDTL_NearDistricts;
DROP TABLE TsoDTL_NearDistricts;

-- 2. Mithril Vault Branch luxury copies: one per luxury, granted by an opened branch in place of the luxury itself.
-- LUXURY and STRATEGIC class resources are listed in the trade screen and ARTIFACT class ones are not; Happiness above 0 still gives 1 luxury Amenity.
-- Scripts/TsoDTL_Mithril.lua finds a copy by the name RESOURCE_TSOD_TALRONDE_COPY_<luxury type from its 10th character>.
INSERT INTO Types (Type, Kind)
SELECT 'RESOURCE_TSOD_TALRONDE_COPY_' || substr(ResourceType, 10), 'KIND_RESOURCE' FROM Resources WHERE ResourceClassType = 'RESOURCECLASS_LUXURY';

-- Texts/TsoDTL_Text_Dynamic.sql makes the copy name tags for names of the form LOC_<ResourceType>_NAME; any other name is reused as is.
INSERT INTO Resources (ResourceType, Name, ResourceClassType, Happiness, Frequency, Clumped)
SELECT 'RESOURCE_TSOD_TALRONDE_COPY_' || substr(ResourceType, 10),
       CASE Name WHEN 'LOC_' || ResourceType || '_NAME' THEN 'LOC_TSOD_TALRONDE_COPY_' || substr(ResourceType, 10) || '_NAME' ELSE Name END,
       'RESOURCECLASS_ARTIFACT', Happiness, 0, 0
FROM Resources WHERE ResourceClassType = 'RESOURCECLASS_LUXURY';
