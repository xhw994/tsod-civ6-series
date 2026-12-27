-- P4 (#79): puts the camera and the selection on Melita for the looks screenshots and prints what stands there. State: InGame.
-- Judge (screenshots): human form is visible (the build's model; MODEL=himiko|spy, deploy_art.sh), dragon form is a blue Pureblood dragon, with and without
-- Silver; move, attack and death animations play (heroes_p3_ui.lua move / attack, heroes_p3_gp.lua lethal).
local me = Game.GetLocalPlayer()
local player = Players[me]
local bodyID = player:GetProperty('TSOD_TALRONDE_MELITA_BODY')
local body = bodyID ~= nil and player:GetUnits():FindID(bodyID) or nil
if body == nil then
    print('TSODTL_PROBE heroes p4 no body on record')
    return
end
UI.SelectUnit(body)
UI.LookAtPlot(body:GetX(), body:GetY())
print('TSODTL_PROBE heroes p4 body=' .. bodyID .. ' type=' .. GameInfo.Units[body:GetType()].UnitType .. ' form='
    .. tostring((player:GetProperty('TSOD_TALRONDE_MELITA_FORM'))) .. ' at=' .. body:GetX() .. ',' .. body:GetY())
