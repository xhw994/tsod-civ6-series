-- Sorin Giant Tree crossover (own action, criteria TsoDSE_ModSorin, LoadOrder 17100): Belsetia's AI favors the wonder.
-- Reuses the Buildings list of Agenda_AI (bound to her leader trait); the wonder mod itself carries no Silver data.
INSERT INTO AiFavoredItems (ListType, Item, Favored, Value)
VALUES ('TSOD_SILVER_BELSETIA_BUILDINGS', 'BUILDING_SORIN_GREAT_TREE', 1, 0);

-- Woods kept under Silver districts and wonders count as woods for the tree too. The tree gives the woods of its city
-- +4 food and, after Computers, +6 science as plot yields; a district or wonder tile collects no plot yield, so the
-- same amounts go to those districts as district yields (the way TsoDSE_District.sql hands the civ's woods bonuses
-- to district tiles). The city centre keeps the plot yield and is left out.
-- No official modifier changes the yields of one city's districts: this one joins the official city-districts
-- collection to the official district-yield effect, and the building's city owns it.
INSERT INTO Types (Type, Kind)
VALUES ('MODIFIER_TSOD_SILVER_CITY_DISTRICTS_ADJUST_YIELD_CHANGE', 'KIND_MODIFIER');

INSERT INTO DynamicModifiers (ModifierType, CollectionType, EffectType)
VALUES ('MODIFIER_TSOD_SILVER_CITY_DISTRICTS_ADJUST_YIELD_CHANGE', 'COLLECTION_CITY_DISTRICTS', 'EFFECT_ADJUST_DISTRICT_YIELD_CHANGE');

INSERT INTO Requirements (RequirementId, RequirementType)
VALUES ('REQ_TSOD_SILVER_PLAYER_HAS_COMPUTERS', 'REQUIREMENT_PLAYER_HAS_TECHNOLOGY');

INSERT INTO RequirementArguments (RequirementId, Name, Value)
VALUES ('REQ_TSOD_SILVER_PLAYER_HAS_COMPUTERS', 'TechnologyType', 'TECH_COMPUTERS');

INSERT INTO RequirementSets (RequirementSetId, RequirementSetType) VALUES
    ('REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST', 'REQUIREMENTSET_TEST_ALL'),
    ('REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST_COMPUTERS', 'REQUIREMENTSET_TEST_ALL');

INSERT INTO RequirementSetRequirements (RequirementSetId, RequirementId) VALUES
    ('REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST', 'REQ_TSOD_SILVER_PLOT_FOREST'),
    ('REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST', 'REQ_TSOD_SILVER_DISTRICT_NOT_CITY_CENTER'),
    ('REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST_COMPUTERS', 'REQ_TSOD_SILVER_PLOT_FOREST'),
    ('REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST_COMPUTERS', 'REQ_TSOD_SILVER_DISTRICT_NOT_CITY_CENTER'),
    ('REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST_COMPUTERS', 'REQ_TSOD_SILVER_PLAYER_HAS_COMPUTERS');

INSERT INTO Modifiers (ModifierId, ModifierType, SubjectRequirementSetId) VALUES
    ('TSOD_SILVER_SORIN_DISTRICT_FOREST_FOOD', 'MODIFIER_TSOD_SILVER_CITY_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST'),
    ('TSOD_SILVER_SORIN_DISTRICT_FOREST_SCIENCE', 'MODIFIER_TSOD_SILVER_CITY_DISTRICTS_ADJUST_YIELD_CHANGE', 'REQSET_TSOD_SILVER_SORIN_DISTRICT_FOREST_COMPUTERS');

INSERT INTO ModifierArguments (ModifierId, Name, Value) VALUES
    ('TSOD_SILVER_SORIN_DISTRICT_FOREST_FOOD', 'YieldType', 'YIELD_FOOD'),
    ('TSOD_SILVER_SORIN_DISTRICT_FOREST_FOOD', 'Amount', '4'),
    ('TSOD_SILVER_SORIN_DISTRICT_FOREST_SCIENCE', 'YieldType', 'YIELD_SCIENCE'),
    ('TSOD_SILVER_SORIN_DISTRICT_FOREST_SCIENCE', 'Amount', '6');

INSERT INTO BuildingModifiers (BuildingType, ModifierId) VALUES
    ('BUILDING_SORIN_GREAT_TREE', 'TSOD_SILVER_SORIN_DISTRICT_FOREST_FOOD'),
    ('BUILDING_SORIN_GREAT_TREE', 'TSOD_SILVER_SORIN_DISTRICT_FOREST_SCIENCE');
