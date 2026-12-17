-- Heragor Gameplay probe: X12 rocket launch (both routes), T14 population science, T44 space ladder (#76, impl-plan 4.3 X12, 5.2 T14, T44). State: GameCore_Tuner.
-- Status: probe, not yet run in game. Written to the engine facts of test-log round 8 (a real BUILD enqueue, then CityBuildQueue:FinishProgress, fires CityProjectCompleted).
-- Precondition: a running game with the harness mod TSODTalrondeHeragorProbe enabled and the capital of the player founded (drive/start_game.sh). One command per call:
--   Game property TSODTL_HERAGOR_CMD (default "prep"); the other parameters are Game properties as well, all optional:
--     TSODTL_HERAGOR_PID      player id (default: the local player)
--     TSODTL_HERAGOR_PROJECT  project type for current / finish / addprogress (default PROJECT_LAUNCH_EARTH_SATELLITE)
--     TSODTL_HERAGOR_TECHS    comma list for tech (default TECH_ROCKETRY)
--     TSODTL_HERAGOR_FORM     spaceport: both (default) | CreateDistrict | CreateIncompleteDistrict | none (only list the sites)
--     TSODTL_HERAGOR_ALLOW    modifier for allow (default TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_LAUNCH; the shipped one is TSOD_TALRONDE_HERAGOR_LAUNCH_ALLOW)
--     TSODTL_HERAGOR_RUNGS    comma list of ladder rungs for rung (default 1); TSODTL_HERAGOR_PREFIX the modifier prefix (default TSOD_TALRONDE_HERAGOR_PROBE_SPACE_,
--                             the shipped one is TSOD_TALRONDE_HERAGOR_SPACE_)
--     TSODTL_HERAGOR_POP      pop: the capital's population to reach     TSODTL_HERAGOR_EGGS  rite: the sacrificed eggs (default 5)
--     TSODTL_HERAGOR_TIER     tier: how many science tiers to switch on
-- Commands (each prints TSODTL_PROBE hx12 part=<command> ...):
--   prep        the player, leader, capital, population, revealed plots, techs and which data is loaded (probe, shipped)
--   tech        SetTech for the listed techs (default Rocketry, the prerequisite of the Earth Satellite project)
--   allow       attaches the unlock modifier of the proxy project (route 1)
--   reveal      attaches the map reveal modifier and counts the revealed plots before and after, at once
--   spaceport   route 2 placement: sites by ring from the capital (CanHaveDistrict), then CreateDistrict and CreateIncompleteDistrict with (district index, plot index, 100)
--               exactly as Scripts/TsoDTL_Heragor.lua calls them; reports HasDistrict, the plot's district type and whether the district counts as complete
--   current     for every city: CurrentlyBuilding raw value and type, whether it equals the project's type name, index and hash, GetTurnsLeft
--   finish      CityBuildQueue:FinishProgress in the city whose current production is the project (else the capital); registers a CityProjectCompleted listener once
--   addprogress CityBuildQueue:AddProgress with several argument forms (informational: whether a project that is not queued can be advanced)
--   basebuff    flat +200 production and +200 science in the capital (one percent is then 2 points); once per game
--   rung        attaches the listed ladder rungs to the player; reads what the game then reports for the capital
--   pop         sets the capital's population (ChangePopulation) and reads science and production
--   tier        writes the science tier plot properties TSOD_TALRONDE_HERAGOR_SCI_1..10 on every City Center plot of the player for N tiers (TSODTL_HERAGOR_TIER, 0 to 10) and reads
--               the capital's science and production at once (the shipped script rewrites the properties at the next turn start from the population; needs the shipped mod and the Heragor leader)
--   yields      capital production and science, player science yield, population
--   rite        sets the player's TSOD_TALRONDE_RITE_STATE to 2 and TSOD_TALRONDE_RITE_SACRIFICE to EGGS, the way a finished ceremony leaves them (the shipped script reacts at the next turn start)
--   props       the shipped Heragor properties of the player and the City Center plot (needs the shipped mod)
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run GameCore_Tuner mods/talronde-empire/tests/probes/heragor_gp.lua --timeout 60
--   (the drive scripts set the properties and call it; see tests/heragor_harness/RUN.txt)
-- Judge: see RUN.txt, section "X12"; per command the fields are listed there.
-- Output: TSODTL_PROBE hx12 part=.. k=v ...
-- helpers repeated in every probe: the tuner sends one file at a time
local TAG = "TSODTL_PROBE"
local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("%s", "_"))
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
local function short(err) return tostring(err):gsub("%s", "_"):sub(1, 70) end

local ID = "hx12"
local P = "TSODTL_HERAGOR_"
local cmd = prop(P .. "CMD") or "prep"
local pid = prop(P .. "PID")
if type(pid) ~= "number" then pid = Game.GetLocalPlayer() end
local player = Players[pid]
if player == nil then emit(ID, "part", cmd, "err", "no_player") return end
local cap = player:GetCities():GetCapitalCity()
if cap == nil then emit(ID, "part", cmd, "err", "no_capital_run_start_game") return end
local PROJECT = prop(P .. "PROJECT") or "PROJECT_LAUNCH_EARTH_SATELLITE"
local project = GameInfo.Projects[PROJECT]
local SPACEPORT = GameInfo.Districts["DISTRICT_SPACEPORT"]
local function list(s, default)
    local out = {}
    -- the engine hands a single-number string such as "2" back as a number
    if type(s) == "number" then s = tostring(math.floor(s)) end
    for item in string.gmatch(type(s) == "string" and s or default, "[^,]+") do out[#out + 1] = item end
    return out
end

-- plots the player's map shows as revealed (the engine counts a revealed plot once the reveal has run)
local function revealed()
    local vis = PlayersVisibility ~= nil and PlayersVisibility[pid] or nil
    local total = Map.GetPlotCount()
    if vis == nil or type(vis.IsRevealed) ~= "function" then return -1, total end
    local n = 0
    for i = 0, total - 1 do
        local ok, r = pcall(vis.IsRevealed, vis, i)
        if ok and r then n = n + 1 end
    end
    return n, total
end
local function matches(raw)
    if raw == nil or project == nil or type(raw) == "string" and raw == "" then return false, false, false end
    return raw == project.ProjectType, raw == project.Index, raw == project.Hash
end
local function currentRaw(city)
    local ok, raw = pcall(function() return city:GetBuildQueue():CurrentlyBuilding() end)
    if not ok then return "ERR" end
    return raw
end
-- does the player own a complete district of the type (the science victory panel needs one)
local function completeDistrict(index)
    local found, anyComplete = 0, false
    local ok = pcall(function()
        for _, d in player:GetDistricts():Members() do
            if d:GetType() == index then
                found = found + 1
                if d:IsComplete() then anyComplete = true end
            end
        end
    end)
    if not ok then return "nomethod", 0 end
    return anyComplete, found
end

if cmd == "prep" then
    local n, total = revealed()
    local rocket = GameInfo.Technologies["TECH_ROCKETRY"]
    emit(ID, "part", "prep", "player", pid, "leader", PlayerConfigurations[pid]:GetLeaderTypeName(), "city", cap:GetID(), "x", cap:GetX(), "y", cap:GetY(),
        "pop", cap:GetPopulation(), "turn", Game.GetCurrentGameTurn(), "revealed", n, "total", total,
        "hasRocketry", rocket == nil and "none" or tostring(player:GetTechs():HasTech(rocket.Index)), "spaceport", (completeDistrict(SPACEPORT.Index)))
    emit(ID, "part", "data", "satellite", GameInfo.Projects["PROJECT_LAUNCH_EARTH_SATELLITE"] ~= nil, "moon", GameInfo.Projects["PROJECT_LAUNCH_MOON_LANDING"] ~= nil,
        "probeLaunch", GameInfo.Projects["PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_LAUNCH"] ~= nil, "probeSpace", GameInfo.Projects["PROJECT_TSOD_TALRONDE_HERAGOR_PROBE_SPACE"] ~= nil,
        "shippedLaunch", GameInfo.Projects["PROJECT_TSOD_TALRONDE_HERAGOR_LAUNCH"] ~= nil, "shippedReveal", GameInfo.Modifiers["TSOD_TALRONDE_HERAGOR_REVEAL_MAP"] ~= nil,
        "satelliteCost", project ~= nil and project.Cost or "none", "satellitePrereqDistrict", project ~= nil and project.PrereqDistrict or "none")
elseif cmd == "tech" then
    for _, name in ipairs(list(prop(P .. "TECHS"), "TECH_ROCKETRY")) do
        local tech = GameInfo.Technologies[name]
        if tech == nil then
            emit(ID, "part", "tech", "tech", name, "err", "unknown")
        else
            local before = player:GetTechs():HasTech(tech.Index)
            local ok, err = pcall(function() player:GetTechs():SetTech(tech.Index, true) end)
            emit(ID, "part", "tech", "tech", name, "before", before, "ok", ok, "after", player:GetTechs():HasTech(tech.Index), "err", ok and "none" or short(err))
        end
    end
elseif cmd == "allow" then
    local id = prop(P .. "ALLOW") or "TSOD_TALRONDE_HERAGOR_PROBE_ALLOW_LAUNCH"
    local ok, err = pcall(function() player:AttachModifierByID(id) end)
    emit(ID, "part", "allow", "modifier", id, "ok", ok, "err", ok and "none" or short(err))
elseif cmd == "reveal" then
    local id = prop(P .. "REVEAL") or "TSOD_TALRONDE_HERAGOR_PROBE_REVEAL"
    local before, total = revealed()
    local ok, err = pcall(function() player:AttachModifierByID(id) end)
    local after = revealed()
    emit(ID, "part", "reveal", "modifier", id, "ok", ok, "err", ok and "none" or short(err), "before", before, "after", after, "total", total, "changed", after > before)
elseif cmd == "spaceport" then
    local form = prop(P .. "FORM") or "both"
    local sites = {}
    for ring = 1, 3 do
        for dy = -ring, ring do
            for dx = -ring, ring do
                if math.max(math.abs(dx), math.abs(dy)) == ring then
                    local plot = Map.GetPlot(cap:GetX() + dx, cap:GetY() + dy)
                    if plot ~= nil and plot:GetOwner() == pid then
                        local ok, allowed = pcall(function() return plot:CanHaveDistrict(SPACEPORT.Index, pid, cap:GetID()) end)
                        if ok and allowed then sites[#sites + 1] = { plot = plot, ring = ring } end
                    end
                end
            end
        end
    end
    emit(ID, "part", "sites", "city", cap:GetID(), "count", #sites, "first", #sites > 0 and (sites[1].plot:GetX() .. "," .. sites[1].plot:GetY()) or "none",
        "ring", #sites > 0 and sites[1].ring or "none", "hasBefore", call(cap:GetDistricts(), "HasDistrict", SPACEPORT.Index))
    if form ~= "none" and #sites > 0 then
        local site = sites[1].plot
        local q = cap:GetBuildQueue()
        local methods = form == "both" and { "CreateDistrict", "CreateIncompleteDistrict" } or { form }
        for _, method in ipairs(methods) do
            local ok, err = pcall(function() q[method](q, SPACEPORT.Index, site:GetIndex(), 100) end)
            local has = call(cap:GetDistricts(), "HasDistrict", SPACEPORT.Index)
            local onPlot = call(site, "GetDistrictType")
            local complete, count = completeDistrict(SPACEPORT.Index)
            emit(ID, "part", "spaceport", "form", method, "ok", ok, "err", ok and "none" or short(err), "x", site:GetX(), "y", site:GetY(), "hasDistrict", has,
                "plotDistrict", onPlot, "expected", SPACEPORT.Index, "districts", count, "complete", complete)
            if has == true or onPlot == SPACEPORT.Index then break end
        end
    end
elseif cmd == "current" then
    if project == nil then emit(ID, "part", "current", "err", "unknown_project") return end
    for _, city in player:GetCities():Members() do
        local raw = currentRaw(city)
        local byName, byIndex, byHash = matches(raw)
        emit(ID, "part", "current", "city", city:GetID(), "raw", raw, "rawType", type(raw), "project", PROJECT, "isName", byName, "isIndex", byIndex, "isHash", byHash,
            "turnsLeft", call(city:GetBuildQueue(), "GetTurnsLeft"), "projectIndex", project.Index, "projectHash", project.Hash)
    end
elseif cmd == "finish" then
    if project == nil then emit(ID, "part", "finish", "err", "unknown_project") return end
    if prop(P .. "LISTENING") == nil then
        setProp(P .. "LISTENING", 1)
        Events.CityProjectCompleted.Add(function(owner, cityID, projectIndex, buildingIndex, x, y, cancelled)
            print(TAG .. " " .. ID .. " part=completed player=" .. tostring(owner) .. " city=" .. tostring(cityID) .. " project=" .. tostring(projectIndex) .. " cancelled=" .. tostring(cancelled))
        end)
    end
    local target = cap
    for _, city in player:GetCities():Members() do
        local byName, byIndex, byHash = matches(currentRaw(city))
        if byName or byIndex or byHash then target = city break end
    end
    local before = currentRaw(target)
    local ok, err = pcall(function() target:GetBuildQueue():FinishProgress() end)
    emit(ID, "part", "finish", "city", target:GetID(), "project", PROJECT, "before", before, "ok", ok, "err", ok and "none" or short(err), "after", currentRaw(target), "turn", Game.GetCurrentGameTurn())
elseif cmd == "addprogress" then
    if project == nil then emit(ID, "part", "addprogress", "err", "unknown_project") return end
    local q = cap:GetBuildQueue()
    local forms = {
        { "index", function() q:AddProgress(project.Index) end },
        { "hash", function() q:AddProgress(project.Hash) end },
        { "index_amount", function() q:AddProgress(project.Index, 10) end },
        { "amount", function() q:AddProgress(10) end },
    }
    for _, f in ipairs(forms) do
        local ok, err = pcall(f[2])
        emit(ID, "part", "addprogress", "form", f[1], "ok", ok, "err", ok and "none" or short(err), "current", currentRaw(cap))
    end
elseif cmd == "basebuff" then
    local flag = P .. "BASEBUFF_" .. cap:GetID()
    if prop(flag) ~= nil then emit(ID, "part", "basebuff", "skipped", true) return end
    setProp(flag, 1)
    for _, id in ipairs({ "TSOD_TALRONDE_HERAGOR_PROBE_BASE_PROD", "TSOD_TALRONDE_HERAGOR_PROBE_BASE_SCI" }) do
        local ok, err = pcall(function() cap:AttachModifierByID(id) end)
        emit(ID, "part", "basebuff", "modifier", id, "ok", ok, "err", ok and "none" or short(err))
    end
    emit(ID, "part", "basebuff", "prod", call(cap, "GetYield", YieldTypes.PRODUCTION), "sci", call(cap, "GetYield", YieldTypes.SCIENCE))
elseif cmd == "rung" then
    local prefix = prop(P .. "PREFIX") or "TSOD_TALRONDE_HERAGOR_PROBE_SPACE_"
    local sum = prop(P .. "RUNGSUM") or 0
    for _, rung in ipairs(list(prop(P .. "RUNGS"), "1")) do
        local ok, err = pcall(function() player:AttachModifierByID(prefix .. rung) end)
        if ok then sum = sum + tonumber(rung) end
        emit(ID, "part", "rung", "modifier", prefix .. rung, "ok", ok, "err", ok and "none" or short(err), "rungSum", sum, "percent", sum * 5)
    end
    setProp(P .. "RUNGSUM", sum)
elseif cmd == "pop" then
    local target = prop(P .. "POP")
    if type(target) ~= "number" then emit(ID, "part", "pop", "err", "no_target") return end
    local before = cap:GetPopulation()
    local ok, err = pcall(function() cap:ChangePopulation(target - before) end)
    emit(ID, "part", "pop", "before", before, "target", target, "after", cap:GetPopulation(), "ok", ok, "err", ok and "none" or short(err),
        "sci", call(cap, "GetYield", YieldTypes.SCIENCE), "prod", call(cap, "GetYield", YieldTypes.PRODUCTION), "playerSci", call(player:GetTechs(), "GetScienceYield"))
elseif cmd == "tier" then
    local n = prop(P .. "TIER")
    if type(n) ~= "number" then emit(ID, "part", "tier", "err", "no_tier") return end
    local before = call(cap, "GetYield", YieldTypes.SCIENCE)
    for _, city in player:GetCities():Members() do
        local plot = Map.GetPlot(city:GetX(), city:GetY())
        for k = 1, 10 do plot:SetProperty("TSOD_TALRONDE_HERAGOR_SCI_" .. k, k <= n and 1 or 0) end
    end
    emit(ID, "part", "tier", "tiers", n, "sciBefore", before, "sci", call(cap, "GetYield", YieldTypes.SCIENCE), "prod", call(cap, "GetYield", YieldTypes.PRODUCTION),
        "playerSci", call(player:GetTechs(), "GetScienceYield"), "pop", cap:GetPopulation())
elseif cmd == "yields" then
    emit(ID, "part", "yields", "pop", cap:GetPopulation(), "sci", call(cap, "GetYield", YieldTypes.SCIENCE), "prod", call(cap, "GetYield", YieldTypes.PRODUCTION),
        "playerSci", call(player:GetTechs(), "GetScienceYield"), "turn", Game.GetCurrentGameTurn())
elseif cmd == "rite" then
    local eggs = prop(P .. "EGGS")
    if type(eggs) ~= "number" then eggs = 5 end
    player:SetProperty("TSOD_TALRONDE_RITE_STATE", 2)
    player:SetProperty("TSOD_TALRONDE_RITE_SACRIFICE", eggs)
    emit(ID, "part", "rite", "state", player:GetProperty("TSOD_TALRONDE_RITE_STATE"), "sacrifice", player:GetProperty("TSOD_TALRONDE_RITE_SACRIFICE"), "turn", Game.GetCurrentGameTurn())
elseif cmd == "props" then
    local plot = Map.GetPlot(cap:GetX(), cap:GetY())
    local tiers = {}
    for n = 1, 10 do tiers[#tiers + 1] = fmt(plot:GetProperty("TSOD_TALRONDE_HERAGOR_SCI_" .. n)) end
    emit(ID, "part", "props", "state", player:GetProperty("TSOD_TALRONDE_RITE_STATE"), "sacrifice", player:GetProperty("TSOD_TALRONDE_RITE_SACRIFICE"),
        "stacks", player:GetProperty("TSOD_TALRONDE_HERAGOR_STACKS"), "space", player:GetProperty("TSOD_TALRONDE_HERAGOR_SPACE"), "launch", player:GetProperty("TSOD_TALRONDE_HERAGOR_LAUNCH"),
        "satellite", player:GetProperty("TSOD_TALRONDE_HERAGOR_SATELLITE"), "launchCity", player:GetProperty("TSOD_TALRONDE_HERAGOR_LAUNCH_CITY"), "tiers", table.concat(tiers, ""))
else
    emit(ID, "part", cmd, "err", "unknown_command")
end
