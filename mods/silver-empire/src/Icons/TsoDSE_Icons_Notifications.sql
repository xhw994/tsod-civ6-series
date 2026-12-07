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

-- Text icon of the hidden Forest Ranger cap resource (#56): purchase and production tooltips write [ICON_<ResourceType>].
-- A 22px font atlas (Baseline 6) over the Ancestral Forest icon; ICON_RESOURCE_ aliases it for the image controls.
INSERT INTO IconTextureAtlases (Name, Baseline, IconSize, IconsPerRow, IconsPerColumn, Filename) VALUES
    ('ICON_ATLAS_TSOD_SILVER_FONT_RANGER_SLOT', 6, 22, 1, 1, 'ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_22');
INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES ('RESOURCE_TSOD_SILVER_RANGER_SLOT', 'ICON_ATLAS_TSOD_SILVER_FONT_RANGER_SLOT', 0);
INSERT INTO IconAliases (Name, OtherName) VALUES ('ICON_RESOURCE_TSOD_SILVER_RANGER_SLOT', 'ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE');

-- The Silver Lumber Mill (#50) uses the official Lumber Mill icon.
INSERT INTO IconAliases (Name, OtherName) VALUES ('ICON_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL', 'ICON_IMPROVEMENT_LUMBER_MILL');
