-- X8 real contact (#73, T33): lets the game itself make the two majors meet instead of the forced SetHasMet. State: GameCore_Tuner.
-- Precondition: x8_world.lua ran with Game property TSODTL_X8_NOMEET = 1 (so no forced contact), TSODTL_X8_O1_X/_Y exist.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x8_meet.lua --timeout 30
--   Game property TSODTL_X8_CMD "put" places a scout of the local player on plot O1 (next to the opponent's border, sight range reveals the border); "read" only reads.
-- Judge: part=meet hasMet=true on both sides after a turn passes = the game made the contact (the first-meeting popup, if any, has to be clicked away).
-- Output: TSODTL_PROBE x8 part=meet cmd=.. hasMet=.. hasMetBack=.. atWar=.. scout=..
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
local function prop(key) local ok, v = pcall(function() return Game:GetProperty(key) end) if ok then return v end end
local pid, opp = prop("TSODTL_X8_PID"), prop("TSODTL_X8_OPP")
if pid == nil or opp == nil then emit("x8", "part", "meet", "err", "run_x8_world_first") return end
local cmd = prop("TSODTL_X8_CMD")
local scout
if cmd == "put" then
    local x, y = prop("TSODTL_X8_O1_X"), prop("TSODTL_X8_O1_Y")
    if x == nil then emit("x8", "part", "meet", "err", "no_O1_plot") return end
    scout = UnitManager.InitUnit(pid, "UNIT_SCOUT", x, y)
    if scout ~= nil then Game:SetProperty("TSODTL_X8_SCOUT", scout:GetID()) end
end
local d, dBack = Players[pid]:GetDiplomacy(), Players[opp]:GetDiplomacy()
emit("x8", "part", "meet", "cmd", cmd, "hasMet", call(d, "HasMet", opp), "hasMetBack", call(dBack, "HasMet", pid), "atWar", call(d, "IsAtWarWith", opp),
    "scout", scout and scout:GetID())
