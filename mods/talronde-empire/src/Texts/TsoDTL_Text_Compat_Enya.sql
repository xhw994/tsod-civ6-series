-- Talronde Enya crossover texts (#77). No criteria: when the other mod is absent nothing refers to these tags.
-- Greeting lines follow docs/dialogue-draft.md 4.1 (approved by Dylan 12-14); bold source sentences are word for word from the novel.
-- Attitude descriptions are effect text: no second person.

-- Cecil: Gawain Cecil. E02 Ch. 950 [9817]; E33 Ch. 951 [9864].
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', '龙神恩雅欣赏高文·塞西尔'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_ENYA_TO_GAWAIN', 'Dragon God Enya appreciates Gawain Cecil'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', '高文·塞西尔与龙神恩雅有过一场长谈'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_CECIL_GAWAIN_TO_ENYA', 'Gawain Cecil once had a long talk with Dragon God Enya'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_GREETING_ENYA_GAWAIN',
     '握手——这应该是凡人世界最新的礼节？我开始越来越欣赏你了，‘高文·塞西尔’，你几乎是我见过的最有趣的人类之一了。'),
    ('en_US',      'LOC_TSOD_TALRONDE_GREETING_ENYA_GAWAIN',
     'A handshake — this should be the newest etiquette among mortals? I am starting to appreciate you more and more, ''Gawain Cecil'', you are almost one of the most interesting humans I have ever seen.');

-- Typhon: Rosetta Augustus. E34 Ch. 951 [9868]; the supplement rests on Rosetta's own account in Ch. 1084 [2969] (two centuries beside a self-proclaimed god).
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', '龙神恩雅留意到奥古斯都家族曾与自称为神的存在共生'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ENYA_TO_ROSETTA', 'Dragon God Enya has noted that the Augustus house once lived alongside a self-proclaimed god'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', '罗塞塔对龙神恩雅这位神明颇感好奇'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_TYPHON_ROSETTA_TO_ENYA', 'Rosetta is curious about Enya, the Dragon God'),
    ('zh_Hans_CN', 'LOC_TSOD_TALRONDE_GREETING_ENYA_ROSETTA',
     '罗塞塔·奥古斯都。神明之间难以相互交流，但我通过自己的方式，可以掌握部分神明的大致情况。听说你们家族曾与一个自称为神的存在共生了两个世纪，我们大概有不少话可以说。'),
    ('en_US',      'LOC_TSOD_TALRONDE_GREETING_ENYA_ROSETTA',
     'Rosetta Augustus. Communication between gods is difficult, but through my own way, I can grasp the general situation of some gods. I hear your house lived alongside a self-proclaimed god for two centuries; I expect we have a great deal to talk about.');
