-- P2 upgrade reading: what each Observation Balloon of the local player would upgrade to, and the cost. State: InGame.
-- Precondition: gorgon_p2_setup.lua ran (it creates the balloon) and the local player has gold; run it at every stage next to gorgon_p2.lua.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p2_upgrade.lua --timeout 30
-- Output: [TsoDCE-P2] step=upgrade unit=<id> loose=.. now=.. target=UNIT_.. cost=..
-- Pass: from Flight on, the target of a Cecil balloon is UNIT_TSOD_GORGON_PLATFORM (the engine maps the replaced Drone to the unique unit); other
-- civilizations show UNIT_DRONE from Computers on.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P2]"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
end
local function emit(...)
    local a, parts = { ... }, {}
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = tostring(a[i]) .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end
-- a missing object, a missing method or an error comes back as a marker string, never as a Lua error
local function call(obj, name, ...)
    if type(obj) ~= "table" and type(obj) ~= "userdata" then return "noobj" end
    local okf, f = pcall(function() return obj[name] end)
    if not okf or type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR:" .. tostring(r):sub(1, 50) end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
local n = 0
for _, u in Players[pid]:GetUnits():Members() do
    if GameInfo.Units[u:GetType()].UnitType == "UNIT_OBSERVATION_BALLOON" then
        n = n + 1
        local okL, loose = pcall(UnitManager.CanStartCommand, u, UnitCommandTypes.UPGRADE, true)
        local okF, now, res = pcall(UnitManager.CanStartCommand, u, UnitCommandTypes.UPGRADE, false, true)
        local target = "none"
        if okF and type(res) == "table" and UnitCommandResults ~= nil then
            local t = res[UnitCommandResults.UNIT_TYPE]
            if t ~= nil and GameInfo.Units[t] ~= nil then target = GameInfo.Units[t].UnitType end
        end
        emit("step", "upgrade", "player", pid, "unit", u:GetID(), "loose", okL and loose or "ERR", "now", okF and now or "ERR",
            "target", target, "cost", call(u, "GetUpgradeCost"), "stage", prop("TSODCE_P2_STAGE"))
    end
end
if n == 0 then emit("step", "upgrade", "player", pid, "err", "no_balloon") end
