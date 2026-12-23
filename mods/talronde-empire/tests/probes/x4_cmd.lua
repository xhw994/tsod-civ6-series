-- X4 command to the UI listener: asks ui/TsoDTL_MithrilProbe_Listen.lua (poll once a second) for a recount. State: GameCore_Tuner.
-- Status: probe, not yet run in game. The tuner InGame state cannot be relied on to raise LuaEvents into a mod Context, so the request travels as Game
-- properties: TSODTL_MP_CMD (raised by one here) and TSODTL_MP_CMD_KIND (1 recount and send the changed cities, 2 send every city, 3 print only).
-- Set the kind first when it is not 1, for example tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_MP_CMD_KIND", 2)'.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x4_cmd.lua --timeout 30
-- Judge: within two seconds Lua.log shows part=ui_summary reason=cmd<kind> (and ui_send rows for kinds 1 and 2). No row = the listener did not load
--   or does not run its update: look for part=ui_listen loaded and for UI errors in Lua.log.
-- Output: TSODTL_PROBE x4 part=cmd cmd=.. kind=..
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

local n = (prop("TSODTL_MP_CMD") or 0) + 1
setProp("TSODTL_MP_CMD", n)
emit("x4", "part", "cmd", "cmd", n, "kind", prop("TSODTL_MP_CMD_KIND") or 1)
