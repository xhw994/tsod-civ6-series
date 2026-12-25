-- Founds a capital on the starting settler of every major player without a city. State: GameCore_Tuner.
for pid = 0, 61 do
    local p = Players[pid]
    if p ~= nil and p:IsAlive() and p:IsMajor() and p:GetCities():GetCount() == 0 then
        for _, u in p:GetUnits():Members() do
            if GameInfo.Units[u:GetType()].UnitType == "UNIT_SETTLER" then
                local x, y = u:GetX(), u:GetY()
                local c = p:GetCities():Create(x, y)
                if c ~= nil then p:GetUnits():Destroy(u) end
                print("TSOD_HARNESS part=capital player=" .. pid .. " x=" .. x .. " y=" .. y .. " city=" .. tostring(c and c:GetID()))
                break
            end
        end
    end
end
