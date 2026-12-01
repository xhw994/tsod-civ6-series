-- WP1 game-setup screen: civ and leader entry plus unique items (FrontEnd UpdateDatabase); IDs and LOC tags only.
-- Ruleset: Gathering Storm only, Domain 'Players:Expansion2_Players'; item text and icons are delivered by WP3/WP4/WP6/WP10.

-- 1. Civ and leader entry (also carries the civ ability and leader ability displays)
INSERT INTO Players
    (Domain,
     CivilizationType, CivilizationName, CivilizationIcon,
     CivilizationAbilityName, CivilizationAbilityDescription, CivilizationAbilityIcon,
     LeaderType, LeaderName, LeaderIcon,
     LeaderAbilityName, LeaderAbilityDescription, LeaderAbilityIcon,
     Portrait, PortraitBackground)
VALUES
    ('Players:Expansion2_Players',
     'CIVILIZATION_TSOD_SILVER_EMPIRE',
     'LOC_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME',
     'ICON_CIVILIZATION_TSOD_SILVER_EMPIRE',
     'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_NAME',
     'LOC_TRAIT_CIVILIZATION_TSOD_SILVER_EMPIRE_DESCRIPTION',
     'ICON_CIVILIZATION_TSOD_SILVER_EMPIRE',
     'LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LOC_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME',
     'ICON_LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_NAME',
     'LOC_TRAIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_DESCRIPTION',
     'ICON_LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'LEADER_TSOD_BELSETIA_MORNINGSTAR_NEUTRAL',
     'LEADER_TSOD_BELSETIA_MORNINGSTAR_BACKGROUND');

-- 2. Unique items: unit, district, improvement
-- Type is the content's own ID (official convention); SortIndex follows the official 10 / 20 / 30.
INSERT INTO PlayerItems
    (Domain, CivilizationType, LeaderType, Type, Name, Description, Icon, SortIndex)
VALUES
    ('Players:Expansion2_Players',
     'CIVILIZATION_TSOD_SILVER_EMPIRE', 'LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'UNIT_TSOD_SILVER_STAR_TEMPLE',
     'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_NAME',
     'LOC_UNIT_TSOD_SILVER_STAR_TEMPLE_DESCRIPTION',
     'ICON_UNIT_TSOD_SILVER_STAR_TEMPLE',
     10),
    ('Players:Expansion2_Players',
     'CIVILIZATION_TSOD_SILVER_EMPIRE', 'LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE',
     'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_NAME',
     'LOC_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_DESCRIPTION',
     'ICON_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE',
     20),
    ('Players:Expansion2_Players',
     'CIVILIZATION_TSOD_SILVER_EMPIRE', 'LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'IMPROVEMENT_TSOD_SILVER_WATCHTOWER',
     'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_NAME',
     'LOC_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_DESCRIPTION',
     'ICON_IMPROVEMENT_TSOD_SILVER_WATCHTOWER',
     30);
