-- T12 sacrifice reward (#74, impl-plan 5.2 T12, balance-analysis 5.5): a stock of dragon eggs becomes a permanent production and science bonus,
-- 1 percent per egg (SACRIFICE_YIELD_PER_EGG), capped at 50 percent (SACRIFICE_CAP, 50 eggs). State: GameCore_Tuner (reads also work in InGame). Status: probe, run in game 2026-12-16.
-- Precondition: a running game with the harness mod enabled, the human's capital founded (drive/start_game.sh); any turn. The probe changes the capital's yields for the rest of
--   the game session (modifiers cannot be detached): run it once per game.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/rite_t12_sacrifice.lua --timeout 60
--   Game property TSODTL_RITE_T12_CMD "read" (default "run") only reads the current values (for after a turn pass or from the InGame state).
-- What it does: gives the capital a flat +200 production and +200 science (modifiers TSOD_TALRONDE_RITE_PROBE_T12_BASE_*, so one percent is 2 points), then for the stock steps
--   (TSODTL_RITE_T12_EGGS, default "0,1,10,25,50,51,80") builds the stock in the Player property TSOD_TALRONDE_EGGS, carries out the sacrifice exactly as the shipped start
--   does (TSOD_TALRONDE_RITE_SACRIFICE = EGGS; EGGS = 0), and attaches the first reward% rungs of the ladder TSOD_TALRONDE_RITE_PROBE_T12_PROD_01..50 and _SCI_01..50
--   (reward% = min(SACRIFICE_YIELD_PER_EGG * RITE_SACRIFICE, SACRIFICE_CAP); parameters TSODTL_RITE_T12_YIELD 1 and TSODTL_RITE_T12_CAP 50, at most 50 rungs).
--   After each step it reads City:GetYield(YIELD_PRODUCTION / YIELD_SCIENCE) of the capital and PlayerTechs:GetScienceYield(), and compares them with
--   base * (1 + reward/100) (the percentages of one player add).
-- Judge (part=step): prodOk and sciOk true for every step (|read - expected| <= 0.6), the yields stop growing at the cap steps (51 and 80 eggs read the same as 50),
--   and reward = min(eggs * YIELD, CAP). stale=true (the yield did not move in the same call) means Gameplay recomputes yields later: run the command read after
--   a turn pass or in InGame and compare the final step. part=final reads the property state (EGGS 0, RITE_SACRIFICE the last stock).
--   part=formal lists the shipped modifiers TSOD_TALRONDE_AWAKENING_* found in GameInfo.Modifiers (empty when the shipped rite data is not loaded): the same stock
--   steps can then be checked against them with the shipped sacrifice start.
-- Output: TSODTL_PROBE rt12 part=base / part=step / part=final / part=formal / part=read
--   part=step eggs=.. reward=.. rungs=.. prod=.. sci=.. playerSci=.. expProd=.. expSci=.. prodOk=.. sciOk=.. stale=.. eggsAfter=.. sacrificeAfter=..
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
local function fcall(f, ...)
    if type(f) ~= "function" then return false, "nofunction" end
    return pcall(f, ...)
end
-- test-unit helpers: free land plots, unit creation with the probe mark, and the roles of the run (written by rite_x9_setup.lua)
local function landOK(p)
    return p ~= nil and not p:IsWater() and not p:IsMountain() and not p:IsImpassable() and not p:IsCity() and p:GetUnitCount() == 0
end
local function ring1(p)
    local out = {}
    for _, q in ipairs(Map.GetNeighborPlots(p:GetX(), p:GetY(), 1)) do
        if q:GetX() ~= p:GetX() or q:GetY() ~= p:GetY() then out[#out + 1] = q end
    end
    return out
end
local function freeRing(p)
    local out = {}
    for _, q in ipairs(ring1(p)) do if landOK(q) then out[#out + 1] = q end end
    return out
end
local function makeUnit(pid, unitType, plot)
    local ok, u = pcall(UnitManager.InitUnit, pid, unitType, plot:GetX(), plot:GetY())
    if not ok or u == nil then return nil, ok and "nil" or tostring(u):sub(1, 60) end
    if u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY() then pcall(UnitManager.Kill, u) return nil, "not_placed" end
    pcall(function() u:SetProperty("TSODTL_RITE", 1) end)
    return u
end
local function aliveIds()
    local ids, seen = {}, {}
    local ok, all = pcall(PlayerManager.GetAliveIDs)
    if ok and type(all) == "table" then for _, i in ipairs(all) do if not seen[i] then seen[i] = true ids[#ids + 1] = i end end end
    local okF, f = pcall(PlayerManager.GetFreeCitiesPlayerID)
    if okF and type(f) == "number" and f >= 0 and not seen[f] then seen[f] = true ids[#ids + 1] = f end
    local okB, b = pcall(PlayerManager.GetAliveBarbarianIDs)
    if okB and type(b) == "table" then for _, i in ipairs(b) do if not seen[i] then seen[i] = true ids[#ids + 1] = i end end end
    return ids
end
-- kills every unit that carries the probe mark (units made by makeUnit); returns the count
local function cleanup()
    local list = {}
    for _, pid in ipairs(aliveIds()) do
        local p = Players[pid]
        if p ~= nil then
            for _, u in p:GetUnits():Members() do
                if u:GetProperty("TSODTL_RITE") ~= nil then list[#list + 1] = u end
            end
        end
    end
    for _, u in ipairs(list) do pcall(UnitManager.Kill, u) end
    return #list
end
local function unitOf(owner, id)
    if owner == nil or id == nil or owner < 0 or Players[owner] == nil then return nil end
    return Players[owner]:GetUnits():FindID(id)
end
-- "owner,id,x,y;owner,id,x,y" <-> list of { owner, id, x, y }
local function encode(list)
    local parts = {}
    for _, r in ipairs(list) do parts[#parts + 1] = table.concat({ r[1], r[2], r[3], r[4] }, ",") end
    return table.concat(parts, ";")
end
local function decode(s)
    local out = {}
    if type(s) ~= "string" then return out end
    for item in string.gmatch(s, "[^;]+") do
        local o, i, x, y = string.match(item, "^(-?%d+),(-?%d+),(-?%d+),(-?%d+)$")
        if o ~= nil then out[#out + 1] = { tonumber(o), tonumber(i), tonumber(x), tonumber(y) } end
    end
    return out
end
local ID = "rt12"
local P = "TSODTL_RITE_T12_"
local cmd = prop(P .. "CMD") or "run"
local function role(key) local v = prop(key) if type(v) ~= "number" or v < 0 or Players[v] == nil then return nil end return v end
local H = role("TSODTL_RITE_H") or Game.GetLocalPlayer()
if H == nil or H < 0 or Players[H] == nil then emit(ID, "part", "base", "err", "no_player") return end
local player = Players[H]
local cap = player:GetCities():GetCapitalCity()
if cap == nil then emit(ID, "part", "base", "err", "no_capital_run_start_game") return end
local YIELD = prop(P .. "YIELD") or 1
local CAP = math.min(50, prop(P .. "CAP") or 50)
local function yields()
    local prod = call(cap, "GetYield", YieldTypes.PRODUCTION)
    local sci = call(cap, "GetYield", YieldTypes.SCIENCE)
    local pst = call(player:GetTechs(), "GetScienceYield")
    return prod, sci, pst
end
local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) <= 0.6 end

if cmd == "read" then
    local prod, sci, pst = yields()
    emit(ID, "part", "read", "prod", prod, "sci", sci, "playerSci", pst, "baseProd", prop(P .. "BASE_PROD"), "baseSci", prop(P .. "BASE_SCI"),
        "reward", prop(P .. "REWARD"), "turn", Game.GetCurrentGameTurn())
    local reward = prop(P .. "REWARD")
    local bp, bs = prop(P .. "BASE_PROD"), prop(P .. "BASE_SCI")
    if type(reward) == "number" and type(bp) == "number" and type(bs) == "number" then
        emit(ID, "part", "read", "expProd", bp * (1 + reward / 100), "expSci", bs * (1 + reward / 100), "prodOk", near(prod, bp * (1 + reward / 100)), "sciOk", near(sci, bs * (1 + reward / 100)))
    end
    return
end

-- the shipped modifiers, when present
local formal = {}
local okF = pcall(function()
    for row in GameInfo.Modifiers() do
        if string.find(row.ModifierId, "^TSOD_TALRONDE_AWAKENING_") then formal[#formal + 1] = row.ModifierId end
    end
end)
emit(ID, "part", "formal", "listed", okF, "count", #formal, "first", formal[1])

local prod0, sci0, pst0 = yields()
local okP = fcall(function() cap:AttachModifierByID("TSOD_TALRONDE_RITE_PROBE_T12_BASE_PROD") end)
local okS = fcall(function() cap:AttachModifierByID("TSOD_TALRONDE_RITE_PROBE_T12_BASE_SCI") end)
local prodB, sciB, pstB = yields()
emit(ID, "part", "base", "attachProd", okP, "attachSci", okS, "prodBefore", prod0, "sciBefore", sci0, "prodAfter", prodB, "sciAfter", sciB, "playerSciBefore", pst0, "playerSciAfter", pstB,
    "yield", YIELD, "cap", CAP, "stale", prodB == prod0 and sciB == sci0)
setProp(P .. "BASE_PROD", prodB or 0)
setProp(P .. "BASE_SCI", sciB or 0)
if not (okP and okS) then emit(ID, "part", "step", "err", "base_modifier_not_attached", "hint", "harness_not_loaded_or_AttachModifierByID_failed") return end

local attached = 0
for item in string.gmatch(prop(P .. "EGGS") or "0,1,10,25,50,51,80", "[^,]+") do
    local eggs = tonumber(item)
    if eggs ~= nil then
        -- stock, then the sacrifice of the shipped start: RITE_SACRIFICE = EGGS; EGGS = 0
        fcall(function() player:SetProperty("TSOD_TALRONDE_EGGS", eggs) end)
        local stock = player:GetProperty("TSOD_TALRONDE_EGGS")
        fcall(function() player:SetProperty("TSOD_TALRONDE_RITE_SACRIFICE", stock) end)
        fcall(function() player:SetProperty("TSOD_TALRONDE_EGGS", 0) end)
        local reward = math.min(YIELD * (stock or 0), CAP)
        local rungs = math.min(50, math.floor(reward))
        local errs = 0
        while attached < rungs do
            attached = attached + 1
            local suffix = string.format("%02d", attached)
            if not fcall(function() player:AttachModifierByID("TSOD_TALRONDE_RITE_PROBE_T12_PROD_" .. suffix) end) then errs = errs + 1 end
            if not fcall(function() player:AttachModifierByID("TSOD_TALRONDE_RITE_PROBE_T12_SCI_" .. suffix) end) then errs = errs + 1 end
        end
        local prod, sci, pst = yields()
        local expP, expS = prodB * (1 + attached / 100), sciB * (1 + attached / 100)
        emit(ID, "part", "step", "eggs", eggs, "stock", stock, "reward", reward, "rungs", attached, "attachErrors", errs, "prod", prod, "sci", sci, "playerSci", pst,
            "expProd", expP, "expSci", expS, "prodOk", near(prod, expP), "sciOk", near(sci, expS), "stale", (prod == prodB and sci == sciB and attached > 0),
            "eggsAfter", player:GetProperty("TSOD_TALRONDE_EGGS"), "sacrificeAfter", player:GetProperty("TSOD_TALRONDE_RITE_SACRIFICE"))
    end
end
setProp(P .. "REWARD", attached)
local prod, sci = yields()
emit(ID, "part", "final", "rungs", attached, "reward", attached, "prod", prod, "sci", sci, "cap", CAP, "yield", YIELD, "turn", Game.GetCurrentGameTurn())
