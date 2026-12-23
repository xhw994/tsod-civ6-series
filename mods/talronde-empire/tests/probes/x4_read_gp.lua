-- X4 Gameplay read: the persisted ledger properties the listener's EXECUTE_SCRIPT commands wrote, for every city of every major player, plus the call
-- counter and the player turn stamps. State: GameCore_Tuner. Status: probe, not yet run in game.
-- Run (after x4_read_ui.lua, and again after the save and load): python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x4_read_gp.lua --timeout 30
-- Judge: the gw / relic / artifact of every city equal the ui_count values of the same moment (x4_read_ui.lua prints the comparison as match=true);
--   after the save and load they are unchanged (the properties are saved with the game). noProp=true marks a city the listener never wrote.
-- Output: TSODTL_PROBE x4 part=gp_read owner=.. city=.. gw=.. relic=.. artifact=.. noProp=..   and part=gp_player owner=.. turn=.. ; part=gp_calls n=..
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

local P = "TSOD_TALRONDE_MITHRIL_PROBE_"
local n = 0
for pid = 0, 61 do
    local p = Players[pid]
    if p ~= nil and p:IsAlive() and p:IsMajor() then
        for _, c in p:GetCities():Members() do
            local gw, relic, art = c:GetProperty(P .. "LEDGER_GW"), c:GetProperty(P .. "LEDGER_RELIC"), c:GetProperty(P .. "LEDGER_ARTIFACT")
            emit("x4", "part", "gp_read", "owner", pid, "city", c:GetID(), "gw", gw, "relic", relic, "artifact", art, "noProp", gw == nil and relic == nil and art == nil)
            n = n + 1
        end
        local turn = p:GetProperty(P .. "LEDGER_TURN")
        if turn ~= nil then emit("x4", "part", "gp_player", "owner", pid, "turn", turn) end
    end
end
emit("x4", "part", "gp_calls", "n", prop(P .. "SYNC_CALLS") or 0, "cities", n, "turn", Game.GetCurrentGameTurn())
