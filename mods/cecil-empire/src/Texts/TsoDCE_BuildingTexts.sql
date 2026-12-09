INSERT
OR REPLACE INTO LocalizedText (Tag, LANGUAGE, Text)
VALUES
    ('LOC_BUILDING_TSOD_MANA_OBELISK_NAME', 'zh_Hans_CN', '魔能方尖碑'),
    (
        'LOC_BUILDING_TSOD_MANA_OBELISK_DESCRIPTION',
        'zh_Hans_CN',
        '塞西尔的独特建筑，替代纪念碑。提供+2[ICON_Science]科技、+2[ICON_Production]生产力、+1[ICON_Culture]文化值和+1[ICON_Amenities]宜居度，使此城每回合的忠诚度+1；如城市忠诚度已达最高，则额外+1[ICON_Culture]文化值。为所有区域提供额外的标准相邻加成。研究电力后为所有建筑的基础产能翻倍。'
    ),
    ('LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_NAME', 'zh_Hans_CN', '改建魔能方尖碑'),
    ('LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_SHORT_NAME', 'zh_Hans_CN', '改建魔能方尖碑'),
    (
        'LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_DESCRIPTION',
        'zh_Hans_CN',
        '将城市中的{LOC_BUILDING_MONUMENT_NAME}更换为{LOC_BUILDING_TSOD_MANA_OBELISK_NAME}。[NEWLINE][NEWLINE]{LOC_BUILDING_TSOD_MANA_OBELISK_NAME}：[NEWLINE]{LOC_BUILDING_TSOD_MANA_OBELISK_DESCRIPTION}'
    ),
    ('LOC_PROJECT_TSOD_CE_CONVERT_OBELISK_NAME', 'zh_Hans_CN', '改建旧神方尖碑'),
    (
        'LOC_PROJECT_TSOD_CE_CONVERT_OBELISK_DESCRIPTION',
        'zh_Hans_CN',
        '将城市中的{LOC_BUILDING_OLD_GOD_OBELISK_NAME}更换为{LOC_BUILDING_TSOD_MANA_OBELISK_NAME}。其中的巨作会在开工时移到其他空的巨作槽；没有空槽时项目撤下。'
    ),
    ('LOC_TSOD_CE_OBELISK_NO_SLOT', 'zh_Hans_CN', '没有空的巨作槽，改建已撤下'),
    ('LOC_TSOD_CE_OBELISK_BLOCKED', 'zh_Hans_CN', '此城已有魔能方尖碑'),
    ('LOC_TSOD_CE_OBELISK_WORK_KEPT', 'zh_Hans_CN', '旧神方尖碑里的巨作没有空槽可移，暂不拆除'),
    ('LOC_DISTRICT_DISTRICT_1_FOOD', 'zh_Hans_CN', '+{1_num} [ICON_Food] 食物来自相邻{1_Num : plural 1?区域; other?区域;}。'),
    (
        'LOC_PEDIA_BUILDINGS_PAGE_BUILDING_TSOD_MANA_OBELISK_CHAPTER_HISTORY_PARA_1',
        'zh_Hans_CN',
        '现代魔导理论起源于不明姓名的野法师，经过詹妮与拉文凯斯等人的完善，采用数理逻辑探究魔力基础规律，结合机械学等学科并进行符文研究与优化、实践的理论。'
    ),
    (
        'LOC_PEDIA_BUILDINGS_PAGE_BUILDING_TSOD_MANA_OBELISK_CHAPTER_HISTORY_PARA_2',
        'zh_Hans_CN',
        '经过数理逻辑优化的简单符文组合，塞西尔研发出了魔网科技。它是聚合自然游离魔力的基础自持魔导装置，可以对外输出能量和传递信息，可进行多区域并网。类似地球科技中的发电机、电网与通讯网络的结合体，但不需要额外投入能源物质。'
    ),
    ('LOC_PEDIA_BUILDINGS_PAGE_BUILDING_TSOD_MANA_OBELISK_CHAPTER_HISTORY_PARA_3', 'zh_Hans_CN', '魔能方尖碑可以让魔力在魔网周边一定范围内使用，可传递信息，可以类比Wi-Fi与无线输电装置的综合体。');

INSERT
OR REPLACE INTO BaseGameText (Tag, Text)
VALUES
    ('LOC_BUILDING_TSOD_MANA_OBELISK_NAME', 'Magic Obelisk'),
    (
        'LOC_BUILDING_TSOD_MANA_OBELISK_DESCRIPTION',
        'Cecil''s unique building, replacing Monuments. Provides +2 [ICON_Science] Science, +2 [ICON_Production] Production, +1 [ICON_Culture] Culture, +1 [ICON_Amenities] Amenity, and +1 Loyalty per turn in this city. If the city already has maximum Loyalty, also provides an additional +1 [ICON_Culture] Culture. All districts receive an additional standard adjacency bonus. After researching Electricity, it doubles the base yield of all buildings.'
    ),
    ('LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_NAME', 'Convert to Magic Obelisk'),
    ('LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_SHORT_NAME', 'Convert to Magic Obelisk'),
    (
        'LOC_PROJECT_TSOD_CE_CONVERT_MONUMENT_DESCRIPTION',
        'Removes the {LOC_BUILDING_MONUMENT_NAME} in this city, and replaces it with the {LOC_BUILDING_TSOD_MANA_OBELISK_NAME}.[NEWLINE][NEWLINE]{LOC_BUILDING_TSOD_MANA_OBELISK_NAME}:[NEWLINE]{LOC_BUILDING_TSOD_MANA_OBELISK_DESCRIPTION}'
    ),
    ('LOC_PROJECT_TSOD_CE_CONVERT_OBELISK_NAME', 'Convert the Old God Obelisk'),
    (
        'LOC_PROJECT_TSOD_CE_CONVERT_OBELISK_DESCRIPTION',
        'Replaces the {LOC_BUILDING_OLD_GOD_OBELISK_NAME} in this city with the {LOC_BUILDING_TSOD_MANA_OBELISK_NAME}. A great work inside moves to another empty slot when the project starts; with no empty slot, the project is taken off the queue.'
    ),
    ('LOC_TSOD_CE_OBELISK_NO_SLOT', 'No empty great work slot: rebuilding cancelled'),
    ('LOC_TSOD_CE_OBELISK_BLOCKED', 'This city already has a Magic Obelisk'),
    ('LOC_TSOD_CE_OBELISK_WORK_KEPT', 'No empty great work slot: the Old God Obelisk stays for now'),
    ('LOC_DISTRICT_DISTRICT_1_FOOD', '+{1_num} [ICON_Food] Food from the adjacent {1_Num : plural 1?district; other?districts;}.'),
    (
        'LOC_PEDIA_BUILDINGS_PAGE_BUILDING_TSOD_MANA_OBELISK_CHAPTER_HISTORY_PARA_1',
        'Modern Magic Guide Technology originated from an unknown wild mage. It was refined by Jenni Perot, Ravencrest and others, who used mathematical logic to study the fundamental laws of magic, combined it with mechanics and other disciplines, and carried out the research, optimization, and practical application of runes.'
    ),
    (
        'LOC_PEDIA_BUILDINGS_PAGE_BUILDING_TSOD_MANA_OBELISK_CHAPTER_HISTORY_PARA_2',
        'With simple rune combinations optimized through mathematical logic, Cecil developed Magic Web technology. It aggregates naturally free magic power into a self-sustaining magic-guided device, capable of outputting energy and transmitting information externally, and can be networked across multiple areas. It is similar to the combination of a generator, power grid, and communication network on Earth but does not require additional energy input.'
    ),
    (
        'LOC_PEDIA_BUILDINGS_PAGE_BUILDING_TSOD_MANA_OBELISK_CHAPTER_HISTORY_PARA_3',
        'The Magic Obelisk allows the use of magic power within a certain range around the Magic Web. It can transmit information, similar to a combination of Wi-Fi and wireless power transmission devices.'
    );