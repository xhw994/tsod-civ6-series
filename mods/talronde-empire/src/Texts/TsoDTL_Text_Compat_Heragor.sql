-- Series crossover text (Cecil): Heragor's greeting to Gawain (docs/dialogue-draft.md section 4.1, LINK_HERAGOR_GAWAIN) and the two attitude descriptions.
-- Loaded with the main text and without criteria; with Cecil absent nothing refers to these tags.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- Vol. 5, Ch. 1120, line 4977
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_GREETING_HERAGOR_GAWAIN',
     '高文·塞西尔……这一次，塔尔隆德欠下了一个巨大的人情。'),
    ('en_US',      'LOC_TSOD_TALRONDE_GREETING_HERAGOR_GAWAIN',
     'Gawain Cecil... this time, Talronde owes a significant favor.'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN',
     '塔尔隆德欠高文·塞西尔一个巨大的人情'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_HERAGOR_TO_GAWAIN',
     'Talronde owes Gawain Cecil a significant favor'),
    -- Vol. 4, Ch. 949, line 9776
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR',
     '赫拉戈尔曾亲自接引高文·塞西尔前往上层圣殿'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_HERAGOR',
     'Heragor once guided Gawain Cecil to the Upper Sanctum in person');
