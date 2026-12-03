-- WP15 Oath Ring text (UpdateText). The pedia chapter tag is the Civilopedia wonder page convention (LOC_PEDIA_WONDERS_PAGE_<BuildingType>_CHAPTER_HISTORY_PARA_1).

INSERT
OR REPLACE INTO LocalizedText (Language, Tag, Text)
VALUES
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_OATH_RING_NAME', '誓约石环'),
    ('en_US', 'LOC_BUILDING_TSOD_SILVER_OATH_RING_NAME', 'Oath Stone Circle'),
    ('zh_Hans_CN', 'LOC_BUILDING_TSOD_SILVER_OATH_RING_QUOTE', '“您建立这样一个联盟，真的只是为了这个世界的安全以及凡人文明的未来么？”[NEWLINE]——贝尔塞提娅·晨星'),
    ('en_US', 'LOC_BUILDING_TSOD_SILVER_OATH_RING_QUOTE', '"Did you build this alliance only for the safety of this world and the future of the mortal civilizations?"[NEWLINE]- Belsetia Morningstar'),
    (
        'zh_Hans_CN',
        'LOC_BUILDING_TSOD_SILVER_OATH_RING_DESCRIPTION',
        '建成后+2外交胜利点数，并+1外交政策槽位。所有盟友的同盟点数每回合额外增加0.25点。所有领袖对拥有者的外交态度+6。[NEWLINE][NEWLINE]必须建造在平坦、无地貌的陆地单元格上。'
    ),
    (
        'en_US',
        'LOC_BUILDING_TSOD_SILVER_OATH_RING_DESCRIPTION',
        '+2 Diplomatic Victory Points when built, and +1 diplomatic policy slot. Alliance Points with all allies increase by an additional 0.25 per turn. Every leader''s opinion of its owner is +6.[NEWLINE][NEWLINE]Must be built on flat land with no features.'
    ),
    ('zh_Hans_CN', 'LOC_DIPLO_MODIFIER_TSOD_SILVER_OATH_RING', '他们拥有誓约石环'),
    ('en_US', 'LOC_DIPLO_MODIFIER_TSOD_SILVER_OATH_RING', 'They hold the Oath Stone Circle'),
    (
        'zh_Hans_CN',
        'LOC_PEDIA_WONDERS_PAGE_BUILDING_TSOD_SILVER_OATH_RING_CHAPTER_HISTORY_PARA_1',
        '誓约石环是112会议的会场。会议期间，精灵以大规模投影在旷野上立起一圈巨石柱，整整维持了十天；会议结束后，石环的影像随之消散。它的原型是阿莫恩远古的祭祀场，精灵一代代的先祖记忆把它的投影保存了下来。人类诸国的联盟在这里成立，提丰帝国与白银帝国也先后在石环中宣布加入神权理事会。'
    ),
    (
        'en_US',
        'LOC_PEDIA_WONDERS_PAGE_BUILDING_TSOD_SILVER_OATH_RING_CHAPTER_HISTORY_PARA_1',
        'The Oath Stone Circle was the venue of the 112 Conference. For the length of the meeting the elves raised a ring of great standing stones on the open plain by means of a vast projection and held it there for ten days; when the conference ended, the image of the ring faded away. Its model was the ancient ritual ground of the nature god, whose projection the elves have preserved through the ancestral memory of generation after generation. The alliance of human nations was founded here, and the Typhon Empire and the Silver Empire each announced within the ring that they would join the Theocracy Council.'
    );
