-- Talronde leader Andar (Speaker Andar): agenda, Full Recovery ability, loading text, diplomacy lines (InGame UpdateText; not needed in the front end).
-- All lines are original rewrites of the novel with the 12-14 approved wording of docs/dialogue-draft.md; chapters and lines are cited next to each block.
-- Effect and agenda text uses no second person; the diplomacy lines are spoken by the character and may.
-- Texts for the leader ability itself (LOC_TRAIT_LEADER_TSOD_TALRONDE_ANDAR_NAME / _DESCRIPTION) are in Texts/TsoDTL_Text_LeaderTrait.sql.

-- Public agenda "Repayment Day" (vol. 1, ch. 29, line 1541: the fire elemental lord's core was auctioned on the third day after its debt was due).
-- The two diplomatic statements reuse the approved exit lines A23 and A24 (vol. 3, ch. 689; vol. 5, ch. 1052, line 1161).
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_AGENDA_TSOD_TALRONDE_ANDAR_NAME', '还款日'),
    ('en_US',      'LOC_AGENDA_TSOD_TALRONDE_ANDAR_NAME', 'Repayment Day'),
    ('zh_Hans_CN', 'LOC_AGENDA_TSOD_TALRONDE_ANDAR_DESCRIPTION',
     '重视信誉与契约。喜欢与他有商路往来的文明，讨厌背信突袭宣战的文明。'),
    ('en_US',      'LOC_AGENDA_TSOD_TALRONDE_ANDAR_DESCRIPTION',
     'Values credit and contracts. Likes civilizations that trade with him; dislikes civilizations that declare surprise wars.'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_TRADE', '安达尔喜欢与他有商路往来的文明'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_TRADE', 'Andar likes civilizations that trade with him'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', '安达尔讨厌背信突袭宣战的文明'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ANDAR_AGENDA_SURPRISE_WAR', 'Andar dislikes civilizations that declare surprise wars'),
    ('zh_Hans_CN', 'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR',
     '你是最合适的。这样的往来，评议团都看在眼里。'),
    ('en_US',      'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR',
     'You are the most suitable. The Talronde Council has taken note of dealings like these.'),
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR',
     '可是还有一个问题，你们有没有想过？'),
    ('en_US',      'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ANDAR',
     'But there''s still a problem, have you ever thought about it?');

-- Full Recovery. Design source: the Mithril Vault collects every debt with interest (vol. 1, ch. 29, lines 1539-1541: "no one is known to have escaped the Vault's debts").
-- FORECLOSURE sits on Andar's units, FORECLOSED on the units of the nation in default; the PREVIEW lines name the modifier in the combat preview.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_NAME', '全额追讨'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_NAME', 'Full Recovery'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_DESCRIPTION',
     '债务国在还款期内对安达尔宣战后，追讨开始：安达尔的作战单位进攻该国的作战单位、市中心或军营时战斗力 +5，劫掠该国单元格与区域可取回违约金。与该国的战争结束后解除。'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_DESCRIPTION',
     'Once a debtor declares war on Andar inside the repayment period, the recovery begins: Andar''s combat units gain +5 Combat Strength when attacking that nation''s combat units, City Centers or Encampments, and pillaging that nation''s land and districts brings back penalty gold. Ends when that war ends.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_PREVIEW', '+{1_Amount} [ICON_Strength] 战斗力：全额追讨（进攻违约国）'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE_PREVIEW', '+{1_Amount} [ICON_Strength] Combat Strength: Full Recovery (attacking the defaulting nation)'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_NAME', '违约受追讨'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_NAME', 'Under Full Recovery'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_DESCRIPTION',
     '本国在还款期内对安达尔宣战，正被全额追讨：本国的作战单位进攻安达尔作战单位所在的单元格时战斗力 -5。与安达尔的战争结束后解除。'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_DESCRIPTION',
     'This nation declared war on Andar inside a repayment period and is under Full Recovery: its combat units suffer -5 Combat Strength when attacking a tile that holds a combat unit of Andar. Ends when the war with Andar ends.'),
    ('zh_Hans_CN', 'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_PREVIEW', '{1_Amount} [ICON_Strength] 战斗力：违约受追讨（进攻安达尔）'),
    ('en_US',      'LOC_ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSED_PREVIEW', '{1_Amount} [ICON_Strength] Combat Strength: Under Full Recovery (attacking Andar)');

-- Loading screen (resolved by the loading screen script through LOC_LOADING_INFO_<LeaderType>).
-- Sources: vol. 3, ch. 689, lines 7644-7647 (the Speaker's body); vol. 1, ch. 29, lines 1538-1541 (rating, interest, debt collection); vol. 4, ch. 949, line 9720 (the doors opened to outsiders).
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ANDAR',
     '安达尔议长，塔尔隆德评议团的最高议长，一头身躯大半机械化的金色巨龙。他名下的秘银宝库替世间各国保管珍宝、办理借贷，借出的每一枚铜板都连本带利地收回，从未听说有谁躲得过它的债务。封闭多年的北国重新向外界敞开大门：在异国的城市里设立分部，收取保管金，把信誉化作筹码，让每一份契约都兑现。'),
    ('en_US',      'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ANDAR',
     'Speaker Andar, chair of the Talronde Council, a golden dragon whose body has largely been given over to machinery. The Mithril Vault under his name keeps the treasures of many lands and lends against them; every coin it lends comes home with its interest, and no debtor is known to have escaped its books. The long-closed north opens its doors again: branches in foreign cities, keep fees gathered, credit turned into leverage, and every contract honored.');

-- Diplomacy lines: the 31 slots of docs/dialogue-draft.md section 3.1, approved 12-14. Original sentences are quoted verbatim from the novel (A01-A37 in the draft)
-- with their official English; the rest are connecting sentences marked "orig+supp" in the draft.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- FIRST_MEET 初次见面; A01 + A02
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '我们已经很多很多年不曾正式邀请过异族来到这里了。希望你对我们安排的迎接仪式还算满意。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'We have not formally invited representatives of other races here for many years. I hope you find our welcoming ceremony satisfactory.'),

    -- VISIT_RECIPIENT 邀请来首都; A03
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '那么请随我来。阿贡多尔的评议团总部，随时向来客敞开。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Then please follow me. The headquarters of the Talronde Council in Argondor stands open to guests at any time.'),

    -- NO_MANS_INFO_EXCHANGE 交换首都位置; A04
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '现在通讯断绝，恶劣的自然条件已经把塔尔隆德各个地区分割开了。彼此首都的位置，先交换一份吧。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Communication is cut off, and the harsh natural conditions have fragmented different areas in Talronde. Let us first exchange the locations of our capitals.'),

    -- GREETING 问候; A05
    ('zh_Hans_CN', 'LOC_DIPLO_GREETING_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '你们来了。请讲，我在听。'),
    ('en_US',      'LOC_DIPLO_GREETING_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'You have arrived. Please speak; I am listening.'),

    -- NEAR_INITIATOR_POSITIVE 回礼; A06
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '等价交换啊……现在我们可是欠下许多债务了。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Equivalent exchange... we owe a lot of debts now.'),

    -- DECLARE_FRIEND_FROM_AI 提议友谊; A07
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '如今时代已经变了。塔尔隆德愿与你们订下友好宣言。'),
    ('en_US',      'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Now the era has changed. Talronde would make a declaration of friendship with you.'),

    -- ACCEPT_DECLARE_FRIEND_FROM_AI 玩家接受宣友; A08 + A09
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '我同意。这么简单又原始的办法，我们一开始就应该想到的。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'I agree. We should have thought of such a simple and primitive method from the beginning.'),

    -- REJECT_DECLARE_FRIEND_FROM_AI 玩家拒绝宣友; A10
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '……是啊，也是，这不是几年内就能解决的……'),
    ('en_US',      'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '...Yes, indeed, this isn''t something that can be resolved within a few years...'),

    -- ACCEPT_DECLARE_FRIEND_FROM_HUMAN 接受玩家宣友; A11
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '我对此没有意见，只是要注意，这件事必须格外慎重。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'I have no objections to this; just be mindful, this matter must be handled with extreme caution.'),

    -- REJECT_DECLARE_FRIEND_FROM_HUMAN 拒绝玩家宣友; A12
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '目前的接触等级已经够高了，暂时没有提升的必要。'),
    ('en_US',      'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'The current contact level is already quite high, so there''s no need for elevation at the moment.'),

    -- MAKE_ALLIANCE_FROM_AI 提议结盟; A13
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '眼下这个局面，再杰出的龙也需要更多帮手。结盟吧——共同承担，也共享成果。'),
    ('en_US',      'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'In the current situation, even the most outstanding dragons need more helpers. Let us ally: share the burdens, and share what comes of them.'),

    -- DECLARE_WAR_FROM_HUMAN 被宣战; A14
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '好了，不用说下去了。战火既已烧到门前，评议团不会再沉默。'),
    ('en_US',      'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Alright, no need to go on. Since the fire has reached our door, the Talronde Council will no longer stay silent.'),

    -- DECLARE_WAR_FROM_AI 主动宣战; A15
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '感慨的时间就到此为止吧，我们还要完成最后一步。评议团已经决定：开战。'),
    ('en_US',      'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Let the sentiment end here, we need to complete the final step. The Talronde Council has decided: war.'),

    -- DEFEAT_FROM_HUMAN 被玩家消灭; A16
    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '要再看两眼么？启动之后，就再也看不到他们了。'),
    ('en_US',      'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Want to take one last look? Once we launch, we''ll never see them again.'),

    -- DEFEAT_FROM_AI 被AI消灭; A17
    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '留在星球表面的同胞们……造不出第二艘塔尔隆德号。'),
    ('en_US',      'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Our kin who remain on the planetary surface... cannot build a second Talronde Ship.'),

    -- ACCEPT_DELEGATION_FROM_HUMAN 接受代表团; A18
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '‘旅游业’……这可真是个值得怀念的词汇了。使团请留下。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '''Tourism''... now that''s a word that brings back memories. Please let the delegation stay.'),

    -- REJECT_DELEGATION_FROM_HUMAN 拒绝代表团; A19
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '先观察几天吧，我们要做好准备再与之接触。'),
    ('en_US',      'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Let''s observe for a few days first. We should prepare ourselves before direct contact.'),

    -- DELEGATION_FROM_AI 派出代表团; A20
    ('zh_Hans_CN', 'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '我们在那边得有一个长期驻守的代表和联络人员。使团已经出发。'),
    ('en_US',      'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'We need a permanent representative and liaison there. Our delegation has set out.'),

    -- DENOUNCE_FROM_HUMAN 被谴责; A21
    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '……希望你的判断是正确的。'),
    ('en_US',      'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '...I hope your judgement is correct.'),

    -- DENOUNCE_FROM_AI 谴责玩家; A22
    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '你所做的一切，评议团都看在眼里。这件事情很严肃！'),
    ('en_US',      'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'The Talronde Council has seen everything you have done. This is very serious!'),

    -- KUDO_EXIT 议程赞许; A23
    ('zh_Hans_CN', 'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '你是最合适的。这样的往来，评议团都看在眼里。'),
    ('en_US',      'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'You are the most suitable. The Talronde Council has taken note of dealings like these.'),

    -- WARNING_EXIT 议程警告; A24
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '可是还有一个问题，你们有没有想过？'),
    ('en_US',      'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'But there''s still a problem, have you ever thought about it?'),

    -- ACCEPT_MAKE_DEAL_FROM_AI 玩家接受交易; A25
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '很好，应该这么做。条目写清楚，评议团与秘银宝库都认这份契约。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Good, that should be the approach. Write the terms clearly, and both the Talronde Council and the Mithril Vault will honor the contract.'),

    -- REJECT_MAKE_DEAL_FROM_AI 玩家拒绝交易; A26
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '这笔交易的条件还欠些火候。……但我仍然不太放心。'),
    ('en_US',      'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'The terms still need some work. ...But I still don''t feel at ease.'),

    -- MAKE_PEACE_FROM_AI 提议和平; A27
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '这场战事，双方都付出得太多了。我们不能继续了。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Both sides have paid too much for this war. We cannot proceed further.'),

    -- MAKE_PEACE_AI_ACCEPT_DEAL 接受和平; A28
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '……就算这是个好消息吧。战后的日子很长，让我们把这份和平认真地过完。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '...I suppose that''s good news. The days after a war are long; let us live this peace through with care.'),

    -- MAKE_PEACE_AI_REFUSE_DEAL 拒绝和平; A29
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '这件事情可以暂且放在一边。评议团需要先与欧米伽交换数据，再给出答复。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'This matter can be set aside for now. The Talronde Council must first exchange data with Omega before it gives an answer.'),

    -- OPEN_BORDERS_FROM_AI 提议开放边界; A30
    ('zh_Hans_CN', 'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '我们将向外界敞开大门。龙族的疆域，也向贵国的来客敞开。'),
    ('en_US',      'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'We are opening our doors to the outside world. The Dragonkin''s lands are open to your travelers as well.'),

    -- ACCEPT_OPEN_BORDERS_FROM_HUMAN 接受开放边界; A31
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '我认为这没有问题。塔尔隆德的天空封闭得太久了，也该有客人来看一看。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'I believe there''s no issue with that. Talronde''s sky has been closed for too long; it is time for guests to see it.'),

    -- REJECT_OPEN_BORDERS_FROM_HUMAN 拒绝开放边界; A32
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '边界暂时还不能开放。一切长距离活动都危险重重。'),
    ('en_US',      'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'The borders cannot be opened yet. All long-distance activities are fraught with danger.'),

    -- WARNING_TOO_MANY_TROOPS_NEAR_ME 边境驻军警告; A33
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     '贵方的部队在我们的边境停留已有一段时间了。我们并不是质疑，我们只是……有点惊讶。'),
    ('en_US',      'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_TALRONDE_ANDAR_ANY',
     'Your troops have been stationed at our border for some time. We''re not questioning, we''re just... a bit surprised.');
