-- luajit -joff trace.lua <mod root> <out file> [filter]: runs the tests of that root and writes every engine call of the stubs that changes something, by test.
-- Called by compare.py. A stub function counts when its name matches MUT; its arguments are read through a debug hook, so the stubs need no change.
local root, out, filter = arg[1], arg[2], arg[3]
MOD_ROOT = root
package.path = root .. '/tests/?.lua;' .. package.path
local MUT = { '^Set', '^Change', '^Create', '^Remove', '^Add$', '^Kill', '^Init', '^Send', '^Attach', '^Request', '^Grant', '^Restore', '^Move', '^Destroy', '^Lookup$',
    '^GetRand', '^print$', '^Place', '^Finish', '^Unlock', '^Declare', '^Make', '^Earn', '^Reset', '^Calculate', '^Play', '^Hide', '^Show', '^Register', '^Clear', '^Add', '^Dismiss', '^Release', '^Get.*Instance', '^Reparent', '^Process' }
local lines, names = {}, {}
local function name_of(info)
    if info.what == 'C' then return nil end
    local key = info.source .. ':' .. info.linedefined
    if names[key] == nil then
        names[key] = false
        local file = info.source:match('^@(.*)')
        if file and file:find('tests', 1, true) then
            if not lines[file] then lines[file] = {}; for l in io.lines(file) do table.insert(lines[file], l) end end
            local text = lines[file][info.linedefined] or ''
            local set = {}
            for n in text:gmatch('function%s+([%w_.:]+)%s*%(') do table.insert(set, n:match('([%w_]+)$')) end
            for n in text:gmatch('([%w_]+)%s*=%s*function') do table.insert(set, n) end
            for _, n in ipairs(set) do for _, p in ipairs(MUT) do if n:find(p) then names[key] = n end end end
        end
    end
    return names[key]
end
local function show(v, depth)
    if type(v) == 'table' then
        for _, k in ipairs({ 'typeName', 'name', 'Name', 'id', 'ID', 'index', 'civ' }) do
            local x = rawget(v, k)
            if type(x) == 'string' or type(x) == 'number' then return '<' .. k .. '=' .. x .. '>' end
        end
        if depth > 1 then return '{}' end
        local parts = {}
        for k, x in pairs(v) do if type(x) ~= 'function' then table.insert(parts, tostring(type(k) == 'table' and 'T' or k) .. '=' .. show(x, depth + 1)) end end
        table.sort(parts)
        return '{' .. table.concat(parts, ',') .. '}'
    end
    if type(v) == 'function' or type(v) == 'userdata' then return type(v) end
    return tostring(v)
end
local log
local function hook()
    local info = debug.getinfo(2, 'S')
    local n = name_of(info)
    if n then
        local parts, i = { n }, 1
        while true do local k, v = debug.getlocal(2, i); if not k then break end; if k:sub(1, 1) ~= '(' then table.insert(parts, show(v, 0)) end; i = i + 1 end
        i = -1
        while true do local k, v = debug.getlocal(2, i); if not k then break end; table.insert(parts, show(v, 0)); i = i - 1 end
        table.insert(log, (table.concat(parts, ' | '):gsub('\n', '\\n')))
    end
end
function check() end
function check_eq() end
local registered
function test(name, fn) table.insert(registered, { name = name, fn = fn }) end
local f = assert(io.open(out, 'w'))
local real_print = print
for _, file in ipairs({ 'andar', 'dragon', 'eggs', 'enya', 'greeting', 'heragor', 'ledger_ui', 'mithril', 'rite' }) do
    if not filter or file:find(filter, 1, true) then
        registered = {}
        assert(loadfile(root .. '/tests/' .. file .. '_tests.lua'))()
        for _, t in ipairs(registered) do
            log = {}
            debug.sethook(hook, 'c')
            local ok, err = pcall(t.fn)
            debug.sethook()
            print = real_print
            f:write('## ' .. file .. ' / ' .. t.name .. '\n', table.concat(log, '\n'), '\n')
            if not ok then f:write('!! ' .. tostring(err):gsub('^.-/tests/', 'tests/') .. '\n') end
        end
    end
end
f:close()
