-- T42 war and peace step: makes the debtor declare war on Andar's stand-in (the default), Andar declare on the debtor, or the two make peace, through the Gameplay diplomacy
-- object (the same call the scenarios use). Prints the war state before and after.
-- State: GameCore_Tuner. Status: probe, not yet run in game. Precondition: the loan is enacted (andar_x11_propose.lua accept, or the diplomacy screen) and the ledger shows count=1.
-- Game properties: TSODTL_ANDAR_STEP  debtor_war (default: the debtor declares war on Andar) | andar_war | peace
--   TSODTL_ANDAR_A (default local player), TSODTL_ANDAR_D (default the first other major).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_war_step.lua --timeout 30
-- Judge: part=war ok=true and atWarAfter=true (declare steps) or false (peace). Peace may be refused for a minimum number of war turns (canPeace=false): then pass turns first.
--   The event DiplomacyDeclareWar(first, second) must show up in andar_x11_listen.lua with the first argument the declarer; andar_ledger_read.lua then shows state=1.
-- Output: TSODTL_PROBE awar part=war step=.. a=.. d=.. atWarBefore=.. ok=.. atWarAfter=.. canPeace=.. err=..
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
local function prop(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end

local ID = "awar"
local step = prop("TSODTL_ANDAR_STEP") or "debtor_war"
local A = prop("TSODTL_ANDAR_A") or Game.GetLocalPlayer()
local D = prop("TSODTL_ANDAR_D")
if D == nil then
    local ok, majors = pcall(PlayerManager.GetAliveMajorIDs)
    if ok and type(majors) == "table" then for _, i in ipairs(majors) do if i ~= A then D = i break end end end
end
if A == nil or D == nil or Players[A] == nil or Players[D] == nil then emit(ID, "part", "war", "step", step, "err", "players") return end
local dA, dD = Players[A]:GetDiplomacy(), Players[D]:GetDiplomacy()
local before = dA:IsAtWarWith(D)
local ok, err = true, "none"
if step == "debtor_war" then
    ok, err = pcall(function() dD:DeclareWarOn(A, WarTypes.FORMAL_WAR, true) end)
elseif step == "andar_war" then
    ok, err = pcall(function() dA:DeclareWarOn(D, WarTypes.FORMAL_WAR, true) end)
elseif step == "peace" then
    ok, err = pcall(function() dA:MakePeaceWith(D) end)
else
    ok, err = false, "unknown_step"
end
local okC, canPeace = pcall(function() return dA:CanMakePeaceWith(D) end)
emit(ID, "part", "war", "step", step, "a", A, "d", D, "turn", Game.GetCurrentGameTurn(), "atWarBefore", before, "ok", ok, "atWarAfter", dA:IsAtWarWith(D),
    "canPeace", okC and canPeace or "nomethod", "err", ok and "none" or tostring(err):sub(1, 60))
