-- Checks the Log helper of every Talronde script. The engine reads each printed line as a format string, so a '%' in a logged text must reach print doubled.
-- engine_format below plays the engine: it turns every '%%' back into one '%'. A lone '%' would be a conversion in the engine, which is what garbled a Lua.log line once.
-- A script either has its own Log or takes the one of src/Lib/TsoDTL_Lib.lua (Stub.load_log tells which).

local Stub = require('stub_engine')

local FILES = {
    'src/Scripts/TsoDTL_Rite.lua', 'src/Scripts/TsoDTL_Eggs.lua', 'src/Scripts/TsoDTL_Mithril.lua', 'src/Scripts/TsoDTL_Dragon.lua',
    'src/Scripts/TsoDTL_Enya.lua', 'src/Scripts/TsoDTL_Andar.lua',
    'src/UI/TsoDTL_BranchActions.lua', 'src/UI/TsoDTL_DragonActions.lua', 'src/UI/TsoDTL_EggActions.lua', 'src/UI/TsoDTL_Ledger.lua',
}

local function count_prints(source)
    return select(2, source:gsub('[^%w_]print%(', ''))
end

local function engine_format(line)
    return (line:gsub('%%%%', '%%'))
end

test('log: every script doubles a percent sign before print, so the engine reads the line back as written', function()
    for _, relpath in ipairs(FILES) do
        local Log, printed = Stub.load_log(relpath)
        local text = 'reward +30% production, 100%d done, %s %p %'
        Log(text)
        check_eq(#printed, 1, relpath .. ': one print')
        check(printed[1]:find('^%[TsoDTL%] ') ~= nil, relpath .. ': the prefix is kept')
        if relpath:find('/Scripts/', 1, true) then
            check(printed[1]:find('^%[TsoDTL%] ' .. relpath:match('TsoDTL_(%w+)%.lua') .. ': ') ~= nil, relpath .. ': the prefix names the script')
        end
        check_eq(engine_format(printed[1]):sub(-#text), text, relpath .. ': the engine reads the message back unchanged')
        check((printed[1]:gsub('%%%%', '')):find('%%') == nil, relpath .. ': no lone percent sign reaches print')
    end
end)

test('log: a text that is not a string still logs, and the helper is the only print a script goes through', function()
    for _, relpath in ipairs(FILES) do
        local Log, printed, holder = Stub.load_log(relpath)
        Log(42)
        Log(nil)
        check(printed[1]:find('42', 1, true) ~= nil and printed[2]:find('nil', 1, true) ~= nil, relpath .. ': numbers and nil are written')
        check_eq(count_prints(holder), 1, relpath .. ': print is called in one place only')
        local file = assert(io.open(MOD_ROOT .. '/' .. relpath, 'r'))
        local source = file:read('*a')
        file:close()
        check_eq(count_prints(source), holder == source and 1 or 0, relpath .. ': no print beside the helper')
    end
end)
