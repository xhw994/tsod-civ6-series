-- T42 / T13 reader: what the shipped Andar script (Scripts/TsoDTL_Andar.lua) holds after a loan, a default and a peace: the ledger entries, the keep-fee bonus, the spread
-- remainder, the war records, and the Full Recovery ability on every combat unit of Andar.
-- State: GameCore_Tuner (everything), InGame (ledger and bonus properties only; unit abilities are read in Gameplay).
-- Status: probe, not yet run in game. Precondition: the shipped mod and the harness mod enabled, Andar (LEADER_TSOD_TALRONDE_ANDAR) is the local leader.
-- Game properties: TSODTL_ANDAR_A (default local player), TSODTL_ANDAR_LABEL (a name for this reading, default "r").
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_ledger_read.lua --timeout 30
-- Judge (T42, T13): after the loan, count=1 and one part=entry with state=0, principal, perTurn, term from the deal and eligible = min(principal, floor(0.25 x debtor yield x term));
--   one turn later gold rises by floor of the spread (0.1 x eligible / term, fractions kept in remainder). After the debtor declares war inside the term: state=1,
--   pool = floor(0.5 x perTurn x remaining turns), slice = ceil(pool / 5), part=units abilityOn = number of combat units, warBy = the debtor id. After a pillage of the debtor's
--   plot the pool falls by slice (district or building: two slices) and gold rises by the same. After peace: count=0, abilityOn=0. A loan that runs to its end without war:
--   count=0 and gold has risen by 0.1 x eligible in total.
-- Output: TSODTL_PROBE aled part=head|entry|units|bonus label=.. ... (fields in each line)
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

local ID = "aled"
local label = prop("TSODTL_ANDAR_LABEL") or "r"
local A = prop("TSODTL_ANDAR_A") or Game.GetLocalPlayer()
local player = Players[A]
if player == nil then emit(ID, "part", "head", "label", label, "err", "no_player") return end
local function num(key)
    local v = player:GetProperty(key)
    return tonumber(v)
end
local ABILITY = "ABILITY_TSOD_TALRONDE_ANDAR_FORECLOSURE"
local treasury = player:GetTreasury()
local count = num("TSOD_TALRONDE_DEBTS")
emit(ID, "part", "head", "label", label, "turn", Game.GetCurrentGameTurn(), "player", A, "leader", PlayerConfigurations[A]:GetLeaderTypeName(), "count", count,
    "gold", call(treasury, "GetGoldBalance"), "remainder", num("TSOD_TALRONDE_ANDAR_SPREAD_REMAINDER"), "spreadTurn", num("TSOD_TALRONDE_ANDAR_SPREAD_TURN"),
    "ctx", (UI ~= nil) and "ui" or "gp")
for i = 1, count or 0 do
    local text = player:GetProperty("TSOD_TALRONDE_DEBTS_" .. i)
    local f = {}
    for part in tostring(text):gmatch("[^,]+") do f[#f + 1] = tonumber(part) end
    emit(ID, "part", "entry", "label", label, "index", i, "raw", text, "debtor", f[1], "enacted", f[2], "term", f[3], "principal", f[4], "eligible", f[5], "perTurn", f[6],
        "state", f[7], "pool", f[8], "slice", f[9], "warBy", num("TSOD_TALRONDE_ANDAR_WARBY_" .. tostring(f[1])),
        "remaining", f[2] ~= nil and (f[3] - (Game.GetCurrentGameTurn() - f[2])) or "nil")
end
emit(ID, "part", "bonus", "label", label, "itemPlus", num("TSOD_TALRONDE_KEEP_ITEM_PLUS"), "capPlus", num("TSOD_TALRONDE_KEEP_CAP_PLUS"), "branchReg", player:GetProperty("TSOD_TALRONDE_BRANCH_REG"))
if UI == nil then
    local total, on = 0, 0
    for _, unit in player:GetUnits():Members() do
        local row = GameInfo.Units[unit:GetType()]
        if row ~= nil and ((row.Combat or 0) > 0 or (row.RangedCombat or 0) > 0 or (row.Bombard or 0) > 0) then
            total = total + 1
            if call(unit:GetAbility(), "GetAbilityCount", ABILITY) == 1 then on = on + 1 end
        end
    end
    emit(ID, "part", "units", "label", label, "combatUnits", total, "abilityOn", on, "abilityKnown", GameInfo.UnitAbilities[ABILITY] ~= nil)
end
