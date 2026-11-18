-- WP8 Serene Garden text (InGame UpdateText). The project opens after the Star Temple ends (see Text_StarTemple for that notification).
-- The completion line follows dialogue-draft §4; the bonus line is rule text without a quotation. English names are working candidates.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_NAME', '安置静谧花园'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_NAME', 'Settle the Serene Garden'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_SHORT_NAME', '安置静谧花园'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_SHORT_NAME', 'Settle the Serene Garden'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_DESCRIPTION',
     '群星圣殿主动坠毁或阵亡后开放，任一城市均可承接，不需要保护区或先祖林地。全国只能完成一次：所有园林永久+2 [ICON_Culture] 文化值和+2 [ICON_Faith] 信仰，包括以后建成的园林。'),
    ('en_US',      'LOC_PROJECT_TSOD_SILVER_SETTLE_GARDEN_DESCRIPTION',
     'Opens after the Star Temple has been crashed or killed in battle. Any city can take it; no Preserve or Ancestral Grove is needed. Can be completed once per empire: every Grove gets +2 [ICON_Culture] Culture and +2 [ICON_Faith] Faith permanently, including Groves built later.'),

    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME', '静谧花园'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_NAME', 'Serene Garden'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION',
     '群星圣殿分离出的花园模块，由项目“安置静谧花园”安置，不占用地图单元格，无维护费，不能建造或购买。所有园林永久+2 [ICON_Culture] 文化值和+2 [ICON_Faith] 信仰；即使这座城市丢失，该加成仍然保留。'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_SERENE_GARDEN_DESCRIPTION',
     'The garden module separated from the Star Temple, placed by the project Settle the Serene Garden. Takes no map tile, no upkeep, cannot be built or purchased. Every Grove gets +2 [ICON_Culture] Culture and +2 [ICON_Faith] Faith; the bonus stays even if this city is lost.'),

    -- Names of the internal carriers (never shown in the city list)
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_GARDEN_CARRIER_NAME', '静谧花园记录'),
    ('en_US',      'LOC_BUILDING_TSOD_SILVER_GARDEN_CARRIER_NAME', 'Serene Garden Record'),

    -- Notification (slot USER_DEFINED_7)
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GARDEN_SETTLED_MESSAGE', '静谧花园已在本城安置。先祖的记忆与幸存者的故事，将由新的林地继续保存。所有园林永久+2文化值、+2信仰。'),
    ('en_US',      'LOC_TSOD_SILVER_GARDEN_SETTLED_MESSAGE', 'The Serene Garden is settled in this city. The memory of the ancestors and the stories of the survivors will be kept by the new groves. Every Grove gets +2 Culture and +2 Faith permanently.'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GARDEN_SETTLED_SUMMARY', '静谧花园已安置'),
    ('en_US',      'LOC_TSOD_SILVER_GARDEN_SETTLED_SUMMARY', 'Serene Garden Settled');
