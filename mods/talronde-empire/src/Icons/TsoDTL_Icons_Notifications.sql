-- Notification icons for the two private notification slots (docs/ids.md section 3.5); the engine fixes the names by slot.
-- Slot 8 (the ceremony starts, monsters come) shows the red barbarians-sighted icon, slot 9 (the ceremony is over) the golden scroll of a recorded Historic Moment.
INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES
    ('ICON_NOTIFICATION_USER_DEFINED_8', 'ICON_ATLAS_NOTIFICATIONS', 89),
    ('ICON_NOTIFICATION_USER_DEFINED_9', 'ICON_ATLAS_EXPANSION1_NOTIFICATIONS', 0);
