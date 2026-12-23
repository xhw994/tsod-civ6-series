-- X6 setup: three cities of the local player: A (the capital, will carry the arena copy), B 4-5 tiles from A (inside R_ARENA = 6) and C 8 or more tiles
-- away (outside, the control). State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: fresh game with TSODTalrondeMithrilProbe enabled, a map with land for the three cities (Pangaea small). R_ARENA = 6 (balance-analysis 6).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x6_setup.lua --timeout 60
-- Judge: part=setup what=b and what=c both ok=true with dist 4-5 and >= 8. A missing city: pick another map or spacing and rerun on a new game.
--   The ids go to Game properties TSODTL_X6_A, TSODTL_X6_B, TSODTL_X6_C.
-- Output: TSODTL_PROBE x6 part=setup what=a|b|c city=.. x=.. y=.. dist=.. ok=..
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
    local ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local pid = Game.GetLocalPlayer()
if pid == nil or pid < 0 then pid = 0 end
local cities = Players[pid]:GetCities()
local a = cities:GetCapitalCity()
if a == nil then
    emit("x6", "part", "setup", "err", "no_capital")
else
    emit("x6", "part", "setup", "what", "a", "city", a:GetID(), "x", a:GetX(), "y", a:GetY(), "ok", true)
    setProp("TSODTL_X6_A", a:GetID())
    local function found(label, dmin, dmax, far)
        local best
        for i = 0, Map.GetPlotCount() - 1 do
            local p = Map.GetPlotByIndex(i)
            local o = p:GetOwner()
            if not p:IsWater() and (o == -1 or o == pid) then
                local d = Map.GetPlotDistance(a:GetX(), a:GetY(), p:GetX(), p:GetY())
                if d >= dmin and d <= dmax and cities:IsValidFoundLocation(p:GetX(), p:GetY()) then
                    if best == nil or (far and d < best.d) or (not far and d > best.d) then best = { plot = p, d = d } end
                end
            end
        end
        local city = best and cities:Create(best.plot:GetX(), best.plot:GetY()) or nil
        emit("x6", "part", "setup", "what", label, "city", city and city:GetID(), "x", best and best.plot:GetX(), "y", best and best.plot:GetY(),
            "dist", best and best.d, "ok", city ~= nil)
        return city
    end
    local b = found("b", 4, 5, false)
    local c = found("c", 8, 14, true)
    if b then setProp("TSODTL_X6_B", b:GetID()) end
    if c then setProp("TSODTL_X6_C", c:GetID()) end
    setProp("TSODTL_LABEL", "x6:setup")
end
