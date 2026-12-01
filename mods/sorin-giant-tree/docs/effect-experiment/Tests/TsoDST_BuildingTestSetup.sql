-- Round 2 laboratory settings. The standalone wonder keeps its normal unlock and cost.
UPDATE Buildings SET PrereqTech = NULL, Cost = 1
 WHERE BuildingType = 'BUILDING_SORIN_GREAT_TREE';

-- Appeal probe: test the plot/city class mismatch with an independently built
-- Preserve and Grove. Mount only when the Grove is present in this ruleset.
INSERT INTO Types (Type, Kind) VALUES
 ('MODIFIER_SORIN_PLOT_CITY_APPEAL_TEST', 'KIND_MODIFIER');
INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType) VALUES
 ('MODIFIER_SORIN_PLOT_CITY_APPEAL_TEST', 'COLLECTION_CITY_PLOT_YIELDS', 'EFFECT_ADJUST_CITY_APPEAL');
INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
 ('SORIN_EXPERIMENT_HAS_GROVE', 'REQUIREMENTSET_TEST_ALL');
INSERT INTO Requirements (RequirementId, RequirementType) VALUES
 ('SORIN_EXPERIMENT_REQUIRES_GROVE', 'REQUIREMENT_CITY_HAS_BUILDING');
INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
 ('SORIN_EXPERIMENT_HAS_GROVE', 'SORIN_EXPERIMENT_REQUIRES_GROVE');
INSERT INTO RequirementArguments (RequirementId, Name, Value) VALUES
 ('SORIN_EXPERIMENT_REQUIRES_GROVE', 'BuildingType', 'BUILDING_GROVE');
INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
 ('SORIN_EXPERIMENT_ALL_CITIES_APPEAL', 'MODIFIER_PLAYER_CITIES_ATTACH_MODIFIER', 'SORIN_EXPERIMENT_HAS_GROVE'),
 ('SORIN_EXPERIMENT_FOREST_APPEAL', 'MODIFIER_SORIN_PLOT_CITY_APPEAL_TEST', 'SORIN_PLOT_HAS_FOREST');
INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
 ('SORIN_EXPERIMENT_ALL_CITIES_APPEAL', 'ModifierId', 'SORIN_EXPERIMENT_FOREST_APPEAL'),
 ('SORIN_EXPERIMENT_FOREST_APPEAL', 'Amount', 1);
INSERT INTO BuildingModifiers (BuildingType, ModifierId)
 SELECT 'BUILDING_SORIN_GREAT_TREE', 'SORIN_EXPERIMENT_ALL_CITIES_APPEAL'
 WHERE EXISTS (SELECT 1 FROM Buildings WHERE BuildingType = 'BUILDING_GROVE');

