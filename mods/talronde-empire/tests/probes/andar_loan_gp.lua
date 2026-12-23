-- Real loans (#75): meets the players, reads the shipped ledger, the active deals and the treasuries, declares wars. The deal itself is made by andar_x11_propose.lua.
-- State: GameCore_Tuner. Status: probe, not yet run in game. Parameters: drive/loan_drive.sh puts "local RT = { cmd=.., a=.., .. }" in front of the file, a = Andar.
-- Output: TSODTL_PROBE aloan part=<name> k=v ...; every command ends with "part=done cmd=.. ok=.. why=..". Values have spaces replaced by "_".
local P = RT or {}
local TAG = "TSODTL_PROBE aloan"

local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    local text = tostring(v):gsub("[ \t\r\n]", "_")
    return text == "" and "none" or text
end
local function emit(part, ...)
    local parts, a, n = { "part=" .. part }, { ... }, select("#", ...)
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end

local function majors()
    local ids = {}
    for _, player in ipairs(PlayerManager.GetAliveMajors()) do ids[#ids + 1] = player:GetID() end
    return ids
end
local function num(object, key) return tonumber((object:GetProperty(key))) end

-- The gold items one player gives in the active deals with another: per-turn ones as "enacted:term:amount", and the number of one-time ones.
local function payments(a, other)
    local list, once = {}, 0
    for _, deal in ipairs(DealManager.GetPlayerDeals(a, other) or {}) do
        for _, side in ipairs({ a, other }) do
            for _, item in ipairs(deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, side) or {}) do
                if (item:GetDuration() or 0) == 0 then
                    if side == a then once = once + 1 end
                elseif side == other then
                    list[#list + 1] = fmt(item:GetEnactedTurn()) .. ":" .. fmt(item:GetDuration()) .. ":" .. fmt(item:GetAmount())
                end
            end
        end
    end
    return table.concat(list, ","), once
end

local CMD = {}

function CMD.world()
    for _, id in ipairs(majors()) do
        emit("player", "id", id, "leader", PlayerConfigurations[id]:GetLeaderTypeName(), "human", Players[id]:IsHuman())
    end
    emit("world", "turn", Game.GetCurrentGameTurn(), "local", Game.GetLocalPlayer(), "speed", GameConfiguration.GetGameSpeedType())
end

function CMD.meet()
    for _, other in ipairs(majors()) do
        if other ~= P.a then
            Players[P.a]:GetDiplomacy():SetHasMet(other)
            Players[other]:GetDiplomacy():SetHasMet(P.a)
        end
    end
    Players[P.a]:GetTreasury():ChangeGoldBalance(P.gold or 0)
    emit("meet", "a", P.a, "gold", Players[P.a]:GetTreasury():GetGoldBalance())
end

function CMD.state()
    local a = Players[P.a]
    local turn = Game.GetCurrentGameTurn()
    local count = num(a, "TSOD_TALRONDE_DEBTS") or 0
    emit("head", "turn", turn, "count", count, "gold", math.floor(a:GetTreasury():GetGoldBalance()),
        "remainder", num(a, "TSOD_TALRONDE_ANDAR_SPREAD_REMAINDER") or 0, "spreadTurn", num(a, "TSOD_TALRONDE_ANDAR_SPREAD_TURN"))
    for i = 1, count do
        local raw = tostring((a:GetProperty("TSOD_TALRONDE_DEBTS_" .. i)))
        local f = {}
        for field in raw:gmatch("[^,]+") do f[#f + 1] = tonumber(field) end
        emit("entry", "index", i, "debtor", f[1], "enacted", f[2], "term", f[3], "principal", f[4], "eligible", f[5], "perTurn", f[6], "state", f[7],
            "pool", f[8], "slice", f[9], "raw", raw)
    end
    for _, other in ipairs(majors()) do
        if other ~= P.a then
            local list, once = payments(P.a, other)
            emit("pay", "with", other, "list", list, "once", once, "yield", Players[other]:GetTreasury():GetGoldYield(),
                "war", a:GetDiplomacy():IsAtWarWith(other))
        end
    end
end

function CMD.war()
    local diplomacy = Players[P.by]:GetDiplomacy()
    if not diplomacy:IsAtWarWith(P.o) then diplomacy:DeclareWarOn(P.o, WarTypes.SURPRISE_WAR, true) end
    emit("war", "by", P.by, "o", P.o, "turn", Game.GetCurrentGameTurn(), "atWar", diplomacy:IsAtWarWith(P.o))
    return diplomacy:IsAtWarWith(P.o), "the declaration did not take"
end

local run = CMD[P.cmd]
if run == nil then
    emit("done", "cmd", P.cmd, "ok", false, "why", "unknown command")
else
    local ok, result, why = pcall(run)
    if not ok then
        emit("done", "cmd", P.cmd, "ok", false, "why", tostring(result):sub(1, 120))
    else
        emit("done", "cmd", P.cmd, "ok", result ~= false, "why", result == false and why or "-")
    end
end
