-- P2 (#79): the resting hero under her body, seen by the UI: which units share the tile and how the hero's model is tipped. State: InGame.
-- Precondition: Melita in dragon form (heroes_p3_ui.lua switch_dragon). The camera goes to the body for the screenshot.
-- Judge: tile holds body and hero; pitch about 3.14 while resting, again after a load; flags on the tile: C, D one, A, B two (screenshot).
local me = Game.GetLocalPlayer()
local player = Players[me]
local heroID, bodyID = player:GetProperty('TSOD_TALRONDE_MELITA_HERO'), player:GetProperty('TSOD_TALRONDE_MELITA_BODY')
local hero = heroID ~= nil and player:GetUnits():FindID(heroID) or nil
local body = bodyID ~= nil and player:GetUnits():FindID(bodyID) or nil
if body == nil or hero == nil then
    print('TSODTL_PROBE heroes p2 no record hero=' .. tostring(heroID) .. ' body=' .. tostring(bodyID))
    return
end
UI.LookAtPlot(body:GetX(), body:GetY())
for _, unit in ipairs(Units.GetUnitsInPlot(Map.GetPlot(body:GetX(), body:GetY())) or {}) do
    print('TSODTL_PROBE heroes p2 onTile id=' .. unit:GetID() .. ' owner=' .. unit:GetOwner() .. ' type=' .. GameInfo.Units[unit:GetType()].UnitType)
end
local state = SimUnitSystem ~= nil and SimUnitSystem.GetVisMemberState(hero, 0) or nil
print('TSODTL_PROBE heroes p2 hero=' .. heroID .. ' body=' .. bodyID .. ' resting=' .. tostring(heroID ~= bodyID)
    .. ' pitch=' .. tostring(state ~= nil and state.Pitch or nil))
