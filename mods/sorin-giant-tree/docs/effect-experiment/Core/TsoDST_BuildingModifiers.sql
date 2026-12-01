-- Grant one housing at each even Woods count from 2 to 36.
-- Attach the threshold to each city so the distance test uses its city center.
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
 ('SORIN_THRESHOLD_WOODS_WITHIN_THREE','REQUIREMENTSET_TEST_ALL');
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
 ('SORIN_THRESHOLD_WITHIN_THREE','REQUIREMENT_PLOT_ADJACENT_TO_OWNER');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
 ('SORIN_THRESHOLD_WOODS_WITHIN_THREE','SORIN_REQUIRES_FOREST'),
 ('SORIN_THRESHOLD_WOODS_WITHIN_THREE','SORIN_THRESHOLD_WITHIN_THREE');
INSERT INTO RequirementArguments (RequirementId,Name,Value) VALUES
 ('SORIN_THRESHOLD_WITHIN_THREE','MinDistance',1),
 ('SORIN_THRESHOLD_WITHIN_THREE','MaxDistance',3);

CREATE TEMP TABLE SorinHousingThresholds (Woods INTEGER PRIMARY KEY);
WITH RECURSIVE steps(n) AS (VALUES (2) UNION ALL SELECT n+2 FROM steps WHERE n<36)
INSERT INTO SorinHousingThresholds SELECT n FROM steps;

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType)
 SELECT 'SORIN_THRESHOLD_COUNT_SET_' || Woods, 'REQUIREMENTSET_TEST_ALL' FROM SorinHousingThresholds;
INSERT INTO Requirements (RequirementId, RequirementType)
 SELECT 'SORIN_THRESHOLD_COUNT_REQ_' || Woods, 'REQUIREMENT_COLLECTION_COUNT_ATLEAST' FROM SorinHousingThresholds;
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId)
 SELECT 'SORIN_THRESHOLD_COUNT_SET_' || Woods, 'SORIN_THRESHOLD_COUNT_REQ_' || Woods FROM SorinHousingThresholds;
INSERT INTO RequirementArguments (RequirementId,Name,Value)
 SELECT 'SORIN_THRESHOLD_COUNT_REQ_' || Woods, 'CollectionType', 'COLLECTION_CITY_PLOT_YIELDS' FROM SorinHousingThresholds
 UNION ALL
 SELECT 'SORIN_THRESHOLD_COUNT_REQ_' || Woods, 'Count', Woods FROM SorinHousingThresholds
 UNION ALL
 SELECT 'SORIN_THRESHOLD_COUNT_REQ_' || Woods, 'RequirementSetId', 'SORIN_THRESHOLD_WOODS_WITHIN_THREE' FROM SorinHousingThresholds;

INSERT INTO Modifiers (ModifierId,ModifierType,SubjectRequirementSetId)
 SELECT 'SORIN_THRESHOLD_ADD_' || Woods, 'MODIFIER_SINGLE_CITY_ADJUST_CITY_HOUSING_FROM_GREAT_PEOPLE',
        'SORIN_THRESHOLD_COUNT_SET_' || Woods FROM SorinHousingThresholds
 UNION ALL
 SELECT 'SORIN_THRESHOLD_ATTACH_' || Woods, 'MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER', NULL FROM SorinHousingThresholds;
INSERT INTO ModifierArguments (ModifierId,Name,Value)
 SELECT 'SORIN_THRESHOLD_ADD_' || Woods, 'Amount', 1 FROM SorinHousingThresholds
 UNION ALL
 SELECT 'SORIN_THRESHOLD_ATTACH_' || Woods, 'ModifierId', 'SORIN_THRESHOLD_ADD_' || Woods FROM SorinHousingThresholds;
INSERT INTO BuildingModifiers (BuildingType,ModifierId)
 SELECT 'BUILDING_SORIN_GREAT_TREE','SORIN_THRESHOLD_ATTACH_' || Woods FROM SorinHousingThresholds;

DROP TABLE SorinHousingThresholds;
