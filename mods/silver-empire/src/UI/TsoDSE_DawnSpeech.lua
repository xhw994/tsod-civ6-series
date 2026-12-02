-- Loading-screen narration for a Belsetia player, in place of the shared dawn speech (LoadingInfo.PlayDawnOfManAudio = 0).
-- Play_/Stop_TSOD_SILVER_DAWN_SPEECH live in Platforms/*/Audio/TsoDSE_Speech.bnk (tools/dawn_speech_bank.json); the voice
-- streams from the audio language's folder, so English and Chinese each hear their own take and other languages hear nothing.
-- It starts when this context loads and stops when the player begins the game (LoadScreenClose), where the load screen
-- stops the shared one.

local BELSETIA = 'LEADER_TSOD_BELSETIA_MORNINGSTAR'
local m_bPlaying = false

local function Stop()
    if m_bPlaying then
        UI.PlaySound('Stop_TSOD_SILVER_DAWN_SPEECH')
        m_bPlaying = false
    end
    Events.LoadScreenClose.Remove(Stop)
end

local function Initialize()
    -- Network flavour of the local player, as LoadScreen.lua uses while the game is still loading.
    local pConfig = PlayerConfigurations[Network.GetLocalPlayerID()]
    if pConfig == nil or pConfig:GetLeaderTypeName() ~= BELSETIA then
        return
    end
    Events.LoadScreenClose.Add(Stop)
    UI.PlaySound('Play_TSOD_SILVER_DAWN_SPEECH')
    m_bPlaying = true
    print('TsoDSE_DawnSpeech: narration started')
end

Initialize()
