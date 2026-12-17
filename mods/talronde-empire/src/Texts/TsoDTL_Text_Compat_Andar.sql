-- Series crossover text of Andar (InGame UpdateText, no criteria): the six attitude descriptions and the three greetings.
-- Unreferenced when the other mod is not installed, which is harmless. Tag forms: ids.md sections 3.13 and 4.
-- Greeting lines are the approved A34 + A01, A35 and A36 + A37 of docs/dialogue-draft.md section 4.1, quoted from the novel (vol. 3, ch. 689, lines 7664 and 7666;
-- vol. 4, ch. 949, line 9720) with the official English. The greeting display script is not part of this package (see the report on the UI ownership conflict).

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- Attitudes. Andar's side states what he thinks of the other leader; the other side states why the other leader looks kindly on Andar.
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN',  '安达尔视高文·塞西尔为一个与众不同的“变数”'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ANDAR_TO_GAWAIN',  'Andar regards Gawain Cecil as a variable unlike the others'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR',  '高文·塞西尔是秘银宝库的老客户'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ANDAR',  'Gawain Cecil is an old customer of the Mithril Vault'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA', '安达尔留意到提丰帝国正在发生巨大的变化'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ANDAR_TO_ROSETTA', 'Andar has noted the great changes within the Typhon Empire'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR', '罗塞塔·奥古斯都留意到塔尔隆德评议团的议长'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ANDAR', 'Rosetta Augustus has taken note of the Speaker of the Talronde Council'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA', '安达尔留意到白银帝国正在逐渐“解冻”'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_SILVER_ANDAR_TO_BELSETIA', 'Andar has noted that the Silver Empire is slowly thawing'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR', '贝尔塞提娅·晨星留意到塔尔隆德评议团的议长'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_SILVER_BELSETIA_TO_ANDAR', 'Belsetia Morningstar has taken note of the Speaker of the Talronde Council'),

    -- Greetings (LINK_ANDAR_GAWAIN, LINK_ANDAR_ROSETTA, LINK_ANDAR_BELSETIA).
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN',
     '高文·塞西尔这个变数，确实有点不一样。我们已经很多很多年不曾正式邀请过异族来到这里了。'),
    ('en_US',      'LOC_TSOD_TALRONDE_GREETING_ANDAR_GAWAIN',
     'The variable that is Gawain Cecil is indeed somewhat different. We have not formally invited representatives of other races here for many years.'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_GREETING_ANDAR_ROSETTA',
     '罗塞塔·奥古斯都。人类的提丰帝国同样在产生规模巨大的变化，技术和文化的突破都在进行。'),
    ('en_US',      'LOC_TSOD_TALRONDE_GREETING_ANDAR_ROSETTA',
     'Rosetta Augustus. The human Typhon Empire is also undergoing massive changes. There are breakthroughs in technology and culture.'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_GREETING_ANDAR_BELSETIA',
     '贝尔塞提娅女皇。精灵的白银帝国也在逐渐‘解冻’，他们也陷入了和我们类似的技术泥潭。'),
    ('en_US',      'LOC_TSOD_TALRONDE_GREETING_ANDAR_BELSETIA',
     'Empress Belsetia. The elves'' Silver Empire is also gradually ''thawing,'' they have fallen into a technical mire similar to ours.');
