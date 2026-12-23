-- X5 independent read of the official LaunchBar: the stack width, the three backing widths and the children of ButtonStack with their screen position,
-- from the tuner's own InGame context (not from the probe Context), so the result does not depend on the probe's own bookkeeping. State: InGame.
-- Status: probe, not yet run in game. Precondition: the harness is enabled and a game is running; run it once before and once after the probe button is placed
-- (the placement happens about a second after the game view is ready) and once after a turn change (the official RealizeBacking runs again).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame mods/talronde-empire/tests/probes/x5_read.lua --timeout 30
-- Judge: part=bar backing >= stack + 116 (the backing covers the stack with our button in it); in the part=child rows the entry id LedgerButton comes after
--   ReligionButton and GreatWorksButton (screenX increasing; ids as in the official LaunchBar.xml) and is not hidden. nomethod / noobj in a field means the
--   tuner context cannot read it: use the probe's own part=place, part=resize and part=layout rows and the screenshot instead.
-- Output: TSODTL_PROBE x5 part=bar stack=.. backing=.. tile=.. shadow=.. children=..   part=child index=.. id=.. found=.. hidden=.. sizeX=.. screenX=..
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
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local function look(path)
    if ContextPtr == nil then return nil end
    local ok, c = pcall(function() return ContextPtr:LookUpControl(path) end)
    if ok then return c end
end
local stack = look("/InGame/LaunchBar/ButtonStack")
emit("x5", "part", "bar", "stack", call(stack, "GetSizeX"), "backing", call(look("/InGame/LaunchBar/LaunchBacking"), "GetSizeX"),
    "tile", call(look("/InGame/LaunchBar/LaunchBackingTile"), "GetSizeX"), "shadow", call(look("/InGame/LaunchBar/LaunchBarDropShadow"), "GetSizeX"),
    "children", call(stack, "GetNumChildren"), "turn", Game.GetCurrentGameTurn())
-- the tuner context cannot enumerate the stack children (GetChildByIndex does not exist), so the known ids are looked up one by one;
-- a button moved with ChangeParent answers under its own Context path (ours) or the LaunchBar paths (official ones)
local ids = { "ScienceButton", "CultureButton", "GovernmentButton", "ReligionButton", "GreatPeopleButton", "GreatWorksButton", "LedgerButton" }
for i, id in ipairs(ids) do
    local child = look("/InGame/LaunchBar/ButtonStack/" .. id) or look("/InGame/LaunchBar/" .. id) or look("/InGame/TsoDTL_MithrilProbe_Launch/" .. id)
    emit("x5", "part", "child", "index", i, "id", id, "found", child ~= nil, "hidden", call(child, "IsHidden"), "sizeX", call(child, "GetSizeX"),
        "screenX", call(child, "GetScreenOffset"))
end
