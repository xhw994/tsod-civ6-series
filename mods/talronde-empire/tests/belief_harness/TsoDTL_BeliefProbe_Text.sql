-- Names of the belief probe data. Test strings only; the shipped text is in src/Texts.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_BELIEF_TSOD_TALRONDE_BELIEF_PROBE_NAME',         '[测试] 对照信条'),
    ('en_US',      'LOC_BELIEF_TSOD_TALRONDE_BELIEF_PROBE_NAME',         '[Test] Control belief'),
    ('zh_Hans_CN', 'LOC_BELIEF_TSOD_TALRONDE_BELIEF_PROBE_DESCRIPTION',  '测试用：解锁两个对照项目。'),
    ('en_US',      'LOC_BELIEF_TSOD_TALRONDE_BELIEF_PROBE_DESCRIPTION',  'Test: unlocks two control projects.'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_BELIEF_PROBE_ATTACH_NAME', '[测试] 经城市挂载解锁'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_BELIEF_PROBE_ATTACH_NAME', '[Test] Unlocked through following cities'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_BELIEF_PROBE_OWNER_NAME',  '[测试] 直接解锁'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_BELIEF_PROBE_OWNER_NAME',  '[Test] Unlocked directly');
