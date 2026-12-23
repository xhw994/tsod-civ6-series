-- X4 stage: grant a great person (default a great writer) to the local player; x4_activate.lua then turns it into a great work. State: GameCore_Tuner.
-- Status: probe, not yet run in game. Precondition: x4_setup.lua ran. Game.GetGreatPeople():GrantPerson(individual, class, era, cost, player, false) as in
-- the Cecil mod (TsoDCE_CivilizationTraits.lua) and the Nubia scenario. Game properties: TSODTL_X4_CLASS (default GREAT_PERSON_CLASS_WRITER; ARTIST and
-- MUSICIAN also give great works), TSODTL_X4_PERSON_N (0 = first individual of the class; raise it for each further call).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x4_person.lua --timeout 30
-- Judge: part=person ok=true and part=person_units lists a unit whose type contains GREAT_ (the person stands in the capital).
-- Output: TSODTL_PROBE x4 part=person|person_units individual=.. class=.. ok=.. unit=.. x=.. y=..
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
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local class = prop("TSODTL_X4_CLASS") or "GREAT_PERSON_CLASS_WRITER"
local skip = prop("TSODTL_X4_PERSON_N") or 0
local pick
for row in GameInfo.GreatPersonIndividuals() do
    if row.GreatPersonClassType == class then
        if skip == 0 then pick = row break end
        skip = skip - 1
    end
end
if pick == nil then
    emit("x4", "part", "person", "class", class, "ok", false, "err", "no_individual")
else
    local hClass = GameInfo.GreatPersonClasses[class].Hash
    local hEra = GameInfo.Eras[pick.EraType].Hash
    local ok, err = pcall(function() Game.GetGreatPeople():GrantPerson(pick.Hash, hClass, hEra, 0, pid, false) end)
    emit("x4", "part", "person", "individual", pick.GreatPersonIndividualType, "class", class, "era", pick.EraType, "ok", ok,
        "err", ok and "none" or tostring(err):sub(1, 60))
    setProp("TSODTL_X4_PERSON_N", (prop("TSODTL_X4_PERSON_N") or 0) + 1)
end
for _, u in Players[pid]:GetUnits():Members() do
    local t = GameInfo.Units[u:GetType()]
    if t ~= nil and t.UnitType:find("GREAT_", 1, true) then
        emit("x4", "part", "person_units", "unit", u:GetID(), "type", t.UnitType, "x", u:GetX(), "y", u:GetY())
    end
end
