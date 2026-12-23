-- X4 stage: activate every great person unit of the local player (UNITCOMMAND_ACTIVATE_GREAT_PERSON), which creates the great work in a city with a free
-- matching slot (the harness slot building). State: InGame. Status: probe, not yet run in game.
-- Precondition: x4_person.lua ran and the unit stands in a city that holds the slot building (the capital; x4_setup.lua put it there).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x4_activate.lua --timeout 30
-- Judge: part=activate can=true requested=true; the listener prints ui_event GreatWorkCreated and then ui_send with gw raised by one.
--   can=false: the unit is not on the city or no slot of its type is free; record it and move the unit with the normal UI.
-- An UNIT_ARCHAEOLOGIST (x4_artifact.lua) is asked for UnitOperationTypes.EXCAVATE the same way: part=excavate unit=.. can=.. requested=..
-- Output: TSODTL_PROBE x4 part=activate|excavate unit=.. type=.. can=.. requested=.. err=..
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emitList(id, a, n)
    local parts = {}
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. id .. " " .. table.concat(parts, " "))
end
local function emit(id, ...) emitList(id, { ... }, select("#", ...)) end
local function call(obj, name, ...)
    if obj == nil then return "noobj" end
    local f = obj[name]
    if type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR" end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
local n = 0
for _, u in Players[pid]:GetUnits():Members() do
    local t = GameInfo.Units[u:GetType()]
    if t ~= nil and t.UnitType:find("GREAT_", 1, true) then
        n = n + 1
        local okC, can = pcall(UnitManager.CanStartCommand, u, UnitCommandTypes.ACTIVATE_GREAT_PERSON, true)
        local requested, err = false, "none"
        if okC and can then
            local okR, e = pcall(UnitManager.RequestCommand, u, UnitCommandTypes.ACTIVATE_GREAT_PERSON)
            requested, err = okR, okR and "none" or tostring(e):sub(1, 60)
        elseif not okC then
            err = tostring(can):sub(1, 60)
        end
        emit("x4", "part", "activate", "unit", u:GetID(), "type", t.UnitType, "can", okC and can or false, "requested", requested, "err", err)
    end
end
if n == 0 then emit("x4", "part", "activate", "err", "no_great_person_unit") end
for _, u in Players[pid]:GetUnits():Members() do
    local t = GameInfo.Units[u:GetType()]
    if t ~= nil and t.UnitType == "UNIT_ARCHAEOLOGIST" then
        local okC, can = pcall(UnitManager.CanStartOperation, u, UnitOperationTypes.EXCAVATE, nil, nil, true)
        local requested, err = false, "none"
        if okC and can then
            local okR, e = pcall(UnitManager.RequestOperation, u, UnitOperationTypes.EXCAVATE)
            requested, err = okR, okR and "none" or tostring(e):sub(1, 60)
        elseif not okC then
            err = tostring(can):sub(1, 60)
        end
        emit("x4", "part", "excavate", "unit", u:GetID(), "x", u:GetX(), "y", u:GetY(), "can", okC and can or false, "requested", requested, "err", err)
    end
end
