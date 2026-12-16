-- P3 switch: flips the property of the chosen kind between 0 and 1 and reads the yields before and in the same call. State: GameCore_Tuner.
-- Kinds (game property TSODCE_P3_KIND, default DIST): DIST = City Center district food +4 (P3), PLOT = City Center plot food +4 (P3a),
-- CITY = city-level food +4 (P3c), PROD = worked-plot production +2 (P3b). Choose with
--   python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODCE_P3_KIND","PLOT")'
-- Precondition: gorgon_p3_setup.lua ran, nothing else switched on (property 0 on all four keys).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p3.lua --timeout 30      (first run switches ON, the next run for the same kind switches OFF)
-- Then, per kind: gorgon_p3_read.lua (next call), gorgon_p3_ui.lua (stock), gorgon_turn.lua, gorgon_p3_read.lua + gorgon_p3_ui.lua (next turn),
-- gorgon_p3.lua again (OFF), gorgon_p3_read.lua.
-- Output: [TsoDCE-P3] step=before|immediate|switch ... kind=.. propValue=.. cityFood=.. surplus=.. stock=.. centerFood=.. workedProd=..
-- Pass (food kinds): after ON the surplus and cityFood are 4 higher, and the stock grows by the surplus per turn in gorgon_p3_ui.lua; after OFF they return.
-- Pass (PROD): cityProd is 2 higher and gorgon_p3_ui.lua shows workedProd 2 higher; the lines say whether that appeared in the same call (immediate), the next call (read) or only next turn.
-- Gameplay Plot:GetYield (workedProd in this file) did not reflect the property modifier in the first live run; the city yield and the UI plot yield did.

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

local PID = prop("TSODCE_P3_PID") or 0
local KINDS = {
    DIST = { key = "TSOD_CE_GORGON_PROBE_P3_DIST", target = "center" },
    PLOT = { key = "TSOD_CE_GORGON_PROBE_P3A_PLOT", target = "center" },
    CITY = { key = "TSOD_CE_GORGON_PROBE_P3C_CITY", target = "center" },
    PROD = { key = "TSOD_CE_GORGON_PROBE_P3B_PROD", target = "worked" },
}
local kind = prop("TSODCE_P3_KIND") or "DIST"
local def = KINDS[kind]
if def == nil then emit("step", "p3", "err", "bad_kind", "kind", kind) return end
local city = Players[PID]:GetCities():GetCapitalCity()
if city == nil then emit("step", "p3", "err", "no_capital") return end
local center = Map.GetPlot(city:GetX(), city:GetY())
local workedIdx = prop("TSODCE_P3_WORKED_IDX")
local worked = workedIdx ~= nil and Map.GetPlotByIndex(workedIdx) or nil
local target = def.target == "center" and center or worked
if target == nil then emit("step", "p3", "err", "no_worked_plot_run_setup", "kind", kind) return end
local function snapshot(label)
    local g = city:GetGrowth()
    setProp("TSODCE_P3_GP_SURPLUS", call(g, "GetFoodSurplus"))
    emit("step", label, "kind", kind, "turn", Game.GetCurrentGameTurn(), "propValue", target:GetProperty(def.key),
        "cityFood", city:GetYield(YieldTypes.FOOD), "surplus", call(g, "GetFoodSurplus"), "stock", call(g, "GetFood"),
        "centerFood", center:GetYield(YieldTypes.FOOD), "centerProd", center:GetYield(YieldTypes.PRODUCTION),
        "workedFood", worked ~= nil and worked:GetYield(YieldTypes.FOOD) or "none",
        "workedProd", worked ~= nil and worked:GetYield(YieldTypes.PRODUCTION) or "none",
        "cityProd", city:GetYield(YieldTypes.PRODUCTION), "pop", city:GetPopulation())
end

snapshot("before")
local current = target:GetProperty(def.key) or 0
local want = current >= 1 and 0 or 1
local ok, err = pcall(function() target:SetProperty(def.key, want) end)
emit("step", "switch", "kind", kind, "op", want == 1 and "ON" or "OFF", "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60),
    "plot", target:GetX() .. "," .. target:GetY())
snapshot("immediate")
