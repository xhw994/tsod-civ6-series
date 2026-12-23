-- X8 T33 steps (#73, impl-plan 4.3 probe 2, T33): no dragon form on foreign land unless the owner is at war; the human form may enter foreign land at
-- peace and is not expelled like a military unit. State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: x8_world.lua ran with at least one border pair (O1 outside, I1 inside the opponent's border; pairs 2 and 3 are used when present, else pair 1),
--   the two players at peace, TSODTalrondeDragonProbe enabled. One command per run in Game property TSODTL_X8_CMD:
--   rule   the gate of a dragon-form switch on five kinds of plot (own free land, neutral, opponent land, city-state land, own city), read from Gameplay only.
--   units  makes the three T33 units on the outside plots: E = envoy-type unit with the envoy-form ability (human form, route A), M = dragon-type unit with
--          no ability (military control), B = dragon-type unit with the envoy-form ability (route B in human state). Ids go to TSODTL_X8_T33_E / _M / _B.
--   place  puts every unit on the inside plot of its pair with UnitManager.PlaceUnit (the entry the engine rules would otherwise refuse). The turn then
--          passes (the drive does it), and `after` shows who is still there. x8_ui.lua enter does the same with a real MOVE_TO request.
--   entered records which units stand on their inside plot right now (after x8_ui.lua enter, before the turn passes); `place` records it itself.
--   after  alive / position / owner of each unit and the verdict expelled=true|false|never_entered (never_entered: the unit was not inside before the turn
--          passed, so the move was refused); the military control shows whether the engine expels at all.
--   clear  removes the three units.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/x8_t33.lua --timeout 60
--   after setting the command (drive/t33_drive.sh does all of it).
-- Judge: T33 passes when part=rule gives forbid=false at war and forbid=true for the opponent plot at peace, and in part=after the human-form units (E, B) show
--   expelled=false while M (military control) shows expelled=true. M expelled=false means the engine does not expel at peace and the expulsion half of T33
--   cannot be proven by this setup (report it as such). Unreadable diplomacy fields print nomethod / ERR; x8_ui.lua diplo prints the UI-only ones.
-- Output: TSODTL_PROBE x8 part=rule|units|place|after|clear ... (key=value)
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

local PREFIX = "UNIT_TSOD_TALRONDE_DRAGON_PROBE_"
local FORM_ENVOY = "ABILITY_TSOD_TALRONDE_DRAGON_PROBE_FORM_ENVOY"
local cmd, pid, opp = prop("TSODTL_X8_CMD"), prop("TSODTL_X8_PID"), prop("TSODTL_X8_OPP")
if pid == nil or opp == nil then emit("x8", "part", "t33", "cmd", cmd, "err", "run_x8_world_first") return end
local player = Players[pid]
local diplo = player:GetDiplomacy()

local function plotOf(label)
    local x, y = prop("TSODTL_X8_" .. label .. "_X"), prop("TSODTL_X8_" .. label .. "_Y")
    if x == nil or y == nil then return nil end
    return Map.GetPlot(x, y)
end
-- the dragon-form gate: owner is another player, not at war with us, and not barbarian
local function gate(plot)
    local owner = plot:GetOwner()
    if owner == nil or owner < 0 or owner == pid then return false, "none", owner, false end
    local o = Players[owner]
    local kind = (o ~= nil and o:IsBarbarian()) and "barbarian" or ((o ~= nil and o:IsMajor()) and "major" or "minor")
    local atWar = call(diplo, "IsAtWarWith", owner) == true
    return (not atWar) and kind ~= "barbarian", kind, owner, atWar
end
-- a diplomacy read about the plot owner; "n/a" when the plot has no foreign owner (written without and/or, a false result must stay false)
local function about(owner, name)
    if owner < 0 or owner == pid then return "n/a" end
    return call(diplo, name, owner)
end
local function unitById(id) return id ~= nil and player:GetUnits():FindID(id) or nil end
local KINDS = { { "E", "ENVOY", false, "T33_E", "I1" }, { "M", "DRAGON", false, "T33_M", "I2" }, { "B", "DRAGON", true, "T33_B", "I3" } }

if cmd == "rule" then
    local cap = player:GetCities():GetCapitalCity()
    local list = { { "own_free", plotOf("A") }, { "neutral", plotOf("NEUTRAL") }, { "opponent", plotOf("I1") }, { "minor", plotOf("MINOR") },
        { "own_city", cap and Map.GetPlot(cap:GetX(), cap:GetY()) } }
    for _, e in ipairs(list) do
        if e[2] == nil then
            emit("x8", "part", "rule", "plot", e[1], "note", "no_such_plot_in_this_game")
        else
            local forbid, kind, owner, atWar = gate(e[2])
            emit("x8", "part", "rule", "plot", e[1], "x", e[2]:GetX(), "y", e[2]:GetY(), "owner", owner, "ownerKind", kind, "atWar", atWar,
                "isOwned", call(e[2], "IsOwned"), "hasMet", about(owner, "HasMet"), "forbid", forbid,
                "openBorders", about(owner, "HasOpenBordersFrom"), "embassy", about(owner, "HasEmbassyAt"))
        end
    end

elseif cmd == "units" then
    for i, k in ipairs(KINDS) do
        local plot = plotOf("O" .. i) or plotOf("O1")
        if plot == nil then emit("x8", "part", "units", "unit", k[1], "err", "no_border_pair") return end
        local u = UnitManager.InitUnit(pid, PREFIX .. k[2], plot:GetX(), plot:GetY())
        if u ~= nil and (u:GetX() ~= plot:GetX() or u:GetY() ~= plot:GetY()) then UnitManager.Kill(u) u = nil end
        if u == nil then
            emit("x8", "part", "units", "unit", k[1], "placed", false, "x", plot:GetX(), "y", plot:GetY())
        else
            if k[3] or k[1] == "E" then
                local ab = u:GetAbility()
                if ab:GetAbilityCount(FORM_ENVOY) == 0 then ab:ChangeAbilityCount(FORM_ENVOY, 1) end
            end
            setProp("TSODTL_X8_" .. k[4], u:GetID())
            emit("x8", "part", "units", "unit", k[1], "type", k[2], "placed", true, "id", u:GetID(), "x", u:GetX(), "y", u:GetY(), "owner", plot:GetOwner(),
                "combat", u:GetCombat(), "moves", u:GetMovesRemaining(), "formEnvoy", u:GetAbility():GetAbilityCount(FORM_ENVOY))
        end
    end

elseif cmd == "place" then
    for i, k in ipairs(KINDS) do
        local u = unitById(prop("TSODTL_X8_" .. k[4]))
        local inside = plotOf("I" .. i) or plotOf("I1")
        if u == nil or inside == nil then
            emit("x8", "part", "place", "unit", k[1], "err", "no_unit_or_plot")
        else
            local ok, err = pcall(UnitManager.PlaceUnit, u, inside:GetX(), inside:GetY())
            setProp("TSODTL_X8_" .. k[4] .. "_IN", (u:GetX() == inside:GetX() and u:GetY() == inside:GetY()) and 1 or 0)
            emit("x8", "part", "place", "unit", k[1], "call", ok and "ok" or "ERR", "err", ok and "none" or tostring(err):sub(1, 60), "x", u:GetX(), "y", u:GetY(),
                "targetX", inside:GetX(), "targetY", inside:GetY(), "onTarget", u:GetX() == inside:GetX() and u:GetY() == inside:GetY(), "owner", inside:GetOwner())
        end
    end

elseif cmd == "entered" then
    for i, k in ipairs(KINDS) do
        local u = unitById(prop("TSODTL_X8_" .. k[4]))
        local inside = plotOf("I" .. i) or plotOf("I1")
        local on = u ~= nil and inside ~= nil and u:GetX() == inside:GetX() and u:GetY() == inside:GetY()
        setProp("TSODTL_X8_" .. k[4] .. "_IN", on and 1 or 0)
        emit("x8", "part", "entered", "unit", k[1], "inside", on, "x", u and u:GetX(), "y", u and u:GetY(), "moves", u and u:GetMovesRemaining())
    end

elseif cmd == "after" then
    for i, k in ipairs(KINDS) do
        local id = prop("TSODTL_X8_" .. k[4])
        local u = unitById(id)
        local inside = plotOf("I" .. i) or plotOf("I1")
        if id == nil then
            emit("x8", "part", "after", "unit", k[1], "err", "no_unit")
        elseif u == nil then
            emit("x8", "part", "after", "unit", k[1], "alive", false, "expelled", "unit_gone")
        else
            local plot = Map.GetPlot(u:GetX(), u:GetY())
            local stays = inside ~= nil and u:GetX() == inside:GetX() and u:GetY() == inside:GetY()
            local verdict = prop("TSODTL_X8_" .. k[4] .. "_IN") == 1 and not stays
            if prop("TSODTL_X8_" .. k[4] .. "_IN") ~= 1 and not stays then verdict = "never_entered" end
            emit("x8", "part", "after", "unit", k[1], "alive", true, "x", u:GetX(), "y", u:GetY(), "owner", plot and plot:GetOwner(), "insideForeign", plot and plot:GetOwner() == opp,
                "expelled", verdict, "atWar", call(diplo, "IsAtWarWith", opp), "turn", Game.GetCurrentGameTurn())
        end
    end

elseif cmd == "clear" then
    for _, k in ipairs(KINDS) do
        local u = unitById(prop("TSODTL_X8_" .. k[4]))
        if u ~= nil then UnitManager.Kill(u) end
        setProp("TSODTL_X8_" .. k[4], nil)
    end
    emit("x8", "part", "clear", "ok", true)

else
    emit("x8", "part", "t33", "err", "unknown_cmd", "cmd", cmd)
end
