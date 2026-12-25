-- Extreme Arena text (IG + FE UpdateText: the start screen lists the unique building).

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME',        '极限竞技场'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME',        'Extreme Arena'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_DESCRIPTION',
     '替代竞技场的塔尔隆德特色建筑。提供 3 点 [ICON_Amenities] 宜居度，并延伸至 6 个单元格以内的所有市中心。所在娱乐中心从相邻的雪地和冻土单元格获得小额 [ICON_Culture] 文化值相邻加成。受其覆盖的城市，超出“欣喜若狂”门槛的宜居度转为龙卵孵化进度时，转化量额外 +50%。'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_DESCRIPTION',
     'A Talronde unique building that replaces the Arena. Provides 3 [ICON_Amenities] Amenities, extended to each City Center within 6 tiles. Its Entertainment Complex receives a minor [ICON_Culture] Culture adjacency bonus from adjacent Snow and Tundra tiles. In the cities it covers, [ICON_Amenities] Amenities beyond the Ecstatic threshold that turn into Dragon Egg hatching progress give 50% more.'),
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME', '塔尔隆德特色建筑：极限竞技场'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME', 'Talronde unique building: Extreme Arena'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_ARENA_ADJACENCY_CULTURE',
     '+{1_num} [ICON_Culture] 文化值来自相邻雪地和冻土{1_Num : plural 1?单元格; other?单元格;}。'),
    ('en_US',      'LOC_TSOD_TALRONDE_ARENA_ADJACENCY_CULTURE',
     '+{1_num} [ICON_Culture] Culture from the adjacent Snow and Tundra {1_Num : plural 1?tile; other?tiles;}.');
