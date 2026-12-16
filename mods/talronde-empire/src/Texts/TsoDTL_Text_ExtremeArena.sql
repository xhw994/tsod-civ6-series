-- Extreme Arena text (IG + FE UpdateText: the start screen lists the unique building).

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME',        '极限竞技场'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME',        'Extreme Arena'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_DESCRIPTION',
     '替代竞技场的塔尔隆德特色建筑。提供 3 点 [ICON_Amenities] 宜居度，并延伸至 6 个单元格以内的所有市中心；+1 [ICON_Culture] 文化值。受其覆盖的城市，超出欣喜若狂门槛的宜居度转为龙卵孵化进度时，转化量额外 +50%。'),
    ('en_US',      'LOC_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_DESCRIPTION',
     'A Talronde unique building that replaces the Arena. Provides 3 [ICON_Amenities] Amenities, extended to each city center within 6 tiles; +1 [ICON_Culture] Culture. In the cities it covers, Amenities beyond the Ecstatic threshold that turn into Dragon Egg hatching progress give 50% more.'),
    ('zh_Hans_CN', 'LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME', '塔尔隆德特色建筑：极限竞技场'),
    ('en_US',      'LOC_TRAIT_CIVILIZATION_BUILDING_TSOD_TALRONDE_EXTREME_ARENA_NAME', 'Talronde unique building: Extreme Arena');
