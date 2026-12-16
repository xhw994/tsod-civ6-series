-- Notification icons for the two private notification slots (docs/ids.md section 3.5); the engine fixes the names by slot.
-- Both borrow an official icon of the notification atlas until art replaces them: slot 8 the barbarians-sighted icon (index 89), slot 9 the wonder-completed icon (index 57).
INSERT INTO IconDefinitions (Name, Atlas, "Index") VALUES
    ('ICON_NOTIFICATION_USER_DEFINED_8', 'ICON_ATLAS_NOTIFICATIONS', 89),
    ('ICON_NOTIFICATION_USER_DEFINED_9', 'ICON_ATLAS_NOTIFICATIONS', 57);
