-- X11 part 2 and T41: the Gold purchase of districts (MODIFIER_CITY_ADJUST_CAN_PURCHASE_DISTRICTS, the official Contractor effect behind a wrapper that attaches it per city).
-- Three stages. The probe data of the harness mod (TsoDTL_AndarProbe.sql) gates the wrapper on the city center, which every city has; the shipped modifier is gated on the
-- Mithril Vault and is checked by the same "read" stage when the shipped mod runs with Andar as the local leader (no attach needed there).
--   attach  (GameCore_Tuner)  gives gold and the techs of three districts, attaches the wrapper to the player.   TSODTL_ANDAR_MODE: probe (default) | never | none
--   read    (InGame)          for every candidate district prints whether Gold purchase is offered and enabled, the cost, and whether the city can produce it.
--   buy     (InGame)          buys the district TSODTL_ANDAR_DISTRICT (default: the first one that is purchasable) on the first valid plot.
-- Status: probe, not yet run in game. Precondition: a city of the local player (found by x0_found_capitals.lua), the harness mod enabled.
-- Run: TSODTL_ANDAR_STAGE and TSODTL_ANDAR_MODE are Game properties (tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_ANDAR_STAGE", "attach")'), then
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_district_buy.lua --timeout 30   (attach)
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/andar_district_buy.lua --timeout 30         (read, buy)
-- Order: read (baseline, expect offered=false for every district) -> attach mode=never, read (control, still false) -> attach mode=probe, read (expect offered=true,
--   enabled=true for a district the city can produce) -> buy -> read the district next turn (has=true). mode=never and mode=probe cannot be undone: the controls come first.
-- Judge: baseline and control offered=false, probe offered=true; part=buy request=true and gold dropped by the cost; has=true (or incomplete=true until the turn passes).
--   Offered=true with enabled=false: take the reasons from part=reason. A purchase that works for districts must also not make Great People purchasable (T41, data side:
--   the shipped SQL has no Great Person row; nothing to read here).
-- Output: TSODTL_PROBE adb part=attach|read|buy|plot|reason ... (fields in each line)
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

local ID = "adb"
local stage = prop("TSODTL_ANDAR_STAGE") or "read"
local pid = prop("TSODTL_PLAYER") or Game.GetLocalPlayer()
local player = Players[pid]
if player == nil then emit(ID, "part", "attach", "err", "no_player_" .. fmt(pid)) return end
local city
local want = prop("TSODTL_CITY_ID")
if want ~= nil then city = player:GetCities():FindID(want) end
if city == nil then city = player:GetCities():GetCapitalCity() end
if city == nil then emit(ID, "part", stage, "err", "no_city") return end

local CANDIDATES = { "DISTRICT_CAMPUS", "DISTRICT_COMMERCIAL_HUB", "DISTRICT_ENCAMPMENT", "DISTRICT_HOLY_SITE", "DISTRICT_THEATER", "DISTRICT_HARBOR" }
local MODIFIERS = { probe = "TSOD_TALRONDE_ANDAR_PROBE_PURCHASE", never = "TSOD_TALRONDE_ANDAR_PROBE_PURCHASE_NEVER" }

if stage == "attach" then
    local mode = prop("TSODTL_ANDAR_MODE") or "probe"
    local gold = prop("TSODTL_ANDAR_GOLD") or 3000
    local okG = pcall(function() player:GetTreasury():ChangeGoldBalance(gold) end)
    local granted = {}
    for _, name in ipairs(CANDIDATES) do
        local row = GameInfo.Districts[name]
        if row ~= nil and row.PrereqTech ~= nil and GameInfo.Technologies[row.PrereqTech] ~= nil then
            local ok = pcall(function() player:GetTechs():SetTech(GameInfo.Technologies[row.PrereqTech].Index, true) end)
            granted[#granted + 1] = row.PrereqTech .. ":" .. tostring(ok)
        end
        if row ~= nil and row.PrereqCivic ~= nil and GameInfo.Civics[row.PrereqCivic] ~= nil then
            local ok = pcall(function() player:GetCulture():SetCivic(GameInfo.Civics[row.PrereqCivic].Index, true) end)
            granted[#granted + 1] = row.PrereqCivic .. ":" .. tostring(ok)
        end
    end
    local id = MODIFIERS[mode]
    local ok, err = true, "none"
    if id ~= nil then ok, err = pcall(function() player:AttachModifierByID(id) end) end
    emit(ID, "part", "attach", "mode", mode, "modifier", id or "none", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60), "gold", gold, "goldOk", okG,
        "balance", call(player:GetTreasury(), "GetGoldBalance"), "granted", table.concat(granted, ","))
    return
end

if CityManager == nil then emit(ID, "part", stage, "err", "needs_InGame_state") return end
local YIELD_GOLD = GameInfo.Yields["YIELD_GOLD"].Index
local function params(row, x, y)
    local t = {}
    t[CityCommandTypes.PARAM_DISTRICT_TYPE] = row.Hash
    t[CityCommandTypes.PARAM_YIELD_TYPE] = YIELD_GOLD
    if x ~= nil then t[CityOperationTypes.PARAM_X] = x; t[CityOperationTypes.PARAM_Y] = y end
    return t
end
local function reasons(results)
    local list = {}
    if type(results) == "table" then
        local r = results[CityCommandResults.FAILURE_REASONS]
        if type(r) == "table" then for _, v in ipairs(r) do list[#list + 1] = tostring(v) end end
    end
    return table.concat(list, "|")
end
local treasury = player:GetTreasury()
local firstBuyable
for _, name in ipairs(CANDIDATES) do
    local row = GameInfo.Districts[name]
    if row ~= nil then
        local queue = city:GetBuildQueue()
        local canProduce = call(queue, "CanProduce", row.Hash, true)
        local offered = CityManager.CanStartCommand(city, CityCommandTypes.PURCHASE, true, params(row), false)
        local enabled, results = CityManager.CanStartCommand(city, CityCommandTypes.PURCHASE, false, params(row), true)
        local afford = call(treasury, "CanAfford", city:GetID(), row.Hash)
        emit(ID, "part", "read", "turn", Game.GetCurrentGameTurn(), "city", city:GetID(), "district", name, "canProduce", canProduce, "offered", offered, "enabled", enabled,
            "afford", afford, "cost", call(queue, "GetDistrictCost", row.Index), "balance", call(treasury, "GetGoldBalance"),
            "has", call(city:GetDistricts(), "HasDistrict", row.Index, true))
        if reasons(results) ~= "" then emit(ID, "part", "reason", "district", name, "reasons", reasons(results)) end
        if offered and enabled and firstBuyable == nil then firstBuyable = row end
    end
end

if stage == "buy" then
    local name = prop("TSODTL_ANDAR_DISTRICT")
    local row = name ~= nil and GameInfo.Districts[name] or firstBuyable
    if row == nil then emit(ID, "part", "buy", "err", "no_purchasable_district") return end
    local plots = CityManager.GetOperationTargets(city, CityOperationTypes.BUILD, { [CityOperationTypes.PARAM_DISTRICT_TYPE] = row.Hash })
    local list = plots ~= nil and plots[CityOperationResults.PLOTS] or nil
    if type(list) ~= "table" or #list == 0 then emit(ID, "part", "buy", "district", row.DistrictType, "err", "no_valid_plot") return end
    local plot = Map.GetPlotByIndex(list[1])
    emit(ID, "part", "plot", "district", row.DistrictType, "candidates", #list, "x", plot:GetX(), "y", plot:GetY())
    local before = call(treasury, "GetGoldBalance")
    local p = params(row, plot:GetX(), plot:GetY())
    local canStart = CityManager.CanStartCommand(city, CityCommandTypes.PURCHASE, false, p, false)
    local ok, err = pcall(CityManager.RequestCommand, city, CityCommandTypes.PURCHASE, p)
    emit(ID, "part", "buy", "district", row.DistrictType, "canStart", canStart, "request", ok, "err", ok and "none" or tostring(err):sub(1, 60), "balanceBefore", before,
        "x", plot:GetX(), "y", plot:GetY(), "turn", Game.GetCurrentGameTurn())
end
