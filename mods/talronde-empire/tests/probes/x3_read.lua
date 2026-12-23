-- X3 UI reader: the displayed names of a player's cities in creation order. State: InGame.
-- Precondition: x3_found.lua ran. Game property TSODTL_X3_PLAYER names the player (default the local player); the UI can read the
-- cities of other players only while they are visible, so a missing row is not a pool result.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x3_read.lua --timeout 30
-- Output: TSODTL_PROBE x3 part=ui n=.. city=.. tag=.. text=..   (text is Locale.Lookup of the raw name, spaces shown as _)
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

local pid = prop("TSODTL_X3_PLAYER") or Game.GetLocalPlayer()
local list = {}
for _, c in Players[pid]:GetCities():Members() do list[#list + 1] = c end
table.sort(list, function(a, b) return a:GetID() < b:GetID() end)
for i, c in ipairs(list) do
    local raw = c:GetName()
    emit("x3", "part", "ui", "n", i, "city", c:GetID(), "tag", raw, "text", Locale.Lookup(raw))
end
emit("x3", "part", "ui_done", "player", pid, "cities", #list)
