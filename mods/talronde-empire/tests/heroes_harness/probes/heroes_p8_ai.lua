-- P8 (#79): gives an AI Talronde player a Melita and lets the AI turns run. State: GameCore_Tuner. Needs the AI player in the game
-- (start_game.sh LEADER_TSOD_TALRONDE_ANDAR LEADER_TSOD_TALRONDE_HERAGOR). Run through drive/common.sh: gp heroes_p8_ai.lua <CMD> [ARG]
-- CMD: give (InitUnit a hero for the first AI major, default) | vault (a Mithril Vault and 2000 Gold for that AI, so that #72's branch round runs)
--      | enemy (a warrior of the local player next to the body) | war | state
--      | autoplay ARG (let the AI play ARG turns, the local player included)
-- Judge in Lua.log: "[TsoDTL] Melita:" lines show the dragon switch and hard landing at war and the visit at peace; no runtime error; and
-- no "opened a branch" line naming the hero's unit id (#72's AI branch round; if it appears, plan change C6).
local cmd, arg = CMD or 'give', ARG
CMD, ARG = nil, nil
local function say(text) print('TSODTL_PROBE heroes p8 ' .. text) end
local me = Game.GetLocalPlayer()
local ai
for _, p in ipairs(PlayerManager.GetAliveMajors()) do
    if p:GetID() ~= me and not p:IsHuman() then ai = p break end
end
if ai == nil then return say('no AI major') end
local function record(key) return ai:GetProperty('TSOD_TALRONDE_MELITA_' .. key) end
local function freeLandAround(x, y)
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(x, y, d)
        if plot ~= nil and not plot:IsWater() and not plot:IsMountain() and #(Units.GetUnitsInPlot(plot) or {}) == 0 then return plot end
    end
end
local CMDS = {}
function CMDS.give()
    local city = ai:GetCities():GetCapitalCity()
    local plot = freeLandAround(city:GetX(), city:GetY())
    if plot == nil then return say('give no free tile') end
    local unit = UnitManager.InitUnit(ai:GetID(), 'UNIT_TSOD_TALRONDE_HERO_MELITA', plot:GetX(), plot:GetY())
    say('give player=' .. ai:GetID() .. ' unit=' .. tostring(unit and unit:GetID()))
end
function CMDS.vault()
    local city = ai:GetCities():GetCapitalCity()
    local district = GameInfo.Districts['DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT']
    for i = 0, Map.GetPlotCount() - 1 do
        local plot = Map.GetPlotByIndex(i)
        if plot:GetOwner() == ai:GetID() and Map.GetPlotDistance(plot:GetX(), plot:GetY(), city:GetX(), city:GetY()) == 1
            and not plot:IsWater() and not plot:IsMountain() and plot:GetDistrictType() == -1 then
            city:GetBuildQueue():CreateIncompleteDistrict(district.Index, plot:GetIndex(), 100)
            ai:GetTreasury():ChangeGoldBalance(2000)
            return say('vault=' .. tostring(city:GetDistricts():HasDistrict(district.Index)) .. ' gold=' .. ai:GetTreasury():GetGoldBalance())
        end
    end
    say('vault no free tile')
end
function CMDS.enemy()
    local body = ai:GetUnits():FindID(record('BODY'))
    local plot = freeLandAround(body:GetX(), body:GetY())
    if plot == nil then return say('enemy no free tile') end
    local unit = UnitManager.InitUnit(me, 'UNIT_WARRIOR', plot:GetX(), plot:GetY())
    say('enemy unit=' .. tostring(unit and unit:GetID()) .. ' at=' .. plot:GetX() .. ',' .. plot:GetY())
end
function CMDS.war()
    local diplomacy = ai:GetDiplomacy()
    if not diplomacy:IsAtWarWith(me) then diplomacy:DeclareWarOn(me, WarTypes.SURPRISE_WAR, true) end
    say('war=' .. tostring(diplomacy:IsAtWarWith(me)))
end
function CMDS.state()
    for _, key in ipairs({ 'HERO', 'BODY', 'FORM', 'CHARGES', 'LIFESPAN' }) do say('record ' .. key .. '=' .. tostring((record(key)))) end
    say('turn=' .. Game.GetCurrentGameTurn())
end
function CMDS.autoplay()
    AutoplayManager.SetTurns(arg or 10)
    AutoplayManager.SetReturnAsPlayer(me)
    AutoplayManager.SetObserveAsPlayer(me)
    AutoplayManager.SetActive(true)
    say('autoplay turns=' .. tostring(arg or 10))
end
local handler = CMDS[cmd]
if handler == nil then return say('unknown cmd=' .. cmd) end
local ok, err = pcall(handler)
if not ok then say('cmd=' .. cmd .. ' error=' .. tostring(err)) end
