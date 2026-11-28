-- Series crossover text (Cecil): Belsetia's greeting to Gawain (Ch. 590), her line on a surprise war (Ch. 1075) and the two attitude descriptions.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text) VALUES
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_GREETING_GAWAIN',
     '高文叔叔，我们可以不用这样绷着，对吧？'),
    ('zh_Hans_CN', 'LOC_TSOD_SILVER_SURPRISE_WAR_GAWAIN',
     '高文叔叔，茶凉了。'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_SILVER_BELSETIA_TO_GAWAIN',
     '贝尔塞提娅·晨星仍记得童年时的“高文叔叔”'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_SILVER_GAWAIN_TO_BELSETIA',
     '高文·塞西尔与贝尔塞提娅·晨星是相隔七百年的故人');

INSERT OR REPLACE INTO BaseGameText (Tag, Text) VALUES
    ('LOC_TSOD_SILVER_GREETING_GAWAIN',
     'Uncle Gawain, we don''t need to keep rigid, do we?'),
    ('LOC_TSOD_SILVER_SURPRISE_WAR_GAWAIN',
     'Uncle Gawain, the tea is cold.'),
    ('LOC_DIPLO_MODIFIER_TSOD_SILVER_BELSETIA_TO_GAWAIN',
     'Belsetia Morningstar still remembers the Uncle Gawain of her childhood'),
    ('LOC_DIPLO_MODIFIER_TSOD_SILVER_GAWAIN_TO_BELSETIA',
     'Gawain Cecil and Belsetia Morningstar are old friends across seven hundred years');
