-- InGame and FrontEnd UpdateText; the setup labels must be available before the switch is set.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_AMORN_RELIGION_OPTION_NAME', '启用自然之神信仰'),
    ('en_US', 'LOC_TSOD_SILVER_AMORN_RELIGION_OPTION_NAME', 'Enable God of Nature Faith'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_AMORN_RELIGION_OPTION_DESCRIPTION', '将自然之神信仰加入公共宗教池，任何文明均可创立。'),
    ('en_US', 'LOC_TSOD_SILVER_AMORN_RELIGION_OPTION_DESCRIPTION', 'Adds the God of Nature Faith to the pool of religions available to all civilizations.'),
    ('zh_Hans_CN', 'LOC_RELIGION_TSOD_SILVER_AMORN', '自然之神信仰'),
    ('en_US', 'LOC_RELIGION_TSOD_SILVER_AMORN', 'God of Nature Faith'),

    -- Adapted from The Sword of Dawn, chapters 119 and 1045.
    ('zh_Hans_CN', 'LOC_PEDIA_RELIGIONS_PAGE_RELIGION_TSOD_SILVER_AMORN_CHAPTER_HISTORY_PARA_1',
     '德鲁伊传统最早是一种宗教，奉巨鹿阿莫恩为自然之神。白星陨落后，德鲁伊逐渐分化为不同学派。一些人仍循旧日信仰，另一些人转向钻研自然法术。'),
    ('en_US', 'LOC_PEDIA_RELIGIONS_PAGE_RELIGION_TSOD_SILVER_AMORN_CHAPTER_HISTORY_PARA_1',
     'The druidic tradition began as a religion devoted to Amon, the great stag and god of nature. After the White Star fell, the druids gradually split into different schools. Some kept the old faith, while others turned to the study of nature magic.'),
    ('zh_Hans_CN', 'LOC_PEDIA_RELIGIONS_PAGE_RELIGION_TSOD_SILVER_AMORN_CHAPTER_HISTORY_PARA_2',
     '白银帝国昔日的国教组织历经数百年演变，逐渐成了研究德鲁伊技艺的学院。女皇仍保留最高女祭司的传统身份，精灵民间的信仰则各有不同。'),
    ('en_US', 'LOC_PEDIA_RELIGIONS_PAGE_RELIGION_TSOD_SILVER_AMORN_CHAPTER_HISTORY_PARA_2',
     'Over the centuries, the former state church of the Silver Empire became an academy for the study of druidic arts. The empress retains the traditional role of high priestess, while the elves follow a variety of faiths.');
