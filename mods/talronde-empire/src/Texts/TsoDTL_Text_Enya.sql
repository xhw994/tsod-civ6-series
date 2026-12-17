-- Talronde Dragon God Enya (#77): agenda, diplomatic lines, loading text. One (Tag, Language) is written only here.
-- Diplomatic lines follow docs/dialogue-draft.md section 3.3 (approved by Dylan 12-14): bold source sentences come word for word from the novel,
-- the remaining words only connect them. "E.." numbers are the quote library of section 2.5; "Ch." is the chapter of the Chinese novel (line in brackets).
-- The leader ability name and description are written by the coordinator in TsoDTL_Text_LeaderTrait.sql (final wording is in the #77 report).

-- Agenda (Ch. 973 [11334] for the name: the line E32 "still have opportunities for choices and trial and error"; draft 3.4).
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_AGENDA_TSOD_TALRONDE_ENYA_NAME',
     '选择和试错'),
    ('en_US', 'LOC_AGENDA_TSOD_TALRONDE_ENYA_NAME',
     'Choices and Trial and Error'),
    ('zh_Hans_CN', 'LOC_AGENDA_TSOD_TALRONDE_ENYA_DESCRIPTION',
     '愿凡人保有选择与试错的余地。亲近维持和平的文明，讨厌好战者。'),
    ('en_US', 'LOC_AGENDA_TSOD_TALRONDE_ENYA_DESCRIPTION',
     'Wishes mortals to keep room for choice and trial and error. Favors civilizations that keep the peace; dislikes warmongers.'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER',
     '恩雅乐见和平得到维护'),
    ('en_US', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_NOT_WARMONGER',
     'Enya is pleased that the peace is being kept'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_WARMONGER',
     '恩雅对好战行径感到不满'),
    ('en_US', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_ENYA_AGENDA_WARMONGER',
     'Enya is displeased by warmongering'),
    ('zh_Hans_CN', 'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ENYA',
     '你们还没有走得太远，所以仍然有选择和试错的机会。这样的处境，我有些羡慕。'),
    ('en_US', 'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ENYA',
     'You have not gone too far yet, so you still have opportunities for choices and trial and error. I confess I envy that.'),
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ENYA',
     '记住，千万记住——不管是任何凡人种族，他们都只有一次机会。'),
    ('en_US', 'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_ENYA',
     'Remember this, remember it well—no matter which Mortal Races they are, they only have one chance.');

-- Loading screen text, an original summary. Sources: Ch. 688 [7613-7623] (a million years of one scenery, guardian of the dragons, the chain),
-- Ch. 961 [10573] (Q58: she made Talronde a cradle so that everything holds still), Ch. 959 [10401] (Q53: the role of mother), Ch. 973 [11334] (Q63).
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ENYA',
     '龙神恩雅，龙族的保护神。她看了差不多一百万年的同一片风景，把整座塔尔隆德护在永恒摇篮之下，让一切静止，只为不失手毁掉自己的孩子；她偏爱“母亲”这个角色，也清楚自己正是套在龙族身上的那道枷锁。闭关的极北之国以雪原、圣所与四海的分部传颂摇篮里的故事，愿凡人在这个世界里仍有选择和试错的机会。'),
    ('en_US', 'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_ENYA',
     'Dragon God Enya, protector of the Dragonkin. She has watched the same scenery for nearly a million years and sheltered all of Talronde beneath the Eternal Cradle, holding everything still so that she does not destroy her own children by mistake. She prefers the role of mother, and knows that she herself is the chain upon her people. From the sealed far north, snowfields, sanctuaries and branches across the seas carry the stories of the Cradle, in the hope that mortals keep room for choice and trial and error.');

-- Diplomatic lines (docs/dialogue-draft.md 3.3, 31 slots). Tag: LOC_DIPLO_<slot>_LEADER_TSOD_TALRONDE_ENYA_ANY.
INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- FIRST_MEET: E01 + E02: Ch. 950 [9817]
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '我想这样面对面的交谈会让气氛更好一些。握手——这应该是凡人世界最新的礼节？'),
    ('en_US', 'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'I think a face-to-face conversation like this would improve the atmosphere. A handshake — this should be the newest etiquette among mortals?'),
    -- VISIT_RECIPIENT: E03: Ch. 959 [10391]
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '来阿贡多尔坐一坐吧。如果你感觉不适，我可以让这里变成别的样子——甚至变成你熟悉的某个房间。'),
    ('en_US', 'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Come and sit with me in Argondor. If you feel uncomfortable, I can turn this place into something else—even a familiar room of yours.'),
    -- NO_MANS_INFO_EXCHANGE: E04: Ch. 957 [10305]
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '把彼此的住处告诉对方吧。我让安达尔做的安排，要让我们的客人看到一个完整的塔尔隆德。'),
    ('en_US', 'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Let us tell each other where we live. I instructed Andar to arrange this, to let our guests see a complete Talronde.'),
    -- GREETING: E05 + E06: Ch. 962 [10608]
    ('zh_Hans_CN', 'LOC_DIPLO_GREETING_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '还有什么想问的么？时间还早，我们可以多聊一点。'),
    ('en_US', 'LOC_DIPLO_GREETING_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Is there anything else you want to ask? It''s early, we can chat a bit more.'),
    -- NEAR_INITIATOR_POSITIVE: E07: Ch. 950 [9814]
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '仅此一项，你带给我的意外就已经超过了这一季人类文明带给我意外的总和。'),
    ('en_US', 'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Just this alone, the surprise you brought me has already surpassed the total surprises brought by this entire season of human civilization.'),
    -- DECLARE_FRIEND_FROM_AI: E08: Ch. 951 [9864]
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '我开始越来越欣赏你了。不妨做个朋友，订下这份友好宣言。'),
    ('en_US', 'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'I am starting to appreciate you more and more. Why not be friends? Let us sign this declaration of friendship.'),
    -- ACCEPT_DECLARE_FRIEND_FROM_AI: E10: Ch. 950 [9816]
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '对我而言，出乎意料的事情比万事尽在掌握要更加难得。'),
    ('en_US', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'For me, unexpected things are much more precious than having everything under control.'),
    -- REJECT_DECLARE_FRIEND_FROM_AI: E11: Ch. 959 [10426]
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '邀请是一回事，赴约是另一回事。我不勉强。'),
    ('en_US', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'An invitation is one thing; attending it is another. I will not press you.'),
    -- ACCEPT_DECLARE_FRIEND_FROM_HUMAN: E09: Ch. 951 [9864]
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '好啊。你几乎是我见过的最有趣的人类之一了，这份友好，我欣然接受。'),
    ('en_US', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Of course. You are almost one of the most interesting humans I have ever seen; I accept this friendship gladly.'),
    -- REJECT_DECLARE_FRIEND_FROM_HUMAN: E12: Ch. 960 [10489]
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '现在还不能答应。有些事，我既不知道，也不能说。请别见怪。'),
    ('en_US', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'I cannot agree just now. There are things I neither know, nor can I say. Please do not take offense.'),
    -- MAKE_ALLIANCE_FROM_AI: E13: Ch. 964 [10736]
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '世上的风浪，谁也不能独善其身。结盟吧，我愿与你并肩。'),
    ('en_US', 'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'In the storms of the world, no one can escape unscathed. Let us ally; I am willing to stand beside you.'),
    -- DECLARE_WAR_FROM_HUMAN: E14: Ch. 962 [10583]
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '你选择了战争。自然法则对失败者从不宽容。'),
    ('en_US', 'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'You have chosen war. The laws of nature are never lenient to failures.'),
    -- DECLARE_WAR_FROM_AI: E15: Ch. 961 [10527]
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '我确实不希望自己陷入疯狂……可这一次，我不能让你们再靠近了。'),
    ('en_US', 'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'I truly don''t wish to fall into madness... but this time, I cannot let you come any closer.'),
    -- DEFEAT_FROM_HUMAN: E16: Ch. 972 [11264]
    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '这就是凡人与神明最终的落幕么……也好。'),
    ('en_US', 'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'So this is the final curtain between mortals and gods... Very well.'),
    -- DEFEAT_FROM_AI: E17: Ch. 688 [7623]
    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '昨日如此，今日如此，永远如此……保重，孩子们。'),
    ('en_US', 'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Yesterday, today, forever... take care, children.'),
    -- ACCEPT_DELEGATION_FROM_HUMAN: E18: Ch. 914 [7576]
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '今天不是礼拜的日子，你可以放松一些。'),
    ('en_US', 'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Today is not the day for worship; you can relax a little.'),
    -- REJECT_DELEGATION_FROM_HUMAN: E19: Ch. 972 [11258]
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '你们该返回洛伦大陆了。我是认真的——这是为你们好。'),
    ('en_US', 'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'You should be returning to the Loren Continent. I mean it. It is for your own good.'),
    -- DELEGATION_FROM_AI: E20: Ch. 893 [6334]
    ('zh_Hans_CN', 'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '我派了人去向你们问好。外面的世界……有趣么？'),
    ('en_US', 'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'I have sent someone to greet you. Is the world outside...interesting?'),
    -- DENOUNCE_FROM_HUMAN: E21: Ch. 951 [9903]
    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '不要把我想象的太过闭塞和盲目。'),
    ('en_US', 'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Do not imagine me as excessively closed or blind.'),
    -- DENOUNCE_FROM_AI: E23: Ch. 961 [10527]
    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '我对你们有些失望。你低估了我们‘身不由己’的程度。'),
    ('en_US', 'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'I am somewhat disappointed in you. You underestimate the degree of our ''not being our own masters''.'),
    -- KUDO_EXIT: E32: Ch. 973 [11334]
    ('zh_Hans_CN', 'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '你们还没有走得太远，所以仍然有选择和试错的机会。这样的处境，我有些羡慕。'),
    ('en_US', 'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'You have not gone too far yet, so you still have opportunities for choices and trial and error. I confess I envy that.'),
    -- WARNING_EXIT: E22: Ch. 960 [10463]
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '记住，千万记住——不管是任何凡人种族，他们都只有一次机会。'),
    ('en_US', 'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Remember this, remember it well—no matter which Mortal Races they are, they only have one chance.'),
    -- ACCEPT_MAKE_DEAL_FROM_AI: E24: Ch. 951 [9908]
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '好，成交。既然如此，那我就不问了。'),
    ('en_US', 'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Good, it is done. In that case, I won''t ask further.'),
    -- REJECT_MAKE_DEAL_FROM_AI: E25: Ch. 960 [10487]
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '可惜的是，我给不了你答案……这个条件，请再想一想。'),
    ('en_US', 'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Unfortunately, I can''t give you an answer... Please think the terms over again.'),
    -- MAKE_PEACE_FROM_AI: E26: Ch. 961 [10573]
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '停手吧。再打下去不会有赢家——让一切静止下来，是我所知的保全之法。'),
    ('en_US', 'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Stop. No one wins if this goes on—making everything stationary is the only way I know to keep you safe.'),
    -- MAKE_PEACE_AI_ACCEPT_DEAL: E27: Ch. 961 [10560]
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '我很高兴，你们愿意停手。孩子们的伤，会慢慢养好。'),
    ('en_US', 'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'I''m very pleased that you are willing to stop. The children''s wounds will heal in time.'),
    -- MAKE_PEACE_AI_REFUSE_DEAL: E28: Ch. 962 [10604]
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '还不行。第三个故事还没有发生。'),
    ('en_US', 'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Not yet. The third story hasn''t happened yet.'),
    -- OPEN_BORDERS_FROM_AI: E06: Ch. 962 [10608]
    ('zh_Hans_CN', 'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '摇篮的门，可以为你们开一道缝。时间还早，我们可以多聊一点。'),
    ('en_US', 'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'The Cradle''s door may open a crack for you. It''s early, we can chat a bit more.'),
    -- ACCEPT_OPEN_BORDERS_FROM_HUMAN: E29: Ch. 965 [10779]
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '可以，请随意走走看看。不要在意，只是……风声。'),
    ('en_US', 'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Very well; look around as you please. Pay it no mind, it is only... the sound of storms.'),
    -- REJECT_OPEN_BORDERS_FROM_HUMAN: E30: Ch. 959 [10401]
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '边境暂时还不能开放，我不想让孩子们先去冒险。至少对我而言，‘母亲’这个角色更令我满意一点。'),
    ('en_US', 'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'The borders cannot open yet; I would not have the children be the first to take risks. For me, the role of ''mother'' is more satisfying.'),
    -- WARNING_TOO_MANY_TROOPS_NEAR_ME: E31: Ch. 959 [10438]
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_TALRONDE_ENYA_ANY',
     '你的士兵离我的孩子们太近了。即便陨石坠落，大护盾也能安然无恙。'),
    ('en_US', 'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_TALRONDE_ENYA_ANY',
     'Your soldiers are too close to my children. Even if meteors fall, the Great Shield could remain unscathed.');
