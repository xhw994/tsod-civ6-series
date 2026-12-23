-- X11 part 1, the loan by script: builds the native deal "one-time Gold for Gold per turn" through the same DealManager calls the diplomacy screen makes and sends it.
-- It is a convenience for the tester; the diplomacy screen with real mouse clicks is the reference path and must be run at least once (RUN.txt, X11 step 3).
-- State: InGame. Status: probe, not yet run in game. The calls are those of Base/Assets/UI/DiplomacyDealView.lua (AddItemOfType, SetDuration, SetAmount, SendWorkingDeal);
--   whether the tuner's InGame context may send a working deal is not known, every step prints its result.
-- Precondition: the lender (the local player, the stand-in for Andar) has met the borrower, they are not at war, the lender has the gold. Game properties:
--   TSODTL_ANDAR_STAGE   propose (default) | accept | status | clear
--   TSODTL_ANDAR_PRINCIPAL 300, TSODTL_ANDAR_PERTURN 8, TSODTL_ANDAR_TURNS 30 (lump sum, gold per turn, term in turns)
--   TSODTL_ANDAR_BORROWER the other player id (default: the first other alive major)
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/andar_x11_propose.lua --timeout 30
-- Flow (the AI answers by event DiplomacyIncomingDeal, which andar_x11_listen.lua prints with its action number):
--   propose  fills the working deal and sends it. The AI reply comes within a second or two.
--   status   prints the working deals (outgoing and incoming) and whether anything is pending.
--   accept   when the AI replied ACCEPTED (or PROPOSED/ADJUSTED with equal deals), sends ACCEPTED to enact it. The enacted deal shows in andar_x11_deals.lua.
--   clear    removes the items from the working deal (a failed attempt leaves it filled).
-- Judge: part=step ok=true for add_lender, add_borrower and send. part=reply action=.. is what the AI answered (compare DealProposalAction values in part=enum).
--   An AI that refuses: raise PERTURN or lower PRINCIPAL until the AI gains (the AI sees gold per turn at a discount); the numbers that worked go in the report.
-- Output: TSODTL_PROBE ax11p part=step stage=.. step=.. ok=.. detail=..  /  part=item .. /  part=enum ...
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

local ID = "ax11p"
local stage = prop("TSODTL_ANDAR_STAGE") or "propose"
local principal, perTurn, turns = prop("TSODTL_ANDAR_PRINCIPAL") or 300, prop("TSODTL_ANDAR_PERTURN") or 8, prop("TSODTL_ANDAR_TURNS") or 30
local lender = Game.GetLocalPlayer()
local borrower = prop("TSODTL_ANDAR_BORROWER")
if borrower == nil then
    local ok, majors = pcall(PlayerManager.GetAliveMajorIDs)
    if ok and type(majors) == "table" then
        for _, id in ipairs(majors) do if id ~= lender then borrower = id break end end
    end
end
local function step(name, ok, detail) emit(ID, "part", "step", "stage", stage, "step", name, "ok", ok, "detail", detail) end
local ENUMS = { DealProposalAction = DealProposalAction, DealDirection = DealDirection }
local function enumValue(group, key) local ok, v = pcall(function() return ENUMS[group][key] end) return ok and v or nil end
emit(ID, "part", "enum", "PROPOSED", enumValue("DealProposalAction", "PROPOSED"), "ACCEPTED", enumValue("DealProposalAction", "ACCEPTED"),
    "ADJUSTED", enumValue("DealProposalAction", "ADJUSTED"), "REJECTED", enumValue("DealProposalAction", "REJECTED"), "PENDING", enumValue("DealProposalAction", "PENDING"),
    "INSPECT", enumValue("DealProposalAction", "INSPECT"), "OUTGOING", enumValue("DealDirection", "OUTGOING"), "INCOMING", enumValue("DealDirection", "INCOMING"))
if lender == nil or lender < 0 or borrower == nil then step("players", false, "lender=" .. fmt(lender) .. "_borrower=" .. fmt(borrower)) return end
emit(ID, "part", "players", "lender", lender, "borrower", borrower, "principal", principal, "perTurn", perTurn, "turns", turns, "turn", Game.GetCurrentGameTurn())

local function working(direction) return DealManager.GetWorkingDeal(direction, lender, borrower) end
local function dump(deal, tag)
    if deal == nil then emit(ID, "part", "item", "deal", tag, "err", "nil") return end
    emit(ID, "part", "item", "deal", tag, "count", call(deal, "GetItemCount"), "valid", call(deal, "IsValid"))
    for _, side in ipairs({ lender, borrower }) do
        local ok, items = pcall(function() return deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, side) end)
        if ok and items ~= nil then
            for _, item in ipairs(items) do
                emit(ID, "part", "item", "deal", tag, "from", side, "amount", call(item, "GetAmount"), "duration", call(item, "GetDuration"), "max", call(item, "GetMaxAmount"))
            end
        end
    end
end
local function addGold(deal, from, amount, duration)
    local item = deal:AddItemOfType(DealItemTypes.GOLD, from)
    if item == nil then return false, "AddItemOfType_nil" end
    item:SetDuration(duration)
    local max = call(item, "GetMaxAmount")
    local use = amount
    if type(max) == "number" and use > max then use = max end
    if use <= 0 then pcall(function() deal:RemoveItemByID(item:GetID()) end) return false, "amount_0_max_" .. fmt(max) end
    item:SetAmount(use)
    return true, "amount_" .. use .. "_max_" .. fmt(max)
end

-- removes every gold item of both sides (the deal may still hold items of an earlier attempt)
local function clearDeal(deal)
    local removed = 0
    if deal == nil then return removed end
    for _, side in ipairs({ lender, borrower }) do
        local ok, items = pcall(function() return deal:FindItemsByType(DealItemTypes.GOLD, DealItemSubTypes.NONE, side) end)
        if ok and items ~= nil then
            for _, item in ipairs(items) do
                if pcall(function() deal:RemoveItemByID(item:GetID()) end) then removed = removed + 1 end
            end
        end
    end
    return removed
end

if stage == "status" then
    emit(ID, "part", "status", "pending", select(2, pcall(DealManager.HasPendingDeal, lender, borrower)), "equal", select(2, pcall(DealManager.AreWorkingDealsEqual, lender, borrower)))
    dump(working(DealDirection.OUTGOING), "outgoing")
    dump(working(DealDirection.INCOMING), "incoming")
elseif stage == "clear" then
    local removed = clearDeal(working(DealDirection.OUTGOING))
    step("clear", true, "removed_" .. removed)
    dump(working(DealDirection.OUTGOING), "outgoing")
elseif stage == "propose" then
    local deal = working(DealDirection.OUTGOING)
    step("working_deal", deal ~= nil, "outgoing")
    if deal == nil then return end
    clearDeal(deal)
    local ok1, r1, d1 = pcall(addGold, deal, lender, principal, 0)
    step("add_lender", ok1 and r1 == true, ok1 and d1 or tostring(r1):sub(1, 60))
    local ok2, r2, d2 = pcall(addGold, deal, borrower, perTurn, turns)
    step("add_borrower", ok2 and r2 == true, ok2 and d2 or tostring(r2):sub(1, 60))
    dump(deal, "outgoing")
    step("valid", call(deal, "IsValid") == true, fmt(call(deal, "IsValid")))
    local okS, errS = pcall(DealManager.SendWorkingDeal, DealProposalAction.PROPOSED, lender, borrower)
    step("send", okS, okS and "PROPOSED" or tostring(errS):sub(1, 60))
elseif stage == "accept" then
    local okE, equal = pcall(DealManager.AreWorkingDealsEqual, lender, borrower)
    step("equal", okE and equal == true, fmt(equal))
    local okS, errS = pcall(DealManager.SendWorkingDeal, DealProposalAction.ACCEPTED, lender, borrower)
    step("send", okS, okS and "ACCEPTED" or tostring(errS):sub(1, 60))
else
    step("stage", false, "unknown_" .. tostring(stage))
end
