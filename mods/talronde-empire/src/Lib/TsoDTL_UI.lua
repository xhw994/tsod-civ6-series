-- Helpers of the Talronde UI scripts: the table TsoDTL.UI, next to the general helpers of TsoDTL_Lib. A UI script starts with include('TsoDTL_UI').
-- UI scripts read the game and send requests; only the Gameplay scripts change it.
include('TsoDTL_Lib')

TsoDTL.UI = {}
local T, U = TsoDTL, TsoDTL.UI

-- The local player when it plays Talronde, else nil.
function U.LocalTalronde()
    local playerID = Game.GetLocalPlayer()
    return T.IsTalrondeCiv(playerID) and Players[playerID] or nil
end

function U.LookUp(path)
    return ContextPtr:LookUpControl(path)
end

function U.Gold(player)
    return player:GetTreasury():GetGoldBalance()
end

-- The integers in a text that a Gameplay script published in a property; an empty list without one.
function U.Numbers(text)
    local numbers = {}
    for number in text:gmatch('%-?%d+') do table.insert(numbers, tonumber(number)) end
    return numbers
end

function U.Paragraphs(...)
    return table.concat({ ... }, '[NEWLINE][NEWLINE]')
end

-- ---------------------------------------------------------------- Requests: event is the GameEvents handler of the Gameplay script

function U.RequestPlayer(event, parameters)
    parameters = parameters or {}
    parameters.OnStart = event
    UI.RequestPlayerOperation(Game.GetLocalPlayer(), PlayerOperations.EXECUTE_SCRIPT, parameters)
end

function U.RequestUnit(unit, event)
    UnitManager.RequestCommand(unit, UnitCommandTypes.EXECUTE_SCRIPT, { [UnitCommandTypes.PARAM_NAME] = event })
end

-- ---------------------------------------------------------------- Buttons in the action row of an official panel

-- The panels: the path of the action row, what the player has selected there, the events after which the buttons are drawn again,
-- and Fit, which adapts the panel to the row's new size.
U.UNIT_PANEL = {
    name = 'Unit Panel', row = '/InGame/UnitPanel/StandardActionsStack', events = { 'UnitSelectionChanged', 'UnitMoveComplete', 'UnitRemovedFromMap' },
    Selected = function() return UI.GetHeadSelectedUnit() end,
    -- The row grew or shrank after the Unit Panel laid itself out, so the panel is widened when needed.
    Fit = function()
        local outer, base = U.LookUp('/InGame/UnitPanel/ActionsStack'), U.LookUp('/InGame/UnitPanel/UnitPanelBaseContainer')
        if outer == nil or base == nil then return end
        outer:CalculateSize()
        local width = outer:GetSizeX() + 18          -- the Unit Panel's own padding around its action row
        if width > base:GetSizeX() then base:SetSizeX(width) end
    end,
}
U.CITY_PANEL = {
    name = 'City Panel', row = '/InGame/CityPanel/ActionStack', events = { 'CitySelectionChanged' },
    Selected = function() return UI.GetHeadSelectedCity() end,
    -- The grid that wraps the row.
    Fit = function(row, Log)
        if not pcall(function() row:ReprocessAnchoring() end) then Log('action row relayout skipped') end
    end,
}

-- The first icon the game knows, else the last one: a button names its own icon first and an official action icon until the art exists.
local function PickIcon(names)
    for _, name in ipairs(names) do
        if T.Try(nil, function() return IconManager:FindIconAtlas(name, 38) end) ~= nil then return name end
    end
    return names[#names]
end

local function Text(tag, ...)
    if tag ~= nil then return Locale.Lookup(tag, ...) end
end

-- Runs the buttons of one script. They are shown while the local Talronde player has one of its own units or cities selected; a click sends a request.
-- spec: name in the log; panel; buttons; Watch(player, selected), the values that draw the buttons again when one changes;
--   optional Accepts(player, selected), false when the script has no button for this unit; EachFrame(player), true to draw the buttons again;
--   Player(), the local player served or nil, for buttons another civilization may get too (default: the local Talronde player).
-- A button: id, its controls are <id>Button and <id>Icon; icons; Tip(player, selected); Send(player, selected);
--   optional Shown(player, selected); Refusal(player, selected), text tag and arguments of the reason it is disabled; Alpha(player).
function U.ActionRow(spec)
    local Log, panel, buttons = T.Kit(spec.name), spec.panel, spec.buttons
    local noun = #buttons == 1 and 'button' or 'buttons'
    local dirty, moved, signature = true, false, ''

    -- The local player the buttons serve.
    local function Owner()
        return (spec.Player or U.LocalTalronde)()
    end

    -- The selected unit or city when the player owns it and the script has buttons for it, else nil.
    local function Selected(player)
        local selected = player ~= nil and panel.Selected() or nil
        local fits = selected ~= nil and selected:GetOwner() == player:GetID() and (spec.Accepts == nil or spec.Accepts(player, selected))
        return fits and selected or nil
    end

    -- Whether the button is shown, and the text of the reason it is disabled.
    local function State(button, player, selected)
        if selected == nil or (button.Shown ~= nil and not button.Shown(player, selected)) then return false end
        return true, button.Refusal ~= nil and Text(button.Refusal(player, selected)) or nil
    end

    local function OnClick(button)
        local player = Owner()
        local selected = Selected(player)
        local shown, refusal = State(button, player, selected)
        if shown and refusal == nil then
            button.Send(player, selected)
            dirty = true
        end
    end

    local function Draw(button, player, selected)
        local control = Controls[button.id .. 'Button']
        local shown, refusal = State(button, player, selected)
        if shown then
            local tip = button.Tip(player, selected)
            control:SetToolTipString(refusal ~= nil and U.Paragraphs(tip, '[COLOR:Red]' .. refusal .. '[ENDCOLOR]') or tip)
            control:SetDisabled(refusal ~= nil)
            control:SetAlpha(refusal ~= nil and 0.7 or button.Alpha ~= nil and button.Alpha(player) or 1)
        end
        control:SetHide(not shown)
    end

    local function Relayout()
        local row = U.LookUp(panel.row)
        if row == nil then
            Controls.FallbackStack:CalculateSize()
        else
            row:CalculateSize()
            panel.Fit(row, Log)
        end
    end

    -- Runs every frame; the buttons are drawn again only when what they show has changed.
    local function OnUpdate()
        local player = Owner()
        if player ~= nil and spec.EachFrame ~= nil and spec.EachFrame(player) then dirty = true end
        local selected = Selected(player)
        local place = selected ~= nil and selected:GetID() .. ':' .. selected:GetX() .. ':' .. selected:GetY() or 'nothing'
        local current = player ~= nil and table.concat({ place, spec.Watch(player, selected) }, ':') or 'none'
        if not dirty and current == signature then return end
        dirty, signature = false, current
        for _, button in ipairs(buttons) do Draw(button, player, selected) end
        Relayout()
    end

    local function MarkDirty()
        dirty = true
    end

    -- Once the game view exists the buttons move into the panel's action row; they stay in the fallback stack if the row is not found.
    Events.LoadGameViewStateDone.Add(function()
        -- An added in-game context starts hidden, and a hidden context gets no per-frame update.
        ContextPtr:SetHide(false)
        for _, button in ipairs(buttons) do
            Controls[button.id .. 'Icon']:SetIcon(PickIcon(button.icons))
            Controls[button.id .. 'Button']:RegisterCallback(Mouse.eLClick, function() OnClick(button) end)
        end
        ContextPtr:SetUpdate(OnUpdate)
        for _, event in ipairs(panel.events) do Events[event].Add(MarkDirty) end
        Events.PlayerTurnActivated.Add(MarkDirty)
        Events.LocalPlayerChanged.Add(MarkDirty)
        local row = U.LookUp(panel.row)
        if row == nil then
            Log(panel.name .. ' action row not found, ' .. noun .. (#buttons == 1 and ' stays' or ' stay') .. ' in the fallback stack')
        elseif not moved then
            for _, button in ipairs(buttons) do Controls[button.id .. 'Button']:ChangeParent(row) end
            moved = true
        end
        Log('ready, ' .. noun .. ' in ' .. panel.name .. ' ' .. tostring(moved))
    end)
end
