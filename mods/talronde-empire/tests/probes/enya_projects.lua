-- Enya project list (#77, T46): the Coming-of-Age ceremony is not offered to Enya. State: InGame. Status: probe, not yet run in game.
-- Precondition: enya_setup.lua world ran; run enya_setup.lua tech A1=<player> for Enya and for the control player first (TECH_INDUSTRIALIZATION is the unlock tech of the ceremony,
--   so without it no Talronde player is offered the project and the reading proves nothing). The control is another Talronde leader (slot 1 = LEADER_TSOD_TALRONDE_ANDAR in start_game.sh).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/enya_projects.lua --timeout 30
-- Rows:
--   part=project  per major with a capital: leader, hasTech (TECH_INDUSTRIALIZATION), canProduce (BuildQueue:CanProduce of PROJECT_TSOD_TALRONDE_COMING_OF_AGE in the capital),
--                 and "listed", the number of Talronde projects (type contains TALRONDE) the capital can produce
-- Judge: Enya hasTech=true and canProduce=false and listed=0 (T46: no ceremony in the project list); the Andar control hasTech=true and canProduce=true (the gate works for others).
--   A control with canProduce=false means the unlock modifier did not reach it (the test proves nothing about Enya then).
-- Output: TSODTL_PROBE enyap part=project ...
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

local ID = "enyap"
local PROJECT = "PROJECT_TSOD_TALRONDE_COMING_OF_AGE"
local tech = GameInfo.Technologies["TECH_INDUSTRIALIZATION"]
local project = GameInfo.Projects[PROJECT]
if project == nil then emit(ID, "part", "project", "err", "project_not_in_database") return end

for _, p in ipairs(PlayerManager.GetAliveMajors()) do
    local id = p:GetID()
    local cap = p:GetCities():GetCapitalCity()
    local leader = "unknown"
    pcall(function() leader = PlayerConfigurations[id]:GetLeaderTypeName() end)
    if cap == nil then
        emit(ID, "part", "project", "player", id, "leader", leader, "err", "no_capital")
    else
        local queue = cap:GetBuildQueue()
        local listed = 0
        for row in GameInfo.Projects() do
            if row.ProjectType:find("TALRONDE", 1, true) and call(queue, "CanProduce", row.Hash, true) == true then listed = listed + 1 end
        end
        emit(ID, "part", "project", "player", id, "leader", leader, "hasTech", call(p:GetTechs(), "HasTech", tech.Index),
            "canProduce", call(queue, "CanProduce", project.Hash, true), "listed", listed)
    end
end
