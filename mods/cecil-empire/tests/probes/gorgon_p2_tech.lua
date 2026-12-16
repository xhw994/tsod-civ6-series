-- P2 tech step. State: GameCore_Tuner. Each run grants the next stage to both players: stage 0 -> Flight, stage 1 -> Computers (with its prerequisites).
-- Precondition: gorgon_p2_setup.lua ran. Run gorgon_p2.lua (InGame) before the first call and after every call.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p2_tech.lua --timeout 60
-- Output: [TsoDCE-P2] step=tech stage=<new stage> granted=TECH_..  per player.
-- Pass: the line shows ok=true for both players; the readings in gorgon_p2.lua change as described there.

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
-- Gameplay-state helpers: found the capital with the starting settler, grant techs, create a unit
local function ensureCity(pid)
    local player = Players[pid]
    if player == nil then return nil end
    local cities = player:GetCities()
    if cities:GetCount() == 0 then
        for _, u in player:GetUnits():Members() do
            local info = GameInfo.Units[u:GetType()]
            if info ~= nil and info.FoundCity then
                local x, y = u:GetX(), u:GetY()
                if cities:Create(x, y) ~= nil then UnitManager.Kill(u) end
                break
            end
        end
    end
    return cities:GetCapitalCity()
end
local function grantPrereqs(player, techType)
    for row in GameInfo.TechnologyPrereqs() do
        if row.Technology == techType then
            local pre = GameInfo.Technologies[row.PrereqTech]
            if pre ~= nil and not player:GetTechs():HasTech(pre.Index) then
                grantPrereqs(player, row.PrereqTech)
                player:GetTechs():SetTech(pre.Index, true)
            end
        end
    end
end
local function grantTech(player, techType)
    local info = GameInfo.Technologies[techType]
    if info == nil then return false end
    grantPrereqs(player, techType)
    player:GetTechs():SetTech(info.Index, true)
    return true
end
local function make(pid, unitType, x, y)
    local ok, u = pcall(UnitManager.InitUnit, pid, unitType, x, y)
    if not ok then return nil, tostring(u):sub(1, 60) end
    if u == nil then return nil, "nil" end
    return u
end

local stage = prop("TSODCE_P2_STAGE") or 0
local steps = { [0] = "TECH_FLIGHT", [1] = "TECH_COMPUTERS" }
local techType = steps[stage]
if techType == nil then emit("step", "tech", "err", "no_more_stages", "stage", stage) return end
for _, pid in ipairs({ 0, 1 }) do
    if Players[pid] ~= nil then
        local ok, err = pcall(grantTech, Players[pid], techType)
        emit("step", "tech", "player", pid, "granted", techType, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
    end
end
setProp("TSODCE_P2_STAGE", stage + 1)
emit("step", "tech", "stage", stage + 1, "turn", Game.GetCurrentGameTurn())
