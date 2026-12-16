-- P3 read-only snapshot of the chosen kind (game property TSODCE_P3_KIND). State: GameCore_Tuner.
-- Precondition: gorgon_p3_setup.lua ran. Use it for the "next call" and the "next turn" readings after gorgon_p3.lua.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/cecil-empire/tests/probes/gorgon_p3_read.lua --timeout 30
-- Output: [TsoDCE-P3] step=read kind=.. turn=.. propValue=.. cityFood=.. surplus=.. stock=.. centerFood=.. workedProd=..
-- stock is a UI-only getter: nomethod here is normal, read it with gorgon_p3_ui.lua.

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

snapshot("read")
