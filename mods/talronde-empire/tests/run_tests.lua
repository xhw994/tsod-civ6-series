-- Runs every tests/*_tests.lua against the stub engine. Run from the mod root: luajit tests/run_tests.lua [file-name-filter]
-- A test file calls test(name, fn); inside fn, check(cond, message) records a failure instead of stopping.
-- Exit status is 1 when any check fails or any test raises an error.

local dir = (arg and arg[0] and arg[0]:match('^(.*)[/\\][^/\\]*$')) or '.'
MOD_ROOT = dir .. '/..'
package.path = dir .. '/?.lua;' .. package.path

local filter = arg and arg[1]
local windows = package.config:sub(1, 1) == '\\'
local listing = windows and ('dir /b "' .. dir:gsub('/', '\\') .. '\\*_tests.lua"') or ('ls "' .. dir .. '"')
local files = {}
local handle = assert(io.popen(listing))
for name in handle:lines() do
    if name:match('_tests%.lua$') and name ~= 'run_tests.lua' and (not filter or name:find(filter, 1, true)) then table.insert(files, name) end
end
handle:close()
table.sort(files)

local passes, failures, current = 0, 0, nil

function check(cond, message)
    if cond then
        passes = passes + 1
    else
        failures = failures + 1
        io.write('FAIL: ' .. current .. ': ' .. tostring(message) .. '\n')
    end
end

function check_eq(actual, expected, message)
    check(actual == expected, string.format('%s (got %s, want %s)', tostring(message), tostring(actual), tostring(expected)))
end

local registered
function test(name, fn) table.insert(registered, { name = name, fn = fn }) end

for _, file in ipairs(files) do
    registered = {}
    local chunk, err = loadfile(dir .. '/' .. file)
    if chunk then
        local ok, run_err = pcall(chunk)
        if not ok then err = run_err end
    end
    if err then
        failures = failures + 1
        io.write('ERROR: ' .. file .. ': ' .. tostring(err) .. '\n')
    end
    for _, t in ipairs(registered) do
        current = file .. ' / ' .. t.name
        local ok, run_err = pcall(t.fn)
        if not ok then
            failures = failures + 1
            io.write('ERROR: ' .. current .. ': ' .. tostring(run_err) .. '\n')
        end
    end
end

if #files == 0 then
    io.write('no *_tests.lua files found\n')
    os.exit(1)
end
io.write(string.format('%d files, %d passed, %d failed\n', #files, passes, failures))
os.exit(failures == 0 and 0 or 1)
