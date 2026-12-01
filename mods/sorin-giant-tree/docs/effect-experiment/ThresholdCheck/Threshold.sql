-- EXPERIMENT ONLY, not included in the main mod.
-- Gathering Storm requirement: grant 1 housing for each 2/4/.../90 forest threshold.
-- This produces floor(woods/2) whole housing, NOT precise half housing; cap 90.
-- In particular, it may not combine correctly with other sources of 0.5 housing.
INSERT INTO Types (Type, Kind) VALUES ('MODIFIER_SUOLIN_CITIES_HOUSING_THRESHOLD','KIND_MODIFIER');
INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
 ('MODIFIER_SUOLIN_CITIES_HOUSING_THRESHOLD','COLLECTION_PLAYER_CITIES','EFFECT_ADJUST_CITY_HOUSING_FROM_GREAT_PEOPLE');
CREATE TEMP TABLE SuolinHousingThreshold (n INTEGER PRIMARY KEY);
WITH RECURSIVE steps(n) AS (SELECT 2 UNION ALL SELECT n+2 FROM steps WHERE n<90)
INSERT INTO SuolinHousingThreshold SELECT n FROM steps;
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
 SELECT 'SUOLIN_HOUSING_THRESHOLD_SET_'||n,'REQUIREMENTSET_TEST_ALL' FROM SuolinHousingThreshold;
INSERT INTO Requirements (RequirementId, RequirementType)
 SELECT 'SUOLIN_HOUSING_THRESHOLD_REQ_'||n,'REQUIREMENT_CITY_HAS_X_FEATURE_TYPE' FROM SuolinHousingThreshold;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
 SELECT 'SUOLIN_HOUSING_THRESHOLD_SET_'||n,'SUOLIN_HOUSING_THRESHOLD_REQ_'||n FROM SuolinHousingThreshold;
INSERT INTO RequirementArguments (RequirementId,Name,Value)
 SELECT 'SUOLIN_HOUSING_THRESHOLD_REQ_'||n,'FeatureType','FEATURE_FOREST' FROM SuolinHousingThreshold
 UNION ALL SELECT 'SUOLIN_HOUSING_THRESHOLD_REQ_'||n,'Amount',n FROM SuolinHousingThreshold;
INSERT INTO Modifiers (ModifierId,ModifierType,SubjectRequirementSetId)
 SELECT 'SUOLIN_HOUSING_THRESHOLD_'||n,'MODIFIER_SUOLIN_CITIES_HOUSING_THRESHOLD',
 'SUOLIN_HOUSING_THRESHOLD_SET_'||n FROM SuolinHousingThreshold;
INSERT INTO ModifierArguments (ModifierId,Name,Value)
 SELECT 'SUOLIN_HOUSING_THRESHOLD_'||n,'Amount',1 FROM SuolinHousingThreshold;
INSERT INTO BuildingModifiers (BuildingType,ModifierId)
 SELECT 'BUILDING_SUOLIN_GREAT_TREE','SUOLIN_HOUSING_THRESHOLD_'||n FROM SuolinHousingThreshold;
DROP TABLE SuolinHousingThreshold;
