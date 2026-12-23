-- T41 visibility: PlayerDiplomacy:SetVisibilityOn / GetVisibilityOn as the shipped script uses them for "+1 diplomatic visibility on every nation that hosts a branch"
-- (Silver Empire's Sorindel precedent). Checks that the raised level reads back, survives a turn change, and can be put back.
-- State: GameCore_Tuner. Status: probe, not yet run in game.
-- Precondition: the local player has met the other player. Game properties: TSODTL_ANDAR_A (default local), TSODTL_ANDAR_D (default first other major),
--   TSODTL_ANDAR_STAGE: set (default; reads, adds 1, reads) | read (only reads) | undo (puts the level back to the one stored by set).
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/andar_visibility.lua --timeout 30
--      then one turn later with stage read (rite_endturn.lua passes the turn).
-- Judge: stage set shows after = before + 1 (or the level stays at the cap and capped=true). stage read one turn later shows the same level: the shipped script then sets it once
--   and keeps it; a level that fell back to before = the engine recomputes it at the turn change, the shipped script already sets it again every turn from its own record
--   (KEY_VIS), so the result decides only whether the "kept" or the "reapplied" path runs. stage undo returns to before.
-- Output: TSODTL_PROBE avis part=level stage=.. a=.. d=.. before=.. after=.. stored=.. capped=.. turn=..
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
local function setProp(key, value) return pcall(function() Game:SetProperty(key, value) end) end

local ID = "avis"
local stage = prop("TSODTL_ANDAR_STAGE") or "set"
local A = prop("TSODTL_ANDAR_A") or Game.GetLocalPlayer()
local D = prop("TSODTL_ANDAR_D")
if D == nil then
    local ok, majors = pcall(PlayerManager.GetAliveMajorIDs)
    if ok and type(majors) == "table" then for _, i in ipairs(majors) do if i ~= A then D = i break end end end
end
if A == nil or D == nil or Players[A] == nil then emit(ID, "part", "level", "err", "players") return end
local diplomacy = Players[A]:GetDiplomacy()
local okR, now = pcall(function() return diplomacy:GetVisibilityOn(D) end)
if not okR then emit(ID, "part", "level", "stage", stage, "err", "GetVisibilityOn_failed") return end
local key = "TSODTL_ANDAR_VIS_BEFORE_" .. A .. "_" .. D
if stage == "set" then
    setProp(key, now)
    local okS, err = pcall(function() diplomacy:SetVisibilityOn(D, now + 1) end)
    local after = diplomacy:GetVisibilityOn(D)
    emit(ID, "part", "level", "stage", stage, "a", A, "d", D, "before", now, "after", after, "set", okS, "err", okS and "none" or tostring(err):sub(1, 60),
        "capped", after == now, "turn", Game.GetCurrentGameTurn())
elseif stage == "undo" then
    local before = prop(key)
    local okS = before ~= nil and pcall(function() diplomacy:SetVisibilityOn(D, before) end)
    emit(ID, "part", "level", "stage", stage, "a", A, "d", D, "stored", before, "after", diplomacy:GetVisibilityOn(D), "set", okS, "turn", Game.GetCurrentGameTurn())
else
    emit(ID, "part", "level", "stage", stage, "a", A, "d", D, "stored", prop(key), "after", now, "turn", Game.GetCurrentGameTurn())
end
