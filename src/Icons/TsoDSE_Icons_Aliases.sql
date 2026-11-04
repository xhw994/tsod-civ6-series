-- Temporary icons: civ and leader borrow the Vietnam pack's woodland civ and queen until the own atlases land.
-- WP10 deletes these two rows when real IconDefinitions for the same names are registered.
INSERT INTO IconAliases (Name, OtherName)
VALUES
    ('ICON_CIVILIZATION_TSOD_SILVER_EMPIRE', 'ICON_CIVILIZATION_VIETNAM'),
    ('ICON_LEADER_TSOD_BELSETIA_MORNINGSTAR', 'ICON_LEADER_LADY_TRIEU');
