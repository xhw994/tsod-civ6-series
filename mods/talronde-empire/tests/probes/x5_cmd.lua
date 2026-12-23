-- X5 command to the launch-button Context (ui/TsoDTL_MithrilProbe_Launch.lua, polls once a second). State: GameCore_Tuner. Status: probe, not yet run in game.
-- Game properties: TSODTL_X5_CMD (raised by one here), TSODTL_X5_CMD_KIND: 1 print state, 2 click the button (open or close the panel), 3 close the panel,
-- 4 place again, 5 print the stack layout. TSODTL_X5_MODE: unset or 0 = LaunchBar ButtonStack, 1 = independent button in /InGame/HUD (set it before kind 4).
-- Run: tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X5_CMD_KIND", 2)'
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x5_cmd.lua --timeout 30
-- Judge: within two seconds Lua.log shows part=state (kind 1), part=click open=true (kind 2) or part=layout rows (kind 5); the criteria are in RUN.txt section X5.
-- Output: TSODTL_PROBE x5 part=cmd cmd=.. kind=.. mode=..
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

local n = (prop("TSODTL_X5_CMD") or 0) + 1
setProp("TSODTL_X5_CMD", n)
emit("x5", "part", "cmd", "cmd", n, "kind", prop("TSODTL_X5_CMD_KIND") or 1, "mode", prop("TSODTL_X5_MODE") or 0)
