-- Melita actions (UI, Heroes & Legends only): the form switch and the skill in the Unit Panel's action row; hides the resting hero and selects the new body.
-- Display and requests only: the rules and the result are in Compat/TsoDTL_Compat_Heroes.lua, reached by the EXECUTE_SCRIPT unit command.
include('TsoDTL_UI')

if GameInfo.Units['UNIT_TSOD_TALRONDE_HERO_MELITA'] == nil then return end   -- mode off: no rows, so no buttons and no events

local T, U, GetNum = TsoDTL, TsoDTL.UI, TsoDTL.GetNum
local KEY_HERO, KEY_BODY, KEY_FORM = 'TSOD_TALRONDE_MELITA_HERO', 'TSOD_TALRONDE_MELITA_BODY', 'TSOD_TALRONDE_MELITA_FORM'
local KEY_CHARGES, KEY_LIFESPAN = 'TSOD_TALRONDE_MELITA_CHARGES', 'TSOD_TALRONDE_MELITA_LIFESPAN'
local KEY_CAST_TURN, KEY_SELECT = 'TSOD_TALRONDE_MELITA_CAST_TURN', 'TSOD_TALRONDE_MELITA_SELECT'
local KEY_VISITED = 'TSOD_TALRONDE_MELITA_VISITED_'       -- city property, followed by the player id
local ENVOY, DRAGON = 1, 2                                -- the values of FORM
-- As in the Gameplay script: the last turn of lifespan allows only the human form; the visit reaches two tiles.
local LAST_LIFESPAN, VISIT_RANGE = 1, 2

local m_Selected = 0
local m_WarChanges = 0   -- wars declared and ended, so that the buttons are drawn again

-- The local player when a Melita of its own is on record, whatever its civilization (Cecil may claim her too), else nil.
local function LocalOwner()
    local playerID = Game.GetLocalPlayer()
    local player = playerID >= 0 and Players[playerID] or nil
    return player ~= nil and player:GetProperty(KEY_HERO) ~= nil and player or nil
end

local function Form(player)
    return GetNum(player, KEY_FORM) == DRAGON and DRAGON or ENVOY
end

local function AttacksLeft(unit)
    return T.Try(1, function() return unit:GetAttacksRemaining() end)
end

-- Land of another player that is neither a barbarian nor at war with this one (as in TsoDTL_DragonActions.lua).
local function InPeacefulForeignLand(player, unit)
    local plot = Map.GetPlot(unit:GetX(), unit:GetY())
    local ownerID = plot ~= nil and plot:GetOwner() or -1
    local owner = ownerID >= 0 and ownerID ~= player:GetID() and Players[ownerID] or nil
    return owner ~= nil and not owner:IsBarbarian() and not T.AtWar(player:GetID(), ownerID)
end

-- ---------------------------------------------------------------- Refusals: the order of Melita.SwitchBlock and Melita.CastBlock

local function SwitchRefusal(player, unit, target)
    if unit:GetMovesRemaining() <= 0 then return 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_MOVES' end
    if AttacksLeft(unit) <= 0 then return 'LOC_TSOD_TALRONDE_MELITA_FAIL_ATTACKED' end
    if GetNum(player, KEY_CAST_TURN) == Game.GetCurrentGameTurn() then return 'LOC_TSOD_TALRONDE_MELITA_FAIL_CAST' end
    local lifespan = player:GetProperty(KEY_LIFESPAN)
    if target ~= ENVOY and lifespan ~= nil and lifespan <= LAST_LIFESPAN then return 'LOC_TSOD_TALRONDE_MELITA_FAIL_LAST_TURN' end
    if target == DRAGON and InPeacefulForeignLand(player, unit) then return 'LOC_TSOD_TALRONDE_MELITA_FAIL_FOREIGN' end
end

-- A city of a major civilization or a city-state at peace, within range, that she has not visited.
local function VisitRefusal(player, unit)
    local me, visited = player:GetID(), false
    for _, otherID in ipairs(PlayerManager.GetAliveIDs()) do
        local other = Players[otherID]
        if otherID ~= me and other ~= nil and (other:IsMajor() or T.Try(false, function() return other:GetInfluence():CanReceiveInfluence() end))
            and not T.AtWar(me, otherID) then
            for _, city in other:GetCities():Members() do
                if T.Distance(unit, city) <= VISIT_RANGE then
                    if city:GetProperty(KEY_VISITED .. me) ~= 1 then return nil end
                    visited = true
                end
            end
        end
    end
    return visited and 'LOC_TSOD_TALRONDE_MELITA_FAIL_VISITED' or 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_CITY'
end

local function IsMilitary(unit)
    local row = GameInfo.Units[unit:GetType()]
    return row ~= nil and ((row.Combat or 0) > 0 or (row.RangedCombat or 0) > 0 or (row.Bombard or 0) > 0)
end

-- An enemy military unit on an adjacent tile.
local function LandingRefusal(player, unit)
    for _, plot in ipairs(T.PlotsInRange(unit:GetX(), unit:GetY(), 1)) do
        for _, other in ipairs(Units.GetUnitsInPlot(plot) or {}) do
            local ownerID = other:GetOwner()
            if ownerID ~= player:GetID() and T.AtWar(player:GetID(), ownerID) and IsMilitary(other) then return nil end
        end
    end
    return 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_TARGET'
end

local function CastRefusal(player, unit, targetRefusal)
    if GetNum(player, KEY_CHARGES) < 1 then return 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_CHARGES' end
    if unit:GetMovesRemaining() <= 0 then return 'LOC_TSOD_TALRONDE_MELITA_FAIL_NO_MOVES' end
    return targetRefusal(player, unit)
end

-- ---------------------------------------------------------------- Buttons

local function Tip(player, nameTag, descriptionTag)
    local tip = U.Paragraphs(Locale.Lookup(nameTag), Locale.Lookup(descriptionTag))
    local lifespan = player:GetProperty(KEY_LIFESPAN)
    if lifespan == nil then return tip end
    return U.Paragraphs(tip, Locale.Lookup('LOC_TSOD_TALRONDE_MELITA_LIFESPAN_LEFT', lifespan))
end

-- The switch to the target form, shown in the other one. U.ActionRow picks an icon only once, so each form has its own buttons.
local function SwitchButton(id, target, nameTag, event)
    return {
        id = id,
        icons = { 'ICON_TSOD_TALRONDE_MELITA_TRANSFORM', 'ICON_TSOD_TALRONDE_DRAGON_SWITCH', 'ICON_UNITCOMMAND_UPGRADE' },
        Shown = function(player) return Form(player) ~= target end,
        Refusal = function(player, unit) return SwitchRefusal(player, unit, target) end,
        Tip = function(player) return Tip(player, nameTag, 'LOC_TSOD_TALRONDE_MELITA_SWITCH_DESCRIPTION') end,
        Send = function(_, unit) U.RequestUnit(unit, event) end,
    }
end

-- The skill of one form. Both go out as the same command: the script casts the skill of the form she is in and picks the target.
local function SkillButton(id, form, icons, nameTag, descriptionTag, targetRefusal)
    return {
        id = id,
        icons = icons,
        Shown = function(player) return Form(player) == form end,
        Refusal = function(player, unit) return CastRefusal(player, unit, targetRefusal) end,
        Tip = function(player) return Tip(player, nameTag, descriptionTag) end,
        Send = function(_, unit) U.RequestUnit(unit, 'TSOD_TALRONDE_MELITA_CAST_SKILL') end,
    }
end

-- ---------------------------------------------------------------- Every frame: the new body and the resting hero

-- After a switch the new body is selected: Gameplay writes its id, and once the UI knows that unit it is selected one time.
local function SelectNewBody(player)
    local wanted = player:GetProperty(KEY_SELECT)
    local unit = wanted ~= nil and wanted ~= m_Selected and player:GetUnits():FindID(wanted) or nil
    if unit == nil then return false end
    m_Selected = wanted
    UI.SelectUnit(unit)
    return true
end

-- The resting hero's model is tipped into the ground, and tipped back when she plays again. A move resets the tilt, so this runs every frame.
local function HideRestingHero(player)
    local heroID = player:GetProperty(KEY_HERO)
    local hero = heroID ~= nil and player:GetUnits():FindID(heroID) or nil
    if hero == nil or SimUnitSystem == nil then return end
    local state = SimUnitSystem.GetVisMemberState(hero, 0)
    if state == nil or state.Pitch == nil then return end
    local resting = player:GetProperty(KEY_BODY) ~= heroID
    if resting ~= (math.abs(state.Pitch) > 1) then SimUnitSystem.SetVisMemberPitchRoll(hero, 0, resting and math.pi or 0, 0) end
end

-- A selection that lands on the resting hero passes to her body.
local function OnUnitSelectionChanged(playerID, unitID, x, y, z, isSelected)
    if not isSelected or playerID ~= Game.GetLocalPlayer() then return end
    local player = LocalOwner()
    if player == nil or player:GetProperty(KEY_HERO) ~= unitID then return end
    local bodyID = player:GetProperty(KEY_BODY)
    local body = bodyID ~= nil and bodyID ~= unitID and player:GetUnits():FindID(bodyID) or nil
    if body == nil then return end
    UI.DeselectAllUnits()
    UI.SelectUnit(body)
end

U.ActionRow({
    name = 'MelitaActions',
    panel = U.UNIT_PANEL,
    Player = LocalOwner,
    Accepts = function(player, unit) return player:GetProperty(KEY_BODY) == unit:GetID() end,
    Watch = function(player, unit)
        return unit ~= nil and unit:GetMovesRemaining() or -1, unit ~= nil and AttacksLeft(unit) or -1,
            GetNum(player, KEY_FORM), GetNum(player, KEY_CHARGES), GetNum(player, KEY_LIFESPAN), GetNum(player, KEY_CAST_TURN),
            Game.GetCurrentGameTurn(), m_WarChanges
    end,
    EachFrame = function(player)
        local selected = SelectNewBody(player)
        HideRestingHero(player)
        return selected
    end,
    buttons = {
        SwitchButton('SwitchDragon', DRAGON, 'LOC_TSOD_TALRONDE_MELITA_SWITCH_TO_DRAGON', 'TSOD_TALRONDE_MELITA_SWITCH_DRAGON'),
        SwitchButton('SwitchEnvoy', ENVOY, 'LOC_TSOD_TALRONDE_MELITA_SWITCH_TO_ENVOY', 'TSOD_TALRONDE_MELITA_SWITCH_ENVOY'),
        SkillButton('Visit', ENVOY, { 'ICON_TSOD_TALRONDE_MELITA_COMMISSION', 'ICON_UNITCOMMAND_GRANT_ENVOY' },
            'LOC_TSOD_TALRONDE_MELITA_VISIT_NAME', 'LOC_TSOD_TALRONDE_MELITA_VISIT_DESCRIPTION', VisitRefusal),
        SkillButton('Landing', DRAGON, { 'ICON_TSOD_TALRONDE_MELITA_HEART_OVERLOAD', 'ICON_UNITCOMMAND_RESTORE_UNIT_MOVES' },
            'LOC_TSOD_TALRONDE_MELITA_LANDING_NAME', 'LOC_TSOD_TALRONDE_MELITA_LANDING_DESCRIPTION', LandingRefusal),
    },
})

-- The id a save already holds is not selected again.
Events.LoadGameViewStateDone.Add(function()
    local player = LocalOwner()
    m_Selected = player ~= nil and GetNum(player, KEY_SELECT) or 0
end)
Events.UnitSelectionChanged.Add(OnUnitSelectionChanged)
local function OnWarChange() m_WarChanges = m_WarChanges + 1 end
Events.DiplomacyDeclareWar.Add(OnWarChange)
Events.DiplomacyMakePeace.Add(OnWarChange)
