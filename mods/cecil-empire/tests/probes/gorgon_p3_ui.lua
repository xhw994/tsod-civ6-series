-- P3 UI reading of the capital's food store and surplus, with the change since the previous call of this file. State: InGame.
-- Precondition: gorgon_p3_setup.lua ran. Call it once per turn (gorgon_turn.lua passes the turn) and once after every switch.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/cecil-empire/tests/probes/gorgon_p3_ui.lua --timeout 30
-- Output: [TsoDCE-P3] step=ui turn=.. stock=.. dStock=.. lastGpSurplus=.. gpSurplus=.. lastSurplus=.. surplus=.. cityFood=.. kind=.. propValue=..
-- Reading: across one turn change dStock should equal lastGpSurplus (the Gameplay surplus that gorgon_p3.lua / gorgon_p3_read.lua stored before the turn).
-- The UI surplus and cityFood lag the Gameplay values until the next turn begins, so lastSurplus (the UI figure) can differ. A growth step resets the store.

-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "[TsoDCE-P3]"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
end
local function emit(...)
    local a, parts = { ... }, {}
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = tostring(a[i]) .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end
-- a missing object, a missing method or an error comes back as a marker string, never as a Lua error
local function call(obj, name, ...)
    if type(obj) ~= "table" and type(obj) ~= "userdata" then return "noobj" end
    local okf, f = pcall(function() return obj[name] end)
    if not okf or type(f) ~= "function" then return "nomethod" end
    local ok, r = pcall(f, obj, ...)
    if not ok then return "ERR:" .. tostring(r):sub(1, 50) end
    return r
end
local function prop(key)
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
local city = Players[pid]:GetCities():GetCapitalCity()
if city == nil then emit("step", "ui", "err", "no_capital") return end
local g = city:GetGrowth()
local center = Map.GetPlot(city:GetX(), city:GetY())
local turn, stock, surplus = Game.GetCurrentGameTurn(), call(g, "GetFood"), call(g, "GetFoodSurplus")
local gpSurplus = prop("TSODCE_P3_GP_SURPLUS")
local last = TSODCE_P3_LAST
local d
if last ~= nil and type(stock) == "number" and type(last.stock) == "number" then d = stock - last.stock end
local kind = prop("TSODCE_P3_KIND")
local keys = { DIST = "TSOD_CE_GORGON_PROBE_P3_DIST", PLOT = "TSOD_CE_GORGON_PROBE_P3A_PLOT", CITY = "TSOD_CE_GORGON_PROBE_P3C_CITY" }
local workedIdx = prop("TSODCE_P3_WORKED_IDX")
local worked = workedIdx ~= nil and Map.GetPlotByIndex(workedIdx) or nil
local propValue = kind ~= nil and keys[kind] ~= nil and center:GetProperty(keys[kind]) or nil
if kind == "PROD" and worked ~= nil then propValue = worked:GetProperty("TSOD_CE_GORGON_PROBE_P3B_PROD") end
emit("step", "ui", "turn", turn, "stock", stock, "lastTurn", last and last.turn, "lastStock", last and last.stock, "dStock", d,
    "lastGpSurplus", last and last.gpSurplus, "gpSurplus", gpSurplus, "lastSurplus", last and last.surplus, "surplus", surplus, "cityFood", city:GetYield(YieldTypes.FOOD),
    "centerFood", center:GetYield(YieldTypes.FOOD), "workedProd", worked ~= nil and worked:GetYield(YieldTypes.PRODUCTION) or "none",
    "kind", kind, "propValue", propValue, "pop", city:GetPopulation())
TSODCE_P3_LAST = { turn = turn, stock = stock, surplus = surplus, gpSurplus = gpSurplus }
