-- WP9 Belsetia Morningstar diplomatic lines (InGame UpdateText; not needed in FrontEnd).
-- Covers the 31 standard leader slots from dialogue-draft §3 plus verified Embassy, Deal, Troop-Warning, and Stop-Converting slots (Q19/Q20); Q21 is reserved for WP13.

INSERT OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    -- First meeting (adapted from Ch. 304-305, 590, 1043, 1074; general address to stranger leaders)
    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我是贝尔塞提娅·晨星，白银帝国的女皇。请不必拘束；我们有很多事情可以当面谈谈。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'I am Belsetia Morningstar, Empress of the Silver Empire. There is no need to stand on ceremony; we have a great deal to discuss face to face.'),

    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '欢迎你来精灵王城。穿过林海，你会看见我们保留下来的过去，也会看见我们正在准备的未来。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_VISIT_RECIPIENT_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Welcome to the Elven Royal City. Beyond the sea of woods, you will see the past we have preserved and the future we are preparing.'),

    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '你的善意已经收到。白银帝国会郑重回应。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_NEAR_INITIATOR_POSITIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Your goodwill has been received. The Silver Empire will answer it in earnest.'),

    ('zh_Hans_CN', 'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '让我们的信使知道彼此的王庭在哪里。可靠的联络，是一切合作的开始。'),
    ('en_US',      'LOC_DIPLO_FIRST_MEET_NO_MANS_INFO_EXCHANGE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Let our couriers learn where each other''s court lies. Reliable communication is the beginning of all cooperation.'),

    -- Greeting (adapted from Ch. 590, 1341)
    ('zh_Hans_CN', 'LOC_DIPLO_GREETING_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我在听。是前线的消息，还是新的合作提议？'),
    ('en_US',      'LOC_DIPLO_GREETING_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'I am listening. Do you bring news from the front, or a new proposal for cooperation?'),

    -- Declaration of friendship (adapted from Ch. 1074)
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '面对未来的变化，我们没有必要各自独行。让两国先以一份友好宣言开始吧。'),
    ('en_US',      'LOC_DIPLO_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'In the face of what is to come, there is no need for us to walk alone. Let our two realms begin with a declaration of friendship.'),

    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '很好。愿这份承诺经得起时间的考验。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Very good. May this promise stand the test of time.'),

    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我理解你的谨慎。白银帝国的提议仍有它的诚意。'),
    ('en_US',      'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'I understand your caution. The Silver Empire''s offer remains sincere.'),

    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我愿意接受。愿我们的后人记住，这是一段可靠关系的开端。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'I accept. May our descendants remember this as the beginning of a steadfast bond.'),

    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '在彼此的目的说清楚之前，我还不能作出这样的承诺。'),
    ('en_US',      'LOC_DIPLO_REJECT_DECLARE_FRIEND_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Until our aims are made clear to one another, I cannot give you such a pledge.'),

    -- Alliance (adapted from Ch. 1074, 1310)
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '这份盟约应当关乎双方的安全，也关乎文明共同的未来。如果你愿意承担这份责任，白银帝国愿与你结盟。'),
    ('en_US',      'LOC_DIPLO_MAKE_ALLIANCE_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'This covenant should concern the safety of both our realms and the shared future of civilization. If you are ready to bear that responsibility, the Silver Empire will stand as your ally.'),

    -- War and defeat (Civ adaptations from Ch. 1310; does not imply canon destruction or death)
    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '你把战争带到了林海边缘。白银帝国会守住它的人民，也会让你明白这项决定的代价。'),
    ('en_US',      'LOC_DIPLO_DECLARE_WAR_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'You have brought war to the edge of our woods. The Silver Empire will defend its people, and make clear to you the price of this choice.'),

    ('zh_Hans_CN', 'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我们已经不能再退让。为了阻止这场灾难继续扩大，白银帝国将采取行动。'),
    ('en_US',      'LOC_DIPLO_DECLARE_WAR_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'We can yield no further. To keep this calamity from spreading, the Silver Empire will take action.'),

    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '你摧毁了我们的王庭，却还不能抹去每一个白银精灵记得的历史。愿这份传承，仍有人带向未来。'),
    ('en_US',      'LOC_DIPLO_DEFEAT_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'You have brought down our Royal Court, yet you cannot erase the history remembered by every Silver elf. May someone still carry that legacy into the future.'),

    ('zh_Hans_CN', 'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '圣殿与王庭终会成为遗迹。只愿仍有人记得，文明的根基从来不止是这些。'),
    ('en_US',      'LOC_DIPLO_DEFEAT_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Temple and court alike must one day become ruins. I ask only that someone remember a civilization''s foundation was never made of stone alone.'),

    -- Delegation and Resident Embassy (Ch. 553, 568, 598, 1087; Q20 in Vol. 6 Ch. 1409 line 4878)
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '请让使团留下。我们的信使会安排接待，也会让你们看到白银帝国的诚意。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_DELEGATION_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Please let your delegation stay. Our messengers will see to their reception and show them the sincerity of the Silver Empire.'),

    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '现在还不是合适的时候。请让你的使节等待进一步的安排。'),
    ('en_US',      'LOC_DIPLO_REJECT_DELEGATION_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'The time is not yet right. Please ask your envoys to await further word.'),

    ('zh_Hans_CN', 'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我派出了信使与使团，带着白银帝国的礼物和正式问候。希望这会成为一段长久交流的开始。'),
    ('en_US',      'LOC_DIPLO_DELEGATION_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'I have sent messengers and an envoy mission bearing gifts and formal greetings from the Silver Empire. May this mark the start of a lasting exchange.'),

    ('zh_Hans_CN', 'LOC_DIPLO_EMBASSY_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '信使往来终有距离。若贵国允许白银帝国在首都设立常驻使馆，两国的交流便能更加顺畅。'),
    ('en_US',      'LOC_DIPLO_EMBASSY_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Couriers on the road can only bridge so much distance. Allow the Silver Empire a permanent embassy in your capital, so our two realms may speak without delay.'),

    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_EMBASSY_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '学习并进步，这从来不是一件耻辱的事。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_EMBASSY_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'To learn and to progress has never been a shameful thing.'),

    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_EMBASSY_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '精灵王城还不能向贵国开放常驻使馆。等彼此的疑虑消除之后再议吧。'),
    ('en_US',      'LOC_DIPLO_REJECT_EMBASSY_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'The Elven Royal City cannot yet admit a permanent embassy from your realm. Let us revisit this once the doubts between us are settled.'),

    -- Denunciation (adapted from Ch. 1074, 1310)
    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '如果你有需要我回答的问题，请当面说清楚。指责不能代替事实。'),
    ('en_US',      'LOC_DIPLO_DENOUNCE_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'If there is a question you wish me to answer, state it plainly to my face. Accusations are no substitute for facts.'),

    ('zh_Hans_CN', 'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '你的行动正在破坏我们共同承担的责任。白银帝国不会对此保持沉默。[NEWLINE]（谴责你）'),
    ('en_US',      'LOC_DIPLO_DENOUNCE_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Your actions are undermining the responsibility we share. The Silver Empire will not remain silent before this. (Denounces You)'),

    -- Agenda kudo / warning closing lines (reason tags live in TsoDSE_Text_Agenda.sql)
    ('zh_Hans_CN', 'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '你愿意为盟约承担实际的责任。这比一场盛大的许诺，更值得白银帝国信任。'),
    ('en_US',      'LOC_DIPLO_KUDO_EXIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'You are willing to shoulder real responsibility for an accord. That earns the Silver Empire''s trust far more than any grand promise.'),

    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '盟约不是在安全时展示的装饰。若你只想享受它的庇护，却不愿承担责任，我们就必须重新考虑这段关系。'),
    ('en_US',      'LOC_DIPLO_WARNING_EXIT_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'A covenant is no ornament kept for quiet days. If you seek its shelter while refusing its obligations, we must reconsider where we stand.'),

    -- Trade deals (adapted from Ch. 591, 1087, 1409)
    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '条件可以接受。让我们的使节把它落实吧。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_MAKE_DEAL_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'The terms are acceptable. Let our envoys put them into effect.'),

    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '那么，我们还需要找到更合适的条件。'),
    ('en_US',      'LOC_DIPLO_REJECT_MAKE_DEAL_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Then we have yet to find terms that suit us both.'),

    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_DEAL_AI_ACCEPT_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '这项协议对两国都有益处。互通有无、共同进步，本就值得鼓励。'),
    ('en_US',      'LOC_DIPLO_MAKE_DEAL_AI_ACCEPT_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'This agreement serves both our realms. Exchanging what each has to offer for mutual progress is well worth encouraging.'),

    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_DEAL_AI_REFUSE_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '这样的条件有失公允，我必须为白银帝国拒绝它。'),
    ('en_US',      'LOC_DIPLO_MAKE_DEAL_AI_REFUSE_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'These terms are far from balanced. On behalf of the Silver Empire, I must decline.'),

    -- Peace (adapted from Ch. 1074, 1310)
    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '这场战争已经让文明失去了太多。停止进攻，让我们的使节谈一谈如何恢复和平。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'This war has already cost civilization too much. Halt your advance, and let our envoys discuss how peace may be restored.'),

    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我接受。接下来，让我们把重建和守约都落实到行动上。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_AI_ACCEPT_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'I accept. Now let us match both reconstruction and our word with deeds.'),

    ('zh_Hans_CN', 'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '危险还没有消除。现在停下，不能换来真正的安全。'),
    ('en_US',      'LOC_DIPLO_MAKE_PEACE_AI_REFUSE_DEAL_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'The danger has not passed. Stopping now will not buy genuine safety.'),

    -- Open borders (adapted from Ch. 1043, 1074, 1087)
    ('zh_Hans_CN', 'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '信使、商旅与学者不应永远停在边境。让两国的往来正式开放吧。'),
    ('en_US',      'LOC_DIPLO_OPEN_BORDERS_FROM_AI_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Couriers, merchants, and scholars should not wait forever at the frontier. Let passage between our realms be formally opened.'),

    ('zh_Hans_CN', 'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '可以。请尊重我们的林地与城市，信使会为你们说明沿途的安排。'),
    ('en_US',      'LOC_DIPLO_ACCEPT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Agreed. Respect our woods and cities, and our messengers will guide you through the arrangements along the way.'),

    ('zh_Hans_CN', 'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '我们还不能允许这样的通行。请先解决两国之间尚未说清的问题。'),
    ('en_US',      'LOC_DIPLO_REJECT_OPEN_BORDERS_FROM_HUMAN_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'We cannot permit passage under present circumstances. Let us first resolve what remains unsettled between our realms.'),

    -- Border troops and city-conversion warnings (Ch. 537, 1045, 1074-1075, 1310; Q19 in Vol. 5 Ch. 1075 line 2445)
    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '你的军队为何停留在我们的边境？请给我一个直接的解释。'),
    ('en_US',      'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Why are your forces lingering along our border? Give me a direct explanation.'),

    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_AI_RESPONSE_POSITIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '白银帝国无意挑起无谓的摩擦。我会命令边境军团调整部署。'),
    ('en_US',      'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_AI_RESPONSE_POSITIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'The Silver Empire has no wish for needless friction. I will order our border legions to adjust their deployment.'),

    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_AI_RESPONSE_NEGATIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '防线尚未稳固，白银帝国的军团必须留在需要它们的位置上。'),
    ('en_US',      'LOC_DIPLO_WARNING_TOO_MANY_TROOPS_NEAR_ME_AI_RESPONSE_NEGATIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Our defensive line is not yet secure. The legions of the Silver Empire must remain where they are needed.'),

    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_STOP_CONVERTING_MY_CITIES_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '原来背后没有站着神，我们也可以是正统。请让你的传教士离开白银帝国的城市。'),
    ('en_US',      'LOC_DIPLO_WARNING_STOP_CONVERTING_MY_CITIES_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Even without a god standing behind us, we can still be orthodox. Please have your missionaries leave the cities of the Silver Empire.'),

    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_STOP_CONVERTING_MY_CITIES_AI_RESPONSE_POSITIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '信仰不该强加于人。我会让传道者离开你的城市。'),
    ('en_US',      'LOC_DIPLO_WARNING_STOP_CONVERTING_MY_CITIES_AI_RESPONSE_POSITIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Faith should never be forced upon others. I will have our preachers withdraw from your cities.'),

    ('zh_Hans_CN', 'LOC_DIPLO_WARNING_STOP_CONVERTING_MY_CITIES_AI_RESPONSE_NEGATIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     '原来背后没有站着神，我们也可以是正统。'),
    ('en_US',      'LOC_DIPLO_WARNING_STOP_CONVERTING_MY_CITIES_AI_RESPONSE_NEGATIVE_LEADER_TSOD_BELSETIA_MORNINGSTAR_ANY',
     'Even without a god standing behind us, we can still be orthodox.');
