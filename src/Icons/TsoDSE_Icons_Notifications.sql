-- Notification icons for the two private notification slots (see docs/ids.md).
-- Stand-ins from the official notification atlas until the art arrives: the war cry (slot 6) will get its own 40/100 px icon from icon-prompts item 12.
-- Official scenarios register their USER_DEFINED slots the same way (Pirates, Civ Royale, Black Death).
INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES
    ('ICON_NOTIFICATION_USER_DEFINED_6', 'ICON_ATLAS_NOTIFICATIONS', 54),   -- Ancient Elven War Cry; official UNIT_PROMOTION_AVAILABLE
    ('ICON_NOTIFICATION_USER_DEFINED_7', 'ICON_ATLAS_NOTIFICATIONS', 57);   -- Star Temple landed / crashed, Serene Garden; official WONDER_COMPLETED
