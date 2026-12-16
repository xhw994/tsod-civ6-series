-- X5 probe (UI, a mod Context added to InGame): a ledger entry button on the top menu. Never shipped; status: probe, not yet run in game.
-- Placement per ids.md 5.4: look up /InGame/LaunchBar/ButtonStack, ChangeParent the button (and a track pip) to the end of the stack,
-- patch the three backing widths exactly as the official RealizeBacking does, then raise LuaEvents.LaunchBar_Resize(width).
-- Mode is read from Game property TSODTL_X5_MODE: unset or 0 = LaunchBar, 1 = independent button in /InGame/HUD (the fallback).
-- Commands (Game property TSODTL_X5_CMD, an increasing number, polled once a second; TSODTL_X5_CMD_KIND): 1 print state, 2 click the button
--   (opens or closes the panel), 3 close the panel, 4 place again (after changing TSODTL_X5_MODE), 5 print the layout of the whole stack.
-- Output: TSODTL_PROBE x5 part=place|resize|state|layout|click|err ...
--   place   mode=.. found=.. parent=.. stackBefore=.. stackAfter=.. backing=.. tile=.. shadow=.. events=..   (once placed)
--   resize  w=.. n=.. parent=.. hidden=.. stack=.. backing=.. needBacking=..   (every LuaEvents.LaunchBar_Resize: the official RealizeBacking ran)
--   state   placed parent hidden size window stack backing        (command 1)
--   layout  index id hidden sizeX screenX                        (command 5; the order of the stack children: ours must come after Religion and Great Works)
--   click   open=true|false
-- Judge: see RUN.txt section X5.

local TAG = 'TSODTL_PROBE'
local STACK_PATH = '/InGame/LaunchBar/ButtonStack'
local LAUNCH = '/InGame/LaunchBar/'
local m = { placed = false, mode = 'none', tries = 0, acc = 0, lastCmd = 0, resizes = 0, open = false, wait = 0 }

local function fmt(v)
    if v == nil then return 'nil' end
    if type(v) == 'number' then
        if v == math.floor(v) then return string.format('%d', v) end
        return string.format('%.2f', v)
    end
    return (tostring(v):gsub('%s', '_'))
end
local function emit(id, ...)
    local a, parts = { ... }, {}
    for i = 1, select('#', ...), 2 do parts[#parts + 1] = a[i] .. '=' .. fmt(a[i + 1]) end
    print(TAG .. ' x5 part=' .. id .. ' ' .. table.concat(parts, ' '))
end
local function gameProp(key)
    local ok, v = pcall(function() return Game.GetProperty(key) end)
    if ok and v ~= nil then return v end
    ok, v = pcall(function() return Game:GetProperty(key) end)
    if ok then return v end
end
local function call(obj, name, ...)
    if obj == nil then return 'noobj' end
    local f = obj[name]
    if type(f) ~= 'function' then return 'nomethod' end
    local ok, r = pcall(f, obj, ...)
    if not ok then return 'ERR' end
    return r
end
local function look(path)
    local ok, c = pcall(function() return ContextPtr:LookUpControl(path) end)
    if ok then return c end
end
local function parentId(control)
    local p = call(control, 'GetParent')
    if type(p) ~= 'table' and type(p) ~= 'userdata' then return tostring(p) end
    return call(p, 'GetID')
end

-- the same three widths the official RealizeBacking sets from the stack width (LaunchBar.lua, RealizeBacking)
local function PatchBacking(stack)
    call(stack, 'CalculateSize')
    local w = call(stack, 'GetSizeX')
    if type(w) ~= 'number' then return w end
    call(look(LAUNCH .. 'LaunchBacking'), 'SetSizeX', w + 116)
    call(look(LAUNCH .. 'LaunchBackingTile'), 'SetSizeX', w - 20)
    call(look(LAUNCH .. 'LaunchBarDropShadow'), 'SetSizeX', w)
    local ok, err = pcall(function() LuaEvents.LaunchBar_Resize(w) end)
    if not ok then emit('err', 'where', 'LaunchBar_Resize', 'what', tostring(err):sub(1, 60)) end
    return w
end

local function Widths()
    local stack = look(STACK_PATH)
    return call(stack, 'GetSizeX'), call(look(LAUNCH .. 'LaunchBacking'), 'GetSizeX'),
        call(look(LAUNCH .. 'LaunchBackingTile'), 'GetSizeX'), call(look(LAUNCH .. 'LaunchBarDropShadow'), 'GetSizeX')
end

local function Place()
    m.tries = m.tries + 1
    local mode = gameProp('TSODTL_X5_MODE') or 0
    if mode == 1 then
        local hud = look('/InGame/HUD')
        if hud == nil then emit('err', 'where', 'place', 'what', 'no_hud', 'try', m.tries) return false end
        Controls.HudButton:ChangeParent(hud)
        Controls.HudButton:SetHide(false)
        Controls.LedgerButton:SetHide(true)
        Controls.LedgerBolt:SetHide(true)
        m.mode, m.placed = 'hud', true
        emit('place', 'mode', 'hud', 'found', true, 'parent', parentId(Controls.HudButton), 'try', m.tries)
        return true
    end
    local stack = look(STACK_PATH)
    if stack == nil then
        emit('err', 'where', 'place', 'what', 'no_stack', 'try', m.tries)
        return false
    end
    local before = call(stack, 'GetSizeX')
    if parentId(Controls.LedgerButton) ~= 'ButtonStack' then
        Controls.LedgerButton:ChangeParent(stack)
        Controls.LedgerBolt:ChangeParent(stack)
    end
    Controls.LedgerButton:SetHide(false)
    Controls.LedgerBolt:SetHide(false)
    Controls.HudButton:SetHide(true)
    local after = PatchBacking(stack)
    m.mode, m.placed = 'launchbar', true
    local _, backing, tile, shadow = Widths()
    emit('place', 'mode', 'launchbar', 'found', true, 'parent', parentId(Controls.LedgerButton), 'stackBefore', before, 'stackAfter', after,
        'backing', backing, 'tile', tile, 'shadow', shadow, 'events', m.resizes, 'try', m.tries)
    return true
end

local function State()
    local button = m.mode == 'hud' and Controls.HudButton or Controls.LedgerButton
    local stack, backing = Widths()
    emit('state', 'placed', m.placed, 'mode', m.mode, 'parent', parentId(button), 'hidden', call(button, 'IsHidden'), 'sizeX', call(button, 'GetSizeX'),
        'window', not Controls.Window:IsHidden(), 'stack', stack, 'backing', backing, 'resizes', m.resizes, 'tries', m.tries)
end

local function Layout()
    local stack = look(STACK_PATH)
    local n = call(stack, 'GetNumChildren')
    emit('layout', 'children', n)
    if type(n) ~= 'number' then return end
    for i = 0, n - 1 do
        local child = call(stack, 'GetChildByIndex', i)
        local sx = call(child, 'GetScreenOffset')
        emit('layout', 'index', i, 'id', call(child, 'GetID'), 'hidden', call(child, 'IsHidden'), 'sizeX', call(child, 'GetSizeX'), 'screenX', sx)
    end
end

local function OnClick()
    m.open = not m.open
    Controls.StateLabel:SetText(m.open and 'open' or 'closed')
    Controls.Window:SetHide(not m.open)
    emit('click', 'open', m.open)
end

local function OnClose()
    m.open = false
    Controls.Window:SetHide(true)
    emit('click', 'open', false)
end

-- every run of the official RealizeBacking ends in this event: the button must still be in the stack and the backing must cover it
local function OnLaunchBarResize(w)
    m.resizes = m.resizes + 1
    local stack, backing = Widths()
    local button = m.mode == 'hud' and Controls.HudButton or Controls.LedgerButton
    emit('resize', 'w', w, 'n', m.resizes, 'parent', parentId(button), 'hidden', call(button, 'IsHidden'), 'stack', stack, 'backing', backing,
        'needBacking', type(w) == 'number' and w + 116 or 'nil')
end

local function OnUpdate(dt)
    if not m.placed then
        m.wait = m.wait - dt
        if m.wait <= 0 and m.tries < 20 then
            m.wait = 1
            Place()
        end
    end
    m.acc = m.acc + dt
    if m.acc < 1 then return end
    m.acc = 0
    local cmd = gameProp('TSODTL_X5_CMD')
    if type(cmd) == 'number' and cmd > m.lastCmd then
        m.lastCmd = cmd
        local kind = gameProp('TSODTL_X5_CMD_KIND') or 1
        if kind == 1 then State()
        elseif kind == 2 then OnClick()
        elseif kind == 3 then OnClose()
        elseif kind == 4 then m.placed, m.tries = false, 0
        elseif kind == 5 then Layout() end
    end
end

local function Initialize()
    Controls.LedgerButton:RegisterCallback(Mouse.eLClick, OnClick)
    Controls.HudButton:RegisterCallback(Mouse.eLClick, OnClick)
    Controls.CloseButton:RegisterCallback(Mouse.eLClick, OnClose)
    local ok, err = pcall(function() LuaEvents.LaunchBar_Resize.Add(OnLaunchBarResize) end)
    emit('place', 'mode', 'init', 'resizeListener', ok, 'err', ok and 'none' or tostring(err):sub(1, 50))
    pcall(function() Events.LoadGameViewStateDone.Add(function() m.placed, m.tries = false, 0 end) end)
    -- a mod Context starts hidden and a hidden Context gets no update ticks
    ContextPtr:SetHide(false)
    ContextPtr:SetUpdate(OnUpdate)
end

Initialize()
