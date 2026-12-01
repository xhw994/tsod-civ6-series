-- Notification icons for the two private notification slots (see docs/ids.md).
-- The war cry (slot 6) has its own war-horn icon; slot 7 stands in with an official one.
-- Official scenarios register their USER_DEFINED slots the same way (Pirates, Civ Royale, Black Death).
INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES
    ('ICON_NOTIFICATION_USER_DEFINED_7', 'ICON_ATLAS_NOTIFICATIONS', 57);   -- Star Temple landed / crashed, Serene Garden; official WONDER_COMPLETED
INSERT INTO IconTextureAtlases (Name, IconSize, IconsPerRow, IconsPerColumn, Filename) VALUES
    ('ICON_ATLAS_TSOD_SILVER_NOTIFICATION', 40, 1, 1, 'ICON_ATLAS_TSOD_SILVER_NOTIFICATION_40'),
    ('ICON_ATLAS_TSOD_SILVER_NOTIFICATION', 100, 1, 1, 'ICON_ATLAS_TSOD_SILVER_NOTIFICATION_100');
INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES
    ('ICON_NOTIFICATION_USER_DEFINED_6', 'ICON_ATLAS_TSOD_SILVER_NOTIFICATION', 0);   -- Ancient Elven War Cry
