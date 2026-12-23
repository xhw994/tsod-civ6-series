-- X11 part 1, the listener: subscribes to every diplomacy and deal event that could tell the loan script a deal was made, ended or broken, and prints all parameters.
-- State: InGame or GameCore_Tuner (run it in both: the answer to "which context receives the event" is half of the result). Status: probe, not yet run in game.
-- Precondition: a running game with a local player and at least one other major. Optional Game properties (GameCore_Tuner -e 'Game:SetProperty("TSODTL_ANDAR_SNAP", 0)'):
--   TSODTL_ANDAR_SNAP 1 (default) makes every deal event also print the gold items of all deals of the local player (see andar_x11_deals.lua for the full dump).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/andar_x11_listen.lua --timeout 30
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_x11_listen.lua --timeout 30
-- The handlers stay after the call returns. A second run replaces them. Lines go to Lua.log.
-- Judge: part=bind lists which names exist and could be bound in this context (bound=true). After a deal is enacted (andar_x11_propose.lua or the diplomacy screen), the
--   part=event line with name=DiplomacyDealEnacted (ctx=gp and/or ctx=ui) shows what the event carries: n= is the parameter count, a1.. the values. A name that never
--   appears after its action in a context where it was bound = that context does not receive it. A deal that ended by expiry (a short test deal) shows DiplomacyDealExpired
--   or nothing: then the turn-start comparison of GetPlayerDeals is the only way (the shipped script already does it). part=deals lines are the snapshot after the event.
-- Output: TSODTL_PROBE ax11 part=bind ctx=.. kind=Events|GameEvents name=.. exists=.. bound=..
--         TSODTL_PROBE ax11 part=event ctx=.. kind=.. name=.. turn=.. n=.. a1=.. a2=.. ...
--         TSODTL_PROBE ax11 part=deals ctx=.. after=.. with=.. deal=.. from=.. amount=.. duration=.. enacted=.. remaining=..
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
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

local ID = "ax11"
local ctx = (UI ~= nil) and "ui" or "gp"
local SNAP = prop("TSODTL_ANDAR_SNAP")
if SNAP == nil then SNAP = 1 end

local EVENTS = { "DiplomacyDealEnacted", "DiplomacyDealExpired", "DiplomacyDealCancelled", "DiplomacyDealRenegotiated", "DiplomacyDealProposed",
    "DiplomacyIncomingDeal", "DiplomacyDeclareWar", "DiplomacyMakePeace", "DiplomacyRelationshipChanged", "DiplomacySessionClosed", "DiplomacyStatement" }
local GAME_EVENTS = { "PlayerTurnStarted", "OnPillage", "OnDealEnacted", "DealEnacted", "DealExpired", "OnDealExpired", "OnDeclareWar", "OnMakePeace",
    "PlayerDeclaredWar", "PlayerMadePeace" }

-- a deal event may carry any number of arguments; a table argument is shown one level deep
local function describe(v)
    if type(v) ~= "table" then return fmt(v) end
    local parts, n = {}, 0
    for k, x in pairs(v) do
        n = n + 1
        if n > 8 then break end
        parts[#parts + 1] = tostring(k) .. ":" .. (type(x) == "table" and "table" or fmt(x))
    end
    return "{" .. table.concat(parts, ",") .. "}"
end

local function snapshot(after)
    if SNAP == 0 then return end
    local me = Game.GetLocalPlayer()
    if me == nil or me < 0 then return end
    local ok, majors = pcall(PlayerManager.GetAliveMajorIDs)
    if not ok or type(majors) ~= "table" then return end
    local turn = Game.GetCurrentGameTurn()
    for _, other in ipairs(majors) do
        if other ~= me then
            local okD, deals = pcall(DealManager.GetPlayerDeals, me, other)
            if okD and deals ~= nil then
                for index, deal in ipairs(deals) do
                    for _, side in ipairs({ me, other }) do
                        local okF, items = pcall(function() return deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, side) end)
                        if okF and items ~= nil then
                            for _, item in ipairs(items) do
                                local duration, enacted = call(item, "GetDuration"), call(item, "GetEnactedTurn")
                                local remaining = (type(duration) == "number" and type(enacted) == "number") and (duration - (turn - enacted)) or "nil"
                                emit(ID, "part", "deals", "ctx", ctx, "after", after, "with", other, "deal", index, "from", side, "amount", call(item, "GetAmount"),
                                    "duration", duration, "enacted", enacted, "remaining", remaining)
                            end
                        end
                    end
                end
            end
        end
    end
end

-- remove the handlers of an earlier run in this context
-- _G is not available in the tuner chunks, so the registries are plain globals
local registry
if ctx == "ui" then registry = TSODTL_ANDAR_LISTEN_ui else registry = TSODTL_ANDAR_LISTEN_gp end
if registry ~= nil then
    for _, h in ipairs(registry) do pcall(h.remove, h.fn) end
end
registry = {}
if ctx == "ui" then TSODTL_ANDAR_LISTEN_ui = registry else TSODTL_ANDAR_LISTEN_gp = registry end

local function bind(kind, name)
    local tbl = (kind == "Events") and Events or GameEvents
    local okE, ev = pcall(function() return tbl ~= nil and tbl[name] or nil end)
    local exists = okE and ev ~= nil
    local bound = false
    if exists then
        local fn = function(...)
            local n = select("#", ...)
            local vals = {}
            for i = 1, math.min(n, 8) do vals[#vals + 1] = "a" .. i; vals[#vals + 1] = describe((select(i, ...))) end
            local list = { "part", "event", "ctx", ctx, "kind", kind, "name", name, "turn", Game.GetCurrentGameTurn(), "n", n }
            for _, x in ipairs(vals) do list[#list + 1] = x end
            emitList(ID, list, #list)
            if name:find("Deal") ~= nil then pcall(snapshot, name) end
        end
        bound = pcall(function() ev.Add(fn) end)
        if bound then registry[#registry + 1] = { fn = fn, remove = ev.Remove } end
    end
    emit(ID, "part", "bind", "ctx", ctx, "kind", kind, "name", name, "exists", exists, "bound", bound)
end

for _, name in ipairs(EVENTS) do bind("Events", name) end
for _, name in ipairs(GAME_EVENTS) do bind("GameEvents", name) end
emit(ID, "part", "ready", "ctx", ctx, "turn", Game.GetCurrentGameTurn(), "local", Game.GetLocalPlayer(), "snap", SNAP)
