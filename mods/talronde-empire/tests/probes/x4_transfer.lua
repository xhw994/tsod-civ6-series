-- X4 city transfer (GUARDED): hands city B of the local player to the foreign player of x4_setup.lua, to see ui_event CityTransfered / CityRemovedFromMap /
-- CityAddedToMap and the listener's recount. State: GameCore_Tuner. Status: probe, not yet run in game.
-- Risk: CityManager.TransferCity with BY_CONQUEST returned no error and then raised EXCEPTION_ACCESS_VIOLATION (vendor/civ6-modding-suite/domains/test/congress-vote-setup.md); BY_GIFT is untested. The script does nothing
-- unless Game property TSODTL_X4_ALLOW_TRANSFER = 1, so save first (x4_save.lua) and run it last. Mode: TSODTL_X4_TRANSFER_MODE "GIFT" (default) or "CONQUEST".
-- Run: tuner_client.py run GameCore_Tuner -e 'Game:SetProperty("TSODTL_X4_ALLOW_TRANSFER", 1)'
--      python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x4_transfer.lua --timeout 30
-- Judge: part=transfer ok=true; the listener prints ui_event for the transfer events it can subscribe, then ui_count for the city under its new owner
--   (owner changed, local=false) and ui_send for it. A city change with no ui_event row = a gap that the turn-start full recount covers.
-- Output: TSODTL_PROBE x4 part=transfer mode=.. city=.. from=.. to=.. ok=.. err=..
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
local idB, toOwner = prop("TSODTL_X4_B"), prop("TSODTL_X4_FO")
local mode = prop("TSODTL_X4_TRANSFER_MODE") or "GIFT"
if (prop("TSODTL_X4_ALLOW_TRANSFER") or 0) ~= 1 then
    emit("x4", "part", "transfer", "ok", false, "err", "guard_not_set")
elseif idB == nil or toOwner == nil then
    emit("x4", "part", "transfer", "ok", false, "err", "run_x4_setup_first")
else
    local city = Players[pid]:GetCities():FindID(idB)
    if city == nil then
        emit("x4", "part", "transfer", "ok", false, "err", "city_missing", "city", idB)
    else
        local kind = mode == "CONQUEST" and CityTransferTypes.BY_CONQUEST or CityTransferTypes.BY_GIFT
        local ok, err = pcall(CityManager.TransferCity, city, toOwner, kind)
        emit("x4", "part", "transfer", "mode", mode, "city", idB, "from", pid, "to", toOwner, "ok", ok, "err", ok and "none" or tostring(err):sub(1, 60))
    end
end
