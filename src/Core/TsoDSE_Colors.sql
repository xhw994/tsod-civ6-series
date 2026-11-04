-- WP1 Silver Empire colors (master plan 9.2): green base with silver-white emblem, two alternate sets; primary and secondary follow the base-game convention.
-- Proposed values, to be confirmed on the map: #1F5A44 / #D8E6DD. Naming COLOR_PLAYER_TSOD_<civ>_<purpose>; values are R,G,B,A (0-255).

INSERT INTO Colors (Type, Color)
VALUES
    -- Primary: deep green base, silver-white emblem
    ('COLOR_PLAYER_TSOD_SILVER_EMPIRE_PRIMARY',        '31,90,68,255'),
    ('COLOR_PLAYER_TSOD_SILVER_EMPIRE_SECONDARY',      '216,230,221,255'),
    -- Alternate 1: silver-white base, deep green emblem (inverted)
    ('COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT1_PRIMARY',   '216,230,221,255'),
    ('COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT1_SECONDARY', '31,90,68,255'),
    -- Alternate 2: dark teal-green base, pale-blue emblem (star-light accent)
    ('COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT2_PRIMARY',   '18,64,66,255'),
    ('COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT2_SECONDARY', '184,220,238,255');

INSERT INTO PlayerColors
    (Type, Usage, PrimaryColor, SecondaryColor,
     Alt1PrimaryColor, Alt1SecondaryColor,
     Alt2PrimaryColor, Alt2SecondaryColor)
VALUES
    ('LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'Unique',
     'COLOR_PLAYER_TSOD_SILVER_EMPIRE_PRIMARY',
     'COLOR_PLAYER_TSOD_SILVER_EMPIRE_SECONDARY',
     'COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT1_PRIMARY',
     'COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT1_SECONDARY',
     'COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT2_PRIMARY',
     'COLOR_PLAYER_TSOD_SILVER_EMPIRE_ALT2_SECONDARY');
