-- Founds a capital on the settler of every major player that has no city yet (turn 1, before the AI moves). State: GameCore_Tuner.
for pid = 0, 61 do
    local p = Players[pid]
    if p ~= nil and p:IsAlive() and p:IsMajor() and p:GetCities():GetCount() == 0 then
        for _, u in p:GetUnits():Members() do
            if GameInfo.Units[u:GetType()].UnitType == "UNIT_SETTLER" then
                local x, y, id = u:GetX(), u:GetY(), u:GetID()
                local c = p:GetCities():Create(x, y)
                if c ~= nil then p:GetUnits():Destroy(u) end
                print("TSODTL_PROBE x0 part=capital player=" .. pid .. " x=" .. x .. " y=" .. y .. " city=" .. tostring(c and c:GetID()))
                break
            end
        end
    end
end
