-- Leader ability names and descriptions of Andar, Heragor and Enya (InGame + FrontEnd UpdateText: the start screen shows them).
-- Values are the balance symbols of docs/balance-analysis.md section 6 (ANDAR_*, HERAGOR_*, ENYA_*); effect text uses no second person.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- Andar: Power of Credibility (Core/TsoDTL_Andar.sql, Scripts/TsoDTL_Andar.lua)
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME',        '信誉的力量'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME',        'Power of Credibility'),
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_DESCRIPTION',
     '秘银分部每回合收取的保管金：每件保管物品 +0.5 [ICON_Gold] 金币，每个分部的保管金上限 +2 [ICON_Gold] 金币。对每个开设了安达尔的秘银分部的文明，安达尔的外交能见度 +1。[NEWLINE]安达尔放出的“一次性金币换每回合金币”原生交易记作贷款：还款期内逐回合均摊获得信用利差，总额为计息本金的 10%；计息本金取贷款本金与“债务国每回合总金币收入的 25% 乘以期限”中的较小者。债务国在还款期内对安达尔宣战即违约，全额追讨开始：安达尔的作战单位进攻违约国的作战单位、市中心或军营时 +5 [ICON_Strength] 战斗力，违约国的作战单位进攻安达尔的作战单位时 -5 [ICON_Strength] 战斗力；剩余未还款项的 50% 成为违约金，劫掠该国的改良设施可取回其中 1/5，劫掠区域或建筑可取回 2/5。与该国的战争结束后，全额追讨解除。[NEWLINE]建有秘银宝库的城市可以用 [ICON_Gold] 金币购买区域。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_DESCRIPTION',
     'The keep fee that Mithril Vault Branches collect each turn is +0.5 [ICON_Gold] Gold higher for each item kept, and the keep fee ceiling of each branch is +2 [ICON_Gold] Gold higher. Andar gets +1 Diplomatic Visibility of every civilization that hosts one of his Mithril Vault Branches.[NEWLINE]Native "one-time Gold for Gold per turn" deals that Andar gives count as loans and earn a credit spread: 10% of the principal, paid out evenly turn by turn over the repayment period. The principal that earns spread is the loan principal or 25% of the debtor''s total Gold income per turn times the repayment period, whichever is smaller. A debtor that declares war on Andar inside the repayment period defaults and Full Recovery begins: Andar''s combat units get +5 [ICON_Strength] Combat Strength when attacking the defaulting nation''s combat units, City Centers or Encampments, and that nation''s combat units get -5 [ICON_Strength] Combat Strength when attacking Andar''s combat units; 50% of the unpaid payments become penalty gold, of which pillaging an improvement of that nation recovers 1/5 and pillaging a district or building recovers 2/5. Full Recovery ends when the war with that nation ends.[NEWLINE]Cities with a Mithril Vault can buy districts with [ICON_Gold] Gold.'),

    -- Heragor: The Ultimate Defiance (Core/TsoDTL_Heragor.sql, Scripts/TsoDTL_Heragor.lua)
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_NAME',        '最终极的忤逆'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_NAME',        'The Ultimate Defiance'),
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_DESCRIPTION',
     '全国每 10 点人口，所有城市的 [ICON_Science] 科技值 +4%，最多 +40%。研究“印刷术”后即可举行成年礼。成年礼完成时揭开全图，获得“火箭研究”；全国没有宇航中心时，在首都旁免费落地一座。“发射地球卫星”项目自动排到宇航中心所在城市生产队列的首位并立即完成。献祭的每枚龙卵使太空竞赛项目的 [ICON_Production] 生产力 +5%，最多 +100%。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_HERAGOR_DESCRIPTION',
     'Every 10 population across the nation gives +4% [ICON_Science] Science in all cities, up to +40%. The Coming-of-Age Ceremony can be held after researching Printing. When the ceremony is completed, the entire map is revealed and Rocketry is granted; a Spaceport is placed free beside the capital if there is none, and the Launch Earth Satellite project moves to the head of the Spaceport city''s production queue and is completed at once. Each Dragon Egg sacrificed gives +5% [ICON_Production] Production to Space Race projects, up to +100%.'),

    -- Enya: Eternal Cradle (Core/TsoDTL_Enya.sql, Scripts/TsoDTL_Enya.lua)
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_NAME',        '永恒摇篮'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_NAME',        'Eternal Cradle'),
    ('zh_Hans_CN', 'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_DESCRIPTION',
     '雪地和冻土地块 +1 [ICON_Culture] 文化值、+1 [ICON_Production] 生产力；市中心位于雪地或冻土的城市，魅力 +2。本国领土内的己方作战单位 +5 [ICON_Strength] 战斗力，每回合额外恢复 10 点生命值。[NEWLINE]城市每有 1 点超出“欣喜若狂”所需的宜居度，每回合 +3 [ICON_Culture] 文化值和 +3 [ICON_Tourism] 旅游业绩。[ICON_Tourism] 旅游业绩最高 +25%，按开设了秘银分部的外国主要文明所占的比例线性生效，不需要开放边境或国际商路。[NEWLINE]无法举行成年礼。'),
    ('en_US',      'LOC_TRAIT_LEADER_TSOD_TALRONDE_ENYA_DESCRIPTION',
     'Snow and Tundra tiles get +1 [ICON_Culture] Culture and +1 [ICON_Production] Production; cities whose City Center is on Snow or Tundra get +2 appeal. Own combat units inside own borders get +5 [ICON_Strength] Combat Strength and heal 10 additional HP per turn.[NEWLINE]Each Amenity point a city has beyond what Ecstatic needs gives +3 [ICON_Culture] Culture and +3 [ICON_Tourism] Tourism per turn. [ICON_Tourism] Tourism rises by up to 25%, in proportion to the share of foreign major civilizations that host one of Enya''s Mithril Vault Branches; no Open Borders or trade route is needed.[NEWLINE]Cannot hold the Coming-of-Age Ceremony.');
