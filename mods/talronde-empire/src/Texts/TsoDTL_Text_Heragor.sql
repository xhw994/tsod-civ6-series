-- Heragor text: the agenda, the 31 diplomacy lines (docs/dialogue-draft.md section 3.2, approved), the loading-screen narration and the PROXY launch project.
-- The leader ability name and description are in TsoDTL_Text_LeaderTrait.sql; the greeting to Gawain is in TsoDTL_Text_Compat_Heragor.sql.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- Agenda "Reaching for the Stars" (Vol. 5, Ch. 1033, line 40: "Reaching for the stars is the greatest counterattack")
    ('zh_Hans_CN', 'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_NAME', '迈向星空'),
    ('en_US',      'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_NAME', 'Reaching for the Stars'),
    ('zh_Hans_CN', 'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_DESCRIPTION',
     '把希望押在星空上。喜欢科技值高于基准的文明，讨厌科技值落后、停在原地的文明。'),
    ('en_US',      'LOC_AGENDA_TSOD_TALRONDE_HERAGOR_DESCRIPTION',
     'Stakes his hopes on the stars. Likes civilizations with high Science; dislikes those that fall behind and stand still.'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE', '科技值走在前列'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_HIGH_SCIENCE', 'Science output is among the leaders'),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_LOW_SCIENCE', '科技值停滞不前'),
    ('en_US',      'LOC_DIPLO_MODIFIER_TSOD_TALRONDE_HERAGOR_AGENDA_LOW_SCIENCE', 'Science output has fallen behind'),
    ('zh_Hans_CN', 'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR', '（科技值高于基准）'),
    ('en_US',      'LOC_DIPLO_KUDO_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR', '(Science output is above the benchmark)'),
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR', '（科技值低于基准）'),
    ('en_US',      'LOC_DIPLO_WARNING_LEADER_ANY_REASON_AGENDA_TSOD_TALRONDE_HERAGOR', '(Science output is below the benchmark)'),

    -- Loading-screen narration (Vol. 3, Ch. 688, lines 7615-7617; Vol. 4, Ch. 1025, line 14658; Vol. 5, Ch. 1033, lines 6-8)
    ('zh_Hans_CN', 'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_HERAGOR',
     '陪伴龙神最久的高阶龙祭司。他在成年礼上直面神明，又坐上舰长席，率「塔尔隆德号」冲出永恒风暴，踏入星空。'),
    ('en_US',      'LOC_LOADING_INFO_LEADER_TSOD_TALRONDE_HERAGOR',
     'The High-ranked Dragon Priest who stayed longest at the Dragon God''s side. He faced the god on the day of the ceremony, then took the captain''s seat and led the Talronde out of the Eternal Storm and into the stars.'),

    -- PROXY launch project (Vol. 5, Ch. 1033: the Talronde lifts off)
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_NAME',       '塔尔隆德号升空'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_NAME',       'Ascent of the Talronde'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_SHORT_NAME', '塔尔隆德号升空'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_SHORT_NAME', 'Ascent of the Talronde'),
    ('zh_Hans_CN', 'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_DESCRIPTION',
     '赫拉戈尔完成成年礼后的首次升空，揭开全图迷雾。每位玩家限一次。'),
    ('en_US',      'LOC_PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH_DESCRIPTION',
     'The first ascent after Heragor completes the ceremony. Reveals the entire map. Once per player.'),

    -- Diplomacy lines, 31 situations
    -- FIRST_MEET
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '你们可以直接称呼我的名字，赫拉戈尔。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'You may simply call me by name, Heragor.'),
    -- VISIT_RECIPIENT
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '诸位客人，我来接引你们前往上层圣殿。请随我来。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Guests, I have come to guide you to the Upper Sanctum. Please follow me.'),
    -- NO_MANS_INFO_EXCHANGE
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '我们已经记下了出现信号的方位。首都的位置，也请交换一份。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'We have already recorded the positions of the signals. Let us exchange the locations of our capitals as well.'),
    -- GREETING
    ('zh_Hans_CN', 'LOC_DIPLO_GREETING_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '塔尔隆德的变化很大，这边的情况不必细说。'),
    ('en_US',      'LOC_DIPLO_GREETING_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Talronde has changed greatly; there''s no need to go into detail about conditions here.'),
    -- NEAR_INITIATOR_POSITIVE
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '这一次，塔尔隆德欠下了一个巨大的人情。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'This time, Talronde owes a significant favor.'),
    -- DECLARE_FRIEND_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '你是我们巨龙永远的朋友。龙族愿与阁下订下友好宣言。'),
    ('en_US',      'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'You are forever a friend of our dragons. The Dragonkin offer you a declaration of friendship.'),
    -- ACCEPT_DECLARE_FRIEND_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '那就学，从头学。朋友之间的往来，也从这里开始。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Then we learn, start learning. Dealings between friends begin here as well.'),
    -- REJECT_DECLARE_FRIEND_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '……我尊重您的选择，那么您请自便。'),
    ('en_US',      'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '...I respect your choice, then feel free.'),
    -- ACCEPT_DECLARE_FRIEND_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '……那么，我会尽可能帮忙。这份友好，龙族记下了。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '...Then I will help as much as I can. The Dragonkin will remember this friendship.'),
    -- REJECT_DECLARE_FRIEND_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '我还需要了解更多。龙族眼下无意走得更近，请阁下见谅。'),
    ('en_US',      'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'I still need to learn more. The Dragonkin have no wish to draw closer for now; I ask for your understanding.'),
    -- MAKE_ALLIANCE_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '与其等着情况继续恶化，我们不如主动做些什么。结盟吧，阁下。'),
    ('en_US',      'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Instead of waiting for the situation to worsen, we should take proactive measures. Let us ally.'),
    -- DECLARE_WAR_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '一切已经改变了，历史不会在这里重复。'),
    ('en_US',      'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Everything has changed, history will not repeat itself here.'),
    -- DECLARE_WAR_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '我们必须在承认现实的前提下采取行动。龙族宣战。'),
    ('en_US',      'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'We must act with reality acknowledged. The Dragonkin declare war.'),
    -- DEFEAT_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '只要砸碎锁链，总有新的苗木会从废墟中生长出来。'),
    ('en_US',      'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'As long as the chains are shattered, new saplings will always grow from the ruins.'),
    -- DEFEAT_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '我们会成为泥土，而种子……早已种下。'),
    ('en_US',      'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'We will become the soil, and the seeds...have already been planted.'),
    -- ACCEPT_DELEGATION_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '请坐吧，您可以放松一些。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Please, have a seat, you can relax a bit.'),
    -- REJECT_DELEGATION_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '请见谅，因为我不希望太过引人注目。'),
    ('en_US',      'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Please forgive me, as I wish to be less conspicuous.'),
    -- DELEGATION_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '我已经派人去安排了。'),
    ('en_US',      'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'I''ve already sent people to make arrangements.'),
    -- DENOUNCE_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '阁下的话，我听见了。……这确实是个问题。'),
    ('en_US',      'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'I have heard your words. ...That indeed is a problem.'),
    -- DENOUNCE_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '阁下的所作所为，龙族看在眼里。这件事，不能有一丝一毫的折扣和‘讨论’空间。'),
    ('en_US',      'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'The Dragonkin have seen what you have done. In this matter there is no room for any discount or ''discussable'' space.'),
    -- KUDO_EXIT
    ('zh_Hans_CN', 'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '阁下走在通往星空的路上。迈向星空就是最大的反击。'),
    ('en_US',      'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'You walk the road toward the stars. Reaching for the stars is the greatest counterattack.'),
    -- WARNING_EXIT
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '阁下停在原地，以为这样便安全。但这种‘安全’并无意义。'),
    ('en_US',      'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'You stay where you are and believe yourself safe. But such ''safety'' means nothing.'),
    -- ACCEPT_MAKE_DEAL_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '巨龙恪守承诺，我们欠多少就还多少，能拿出什么就拿出什么。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Dragons keep their promises, we repay what we owe, whatever we can offer, we''ll offer it.'),
    -- REJECT_MAKE_DEAL_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '抱歉，这方面我帮不上你的忙。'),
    ('en_US',      'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'I''m sorry, I can''t help you with that.'),
    -- MAKE_PEACE_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '战争已经让龙族失去了足够多。我们换个话题吧，比如讨论一下经济振兴计划的细节。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'The war has already cost the Dragonkin enough. Let''s change the topic. Perhaps we should discuss the details of the economic revitalization plan.'),
    -- MAKE_PEACE_AI_ACCEPT_DEAL
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '我们一点一点来，从零开始，从孵化后代开始，我们会在这片废土上重建龙族的。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'We will take it bit by bit, start from zero, beginning with nurturing offspring, and we will rebuild Dragonkin society on this wasteland.'),
    -- MAKE_PEACE_AI_REFUSE_DEAL
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '现在我们没办法具体讨论这件事情。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'We can''t discuss this matter in detail now.'),
    -- OPEN_BORDERS_FROM_AI
    ('zh_Hans_CN', 'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '塔尔隆德封闭的时代已经结束了。龙族的疆域，如今向阁下的来客开放。'),
    ('en_US',      'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'The era of Talronde''s isolation is over. The Dragonkin''s lands are now open to your travelers.'),
    -- ACCEPT_OPEN_BORDERS_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '您可以在这片土地上多停留些日子，耐心等待转机出现。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'You can stay on this land for a few more days and patiently wait for a turn of events.'),
    -- REJECT_OPEN_BORDERS_FROM_HUMAN
    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '空域暂时不对外开放。塔尔隆德是一个足够富足的家园，并没有离开的必要。'),
    ('en_US',      'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Our skies stay closed for the time being. Talronde is a sufficiently abundant home, there''s no need to leave.'),
    -- WARNING_TOO_MANY_TROOPS_NEAR_ME
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     '阁下的军队在龙族的边境停留得太久了。这最近令我越来越不安了，请给我一个明确的说法。'),
    ('en_US',      'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_TALRONDE_HERAGOR_ANY',
     'Your army has lingered at the Dragonkin''s border for too long. It has been making me more uneasy lately; give me a clear account.');
