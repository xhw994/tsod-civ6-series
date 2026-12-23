-- Retest probe, UI side (#72 #73 #74 #75): the requests a player sends and what the screen shows, for tests/retest_harness.
-- State: InGame. Status: probe, not yet run in game. Parameters: the driver puts "local RT = { cmd=.., a=.., id=.., s=.., tag=.., x=.., y=.. }" in front of the file.
-- Run: python3 vendor/civ6-modding-suite/scripts/check/tuner_client.py run InGame <file> --timeout 60 (drive/common.sh builds the file)
-- Output: TSODTL_PROBE rtu part=<name> k=v ...; every command ends with "part=done cmd=.. ok=.. why=..". Values have spaces replaced by "_".
-- cmd=listen adds Events handlers once per InGame state (a load starts a fresh state), they print part=listen_* lines on their own.
local P = RT or {}
local TAG = "TSODTL_PROBE rtu"
local DIPLO = "/InGame/DiplomacyActionView"

local function fmt(v)
    if v == nil then return "nil" end
    if type(v) == "number" then
        if v == math.floor(v) then return string.format("%d", v) end
        return string.format("%.4f", v)
    end
    return (tostring(v):gsub("[ \t\r\n]", "_"))
end
local function emit(part, ...)
    local parts, a, n = { "part=" .. part }, { ... }, select("#", ...)
    for i = 1, n, 2 do parts[#parts + 1] = a[i] .. "=" .. fmt(a[i + 1]) end
    print(TAG .. " " .. table.concat(parts, " "))
end

local function lp() return Game.GetLocalPlayer() end
local function look(path) return ContextPtr:LookUpControl(path) end
local function short(text) return text ~= nil and tostring(text):sub(1, 90) or nil end

-- A control by ID anywhere below `path` (controls moved between contexts keep their ID, not their path).
local function find(path, id)
    local root = look(path)
    local function walk(c, depth)
        if c:GetID() == id then return c end
        if depth > 14 then return nil end
        for _, child in ipairs(c:GetChildren() or {}) do
            local got = walk(child, depth + 1)
            if got ~= nil then return got end
        end
    end
    return root ~= nil and walk(root, 0) or nil
end
-- Center of a control in the game window's own pixels.
local function center(c)
    local x, y = c:GetScreenOffset()
    return math.floor(x + c:GetSizeX() / 2), math.floor(y + c:GetSizeY() / 2)
end
local function unit(id) return Players[lp()]:GetUnits():FindID(id) end

local function sessions()
    local list = {}
    for _, p in ipairs(PlayerManager.GetAliveMajors()) do
        local id = p:GetID()
        if id ~= lp() then
            local ok, sid = pcall(function() return DiplomacyManager.FindOpenSessionID(lp(), id) end)
            if ok and sid ~= nil then list[#list + 1] = { other = id, sid = sid } end
        end
    end
    return list
end

local function greetingLines()
    local list = {}
    local rows = GameInfo.TSOD_TALRONDE_GreetingPairs
    if rows ~= nil then
        for row in rows() do list[#list + 1] = { tag = row.TextTag, line = Locale.Lookup(row.TextTag) } end
    end
    return list
end

local CMD = {}

function CMD.canproduce()
    local city = Players[lp()]:GetCities():GetCapitalCity()
    local u = GameInfo.Units["UNIT_TSOD_TALRONDE_MITHRIL_ENVOY"]
    local can = city:GetBuildQueue():CanProduce(u.Hash, true)
    emit("canproduce", "unit", "ENVOY", "can", can == true, "hasCurrency", Players[lp()]:GetTechs():HasTech(GameInfo.Technologies["TECH_CURRENCY"].Index))
end

-- The official production request for a project, replacing the first queue slot.
function CMD.enqueue()
    local city = Players[lp()]:GetCities():GetCapitalCity()
    local row = GameInfo.Projects[P.s]
    local params = {}
    params[CityOperationTypes.PARAM_PROJECT_TYPE] = row.Hash
    params[CityOperationTypes.PARAM_INSERT_MODE] = CityOperationTypes.VALUE_REPLACE_AT
    params[CityOperationTypes.PARAM_QUEUE_DESTINATION_LOCATION] = 0
    local can = city:GetBuildQueue():CanProduce(row.Hash, true)
    if can then CityManager.RequestOperation(city, CityOperationTypes.BUILD, params) end
    emit("enqueue", "project", P.s, "canProduce", can == true)
    return can == true, "the capital cannot produce the project"
end

function CMD.select()
    local u = unit(P.id)
    if u == nil then return false, "the UI does not list unit " .. tostring(P.id) end
    UI.SelectUnit(u)
    emit("select", "id", P.id)
end

-- The unit panel button of the form switch, read after a select.
function CMD.panel()
    local b = find("/InGame/UnitPanel", "SwitchButton") or find("/InGame", "SwitchButton")
    if b == nil then return false, "SwitchButton not found" end
    emit("panel", "hidden", b:IsHidden(), "disabled", b:IsDisabled(), "tip", short(b:GetToolTipString()))
end

local function request(name)
    local u = unit(P.id)
    if u == nil then return false, "the UI does not list unit " .. tostring(P.id) end
    UI.SelectUnit(u)
    local params = {}
    params[UnitCommandTypes.PARAM_NAME] = name
    UnitManager.RequestCommand(u, UnitCommandTypes.EXECUTE_SCRIPT, params)
    emit("request", "name", name, "id", P.id, "x", u:GetX(), "y", u:GetY(), "moves", u:GetMovesRemaining())
end
function CMD.switch() return request("TSOD_TALRONDE_SWITCH_FORM") end
function CMD.open() return request("TSOD_TALRONDE_OPEN_BRANCH") end

-- Every own Dragon next to (x, y) with movement left attacks that plot with the official move request.
function CMD.attack()
    local n = 0
    for _, u in Players[lp()]:GetUnits():Members() do
        if GameInfo.Units[u:GetType()].UnitType:find("PUREBLOOD") and u:GetMovesRemaining() > 0 and Map.GetPlotDistance(u:GetX(), u:GetY(), P.x, P.y) == 1 then
            local params = {}
            params[UnitOperationTypes.PARAM_X], params[UnitOperationTypes.PARAM_Y] = P.x, P.y
            params[UnitOperationTypes.PARAM_MODIFIERS] = UnitOperationMoveModifiers.ATTACK + UnitOperationMoveModifiers.MOVE_IGNORE_UNEXPLORED_DESTINATION
            local ok, can = pcall(UnitManager.CanStartOperation, u, UnitOperationTypes.MOVE_TO, nil, params)
            if ok and can then
                UnitManager.RequestOperation(u, UnitOperationTypes.MOVE_TO, params)
                n = n + 1
                emit("attack", "unit", u:GetID(), "x", P.x, "y", P.y)
                break
            end
        end
    end
    return n > 0, "no Dragon next to the target can attack"
end

-- One step of unit id towards (x, y): the neighbouring plot nearest to it that the walk has not asked for yet (s, "x,y;") and that the path finder
-- reaches in one turn. The engine drops a move request for a plot two turns away without a word.
function CMD.walk()
    local u = unit(P.id)
    if u == nil then return false, "the UI does not list unit " .. tostring(P.id) end
    local used = {}
    for key in tostring(P.s or ""):gmatch("%d+,%d+") do used[key] = true end
    local best, bestDist, bestParams
    for d = 0, 5 do
        local plot = Map.GetAdjacentPlot(u:GetX(), u:GetY(), d)
        if plot ~= nil and not plot:IsWater() and not plot:IsImpassable() and not used[plot:GetX() .. "," .. plot:GetY()] then
            local params = {}
            params[UnitOperationTypes.PARAM_X], params[UnitOperationTypes.PARAM_Y] = plot:GetX(), plot:GetY()
            local dist = Map.GetPlotDistance(plot:GetX(), plot:GetY(), P.x, P.y)
            local _, turns = UnitManager.GetMoveToPath(u, plot:GetIndex())
            if (best == nil or dist < bestDist) and turns ~= nil and turns[#turns] == 1
                and UnitManager.CanStartOperation(u, UnitOperationTypes.MOVE_TO, nil, params) then
                best, bestDist, bestParams = plot, dist, params
            end
        end
    end
    if best == nil then return false, "no one-turn step from " .. u:GetX() .. "," .. u:GetY() end
    local fromX, fromY = u:GetX(), u:GetY()
    UI.SelectUnit(u)
    UnitManager.RequestOperation(u, UnitOperationTypes.MOVE_TO, bestParams)
    emit("walk", "id", P.id, "fromx", fromX, "fromy", fromY, "x", best:GetX(), "y", best:GetY(), "dist", bestDist)
end

function CMD.ledger_button()
    local b = find("/InGame/LaunchBar", "LedgerButton") or find("/InGame", "LedgerButton")
    if b == nil or b:IsHidden() then return false, "LedgerButton not shown" end
    local x, y = center(b)
    emit("button", "x", x, "y", y)
end

-- The sync line of the open ledger window against the two texts it can show.
function CMD.ledger_read()
    local label = find("/InGame/PartialScreens", "SyncLabel") or find("/InGame", "SyncLabel")
    if label == nil then return false, "SyncLabel not found" end
    local window = label   -- other screens have a "Window" too: take the one above the label
    while window ~= nil and window:GetID() ~= "Window" do window = window:GetParent() end
    local turn = tonumber((Players[lp()]:GetProperty("TSOD_TALRONDE_LEDGER_TURN"))) or 0
    local text = label:GetText()
    emit("ledger", "windowOpen", window ~= nil and not window:IsHidden(), "ledgerTurn", turn, "gameTurn", Game.GetCurrentGameTurn(),
        "isSynced", turn > 0 and text == Locale.Lookup("LOC_TSOD_TALRONDE_LEDGER_SYNC_TURN", turn),
        "isNone", text == Locale.Lookup("LOC_TSOD_TALRONDE_LEDGER_SYNC_NONE"), "text", short(text))
end

-- The first-meet screen: the line on screen, against the pair line expected (RT.tag, "none" for a control pair), and the choice buttons.
function CMD.diplo()
    local view, label = look(DIPLO), look(DIPLO .. "/LeaderResponseText")
    local open = view ~= nil and not view:IsHidden()
    local text = label ~= nil and label:GetText() or nil
    local pair, expected = false, false
    for _, g in ipairs(greetingLines()) do
        if text == g.line then pair = true end
        if g.tag == P.tag and text == g.line then expected = true end
    end
    local voice = look(DIPLO .. "/VoiceoverTextContainer")
    local who = {}
    for _, s in ipairs(sessions()) do who[#who + 1] = s.other end
    emit("diplo", "open", open, "sessions", #who > 0 and table.concat(who, ",") or "none", "isExpected", expected, "isPairLine", pair,
        "voiceover", voice ~= nil and not voice:IsHidden(), "text", short(text))
    local stack = open and look(DIPLO .. "/ConversationSelectionStack") or nil
    local n = 0
    for _, b in ipairs(stack ~= nil and stack:GetChildren() or {}) do
        if not b:IsHidden() then
            n = n + 1
            local x, y = center(b)
            local caption
            for _, child in ipairs(b:GetChildren() or {}) do
                if child:GetID() == "SelectionText" then caption = child:GetText() end
            end
            emit("choice", "i", n, "x", x, "y", y, "disabled", b:IsDisabled(), "text", short(caption))
        end
    end
end

-- Fallback when a click does not close the screen.
function CMD.close()
    local n = 0
    for _, s in ipairs(sessions()) do
        DiplomacyManager.CloseSession(s.sid)
        n = n + 1
    end
    emit("close", "closed", n)
end

function CMD.notes()
    local name = Locale.Lookup(GameInfo.Leaders[PlayerConfigurations[lp()]:GetLeaderTypeName()].Name)
    local n = 0
    for _, id in ipairs(NotificationManager.GetList(lp()) or {}) do
        local note = NotificationManager.Find(lp(), id)
        if note ~= nil then
            n = n + 1
            local kind = note:GetType()
            if kind == NotificationTypes.USER_DEFINED_8 or kind == NotificationTypes.USER_DEFINED_9 then
                local message = note:GetMessage()
                emit("note", "slot", kind == NotificationTypes.USER_DEFINED_9 and 9 or 8, "hasLeaderName", message:find(name, 1, true) ~= nil,
                    "leader", name, "message", message:sub(1, 200), "summary", note:GetSummary())
            end
        end
    end
    emit("notes", "n", n)
end

function CMD.listen()
    if TSODTL_RT_LISTENING then
        emit("listen", "added", false)
        return
    end
    TSODTL_RT_LISTENING = true
    local function unitType(pid, id)
        local u = Players[pid] ~= nil and Players[pid]:GetUnits():FindID(id) or nil
        if u == nil then return nil end
        return GameInfo.Units[u:GetType()].UnitType, u
    end
    local function monster(t) return t ~= nil and (t:find("RAMPANT") or t:find("ABERRATION") or t:find("DERANGED")) ~= nil end
    local function short_type(t) return t ~= nil and t:gsub("UNIT_TSOD_TALRONDE_", ""):gsub("UNIT_", "") or "nil" end
    Events.UnitAddedToMap.Add(function(pid, id)
        local t, u = unitType(pid, id)
        if monster(t) then emit("listen_add", "turn", Game.GetCurrentGameTurn(), "id", id, "type", short_type(t), "damage", u:GetDamage(), "x", u:GetX(), "y", u:GetY()) end
    end)
    Events.UnitDamageChanged.Add(function(pid, id, new, old)
        local t = unitType(pid, id)
        if monster(t) then emit("listen_damage", "turn", Game.GetCurrentGameTurn(), "id", id, "type", short_type(t), "old", old, "new", new) end
    end)
    pcall(function()
        Events.Combat.Add(function(result)
            local function side(key)
                local s = result[key]
                local cid = s ~= nil and s[CombatResultParameters.ID] or nil
                if cid == nil then return nil, nil, nil end
                return unitType(cid.player, cid.id), cid, s[CombatResultParameters.DAMAGE_TO]
            end
            local at, a, ad = side(CombatResultParameters.ATTACKER)
            local dt, d, dd = side(CombatResultParameters.DEFENDER)
            if monster(at) or monster(dt) then
                emit("listen_combat", "turn", Game.GetCurrentGameTurn(), "attacker", a and (a.player .. ":" .. a.id), "atype", short_type(at), "damageToAttacker", ad,
                    "defender", d and (d.player .. ":" .. d.id), "dtype", short_type(dt), "damageToDefender", dd)
            end
        end)
    end)
    emit("listen", "added", true)
end

local name = P.cmd or "none"
local handler = CMD[name]
if handler == nil then
    emit("done", "cmd", name, "ok", false, "why", "unknown_command")
    return
end
local ok, done, why = pcall(handler)
if not ok then
    emit("done", "cmd", name, "ok", false, "why", tostring(done):sub(-120))
else
    emit("done", "cmd", name, "ok", done ~= false, "why", done == false and why or "-")
end
