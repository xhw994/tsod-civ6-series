-- Pair-greeting registry, read by UI/TsoDTL_Greeting.lua: the Talronde leader who speaks, the other series leader, and the line (a LOC tag) said at their
-- first meeting. Only this file creates the table; Compat/TsoDTL_Compat_Leaders.sql, which loads later, fills it with the leaders that are in the game.
CREATE TABLE IF NOT EXISTS TSOD_TALRONDE_GreetingPairs (
    SpeakerLeader TEXT NOT NULL,
    OtherLeader   TEXT NOT NULL,
    TextTag       TEXT NOT NULL,
    PRIMARY KEY (SpeakerLeader, OtherLeader));
