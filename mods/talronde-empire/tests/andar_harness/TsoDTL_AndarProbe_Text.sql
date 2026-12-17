-- Names of the Andar probe data. Test strings only; the shipped text is in src/Texts.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_NAME', '[测试] 追讨战力'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_NAME', '[Test] Recovery strength'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_DESCRIPTION', '测试用：战力 +5。'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_DESCRIPTION', 'Test: +5 combat strength.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_NAME', '[测试] 敌境追讨战力'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_NAME', '[Test] Recovery strength in enemy land'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_DESCRIPTION', '测试用：在交战国领土上战力 +5。'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_PROBE_CS_ENEMY_DESCRIPTION', 'Test: +5 combat strength while in the territory of a player at war.');
