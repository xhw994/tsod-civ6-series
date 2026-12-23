-- The part of the stand-in that g5_dod.sh needs, loaded by stub_env.lua when STANDIN_G5 is set. It returns the function that extends one probe
-- environment E with the APIs of retest_dod_gp.lua and retest_dod_ui.lua and a simplified mod behaviour. Its state is in W.g5, so saves carry it.
-- It proves no engine behaviour. Faults come through STANDIN_CFG, all named g5*.
local W_, H = 40, 32
local VAULT = "DISTRICT_TSOD_TALRONDE_MITHRIL_VAULT"
local ARENA = "BUILDING_TSOD_TALRONDE_EXTREME_ARENA"
local COA = "PROJECT_TSOD_TALRONDE_COMING_OF_AGE"
local SATELLITE = "PROJECT_LAUNCH_EARTH_SATELLITE"
local SPACE = { [SATELLITE] = { cost = 900 }, PROJECT_LAUNCH_MOON_LANDING = { cost = 1500, after = SATELLITE },
    PROJECT_LAUNCH_MARS_BASE = { cost = 1800, after = "PROJECT_LAUNCH_MOON_LANDING" },
    PROJECT_LAUNCH_EXOPLANET_EXPEDITION = { cost = 2000, after = "PROJECT_LAUNCH_MARS_BASE" },
    PROJECT_ORBITAL_LASER = { cost = 1500, after = "PROJECT_LAUNCH_EXOPLANET_EXPEDITION", repeatable = true } }
local BOSS = "DERANGED_DRAGON"
local ORDEAL = "TSOD_TALRONDE_"   -- barbarian units of these types are the ceremony's monsters and Boss
local WARD, OFFSET = "ABILITY_TSOD_TALRONDE_ORDEAL_WARD", "ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET"
local CONVERSION = "PROMOTION_HEATHEN_CONVERSION"

return function(E, K)
    local CFG = K.cfg
    local function W() return K.world() end
    local function g5()
        local w = W()
        w.g5 = w.g5 or { terrain = {}, relic = {}, advanced = {}, moments = {}, points = 0, lasers = 0, plots = {} }
        return w.g5
    end
    local function leader(pid) return W().players[pid].leader end
    local function isCeremonyLeader(pid)
        if not K.isTalronde(pid) then return false end
        return CFG.g5EnyaCeremony or not leader(pid):find("ENYA", 1, true)
    end
    local function moment(kind) g5().moments[#g5().moments + 1] = { kind = kind, turn = W().turn } end
    local function key(x, y) return x .. "," .. y end
    local function plotProps(x, y)
        g5().plots[key(x, y)] = g5().plots[key(x, y)] or {}
        return g5().plots[key(x, y)]
    end
    local function isEnya(pid) return leader(pid):find("ENYA", 1, true) ~= nil end

    -- ---------------------------------------------------------------- the Discipline card and the apostle ward
    local function holds(pid)
        local p = W().players[pid]
        return p ~= nil and ((p.policies or {}).active == true or p.card == true)
    end
    local function hasOffset(u)
        if CFG.g5NoOffset then return false end
        if CFG.g5OffsetSticky and (W().players[u.owner] or {}).everHeld then return true end
        return holds(u.owner)
    end
    local function ordealBeside(u)
        for _, b in ipairs(K.monsters()) do
            if b.type:find(ORDEAL, 1, true) and K.dist(u.x, u.y, b.x, b.y) <= 1 then return true end
        end
        return false
    end
    local function syncWards()
        for pid = 0, W().majors - 1 do
            for _, u in ipairs(K.unitsOf(pid)) do
                if u.type == "UNIT_APOSTLE" and (u.promotions or {})[CONVERSION] then
                    u.abilities = u.abilities or {}
                    if ordealBeside(u) then u.abilities[WARD] = 1 elseif not CFG.g5WardStuck then u.abilities[WARD] = 0 end
                end
            end
        end
    end

    -- ---------------------------------------------------------------- GameInfo
    local function table_(rows, keyName, base)
        local t = K.gameInfo(rows, keyName)
        for i, row in ipairs(rows) do
            t[row.Hash] = nil
            row.Hash = base + i - 1
            t[row.Hash] = row
        end
        return t
    end
    local function copy(src, keyName, extra, base)
        local rows = {}
        for row in E.GameInfo[src]() do
            local r = {}
            for k, v in pairs(row) do r[k] = v end
            rows[#rows + 1] = r
        end
        for _, r in ipairs(extra) do rows[#rows + 1] = r end
        E.GameInfo[src] = table_(rows, keyName, base)
    end
    copy("Units", "UnitType", { { UnitType = "UNIT_APOSTLE", PromotionClass = "PROMOTION_CLASS_APOSTLE" } }, 1000)
    E.GameInfo.UnitPromotions = table_({ { UnitPromotionType = CONVERSION, PromotionClass = "PROMOTION_CLASS_APOSTLE" } }, "UnitPromotionType", 8900)
    copy("Technologies", "TechnologyType", { { TechnologyType = "TECH_ROCKETRY" }, { TechnologyType = "TECH_SATELLITES" },
        { TechnologyType = "TECH_NANOTECHNOLOGY" }, { TechnologyType = "TECH_SMART_MATERIALS" }, { TechnologyType = "TECH_OFFWORLD_MISSION" } }, 2000)
    copy("Districts", "DistrictType", { { DistrictType = "DISTRICT_COMMERCIAL_HUB" }, { DistrictType = "DISTRICT_ENTERTAINMENT_COMPLEX" },
        { DistrictType = "DISTRICT_SPACEPORT" } }, 3000)
    copy("Buildings", "BuildingType", { { BuildingType = ARENA }, { BuildingType = "BUILDING_ARENA" }, { BuildingType = "BUILDING_PALACE" } }, 4000)
    local projects = {}
    for name, def in pairs(SPACE) do projects[#projects + 1] = { ProjectType = name, Cost = def.cost } end
    table.sort(projects, function(a, b) return a.ProjectType < b.ProjectType end)
    copy("Projects", "ProjectType", projects, 5000)
    copy("Resources", "ResourceType", { { ResourceType = "RESOURCE_ALUMINUM", ResourceClassType = "RESOURCECLASS_STRATEGIC" } }, 6000)
    E.GameInfo.Civics = table_({ { CivicType = "CIVIC_GAMES_RECREATION" }, { CivicType = "CIVIC_CODE_OF_LAWS" } }, "CivicType", 8000)
    E.GameInfo.Terrains = table_({ { TerrainType = "TERRAIN_GRASS" }, { TerrainType = "TERRAIN_SNOW" } }, "TerrainType", 8100)
    E.GameInfo.Policies = table_({ { PolicyType = "POLICY_DISCIPLINE" } }, "PolicyType", 8200)
    E.GameInfo.GovernmentSlots = table_({ { GovernmentSlotType = "SLOT_MILITARY" } }, "GovernmentSlotType", 8300)
    E.GameInfo.Moments = table_({ { MomentType = "MOMENT_BUILDING_CONSTRUCTED_FIRST_UNIQUE" } }, "MomentType", 8400)
    E.GameInfo.UnitOperations = table_({ { OperationType = "UNITOPERATION_CONVERT_BARBARIANS" } }, "OperationType", 8500)
    E.GameInfo.GreatWorks = table_({ { GreatWorkType = "GREATWORK_RELIC_1", GreatWorkObjectType = "GREATWORKOBJECT_RELIC" } }, "GreatWorkType", 8600)
    E.GameInfo.Building_GreatWorks = table_({ { BuildingType = "BUILDING_PALACE" } }, "BuildingType", 8700)
    E.GameInfo.Victories = table_({ { VictoryType = "VICTORY_TECHNOLOGY" } }, "VictoryType", 8800)

    E.YieldTypes = { FOOD = 0, PRODUCTION = 1, GOLD = 2 }
    E.CityOperationResults = { PLOTS = "plots" }
    for k, v in pairs({ PARAM_DISTRICT_TYPE = "district", PARAM_BUILDING_TYPE = "building", PARAM_X = "px", PARAM_Y = "py" }) do E.CityOperationTypes[k] = v end
    for k, v in pairs({ PREVIEW_TEXT_MODIFIER = "mods", PREVIEW_TEXT_PROMOTION = "promos", PREVIEW_TEXT_OPPONENT = "opp", PREVIEW_TEXT_HEALTH = "health",
        PREVIEW_TEXT_DEFENSES = "def", COMBAT_STRENGTH = "str", STRENGTH_MODIFIER = "strmod" }) do E.CombatResultParameters[k] = v end

    -- ---------------------------------------------------------------- production
    local function districtName(index) return E.GameInfo.Districts[index].DistrictType end
    local function itemOfHash(hash)
        for _, name in ipairs({ "Units", "Districts", "Buildings", "Projects" }) do
            local row = E.GameInfo[name][hash]
            if row then return name, row end
        end
    end
    local function cityDistricts(c)
        c.districts = c.districts or {}
        return c.districts
    end
    local function canProduce(c, hash)
        local kind, row = itemOfHash(hash)
        local pid = c.owner
        local techs = W().players[pid].techs
        local civics = W().players[pid].civics or {}
        if kind == "Units" then return not row.PrereqTech or techs[row.PrereqTech] == true end
        local have = cityDistricts(c)
        if kind == "Districts" then
            local name = row.DistrictType
            if have[name] == "complete" then return false end
            if name == VAULT then return K.isTalronde(pid) end
            if name == "DISTRICT_COMMERCIAL_HUB" then return not K.isTalronde(pid) end
            if name == "DISTRICT_ENTERTAINMENT_COMPLEX" then return civics.CIVIC_GAMES_RECREATION == true end
            if name == "DISTRICT_SPACEPORT" then return techs.TECH_ROCKETRY == true end
        elseif kind == "Buildings" then
            if row.BuildingType == ARENA then return K.isTalronde(pid) and have.DISTRICT_ENTERTAINMENT_COMPLEX == "complete" end
            if row.BuildingType == "BUILDING_ARENA" then return not K.isTalronde(pid) and have.DISTRICT_ENTERTAINMENT_COMPLEX == "complete" end
            return true
        elseif kind == "Projects" then
            if row.ProjectType == COA then
                return isCeremonyLeader(pid) and techs.TECH_INDUSTRIALIZATION == true and (K.prop(pid, "RITE_STATE") or 0) == 0
            end
            local def = SPACE[row.ProjectType]
            if def == nil or have.DISTRICT_SPACEPORT ~= "complete" then return false end
            if def.after and (g5().advanced[def.after] or 0) < 1 then return false end
            return def.repeatable or (g5().advanced[row.ProjectType] or 0) < 1
        end
        return false
    end
    local function finishItem(c, name)
        local pid = c.owner
        if name:find("^DISTRICT_") then
            cityDistricts(c)[name] = "complete"
            if name == VAULT then
                W().districts[(c.y + 1) * 100 + c.x] = { type = E.GameInfo.Districts[name].Index, owner = pid }
                K.setp(pid, "BRANCH_SHARES", (K.prop(pid, "BRANCH_SHARES") or 0) + 1)
            end
        elseif name:find("^BUILDING_") then
            c.buildings[E.GameInfo.Buildings[name].Index] = true
        elseif name:find("^PROJECT_") then
            g5().advanced[name] = (g5().advanced[name] or 0) + 1
            if name == "PROJECT_ORBITAL_LASER" then g5().lasers = g5().lasers + 1 end
        end
        c.current = nil
    end

    G5_CITY = function(o, c)
        function o:GetPopulation()
            c.pop = c.pop or (K.cityOf(c.owner) == c and 10 or 1)
            return c.pop
        end
        local function snow() return g5().terrain[key(c.x, c.y)] == E.GameInfo.Terrains.TERRAIN_SNOW.Index end
        local function surplus()
            if c.owner == 0 and snow() then return CFG.g5Starve and -2 or 3 end
            return 8
        end
        function o:GetGrowth()
            return { GetFoodSurplus = function() return surplus() end, GetTurnsUntilStarvation = function() return surplus() < 0 and 3 or -1 end }
        end
        function o:GetYield(kind) return kind == E.YieldTypes.FOOD and surplus() + 2 or 100 end
        function o:GetCulturalIdentity()
            return { GetLoyalty = function() return 100 end, GetLoyaltyPerTurn = function() return CFG.g5Loyalty and -5 or 8 end }
        end
        function o:GetDistricts()
            return { HasDistrict = function(_, index, complete)
                local state = cityDistricts(c)[districtName(index)]
                return state ~= nil and (not complete or state == "complete")
            end }
        end
        function o:GetBuildings()
            local b = {}
            function b:HasBuilding(i)
                if i == E.GameInfo.Buildings.BUILDING_PALACE.Index then return K.cityOf(c.owner) == c end
                return c.buildings[i] == true
            end
            function b:GetNumGreatWorkSlots() return 1 end
            function b:GetGreatWorkInSlot() return g5().relic[c.owner] and 0 or -1 end
            function b:GetGreatWorkTypeFromIndex() return "GREATWORK_RELIC_1" end
            return b
        end
        local base = o.GetBuildQueue
        function o:GetBuildQueue()
            local q = base(o)
            local riteStart = q.FinishProgress
            function q:CanProduce(hash) return canProduce(c, hash) end
            function q:GetCurrentProductionTypeHash()
                if c.current == nil then return 0 end
                for _, name in ipairs({ "Units", "Districts", "Buildings", "Projects" }) do
                    local row = E.GameInfo[name][c.current]
                    if row then return row.Hash end
                end
                return 0
            end
            function q:GetDistrictCost(index) return districtName(index) == VAULT and 27 or 54 end
            function q:GetProjectProgress(index) return (c.progress or {})[E.GameInfo.Projects[index].ProjectType] or 0 end
            function q:GetProjectCost(index) return E.GameInfo.Projects[index].Cost end
            function q:FinishProgress()
                if c.current == COA then
                    local eggs = K.prop(c.owner, "EGGS") or 0
                    riteStart(q)
                    if (K.prop(c.owner, "RITE_STATE") or 0) == 1 then
                        moment("start")
                        K.setp(c.owner, "HERAGOR_SPACE", math.min(20, eggs))
                    end
                elseif c.current then
                    finishItem(c, c.current)
                end
            end
            function q:AddProgress() if c.current then finishItem(c, c.current) end end
            return q
        end
    end

    -- ---------------------------------------------------------------- players
    G5_PLAYER = function(o, pid)
        local p = W().players[pid]
        function o:GetTeam() return pid end
        local cities = o.GetCities
        function o:GetCities()
            local set = cities(o)
            function set:FindID(id)
                for _, city in set:Members() do
                    if city:GetID() == id then return city end
                end
            end
            function set:IsValidFoundLocation() return true end
            function set:GetCount()
                local n = 0
                for _ in set:Members() do n = n + 1 end
                return n
            end
            return set
        end
        local diplomacy = o.GetDiplomacy
        function o:GetDiplomacy()
            local d = diplomacy(o)
            function d:GetVisibilityOn(other)
                if CFG.g5NoVisibility then return 0 end
                for _, c in ipairs(W().cities) do
                    if c.owner == other and c.branch == pid then return 1 end
                end
                return 0
            end
            function d:HasOpenBordersFrom() return false end
            return d
        end
        function o:AttachModifierByID(id)
            if id == "GOODY_CULTURE_GRANT_ONE_RELIC" and not CFG.g5NoRelicSlot then g5().relic[pid] = 1 end
            if id == "TSOD_TALRONDE_DISCIPLINE_GRANT_OFFSET" then p.card, p.everHeld = true, true end
        end
        function o:GetStats()
            local s = {}
            -- the stats value is worked out once a turn; the culture tooltip follows a ledger change at once
            function s:GetTourism()
                local turn = W().turn
                if g5().statTurn ~= turn then g5().statTurn, g5().stat = turn, s:CurrentTourism() end
                return g5().stat
            end
            function s:CurrentTourism()
                local base = g5().branchTurn and not CFG.g5NoTourism and 10 + (W().turn - g5().branchTurn) or 0
                local anchor, pct = K.prop(pid, "ENYA_ANCHOR") or 0, 0
                if anchor > 0 and not CFG.g5NoBranchPct then
                    local props = plotProps((anchor - 1) % W_, math.floor((anchor - 1) / W_))
                    for i = 0, 4 do pct = pct + (props["TSOD_TALRONDE_ENYA_BRANCH_" .. i] or 0) * 2 ^ i end
                end
                return base * (1 + pct / 100)
            end
            function s:GetNumProjectsAdvanced(index) return g5().advanced[E.GameInfo.Projects[index].ProjectType] or 0 end
            function s:GetScienceVictoryPoints() return g5().points end
            function s:GetScienceVictoryPointsTotalNeeded() return 50 end
            function s:GetScienceVictoryPointsPerTurn() return 1 + 2 * g5().lasers end
            return s
        end
        function o:GetTrade() return { GetNumOutgoingRoutes = function() return 0 end } end
        function o:GetCulture()
            p.civics, p.policies = p.civics or {}, p.policies or {}
            local c = {}
            function c:GetProgressingCivic() return 0 end
            function c:HasCivic(i) return p.civics[E.GameInfo.Civics[i].CivicType] == true end
            function c:SetCivic(i, v) p.civics[E.GameInfo.Civics[i].CivicType] = v end
            function c:UnlockPolicy() p.policies.unlocked = true end
            function c:SetCivicCompletedThisTurn() end
            function c:IsPolicyUnlocked() return p.policies.unlocked == true end
            function c:GetNumPolicySlots() return 2 end
            function c:GetSlotType() return 0 end
            function c:GetSlotPolicy(i) return i == 0 and p.policies.active and E.GameInfo.Policies.POLICY_DISCIPLINE.Index or -1 end
            function c:ClearPolicySlot(i) if i == 0 then p.policies.active = false end end
            function c:RequestPolicyChanges(clear, add)
                for _, i in ipairs(clear) do
                    if i == 0 then p.policies.active = false end
                end
                if next(add) ~= nil and p.policies.unlocked and not (CFG.g5NoAIPolicy and pid ~= 0) then p.policies.active, p.everHeld = true, true end
            end
            function c:RequestEnactPolicy() end
            function c:IsPolicyActive() return p.policies.active == true end
            function c:GetTouristsFrom(other) return g5().branchTurn and other == 3 and math.floor((W().turn - g5().branchTurn) / 2) or 0 end
            function c:GetTouristsFromTooltip(other)
                local now = math.floor(o:GetStats():CurrentTourism())
                return "[ICON_Tourism] " .. now .. " now, " .. (other == 3 and "branch tourists " .. c:GetTouristsFrom(3) or "no tourists")
            end
            return c
        end
    end

    -- ---------------------------------------------------------------- plots and map
    local function plotAt(x, y) return E.Map.GetPlot(x, y) end
    G5_PLOT = function(o, x, y)
        function o:GetTerrainType() return g5().terrain[key(x, y)] or 0 end
        function o:GetYield(kind)
            if kind ~= E.YieldTypes.FOOD then return 1 end
            if o:GetTerrainType() == 1 then return o:IsCity() and 2 or 0 end
            return 2
        end
        function o:GetProperty(k) return plotProps(x, y)[k] end
        function o:SetProperty(k, v) plotProps(x, y)[k] = v end
    end
    E.Map.GetPlotCount = function() return W_ * H end
    E.Map.GetPlotByIndex = function(i) return plotAt(i % W_, math.floor(i / W_)) end
    E.TerrainBuilder = { SetTerrainType = function(plot, t) g5().terrain[key(plot:GetX(), plot:GetY())] = t end, SetFeatureType = function() end }
    E.ResourceBuilder = { SetResourceType = function() end }

    -- ---------------------------------------------------------------- units
    G5_UNIT = function(o, u)
        u.abilities, u.promotions = u.abilities or {}, u.promotions or {}
        function o:GetAbility()
            return { GetAbilityCount = function(_, n)
                    if n == OFFSET then return hasOffset(u) and 1 or 0 end
                    return u.abilities[n] or 0
                end,
                ChangeAbilityCount = function(_, n, d) u.abilities[n] = (u.abilities[n] or 0) + d end }
        end
        function o:GetComponentID() return { player = u.owner, id = u.id } end
        function o:GetExperience()
            return { HasPromotion = function(_, index) return u.promotions[E.GameInfo.UnitPromotions[index].UnitPromotionType] == true end,
                SetPromotion = function(_, index)
                    u.promotions[E.GameInfo.UnitPromotions[index].UnitPromotionType] = true
                    u.converts, u.charges = true, u.charges or 3
                end }
        end
        -- the ward hides the flag while it is on the unit
        function o:GetReligion()
            return { SetConvertsBarbarians = function(_, v) u.converts = v end,
                IsConvertsBarbarians = function() return u.converts == true and (CFG.g5NoWard or (u.abilities[WARD] or 0) == 0) end,
                GetSpreadCharges = function() return u.charges or 0 end, ChangeSpreadCharges = function(_, d) u.charges = (u.charges or 0) + d end }
        end
    end
    local convertHash = E.GameInfo.UnitOperations.UNITOPERATION_CONVERT_BARBARIANS.Hash
    local function adjacentBarbarian(u)
        local found
        for _, b in ipairs(K.monsters()) do
            if K.dist(u.x, u.y, b.x, b.y) == 1 and (found == nil or b.type:find(BOSS, 1, true)) then found = b end
        end
        return found
    end
    local canStart, request, command = E.UnitManager.CanStartOperation, E.UnitManager.RequestOperation, E.UnitManager.RequestCommand
    local function canConvert(u)
        return not CFG.g5CannotConvert and u.moves > 0 and (u.charges or 0) > 0 and u.converts == true
            and (CFG.g5NoWard or ((u.abilities or {})[WARD] or 0) == 0) and adjacentBarbarian(u) ~= nil
    end
    E.UnitManager.CanStartOperation = function(o, hash, ...)
        if hash ~= convertHash then return canStart(o, hash, ...) end
        return canConvert(W().units[o:GetID()])
    end
    E.UnitManager.RequestOperation = function(o, hash, params)
        local u = W().units[o:GetID()]
        if hash == E.UnitOperationTypes.MOVE_TO and params[E.UnitOperationTypes.PARAM_MODIFIERS] == nil then
            u.x, u.y, u.moves = params[E.UnitOperationTypes.PARAM_X], params[E.UnitOperationTypes.PARAM_Y], u.moves - 1
            syncWards()
            return
        end
        if hash ~= convertHash then return request(o, hash, params) end
        if not canConvert(u) then return end
        local boss = adjacentBarbarian(u)
        u.moves, u.charges = 0, u.charges - 1
        if CFG.g5NoTakeBack then
            boss.owner = u.owner
            return
        end
        local fresh = K.newUnit(K.BARB, boss.type, boss.x, boss.y)
        fresh.damage = boss.damage
        W().units[boss.id] = nil
        K.setp(0, "RITE_BOSS", fresh.id)
        if not CFG.g5NoRefund then
            u.charges = u.charges + 1
            K.mod("Rite", "player " .. u.owner .. ": spread charge returned to unit " .. u.id .. ", charges " .. (u.charges - 1) .. " -> " .. u.charges)
        end
        K.mod("Rite", "player 0: a converted " .. boss.type .. " was taken back as unit " .. fresh.id)
    end
    E.UnitManager.RequestCommand = function(o, kind, params)
        if params.name ~= "TSOD_TALRONDE_INJECT_STIMULANT" then return command(o, kind, params) end
        local pid = W().units[o:GetID()].owner
        local n = 0
        for _, u in ipairs(K.unitsOf(pid)) do
            if u.type == K.DRAGON and not (CFG.g5StimOne and n > 0) then
                u.abilities = u.abilities or {}
                u.abilities.ABILITY_TSOD_TALRONDE_STIMULANT = 1
                n = n + 1
            end
        end
        K.mod("Dragon", "player " .. pid .. " injected the Enhancer into " .. n .. " dragons, until turn " .. (W().turn + 10))
    end
    E.CombatManager = { SimulateAttackVersus = function(a, d)
        local attacker, target = W().units[a.id], W().units[d.id]
        local P = E.CombatResultParameters
        local aLines, am = {}, 0
        if (attacker.abilities or {}).ABILITY_TSOD_TALRONDE_STIMULANT then
            am, aLines[#aLines + 1] = am + 10, "LOC_ABILITY_TSOD_TALRONDE_STIMULANT_NAME"
        end
        if holds(attacker.owner) and target.owner == K.BARB then
            am, aLines[#aLines + 1] = am + 5, "LOC_POLICY_DISCIPLINE_NAME"
        end
        local offset = hasOffset(attacker)
        if CFG.g5OffsetAll then offset = holds(0) or holds(1) end
        if offset and target.owner == K.BARB and (CFG.g5OffsetEverywhere or target.type:find(ORDEAL, 1, true)) then
            am, aLines[#aLines + 1] = am - 5, "LOC_ABILITY_TSOD_TALRONDE_DISCIPLINE_OFFSET_NAME"
        end
        return { [P.ATTACKER] = { [P.COMBAT_STRENGTH] = 60, [P.STRENGTH_MODIFIER] = am, [P.PREVIEW_TEXT_MODIFIER] = aLines },
            [P.DEFENDER] = { [P.COMBAT_STRENGTH] = 70, [P.STRENGTH_MODIFIER] = 0, [P.PREVIEW_TEXT_MODIFIER] = {} } }
    end }

    -- ---------------------------------------------------------------- the local player and cities changing hands
    E.PlayerManager.SetLocalPlayerAndObserver = function(pid) W().localPlayer = pid end
    E.Game.GetLocalPlayer = function() return W().localPlayer or 0 end
    E.CityTransferTypes = { BY_GIFT = 1 }
    E.CityManager.GetCityAt = function(x, y)
        for _, c in ipairs(W().cities) do
            if c.x == x and c.y == y then return E.Players[c.owner]:GetCities():FindID(c.id) end
        end
    end
    local function writeEnya()
        for _, c in ipairs(W().cities) do
            if isEnya(c.owner) then
                local props = plotProps(c.x, c.y)
                for i = 0, 6 do props["TSOD_TALRONDE_ENYA_SANCT_" .. i] = math.floor(9 / 2 ^ i) % 2 end
                props.TSOD_TALRONDE_ENYA_COLD = g5().terrain[key(c.x, c.y)] == 1 and 1 or 0
            end
        end
    end
    E.CityManager.TransferCity = function(o, to)
        for _, c in ipairs(W().cities) do
            if c.id == o:GetID() then
                local from, oldID = c.owner, c.id
                W().nextCity = (W().nextCity or 200000) + 1
                c.owner, c.id, c.props = to, W().nextCity, {}
                local cleared = 0
                if isEnya(from) and not isEnya(to) and not CFG.g5NoPlotClear then
                    local props = plotProps(c.x, c.y)
                    for i = 0, 6 do props["TSOD_TALRONDE_ENYA_SANCT_" .. i] = 0 end
                    props.TSOD_TALRONDE_ENYA_COLD = 0
                    cleared = 1
                end
                writeEnya()
                K.mod("Enya", "city change via CityTransfered: turn " .. W().turn .. ", plots cleared " .. cleared)
                if c.branch ~= nil and K.isTalronde(to) and not CFG.g5NoBranchClose then
                    K.setp(c.branch, "BRANCH_OPEN", (K.prop(c.branch, "BRANCH_OPEN") or 1) - 1)
                    K.mod("Mithril", "branch in city " .. oldID .. " of player " .. from .. " closed: city taken by Talronde")
                    c.branch = nil
                end
                return
            end
        end
    end

    -- ---------------------------------------------------------------- UI requests and screens
    E.PlayerOperations.EXECUTE_SCRIPT = "script"
    E.UI.RequestPlayerOperation = function(pid, _, params)
        if type(params) ~= "table" or params.OnStart ~= "TSOD_TALRONDE_CLAIM_EGG" then return end
        local eggs = K.prop(pid, "EGGS") or 0
        local result = "NO_EGG"
        for _, c in ipairs(W().cities) do
            if c.id == params.CityID and c.owner == pid and eggs > 0 then
                c.pop = (c.pop or (K.cityOf(pid) == c and 10 or 1)) + 1
                K.setp(pid, "EGGS", eggs - 1)
                result = "OK"
            end
        end
        K.mod("Eggs", "claim by player " .. pid .. " city " .. tostring(params.CityID) .. ": " .. result)
    end
    E.CityManager.GetOperationTargets = function(city)
        return { plots = { (city:GetY() + 1) * W_ + city:GetX() } }
    end
    E.CityManager.RequestOperation = function(o, _, params)
        for _, c in ipairs(W().cities) do
            if c.id == o:GetID() then
                local hash = params.project or params.district or params.building or params.unit
                local kind, row = itemOfHash(hash)
                if kind == nil or (CFG.g5NoSpaceportBuild and row.DistrictType == "DISTRICT_SPACEPORT") then return end
                c.current = row.UnitType or row.DistrictType or row.BuildingType or row.ProjectType
                if kind == "Districts" then cityDistricts(c)[c.current] = cityDistricts(c)[c.current] or "incomplete" end
            end
        end
    end
    E.LuaEvents = setmetatable({}, { __index = function(_, name) return function() K.log("luaevent " .. name) end end })
    E.PlayersVisibility = setmetatable({}, { __index = function()
        return { IsRevealed = function(_, x) return g5().revealed == true or x < 8 end }
    end })
    E.Game.GetGreatPeople = function()
        return { GetTimeline = function() return { { Individual = 11 }, { Individual = 12 }, { Individual = 13 } } end,
            GetPatronizeCost = function(_, pid, individual) return 100 * individual - (CFG.g5Patronage and pid == 0 and 50 or 0) end }
    end
    E.Game.GetHistoryManager = function()
        return { GetAllMomentsData = function()
            local out = {}
            for _, m in ipairs(g5().moments) do
                local tag = "LOC_BUILDING_TSOD_TALRONDE_MOMENT_COMING_OF_AGE_" .. (m.kind == "start" and "START" or "END") .. "_NAME"
                out[#out + 1] = { Type = 0, InstanceDescription = "built " .. K.lookup(tag), Turn = m.turn, EraScore = 4 }
            end
            return out
        end }
    end
    E.AutoplayManager = { SetTurns = function(n) g5().autoplay = n end, SetReturnAsPlayer = function() end, SetObserveAsPlayer = function() end,
        SetActive = function()
            for _ = 1, g5().autoplay or 0 do
                W().sessions = {}
                K.endTurn()
            end
        end,
        IsActive = function() return false end }

    -- ---------------------------------------------------------------- the launch of the ceremony's end
    G5_RITE_END = function(pid)
        moment("end")
        if not leader(pid):find("HERAGOR", 1, true) then return end
        local c = K.cityOf(pid)
        local function say(text) K.mod("Heragor", "player " .. pid .. " " .. text) end
        local techs = W().players[pid].techs
        say("ends the ceremony and launches, route SPACEPORT")
        g5().revealed = true
        if not techs.TECH_ROCKETRY then
            techs.TECH_ROCKETRY = true
            say("receives TECH_ROCKETRY")
        end
        local have = cityDistricts(c)
        if have.DISTRICT_SPACEPORT == "complete" then
            say("finishes the launch in city " .. c.id .. ", which has a Spaceport")
        elseif have.DISTRICT_SPACEPORT then
            say("finishes the launch in city " .. c.id .. ", whose Spaceport is under construction")
            local step = c.current == "DISTRICT_SPACEPORT" and 1 or 2
            say("Spaceport step " .. step .. " in city " .. c.id .. ": "
                .. (step == 1 and "FinishProgress on the current production" or "CreateIncompleteDistrict at 100 on plot " .. c.x .. "," .. (c.y + 1)))
            if CFG.g5Crash and step == 2 then
                W().proc, W().screen = nil, "none"
                return
            end
            have.DISTRICT_SPACEPORT = "complete"
            if step == 1 then c.current = nil end
            say("Spaceport step " .. step .. " returned without error, complete true")
        else
            have.DISTRICT_SPACEPORT = "complete"
            say("Spaceport at " .. c.x .. "," .. (c.y + 1) .. " next to city " .. c.id .. ": placed")
        end
        g5().launch = pid
    end

    -- ---------------------------------------------------------------- a turn: growth, branches, tourism, the launch and the space race
    G5_TURN = function()
        local w, g = W(), g5()
        local turn = w.turn
        for _, c in ipairs(w.cities) do
            c.pop = c.pop or (K.cityOf(c.owner) == c and 10 or 1)
            if c.owner ~= 0 and turn % 4 == 0 and not CFG.g5NoAIGrowth then c.pop = c.pop + 1 end
            if c.owner == 0 and g.terrain[key(c.x, c.y)] == 1 and CFG.g5Starve then c.pop = c.pop - 1 end
            if c.owner == 0 and g.terrain[key(c.x, c.y)] ~= 1 and K.cityOf(0) ~= c and CFG.g5GrassGrows then c.pop = c.pop + 1 end
            c.props.TSOD_TALRONDE_LEDGER_GW, c.props.TSOD_TALRONDE_LEDGER_ARTIFACT = 0, 0
            c.props.TSOD_TALRONDE_LEDGER_RELIC = g.relic[c.owner] or 0
        end
        syncWards()
        writeEnya()
        local branches = K.prop(0, "BRANCH_OPEN") or 0
        if branches > 0 then
            local relics = 0
            for _, c in ipairs(w.cities) do
                if c.branch == 0 and not CFG.g5NoRelicFee then relics = relics + (g.relic[c.owner] or 0) end
            end
            local milli = branches * 2000 + relics * 2000
            K.mod("Mithril", "turn " .. turn .. " player 0: " .. branches .. " branches, fees " .. milli .. "/1000, paid " .. (milli / 1000))
            if leader(0):find("ENYA", 1, true) then
                g.branchTurn = g.branchTurn or turn
                local pct, c = CFG.g5NoTourism and 0 or 25, K.cityOf(0)
                K.setp(0, "ENYA_BRANCH_PCT", pct)
                K.setp(0, "ENYA_ANCHOR", c.y * W_ + c.x + 1)
                for i = 0, 4 do plotProps(c.x, c.y)["TSOD_TALRONDE_ENYA_BRANCH_" .. i] = math.floor(pct / 2 ^ i) % 2 end
            end
        end
        if g.launch ~= nil then
            local c = K.cityOf(g.launch)
            local function say(text) K.mod("Heragor", "player " .. g.launch .. text) end
            say(": city " .. c.id .. " has a finished Spaceport")
            say(": " .. SATELLITE .. " can be queued in city " .. c.id)
            say(" finishes " .. SATELLITE .. " in city " .. c.id .. ": done")
            say(" completed " .. SATELLITE .. " in city " .. c.id)
            g.advanced[SATELLITE] = 1
            g.launch = nil
        end
        for _, c in ipairs(w.cities) do
            if c.owner == 0 and c.current and SPACE[c.current] then
                local rungs = K.prop(0, "HERAGOR_SPACE") or 0
                c.progress = c.progress or {}
                c.progress[c.current] = (c.progress[c.current] or 0) + 100 * (CFG.g5NoLadder and 1 or 1 + rungs * 0.05)
            end
        end
        if (g.advanced.PROJECT_LAUNCH_EXOPLANET_EXPEDITION or 0) > 0 and not g.won and not CFG.g5NoVictory then
            g.points = g.points + 1 + 2 * g.lasers
            if g.points >= 50 and g.listening then
                g.won = true
                -- the handler of retest_dod_ui.lua writes the victory line
                local L = setmetatable({ RT = { cmd = "listen" }, print = function(text)
                    if tostring(text):find("part=victory", 1, true) then K.log(tostring(text)) end
                end }, { __index = E })
                local probe = assert(loadfile(os.getenv("PROBES") .. "/retest_dod_ui.lua"))
                setfenv(probe, L)
                probe()
                E.handlers.TeamVictory(0, 0)
            end
        end
    end
    -- the listener registered through cmd=listen lives as long as the game
    E.Events.TeamVictory = { Add = function(f)
        g5().listening = true
        E.handlers.TeamVictory = f
    end }
end
