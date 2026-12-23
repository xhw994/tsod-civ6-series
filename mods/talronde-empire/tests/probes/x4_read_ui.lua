-- X4 UI read: counts great works, relics and artifacts in every city of every major player from the slot contents (the way the listener does), reads
-- the properties the listener's commands wrote, and compares them. State: InGame. Status: probe, not yet run in game.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x4_read_ui.lua --timeout 30
-- Judge: every own city has match=true after a recount (x4_cmd.lua kind 2 or the listener's own recount). Foreign cities: readable=true means the UI saw
--   the slots of another player's city (the harness put the slot building in the foreign capital, so its slots are 9); readable=false is the answer to
--   "can the UI read foreign slots". part=ui_summary localIsTalronde=false is the T7 condition (the listener reports although the local player is not Talronde).
-- Output: TSODTL_PROBE x4 part=ui_read owner=.. city=.. local=.. gw=.. relic=.. artifact=.. slots=.. pGw=.. pRelic=.. pArtifact=.. match=.. readable=..
--   and part=ui_summary cities=.. own=.. ownMatch=.. foreign=.. foreignReadable=.. localIsTalronde=..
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

local P = "TSOD_TALRONDE_MITHRIL_PROBE_"
local RELIC, ARTIFACT = "GREATWORKOBJECT_RELIC", "GREATWORKOBJECT_ARTIFACT"
local localID = Game.GetLocalPlayer()

local function count(city)
    local b = city:GetBuildings()
    local gw, relic, artifact, slots = 0, 0, 0, 0
    for info in GameInfo.Buildings() do
        if call(b, "HasBuilding", info.Index) == true then
            local n = call(b, "GetNumGreatWorkSlots", info.Index)
            if type(n) == "number" and n > 0 then
                slots = slots + n
                for s = 0, n - 1 do
                    local index = call(b, "GetGreatWorkInSlot", info.Index, s)
                    if type(index) == "number" and index >= 0 then
                        local row = GameInfo.GreatWorks[call(b, "GetGreatWorkTypeFromIndex", index)]
                        local object = row ~= nil and row.GreatWorkObjectType or nil
                        if object == RELIC then relic = relic + 1 elseif object == ARTIFACT then artifact = artifact + 1 else gw = gw + 1 end
                    end
                end
            end
        end
    end
    return gw, relic, artifact, slots
end

local own, ownMatch, foreign, foreignReadable, total = 0, 0, 0, 0, 0
for pid = 0, 61 do
    local p = Players[pid]
    if p ~= nil and p:IsAlive() and p:IsMajor() then
        for _, c in p:GetCities():Members() do
            local gw, relic, artifact, slots = count(c)
            local pGw, pRelic, pArt = c:GetProperty(P .. "LEDGER_GW"), c:GetProperty(P .. "LEDGER_RELIC"), c:GetProperty(P .. "LEDGER_ARTIFACT")
            local match = pGw == gw and pRelic == relic and pArt == artifact
            total = total + 1
            if pid == localID then
                own = own + 1
                if match then ownMatch = ownMatch + 1 end
            else
                foreign = foreign + 1
                if slots > 0 then foreignReadable = foreignReadable + 1 end
            end
            emit("x4", "part", "ui_read", "owner", pid, "city", c:GetID(), "local", pid == localID, "gw", gw, "relic", relic, "artifact", artifact,
                "slots", slots, "pGw", pGw, "pRelic", pRelic, "pArtifact", pArt, "match", match, "readable", slots > 0)
        end
    end
end
local okC, civ = pcall(function() return PlayerConfigurations[localID]:GetCivilizationTypeName() end)
emit("x4", "part", "ui_summary", "cities", total, "own", own, "ownMatch", ownMatch, "foreign", foreign, "foreignReadable", foreignReadable,
    "localIsTalronde", okC and tostring(civ):find("TALRONDE", 1, true) ~= nil, "turn", Game.GetCurrentGameTurn())
