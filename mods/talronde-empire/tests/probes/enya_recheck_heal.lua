-- Enya recheck of the shield heal (#77): two damaged warriors, one inside Enya's borders and one on neutral land. State: GameCore_Tuner.
-- Status: probe, not yet run in game.
-- Precondition: a running game with the shipped mod, seat 0 = LEADER_TSOD_TALRONDE_ENYA, capitals founded.
-- Run: drive/common.sh probe (tests/enya_harness/drive/recheck_drive.sh puts "local RT = { cmd=.. }" in front of the file).
-- Commands:
--   world     the alive majors with their leaders
--   make      a warrior with 60 damage on each of the two plots; their ids are kept in Game properties TSODTL_ERK_OWN and TSODTL_ERK_OUT
--   read      their damage now
--   subjects  the game's own count of the heal modifier's subjects
-- Judge: a unit does not heal at the first turn start after it is created; the difference of two later turn starts is the heal per turn:
--   15 (official own territory) + 10 inside the borders, 10 (official neutral territory) outside.
-- Output: TSODTL_PROBE erk part=.. k=v ...; every command ends with "part=done cmd=.. ok=.. why=..".
local P = RT or {}
local TAG = "TSODTL_PROBE erk"
local function emit(part, ...)
    local parts, a = { "part=" .. part }, { ... }
    for i = 1, select("#", ...), 2 do parts[#parts + 1] = a[i] .. "=" .. (tostring(a[i + 1]):gsub("[ \t\r\n]", "_")) end
    print(TAG .. " " .. table.concat(parts, " "))
end
local function done(ok, why) emit("done", "cmd", P.cmd, "ok", ok, "why", why or "none") end

local PID = 0
local DAMAGE = 60
local ROLES = { "own", "out" }
local function free(plot)
    return plot ~= nil and not plot:IsWater() and not plot:IsMountain() and not plot:IsImpassable() and not plot:IsCity() and plot:GetUnitCount() == 0
end

if P.cmd == "world" then
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        emit("player", "id", p:GetID(), "leader", PlayerConfigurations[p:GetID()]:GetLeaderTypeName())
    end
    done(true)
elseif P.cmd == "make" then
    local capital = Players[PID]:GetCities():GetCapitalCity()
    if capital == nil then done(false, "no_capital") return end
    local cx, cy = capital:GetX(), capital:GetY()
    local spots = {}
    local width, height = Map.GetGridSize()
    for y = 0, height - 1 do
        for x = 0, width - 1 do
            local plot = Map.GetPlot(x, y)
            if free(plot) then
                local distance = Map.GetPlotDistance(cx, cy, x, y)
                if spots.own == nil and plot:GetOwner() == PID and distance <= 2 then spots.own = plot end
                if spots.out == nil and plot:GetOwner() == -1 and distance >= 4 and distance <= 8 then
                    local alone = true
                    for dx = -2, 2 do
                        for dy = -2, 2 do
                            local near = Map.GetPlotXYWithRangeCheck(x, y, dx, dy, 2)
                            if near ~= nil and near:GetUnitCount() > 0 then alone = false end
                        end
                    end
                    if alone then spots.out = plot end
                end
            end
        end
    end
    for _, role in ipairs(ROLES) do
        local plot = spots[role]
        if plot == nil then done(false, "no_plot_for_" .. role) return end
        local unit = UnitManager.InitUnit(PID, "UNIT_WARRIOR", plot:GetX(), plot:GetY())
        if unit == nil then done(false, "no_unit_for_" .. role) return end
        unit:SetDamage(DAMAGE)
        Game:SetProperty("TSODTL_ERK_" .. role:upper(), unit:GetID())
        emit("unit", "role", role, "damage", unit:GetDamage(), "x", unit:GetX(), "y", unit:GetY(), "owner", plot:GetOwner(),
            "ability", unit:GetAbility():GetAbilityCount("ABILITY_TSOD_TALRONDE_ENYA_GREAT_SHIELD"), "turn", Game.GetCurrentGameTurn())
    end
    done(true)
elseif P.cmd == "read" then
    for _, role in ipairs(ROLES) do
        local unit = Players[PID]:GetUnits():FindID(Game:GetProperty("TSODTL_ERK_" .. role:upper()) or -1)
        if unit == nil then done(false, "unit_gone_" .. role) return end
        emit("unit", "role", role, "damage", unit:GetDamage(), "x", unit:GetX(), "y", unit:GetY(), "owner", Map.GetPlot(unit:GetX(), unit:GetY()):GetOwner(),
            "turn", Game.GetCurrentGameTurn())
    end
    done(true)
elseif P.cmd == "subjects" then
    for _, handle in ipairs(GameEffects.GetModifiers()) do
        local definition = GameEffects.GetModifierDefinition(handle)
        if definition ~= nil and definition.Id == "TSOD_TALRONDE_ENYA_SHIELD_HEAL" then
            emit("modifier", "active", GameEffects.GetModifierActive(handle), "subjects", GameEffects.GetModifierSubjectCount(handle))
        end
    end
    done(true)
else
    done(false, "unknown_command")
end
