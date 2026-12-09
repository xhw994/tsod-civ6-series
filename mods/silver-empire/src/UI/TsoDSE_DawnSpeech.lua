-- Loading-screen speech for a Belsetia player: the shared era line (Play_DawnOfMan_Speech, switches set as LoadScreen.lua does),
-- then Belsetia's narration (Play_TSOD_SILVER_DAWN_SPEECH_<LANGUAGE>_<ERA>, bank built from tools/dawn_speech_bank.json).
-- LoadingInfo.PlayDawnOfManAudio is 0, so LoadScreen.lua plays nothing; this context starts both when it loads.
-- The narration event waits the era line's length plus 1 s inside the bank: Lua cannot tell when the load screen began.
-- The bank sits in the Menu section of its Banks.ini, which only loads on request: the InGame group is not ready this early.
-- Only English(US), Chinese(PRC) and Chinese(Taiwan) have a recording; any other audio language hears the era line only.

local BELSETIA = 'LEADER_TSOD_BELSETIA_MORNINGSTAR'
local NARRATION = 'Play_TSOD_SILVER_DAWN_SPEECH'
local LANGUAGES = { ['English(US)'] = 'ENGLISH_US', ['Chinese(PRC)'] = 'CHINESE_PRC', ['Chinese(Taiwan)'] = 'CHINESE_TAIWAN' }
local ERAS = {
    ANCIENT = true, CLASSICAL = true, MEDIEVAL = true, RENAISSANCE = true, INDUSTRIAL = true,
    MODERN = true, ATOMIC = true, INFORMATION = true, FUTURE = true,
}
local BANK_GROUP = 1      -- Banks.ini section order: Global 0, Menu 1, InGame 2, 2D 3, 3D 4, FMV 5
local m_bPlaying = false

local function Stop()
    if m_bPlaying then
        UI.PlaySound('Stop_TSOD_SILVER_DAWN_SPEECH')
        UI.PlaySound('Stop_Speech_DawnOfMan')
        UI.UnloadSoundBankGroup(BANK_GROUP)
        m_bPlaying = false
    end
    Events.LoadScreenClose.Remove(Stop)
end

-- The network flavour of the local player, as LoadScreen.lua uses while the game is still loading.
local function GetLocalPlayer()
    if GameConfiguration.IsHotseat() then
        for playerID = 0, MapConfiguration.GetMaxMajorPlayers() - 1 do
            local pConfig = PlayerConfigurations[playerID]
            if pConfig ~= nil and pConfig:GetSlotStatus() == SlotStatus.SS_TAKEN then
                return playerID
            end
        end
    end
    return Network.GetLocalPlayerID()
end

local function EraAt(index)
    if index == nil then return nil end
    return GameInfo.Eras[index]
end

-- The era LoadScreen.lua shows: the host's era for a saved game, otherwise the game's start era.
local function GetEra()
    local era = EraAt(GameConfiguration.GetStartEra())
    if GameConfiguration.IsSavedGame() then
        local ok, metaData = pcall(UI.GetSaveGameMetaData)
        if ok and type(metaData) == 'table' and #metaData == 1 then
            era = EraAt(metaData[1].HostEra) or era
        end
    end
    if era == nil and Game ~= nil and Game.GetEras ~= nil then
        local ok, current = pcall(function() return Game.GetEras():GetCurrentEra() end)
        if ok then era = EraAt(current) end
    end
    return era
end

local function GetAudioLanguage()
    local ok, language = pcall(function() return Options.GetAppOption('Language', 'AudioLanguage') end)
    return ok and language or nil
end

local function Initialize()
    if GameConfiguration:IsWorldBuilderEditor() then
        return
    end
    if UI.IsResyncLoadInProgress ~= nil and UI.IsResyncLoadInProgress() then
        return
    end
    local pConfig = PlayerConfigurations[GetLocalPlayer()]
    if pConfig == nil or pConfig:GetLeaderTypeName() ~= BELSETIA then
        return
    end
    local era = GetEra()
    if era == nil then
        print('TsoDSE_DawnSpeech: no era found, nothing played')
        return
    end

    local leaderID = pConfig:GetLeaderTypeID()
    if Challenges ~= nil and Challenges.IsChallengeActive() then
        leaderID = -1   -- challenge games have no civilization line, as in LoadScreen.lua
    end
    Events.LoadScreenClose.Add(Stop)
    UI.LoadSoundBankGroup(BANK_GROUP)
    UI.SetSoundSwitchValue('Leader_Screen_Civilization', UI.GetCivilizationSoundSwitchValueByLeader(leaderID))
    UI.SetSoundSwitchValue('Civilization', UI.GetCivilizationSoundSwitchValueByLeader(leaderID))
    UI.SetSoundSwitchValue('Era_DawnOfMan', UI.GetEraSoundSwitchValue(era.Hash))
    UI.PlaySound('Play_DawnOfMan_Speech')
    m_bPlaying = true

    local language = GetAudioLanguage()
    local eraName = string.gsub(tostring(era.EraType), '^ERA_', '')
    local event = nil
    if LANGUAGES[language] ~= nil then
        -- An era without a variant plays the base event, which starts 1 s in and so overlaps the era line.
        event = ERAS[eraName] and (NARRATION .. '_' .. LANGUAGES[language] .. '_' .. eraName) or NARRATION
        UI.PlaySound(event)
    end
    print('TsoDSE_DawnSpeech: narration started era=' .. eraName .. ' lang=' .. tostring(language) .. ' event=' .. tostring(event))
end

Initialize()
