-- Game-setup screen (FrontEnd UpdateDatabase): one civ and leader entry per leader and the unique items of each leader; IDs and LOC tags only.
-- Ruleset: Gathering Storm only, Domain 'Players:Expansion2_Players'.

INSERT INTO Players
    (Domain, CivilizationType, CivilizationName, CivilizationIcon,
     CivilizationAbilityName, CivilizationAbilityDescription, CivilizationAbilityIcon,
     LeaderType, LeaderName, LeaderIcon, LeaderAbilityName, LeaderAbilityDescription, LeaderAbilityIcon, Portrait, PortraitBackground)
WITH Entries(Civ, Leader, Position) AS (VALUES
    ('CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ANDAR',   1),
    ('CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_HERAGOR', 2),
    ('CIVILIZATION_TSOD_TALRONDE', 'LEADER_TSOD_TALRONDE_ENYA',    3))
SELECT 'Players:Expansion2_Players', Civ, 'LOC_' || Civ || '_NAME', 'ICON_' || Civ,
       'LOC_TRAIT_' || Civ || '_NAME', 'LOC_TRAIT_' || Civ || '_DESCRIPTION', 'ICON_' || Civ,
       Leader, 'LOC_' || Leader || '_NAME', 'ICON_' || Leader, 'LOC_TRAIT_' || Leader || '_NAME', 'LOC_TRAIT_' || Leader || '_DESCRIPTION', 'ICON_' || Leader,
       Leader || '_NEUTRAL', Leader || '_BACKGROUND'
FROM Entries ORDER BY Position;

-- Every leader lists the same unique items, in SortIndex order. Type is the content's own ID (official convention).
INSERT INTO PlayerItems (Domain, CivilizationType, LeaderType, Type, Name, Description, Icon, SortIndex)
WITH Items(Type, SortIndex) AS (VALUES
    ('UNIT_TSOD_TALRONDE_MITHRIL_ENVOY',     10),
    ('UNIT_TSOD_TALRONDE_PUREBLOOD_DRAGON',  20),
    ('DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT', 30),
    ('BUILDING_TSOD_TALRONDE_EXTREME_ARENA', 40))
SELECT Domain, CivilizationType, LeaderType, Type, 'LOC_' || Type || '_NAME', 'LOC_' || Type || '_DESCRIPTION', 'ICON_' || Type, Items.SortIndex
FROM Players, Items WHERE LeaderType GLOB 'LEADER_TSOD_TALRONDE_*' ORDER BY Players.rowid, Items.SortIndex;
