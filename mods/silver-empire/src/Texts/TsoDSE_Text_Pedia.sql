-- WP9 Civilopedia entries, leader quote, civilization quote, and loading-screen narration (InGame UpdateText).
-- Oath Ring and Nature God Faith pedia entries live in TsoDSE_Text_OathRing.sql and TsoDSE_Text_Amorn.sql; Register the leader quote in Core/TsoDSE_Leader.sql.

-- Civilization: Silver Empire (Ch. 35, 97, 100, 119, 171, 244, 304-306, 537, 554, 572, 589, 591, 598, 1043, 1045, 1073-1074, 1087-1103, 1116, 1124, 1174, 1211, 1310-1311, 1314, 1317, 1329, 1357-1358, 1366, 1409, 1416, 1462)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_1',
     '“群星圣殿确实是一件伟大的遗产，但它最大的问题就是它只是一件‘遗产’——”[NEWLINE]——贝尔塞提娅·晨星'),
    ('en_US',      'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_1',
     '"The Sacred Stars Temple is indeed a great legacy, yet its greatest problem is that it is merely a ''legacy''--"[NEWLINE]-- Belsetia Morningstar'),

    ('zh_Hans_CN', 'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_2',
     '白银精灵与世间诸精灵支系的共同远祖，是更为古老的原初精灵。远古时代，逃离故土的原初精灵渡过永暗海域，接触到直通太空的海上高塔，在塔内安全机制造成的记忆抹除与退化中分化为诸支系。定居南方主岛的白银精灵保留了最为完整的先祖遗产，平均寿命逾三千年，从幼年走向成年便需数百年光阴。漫长的岁月使他们守住了众多远古造物，却也因缺失底层推导过程与研究环境而长期困于技术黑箱之中。'),
    ('en_US',      'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_2',
     'The common ancestors of the Silver elves and every elven branch in the world were the ancient Primordial Elves. In antiquity, Primordial Elves fleeing their lost homeland crossed the Sea of Eternal Darkness and encountered a sea spire reaching into space; memory erasure and degradation triggered by the spire''s security systems split them into separate branches. Settling on the southern main island, the Silver elves preserved the fullest share of ancestral heritage, living more than three millennia on average and taking centuries to reach adulthood. Long life let them keep many ancient wonders intact, yet the loss of underlying derivations and research foundations left them bound for ages within a technological black box.'),

    ('zh_Hans_CN', 'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_3',
     '大陆上的吟游诗人常将精灵描绘成“原始，自然，崇尚和平的优雅精灵”，但真实的白银帝国却是“先进，纪律，全民尚武的战斗民族”。在白石城、劳瑞林与精灵王城之间，苍翠密林与白色流线高墙、河道及轻合金桥梁彼此交融；首都中央的精灵王庭更由一百七十七道肋骨式拱架凌空托起，经归乡者之桥与洛伦大陆相连。游侠军团、星术师纵队与后备千年战士共同构成了纪律严明的帝国武装。'),
    ('en_US',      'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_3',
     'Wandering bards across the continent often portray elves as "primitive, nature-loving, peaceable and graceful," yet the real Silver Empire is "an advanced, disciplined, nation with a martial tradition shared by all its people." Between Whitestone City, Laurelin, and the Elven Royal City, dense primeval woods blend seamlessly with streamlined white walls, waterways, and light-alloy bridges; at the heart of the capital, the Elven Royal Court rises aloft on 177 rib-like arches and links to the Loren mainland across Homeward Bridge. Ranger legions, astrologer columns, and reserve Thousand-Year Warriors form the empire''s disciplined armed forces.'),

    ('zh_Hans_CN', 'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_4',
     '白银帝国是德鲁伊传统的发源地，远古精灵曾信奉自然之神巨鹿阿莫恩。白星陨落后，原有的自然神术失去回应，德鲁伊教派历经数个世纪的艰难转型，逐渐由国教组织演变为钻研自然技艺与星术的学院体系。当代白银帝国已无统一的主流国教，民间信仰多元并存，白银女皇所保留的最高女祭司头衔更多承载着历史与礼制象征。'),
    ('en_US',      'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_4',
     'The Silver Empire was the cradle of the druidic tradition, whose ancient followers revered Amon, the great stag and god of nature. After the White Star fell and divine nature spells ceased to answer, the druidic orders underwent centuries of difficult transition, evolving from a state church into scholarly academies devoted to nature craft and astromancy. Contemporary Silver has no single state religion; diverse beliefs coexist among its people, and the Silver Empress''s title of high priestess endures chiefly as a historical and ceremonial office.'),

    ('zh_Hans_CN', 'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_5',
     '自古刚铎时期的十林盟约，至魔潮之后诸教派与诸国延续文明的神圣盟约，白银帝国七百年来始终承担着维护宏伟之墙、监视南方废土的共同责任。帝国在大陆各地经营监控站、传讯塔与信使大厅，由风语者与听风者将远方消息汇入群星圣殿。“白银精灵向来不会抛弃盟友”——当森林屏障防线濒临崩溃时，白银帝国宁可令服役万年的群星圣殿坠毁于防线缺口，也未曾放弃并肩作战的高岭王国。'),
    ('en_US',      'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_5',
     'From the Sherlin Pact of the Gondor era to the Sacred Alliance sworn after the mana tide to preserve mortal civilization, the Silver Empire spent seven centuries maintaining the Great Wall and watching the southern wasteland alongside human realms. Across the continent it operated monitoring stations, signal towers, and Messenger Halls, while Wind Speakers and Wind Listeners relayed distant dispatches back to the Sacred Stars Temple. "Silver elves have never abandoned an ally"--when the forest barrier line neared collapse, the empire drove the ten-thousand-year-old Sacred Stars Temple into the breach rather than forsake the Highmountain Kingdom.'),

    ('zh_Hans_CN', 'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_6',
     '在七百年大陆强国地位造就的惯性面前，当代王庭最终选择敞开大门。白银帝国与新兴的塞西尔帝国开展符文与反重力技术合作，作为主要东道主在誓约石环主持112会议，与塞西尔帝国、提丰帝国并列为凡人文明共同体联盟的三大创始常任理事国，并加入神权理事会，在守护古老林海的同时迈向新的时代。'),
    ('en_US',      'LOC_PEDIA_CIVILIZATIONS_PAGE_CIVILIZATION_TSOD_SILVER_EMPIRE_CHAPTER_HISTORY_PARA_6',
     'Confronting the inertia bred by seven centuries as the continent''s foremost power, the modern court chose to open its doors. The Silver Empire entered technical cooperation on runes and anti-gravity with the rising Cecil Empire, served as chief host of the 112 Conference within the Oath Stone Circle, co-founded the Alliance of Common Civilizations alongside the Cecil Empire and the Typhon Empire as one of its three permanent council powers, and joined the Theocracy Council--stepping into a new age while keeping watch over its ancient woods.');

-- Leader: Belsetia Morningstar (Ch. 304-305, 537, 589-591, 598, 746, 1043, 1073-1074, 1076, 1087-1103, 1124, 1211, 1310-1311, 1314, 1329, 1341, 1409)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_QUOTE',
     '帝国的根基不是群星圣殿，帝国的根基是每一个白银精灵。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_QUOTE',
     'The foundation of the empire is not the Sacred Stars Temple; the foundation of the empire is every Silver elf.'),

    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_CAPSULE_BODY',
     '贝尔塞提娅·晨星是威仪与清醒并重的白银女皇。她依靠广袤林海滋养城市，借境外塔网与神圣盟约汇聚各方支持，并在危局中以果断抉择保全人民与盟友。在游戏中，她擅长以林地建设、驻外观察与长期同盟迈向外交或文化胜利。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_CAPSULE_BODY',
     'Belsetia Morningstar is an empress of poised authority and clear-eyed judgment. She sustains her cities through vast woodlands, gathers support through an overseas tower network and the Sacred Alliance, and protects her people and allies through decisive action in times of crisis. In game, she excels at pursuing Diplomatic or Cultural Victory through woodland development, foreign observation, and lasting alliances.'),

    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_DETAILED_BODY',
     '白银帝国的发展扎根于树林与雨林。开局随机获得的当前时代与下一世代的科技、市政为帝国提供独特起点，建造者研究神秘主义后即可植树。树林与雨林提供 [ICON_Food] 食物和 [ICON_Culture] 文化值，建在树林上的市中心、区域和奇观提高城市的 [ICON_Amenities] 宜居度。市中心不在林中的城市人口增长较慢。特色区域“先祖林地”替代圣地，造价低于圣地，可以建在树林和雨林上，每片相邻的树林或雨林提供 [ICON_Faith] 信仰值，拥有它的城市可以用信仰值购买平民单位；研究“保护地球”市政后，它相邻的每片己方树林和雨林提供旅游业绩，多座先祖林地相邻同一片林地时各自计算。特色单位“林海游侠”是白银的弓箭手与斥候，数量不超过已完工的先祖林地数，也是唯一能在境外建造“监视塔”的单位。[NEWLINE][NEWLINE]外交上，贝尔塞提娅的“神圣盟约”使宣布友谊、结为同盟以及被完好境外监视塔观察的主要文明每回合为白银提供额外 [ICON_Favor] 外交支持；研究“外交部门”市政后，被观察的文明还提供外交能见度，研究“保护地球”后，则使白银的 [ICON_Tourism] 旅游业绩按被观察的文明数增长。白银不会发动偷袭、正式、领土、殖民、联合和第三方宣战，但参与正义战争会获得外交胜利点。[NEWLINE][NEWLINE]研究“机械”后，白银可通过国家项目“改造深层动力舱”取得整局唯一的“群星圣殿”，它随弹道学与高级弹道学两度修复，增长境内 [ICON_Faith] 信仰值并定期送出科技尤里卡。一旦战局危急，主动发动“群星的落幕”将以范围1格、无核辐射的特殊武器清除圣殿周围的一切并激发全体军事单位的“古精灵战吼”；圣殿主动坠毁或战斗阵亡后，白银可在任一城市建造文明专属奇观“静谧花园”。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_DETAILED_BODY',
     'The Silver Empire thrives on Woods and Rainforest. Random technologies and civics of the current and next era, granted at the start of the game, open unusual early paths; Builders can plant Woods after Mysticism. Woods and Rainforest supply [ICON_Food] Food and [ICON_Culture] Culture; City Centers, districts and wonders built on Woods raise their city''s [ICON_Amenities] Amenities. Cities whose center lies outside the forest grow more slowly. The unique Ancestral Forest replaces the Holy Site and costs less, can be built on Woods and Rainforest, and earns [ICON_Faith] Faith from each adjacent Woods or Rainforest tile; a city with one can buy civilian units with Faith. After Conservation, each adjacent Woods or Rainforest tile owned by Silver gives it Tourism, and several Ancestral Forests next to the same tile each count it. The unique Forest Ranger is Silver''s archer and scout, limited to the number of finished Ancestral Forests, and the only unit that builds Watchtowers outside the borders.[NEWLINE][NEWLINE]Belsetia''s Sacred Alliance grants extra [ICON_Favor] Diplomatic Favor per turn from declared friends, allies, and major civilizations observed by intact foreign Watchtowers; after Diplomatic Service, observed civilizations also give diplomatic visibility, and after Conservation they raise Silver''s [ICON_Tourism] Tourism by the number observed. Silver never starts Surprise, Formal, Territorial, Colonial, Joint or Third-Party wars, but every just war she joins earns a Diplomatic Victory Point.[NEWLINE][NEWLINE]After Machinery, the national project Retrofit Deep Power Chamber grants the empire''s single Sacred Stars Temple, repaired at Ballistics and Advanced Ballistics, which raises [ICON_Faith] Faith and regularly grants technology eurekas. In a decisive crisis, Twilight of the Stars clears everything within one tile with a special weapon that leaves no fallout and inspires all Silver military units with the Ancient Elven War Cry; after the Temple is crashed or destroyed in battle, any Silver city can build the civilization wonder Tranquil Garden.'),

    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_1',
     '贝尔塞提娅·晨星是白银帝国的女皇、群星圣殿的主宰，先祖林地与白银森林的统治者。她留着金色长发，头戴白金饰环，拥有一双白金色眼瞳，常着白绿相间的宫廷长裙端坐于群星圣殿的统御之座上。公开议事时她威仪凛然，私下面对重逢的旧识却能坦率微笑、卸下繁文缛节。首辅瓦伦迪安·金谷、大星术师薇兰妮亚·白银之星、高阶信使索尼娅·霜叶与高阶侍女伊莲·凡娜共同辅佐着她的王庭。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_1',
     'Belsetia Morningstar is Empress of the Silver Empire, Master of the Sacred Stars Temple, and ruler of the Ancestral Forest and Silver Forest. With long golden hair, a platinum circlet, and platinum-gold eyes, she presides in white-and-green court attire from the Hall of Domination aboard the Sacred Stars Temple. In formal audiences she carries unmistakable imperial majesty, yet in private with old acquaintances she sets ceremony aside with candid warmth and dry humor. Prime Minister Valendian Gold Valley, Grand Astrologer Vilanya, High Messenger Sonia Frostleaf, and senior attendant Elaine serve at the core of her court.'),

    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_2',
     '洛伦世人皆称白银女皇为“这个世界上情报最灵通的统治者”。遍布大陆的精灵监控站、传讯塔与远行信使将各地动向源源不断传回群星圣殿，使她往往在局势初露端倪时便已掌握关键线索。面对外交提议与跨国结盟，她从不轻信空泛的许诺，总是先核实动机、权衡代价与国益，再给出郑重而守信的承诺。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_2',
     'Across Loren, the Silver Empress is renowned as "the best-informed ruler in the world." Elven monitoring stations, signal towers, and far-traveling couriers feed constant intelligence back to the Sacred Stars Temple, letting her grasp emerging turns of events long before others realize word has traveled. In diplomacy and alliance talks alike, she never settles for lofty slogans--she verifies motives, weighs costs and national interest, and then commits her word in earnest.'),

    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_3',
     '七百年的强国地位曾令精灵王庭滋生保守惯性，贝尔塞提娅却清醒地指出，群星圣殿终究只是原初先祖留下的“遗产”，守成并不等于自己的创造。哨兵之塔遭侵蚀后，她力排众议与高文·塞西尔展开技术交流，命班纳魔导师与索尼娅信使队跟进符文逻辑学，支持薇兰妮亚借魔网动力装置改造圣殿深层动力舱、筹划换装反重力阵列，坦言向他国学习并进步从来不是耻辱。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_3',
     'Seven centuries as the continent''s dominant power bred conservative inertia in the royal court, yet Belsetia saw clearly that the Sacred Stars Temple remained an inherited "legacy" of the Primordial Elves rather than Silver''s own creation. After the Sentinel Towers suffered corruption, she overruled court hesitation to open technical exchange with Gawain Cecil, assigning Magister Banner and Sonia''s envoy team to rune-logic cooperation and backing Vilanya''s work to refit the Sacred Stars Temple''s deep power chambers and plan new anti-gravity arrays--affirming that learning and progressing is never a disgrace.'),

    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_4',
     '在大陆格局剧变之际，贝尔塞提娅亲赴北方见证塞西尔与提丰的停战和约，又作为主要东道主在112号哨站外的誓约石环主持112会议，平等安排诸国席位，推动凡人文明共同体联盟成立并加入神权理事会；会场内外，她亦务实地就回流海岸与灰眼海岸的开港通商同各方磋商条件。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_4',
     'As continental politics shifted, Belsetia traveled north in person to witness the peace treaty between Cecil and Typhon, then served as chief host of the 112 Conference at the Oath Stone Circle outside Outpost 112. Seating every delegation on equal terms, she helped found the Alliance of Common Civilizations and led the Silver Empire into the Theocracy Council, while negotiating practical terms for opening trade along Backflow Coast and Grey-eyed Coast.'),

    ('zh_Hans_CN', 'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_5',
     '当废土怪物冲破南线、高岭王国防线告急时，贝尔塞提娅拒绝放弃盟友，以“文明古国”的“大国重任”作出决断。她下令战斗人员乘魔法飞舟与战斗巨鹰撤往地面防线，将载满文官与平民的静谧花园模块发射回精灵王庭，独自留在统御大厅操纵群星圣殿撞向废土缺口。坠落之后她并未陨命，而是率领集结的千年军团跨过归乡者长桥，继续指挥南线战局。'),
    ('en_US',      'LOC_PEDIA_LEADERS_PAGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_CHAPTER_HISTORY_PARA_5',
     'When wasteland monsters breached the southern barrier and pushed the Highmountain Kingdom to the brink, Belsetia refused to abandon her ally, answering with the duty of an ancient civilization. Ordering combat troops onto magic skiffs and war eagles for ground defense and launching the Tranquil Garden module of officials and civilians back to the Royal Court, she remained in the Hall of Domination to steer the Sacred Stars Temple into the breach. Surviving the fall, she rallied the Thousand-Year Legion across Homeward Bridge and continued commanding the southern front.');

-- Loading-screen narration (resolved automatically by LoadScreen.lua via LOC_LOADING_INFO_<LeaderType>)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_LOADING_INFO_LEADER_TSOD_BELSETIA_MORNINGSTAR',
     '贝尔塞提娅·晨星陛下，白银帝国的女皇、群星圣殿的主宰。漫长的岁月为您的人民留下了苍翠的先祖林海与原初精灵的零散奥秘，却也留下了守成与停滞的考验。派出信使与观察者连通四方王庭，以神圣盟约凝聚值得信赖的盟友，让古老的遗产在新的时代焕发生机——因为帝国真正的根基，永远是每一个白银精灵。'),
    ('en_US',      'LOC_LOADING_INFO_LEADER_TSOD_BELSETIA_MORNINGSTAR',
     'Your Imperial Majesty Belsetia Morningstar, Empress of the Silver Empire and Master of the Sacred Stars Temple. Long ages have left your people vast ancestral woods and scattered secrets of the Primordial Elves, yet also the trial of outgrowing ancient inertia. Send forth messengers and watchers to link distant courts, bind trustworthy allies under the Sacred Alliance, and breathe new life into an ancient legacy--for the true foundation of your empire will always be every Silver elf.');

-- Unique unit: Star Temple (Ch. 305, 537, 569, 590, 1043, 1124, 1211, 1310-1311, 1314)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_STAR_TEMPLE_CHAPTER_HISTORY_PARA_1',
     '群星圣殿是原初精灵遗留至今的巨型浮空城市与空天要塞，已连续服役逾万年之久。它从未陷入沉睡，却在漫长岁月中缓慢衰退：反重力机组的响应率从五千年前的百分之九十、一千年前的百分之八十，一路降至当代的百分之七十；由于完整制造链早已遗失，当代白银精灵虽能加以维护，却无力再造第二座圣殿。'),
    ('en_US',      'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_STAR_TEMPLE_CHAPTER_HISTORY_PARA_1',
     'The Sacred Stars Temple is a colossal floating city and sky-fortress left behind by the Primordial Elves, in unbroken service for more than ten thousand years. It never slumbered, yet slowly declined across the ages: the response rate of its anti-gravity arrays slipped from ninety percent five millennia ago and eighty percent a thousand years ago to seventy percent in the present era, and with its manufacturing chain long lost, the Silver elves could maintain it but never build a second.'),

    ('zh_Hans_CN', 'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_STAR_TEMPLE_CHAPTER_HISTORY_PARA_2',
     '圣殿下承反重力底座，上立白色城体、升降天线与统御大厅，既是帝国的最高权力象征，也是全国传讯塔网的信息中枢。与塞西尔帝国展开技术合作后，大星术师薇兰妮亚主持引入魔网动力与奥术收束装置改造深层动力舱，遏制了核心动力系统的衰退，并进一步筹划拆换报废的反重力与推进阵列。'),
    ('en_US',      'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_STAR_TEMPLE_CHAPTER_HISTORY_PARA_2',
     'Supported by an anti-gravity hull crowned with white city structures, elevating antennas, and the Hall of Domination, the Temple serves as both symbol of imperial authority and central hub of the empire''s signal network. Following technical cooperation with the Cecil Empire, Grand Astrologer Vilanya led the refit of its deep power chambers with mana-net power and arcane focusing units, halting core decay and laying plans to replace worn anti-gravity and propulsion arrays.'),

    ('zh_Hans_CN', 'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_STAR_TEMPLE_CHAPTER_HISTORY_PARA_3',
     '在南方废土防线崩裂的危急关头，贝尔塞提娅女皇命全体军民撤离并分离静谧花园模块，随后驾驶群星圣殿撞向污染缺口，以阻断怪物建立桥头堡。圣殿坠落的那一刻，前线白银精灵的发色由金转银，发出了数千年未曾响起的古精灵战吼。'),
    ('en_US',      'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_STAR_TEMPLE_CHAPTER_HISTORY_PARA_3',
     'At the height of the southern wasteland crisis, Empress Belsetia ordered every soldier and civilian evacuated, detached the Tranquil Garden module, and drove the Sacred Stars Temple into the contaminated breach to deny the monsters a foothold. At the moment of its fall, the hair of Silver elves along the front turned from gold to silver as they raised the Ancient Elven War Cry unheard for millennia.');

-- Unique unit: Forest Ranger (Ch. 278, 287, 361, 537, 1173). PARA_1 is Soldrin's line (Ch. 278), verbatim, in the official translation's English.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_RANGER_CHAPTER_HISTORY_PARA_1',
     '“一个优秀的游侠，多半也是个优秀的渗透者。”[NEWLINE]——索尔德林·霜叶'),
    ('en_US',      'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_RANGER_CHAPTER_HISTORY_PARA_1',
     '"A great Ranger is often also a great infiltrator."[NEWLINE]- Soldrin Frostleaf'),
    ('zh_Hans_CN', 'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_RANGER_CHAPTER_HISTORY_PARA_2',
     '游侠部队是白银帝国特有的精锐作战兵种，训练标准出了名的严苛：即便从军团里挑出最优秀的一百人，能有三分之一坚持到最后就算成功。娴熟的精灵游侠会为射出的每一支箭附加风的力量，让箭矢几乎不受气流干扰，飞得更快、更远。'),
    ('en_US',      'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_RANGER_CHAPTER_HISTORY_PARA_2',
     'Ranger forces are an elite arm unique to the Silver Empire, and their training is famously harsh. Out of a hundred of the best soldiers, having a third last to the end counts as a success. A skilled elven ranger adds the power of the wind to every arrow, so that it is barely disturbed by moving air and flies faster and farther.'),
    ('zh_Hans_CN', 'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_RANGER_CHAPTER_HISTORY_PARA_3',
     '在大陆南部，游侠们驻守林海防线的护林塔，同守护者古树和魔导师一起挡住从废土蔓延出的腐化。成年的白银精灵有踏遍世界的传统，不少游侠长年在外游历，把远方的消息带回故乡。'),
    ('en_US',      'LOC_PEDIA_UNITS_PAGE_UNIT_TSOD_SILVER_RANGER_CHAPTER_HISTORY_PARA_3',
     'In the south of the continent, rangers man the towers of the Forest Sea Defense Line, holding back the corruption that spreads from the wasteland alongside guardian ancient trees and mages. Adult Silver elves follow a tradition of travelling the whole world, and many rangers spend long years abroad, sending news from far lands home.');

-- Unique district: Ancestral Grove (Ch. 119, 590, 1043, 1045, 1089, 1174, 1409)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_DISTRICTS_PAGE_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_CHAPTER_HISTORY_PARA_1',
     '“先祖林地”与“白银森林”并列于白银女皇的正式头衔之中，指代帝国世代守护的古老林海腹地与南部林区。与外人想象中简陋的林间木屋不同，白银精灵的林地聚落将参天古木、清澈河道、流线型白墙建筑与轻合金桥梁融为一体，在不破坏森林生态的前提下承载起城市的生产与起居。'),
    ('en_US',      'LOC_PEDIA_DISTRICTS_PAGE_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_CHAPTER_HISTORY_PARA_1',
     'Named alongside Silver Forest in the formal titles of the Silver Empress, the Ancestral Forest denotes the ancient woodland heartlands and southern forest marches guarded by the empire for generations. Far from outsiders'' notions of crude treehouses, Silver elven settlements weave towering old-growth timber, clear waterways, streamlined white architecture, and light-alloy bridges into a single landscape that sustains civic production without stripping the forest.'),

    ('zh_Hans_CN', 'LOC_PEDIA_DISTRICTS_PAGE_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_CHAPTER_HISTORY_PARA_2',
     '长寿的精灵不习惯远离丛林扎根，古老林地因此既是他们的家园，也是先祖记忆与德鲁伊学术传统的载体。历经岁月保存下来的林间圣所与林苑，至今仍在静谧中滋养着白银帝国的文化与信念。'),
    ('en_US',      'LOC_PEDIA_DISTRICTS_PAGE_DISTRICT_TSOD_SILVER_ANCESTRAL_GROVE_CHAPTER_HISTORY_PARA_2',
     'Long-lived elves rarely take root far from woodland canopy, making these ancient groves both home and vessel for ancestral memory and druidic scholarship. Tended across the centuries, their sanctuaries and forest gardens continue to nourish the culture and conviction of the Silver Empire.');

-- Unique improvement: Ancient Fabricator (Ch. 1086, 1580)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_CHAPTER_HISTORY_PARA_1',
     '白银帝国的工业同样扎根林间。先祖留下的古代工厂与群星圣殿一起撑起了帝国雄厚的国力，却也把精灵牢牢留在故土，造就了白银帝国“不扩张”的性格。'),
    ('en_US',      'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_CHAPTER_HISTORY_PARA_1',
     'The industry of the Silver Empire is rooted in its forests too. The ancient factories left by its ancestors, together with the Sacred Stars Temple, give the empire great strength. They also bind the elves to their homeland, and have shaped an empire that does not expand.'),
    ('zh_Hans_CN', 'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_CHAPTER_HISTORY_PARA_2',
     '这些古代装置能在很短的时间内切换生产模式。联盟最需要的时候，白银帝国决定暂停国内半数以上的常规工业项目，把腾出的产能全部投入联盟急需装置的生产，整个国家化作一座巨大的工厂。'),
    ('en_US',      'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_LUMBER_MILL_CHAPTER_HISTORY_PARA_2',
     'These old installations can switch production modes in a short time. When the alliance needed it most, the empire chose to pause more than half of its ordinary industrial projects and turn the freed capacity to the devices the alliance required, making the whole country into one great factory.');

-- Unique improvement: Watchtower (Ch. 304-305, 537, 554, 589, 1035, 1073, 1076)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_CHAPTER_HISTORY_PARA_1',
     '自宏伟之墙合拢以来，白银帝国便依照神圣盟约在境外各地维持监控站、护林塔与传讯塔节点。在外游历的白银游侠与驻外使节通过信使大厅传递见闻，风语者与听风者则日夜值守信道，把边境异动与列国消息汇总至群星圣殿。'),
    ('en_US',      'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_CHAPTER_HISTORY_PARA_1',
     'Ever since the Great Wall was closed, the Silver Empire has maintained overseas monitoring stations, forest-ward towers, and signal nodes under the Sacred Alliance. Wandering Silver rangers and envoys file reports through Messenger Halls, while Wind Speakers and Wind Listeners keep watch over the channels day and night, relaying frontier tremors and foreign news to the Sacred Stars Temple.'),

    ('zh_Hans_CN', 'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_CHAPTER_HISTORY_PARA_2',
     '这些驻外塔站不同于宏伟之墙本体的巨型哨兵之塔，它们是帝国延伸向远方的耳目与联络支点。正因有这张跨越国界的观察与传讯网络，白银女皇才能在风云变幻的大陆局势中始终保持耳聪目明。'),
    ('en_US',      'LOC_PEDIA_IMPROVEMENTS_PAGE_IMPROVEMENT_TSOD_SILVER_WATCHTOWER_CHAPTER_HISTORY_PARA_2',
     'Distinct in scale from the giant Sentinel Towers of the Great Wall itself, these outlying posts serve as the empire''s distant eyes and communication relays. Through this cross-border web of observation and correspondence, the Silver Empress remains informed amid every shift on the continent.');

-- Display building and national projects: Serene Garden and Retrofit Deep Power Chamber (Ch. 537, 591, 746, 1043, 1211, 1310, 1314)
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_PEDIA_WONDERS_PAGE_BUILDING_TSOD_SILVER_SERENE_GARDEN_CHAPTER_HISTORY_PARA_1',
     '静谧花园原是位于群星圣殿尾部的主分离模块。南线决战爆发时，贝尔塞提娅女皇命文官团与非战斗人员进入静谧花园，在圣殿冲向废土前将其分离发射回精灵王庭，由留守首都的首辅瓦伦迪安·金谷组织接应，最终平稳降落在王庭北部的湖面上。'),
    ('en_US',      'LOC_PEDIA_WONDERS_PAGE_BUILDING_TSOD_SILVER_SERENE_GARDEN_CHAPTER_HISTORY_PARA_1',
     'The Tranquil Garden was originally the main detachable module at the stern of the Sacred Stars Temple. When the decisive battle on the southern line broke out, Empress Belsetia ordered civil officials and non-combatants aboard and launched the module back toward the Elven Royal Court before steering the Temple into the breach; received by Prime Minister Valendian Gold Valley, it settled safely upon the lake north of the court.'),

    ('zh_Hans_CN', 'LOC_PEDIA_WONDERS_PAGE_BUILDING_TSOD_SILVER_SERENE_GARDEN_CHAPTER_HISTORY_PARA_2',
     '它并非遍布各城的寻常园林，而是群星圣殿落幕后留给白银帝国的生命方舟与记忆容器，见证着先祖遗产化作守卫人民的最后屏障。'),
    ('en_US',      'LOC_PEDIA_WONDERS_PAGE_BUILDING_TSOD_SILVER_SERENE_GARDEN_CHAPTER_HISTORY_PARA_2',
     'Far from an ordinary garden replicated across cities, it is the lifeboat and vessel of memory left to the Silver Empire after the Sacred Stars Temple''s fall, bearing witness to an ancestral relic spent in defense of its people.'),

    ('zh_Hans_CN', 'LOC_PEDIA_WONDERS_PAGE_PROJECT_TSOD_SILVER_REFIT_TEMPLE_CHAPTER_HISTORY_PARA_1',
     '群星圣殿的核心部件早已停产，单纯依靠古老惯性维持的动力系统在数千年间不断衰减。与塞西尔帝国建立技术合作后，白银星术师与工程师得以借鉴魔网动力装置、奥术收束器及符文逻辑学成果，对圣殿的深层动力舱实施系统性改造。'),
    ('en_US',      'LOC_PEDIA_WONDERS_PAGE_PROJECT_TSOD_SILVER_REFIT_TEMPLE_CHAPTER_HISTORY_PARA_1',
     'With replacement parts for the Sacred Stars Temple''s core long out of production, power systems sustained by ancient inertia alone had deteriorated for millennia. Technical cooperation with the Cecil Empire allowed Silver astrologers and engineers to draw upon mana-net power units, arcane focusers, and rune-logic methods to carry out a systematic refit of the Temple''s deep power chambers.'),

    ('zh_Hans_CN', 'LOC_PEDIA_WONDERS_PAGE_PROJECT_TSOD_SILVER_REFIT_TEMPLE_CHAPTER_HISTORY_PARA_2',
     '这场改造以跨国合作取得的新方法修补衰退中的先祖遗产，使这座古老的浮空要塞得以重新投入前线。'),
    ('en_US',      'LOC_PEDIA_WONDERS_PAGE_PROJECT_TSOD_SILVER_REFIT_TEMPLE_CHAPTER_HISTORY_PARA_2',
     'Applying newly shared methods from cross-border cooperation, the refit mended a declining ancestral relic and allowed the ancient sky-fortress to take the field once more.');
