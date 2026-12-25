-- Checks the Log helper of every Talronde script. The engine reads each printed line as a format string, so a '%' in a logged text must reach print doubled.
-- engine_format below plays the engine: it turns every '%%' back into one '%'. A lone '%' would be a conversion in the engine, which is what garbled a Lua.log line once.

local FILES = {
    'src/Scripts/TsoDTL_Rite.lua', 'src/Scripts/TsoDTL_Eggs.lua', 'src/Scripts/TsoDTL_Mithril.lua', 'src/Scripts/TsoDTL_Dragon.lua',
    'src/UI/TsoDTL_BranchActions.lua', 'src/UI/TsoDTL_DragonActions.lua', 'src/UI/TsoDTL_EggActions.lua', 'src/UI/TsoDTL_Ledger.lua',
}

local function read(relpath)
    local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
    local text = file:read('*a')
    file:close()
    return text
end

local function engine_format(line)
    return (line:gsub('%%%%', '%%'))
end

-- The Log of one script, loaded with a print that records, the recorded lines, and how many print calls the script and the library behind its Log hold.
-- A script without a helper of its own takes Log from src/Lib/TsoDTL_Lib.lua, under the name it gives to Kit or to ActionRow.
local function load_helper(relpath)
    local source, printed = read(relpath), {}
    local env = setmetatable({ print = function(...) table.insert(printed, table.concat({ ... }, ' ')) end }, { __index = _G })
    local helper = source:match('local function Log%(text%)\n.-\nend')
    local name = source:match("Kit%('([^']+)'%)") or source:match("ActionRow%(%{\n    name = '([^']+)',")
    assert(helper or name, relpath .. ': no Log helper')
    if not helper then
        helper = read('src/Lib/TsoDTL_Lib.lua')
        source = source .. helper
        helper = helper .. "\nlocal Log = TsoDTL.Kit('" .. name .. "')"
    end
    local chunk = assert(loadstring(helper .. '\nreturn Log', '=' .. relpath))
    setfenv(chunk, env)
    return chunk(), printed, source
end

test('log: every script doubles a percent sign before print, so the engine reads the line back as written', function()
    for _, relpath in ipairs(FILES) do
        local Log, printed = load_helper(relpath)
        local text = 'reward +30% production, 100%d done, %s %p %'
        Log(text)
        check_eq(#printed, 1, relpath .. ': one print')
        check(printed[1]:find('^%[TsoDTL%] ') ~= nil, relpath .. ': the prefix is kept')
        check_eq(engine_format(printed[1]):sub(-#text), text, relpath .. ': the engine reads the message back unchanged')
        check((printed[1]:gsub('%%%%', '')):find('%%') == nil, relpath .. ': no lone percent sign reaches print')
    end
end)

test('log: a text that is not a string still logs, and the helper is the only print a script has', function()
    for _, relpath in ipairs(FILES) do
        local Log, printed, source = load_helper(relpath)
        Log(42)
        Log(nil)
        check(printed[1]:find('42', 1, true) ~= nil and printed[2]:find('nil', 1, true) ~= nil, relpath .. ': numbers and nil are written')
        local _, calls = source:gsub('[^%w_]print%(', '')
        check_eq(calls, 1, relpath .. ': print is called in one place only')
    end
end)
