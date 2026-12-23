-- X11 part 1, the deal dump: lists every deal between the local player (the lender) and each other major, every getter of the deal and of its gold items, and both treasuries.
-- State: InGame or GameCore_Tuner (the shipped script reads the deal manager in the Gameplay state, so GameCore_Tuner is the one that decides; InGame shows the same data
-- as the report screen reads it). Status: probe, not yet run in game.
-- Precondition: a running game with a local player and another major. Game properties: TSODTL_ANDAR_LABEL (a name for this reading, default "r"), TSODTL_ANDAR_ALL 1 = also
--   the pairs that do not include the local player.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_x11_deals.lua --timeout 30
-- Use: read once before the deal, once right after it is enacted, once every turn until it runs out (the report is the expiry and the termination data of T42).
-- Judge (impl-plan 4.4 X11): in the reading after the deal, part=gold shows one item from the lender with duration=0 (the one-time gold) and one from the other side with
--   duration=<turns> (gold per turn); enacted= is the turn of the deal; remaining = duration - (turn - enacted). If the one-time item is not listed after the deal,
--   the lump sum cannot be read from the active deal (the shipped script then has no principal): report it, the shipped script's fallback is to read the treasury of the
--   turn before. part=treasury before and after the deal: the lender's balance drops by the principal at the deal. After the term the deal is gone from part=deal.
-- Output: TSODTL_PROBE ax11d part=deal label=.. turn=.. a=.. b=.. index=.. items=.. getters...
--         TSODTL_PROBE ax11d part=gold label=.. a=.. b=.. index=.. from=.. amount=.. duration=.. enacted=.. remaining=.. type=.. subtype=.. valuetype=.. id=..
--         TSODTL_PROBE ax11d part=treasury label=.. turn=.. player=.. balance=.. yield=.. maintenance=..   (all majors: the debtor's gross yield is what the credit spread caps on)
--         TSODTL_PROBE ax11d part=summary label=.. deals=..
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

local ID = "ax11d"
local label = prop("TSODTL_ANDAR_LABEL") or "r"
local all = prop("TSODTL_ANDAR_ALL") == 1
local turn = Game.GetCurrentGameTurn()
local me = Game.GetLocalPlayer()
local ok, majors = pcall(PlayerManager.GetAliveMajorIDs)
if not ok or type(majors) ~= "table" then emit(ID, "part", "summary", "label", label, "err", "no_majors") return end

local DEAL_GETTERS = { "GetID", "GetItemCount", "IsValid", "GetEnactedTurn", "GetFromPlayerID", "GetToPlayerID", "GetDuration", "GetTurnsRemaining", "IsEnacted" }
local ITEM_GETTERS = { "GetType", "GetSubType", "GetValueType", "GetID", "IsLocked", "IsUnacceptable", "GetMaxAmount" }

local shown, total = {}, 0
for _, owner in ipairs(majors) do
    local p = Players[owner]
    local t = p ~= nil and p:GetTreasury() or nil
    if t ~= nil then
        emit(ID, "part", "treasury", "label", label, "turn", turn, "player", owner, "balance", call(t, "GetGoldBalance"), "yield", call(t, "GetGoldYield"),
            "maintenance", call(t, "GetTotalMaintenance"))
    end
end
for i, a in ipairs(majors) do
    for j = i + 1, #majors do
        local b = majors[j]
        if all or a == me or b == me or me == nil then
            local okD, deals = pcall(DealManager.GetPlayerDeals, a, b)
            if okD and deals ~= nil then
                for index, deal in ipairs(deals) do
                    total = total + 1
                    local list = { "part", "deal", "label", label, "turn", turn, "a", a, "b", b, "index", index }
                    for _, name in ipairs(DEAL_GETTERS) do list[#list + 1] = name; list[#list + 1] = call(deal, name) end
                    emitList(ID, list, #list)
                    for _, side in ipairs({ a, b }) do
                        local okF, items = pcall(function() return deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, side) end)
                        if okF and items ~= nil then
                            for _, item in ipairs(items) do
                                local duration, enacted = call(item, "GetDuration"), call(item, "GetEnactedTurn")
                                local remaining = (type(duration) == "number" and type(enacted) == "number") and (duration - (turn - enacted)) or "nil"
                                local g = { "part", "gold", "label", label, "a", a, "b", b, "index", index, "from", side, "amount", call(item, "GetAmount"),
                                    "duration", duration, "enacted", enacted, "remaining", remaining, "fromId", call(item, "GetFromPlayerID") }
                                for _, name in ipairs(ITEM_GETTERS) do g[#g + 1] = name; g[#g + 1] = call(item, name) end
                                emitList(ID, g, #g)
                            end
                        else
                            emit(ID, "part", "gold", "label", label, "a", a, "b", b, "index", index, "from", side, "err", okF and "nil" or "FindItemsByType_failed")
                        end
                    end
                    shown[#shown + 1] = a .. "-" .. b
                end
            elseif not okD then
                emit(ID, "part", "deal", "label", label, "a", a, "b", b, "err", "GetPlayerDeals_failed")
            end
        end
    end
end
emit(ID, "part", "summary", "label", label, "turn", turn, "deals", total, "pairs", table.concat(shown, ","), "ctx", (UI ~= nil) and "ui" or "gp")
