-- FrontEnd UpdateDatabase. The in-game religion actions match Game / TSOD_SILVER_AMORN_RELIGION = 1.
INSERT INTO Parameters
    (Key1, Key2, ParameterId, Name, Description, Domain, DefaultValue,
     ConfigurationGroup, ConfigurationId, GroupId, SortIndex)
VALUES
    ('Ruleset', 'RULESET_EXPANSION_2', 'TsodSilverAmornReligion',
     'LOC_TSOD_SILVER_AMORN_RELIGION_OPTION_NAME', 'LOC_TSOD_SILVER_AMORN_RELIGION_OPTION_DESCRIPTION',
     'bool', 1, 'Game', 'TSOD_SILVER_AMORN_RELIGION', 'AdvancedOptions', 2051);
