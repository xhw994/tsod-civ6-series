-- Sorin Giant Tree crossover (own action, criteria TsoDSE_ModSorin, LoadOrder 17100): Belsetia's AI favors the wonder.
-- Reuses the Buildings list of Agenda_AI (bound to her leader trait); the wonder mod itself carries no Silver data.
INSERT INTO AiFavoredItems (ListType, Item, Favored, Value)
VALUES ('TSOD_SILVER_BELSETIA_BUILDINGS', 'BUILDING_SORIN_GREAT_TREE', 1, 0);
