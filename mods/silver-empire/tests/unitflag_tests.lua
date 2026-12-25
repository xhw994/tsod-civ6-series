-- Stub tests for the Heroes-mode flag script (UI/UnitFlagManager_TsoDSE.lua). Run from the mod root: luajit tests/unitflag_tests.lua
-- They prove which base script it includes, with and without Better Builder Charges Tracking and Barbarian Clans,
-- and that the parked Soldrin hero stays hidden on top of each. The engine's include() of a missing file is checked in game.

local failures, passes = 0, 0
local function check(ok, name)
    if ok then passes = passes + 1 else failures = failures + 1; io.write('FAIL: ' .. name .. '\n') end
end

local function Load(bChargesMod, bClans)
    local env = { included = {}, hidden = {} }
    setmetatable(env, { __index = _G })
    local function DefineBase()
        env.Initialize = function() end
        env.ShouldHideFlag = function() return false end
        env.UnitFlag = { UpdateVisibility = function() end }
    end
    env.include = function(sFile)
        env.included[#env.included + 1] = sFile
        if sFile == 'UnitFlagManager_BuilderCharges' then
            if bChargesMod then DefineBase() end
        else
            DefineBase()
        end
    end
    env.GameConfiguration = { GetValue = function(k) return k == 'GAMEMODE_BARBARIAN_CLANS' and bClans or nil end }
    local tProps = { TSOD_SOLDRIN_HERO = 7, TSOD_SOLDRIN_BODY = 8 }
    env.Players = { [0] = { GetProperty = function(_, k) return tProps[k] end } }
    local chunk = assert(loadfile('src/UI/UnitFlagManager_TsoDSE.lua'))
    setfenv(chunk, env)
    chunk()
    return env
end

local function Unit(id)
    return { GetOwner = function() return 0 end, GetID = function() return id end }
end

local tCases = {
    { name = 'plain',        mod = false, clans = false, expect = 'UnitFlagManager_BuilderCharges,UnitFlagManager' },
    { name = 'clans',        mod = false, clans = true,  expect = 'UnitFlagManager_BuilderCharges,UnitFlagManager_BarbarianClansMode' },
    { name = 'charges mod',  mod = true,  clans = false, expect = 'UnitFlagManager_BuilderCharges' },
    { name = 'mod + clans',  mod = true,  clans = true,  expect = 'UnitFlagManager_BuilderCharges' },
}
for _, c in ipairs(tCases) do
    local env = Load(c.mod, c.clans)
    check(table.concat(env.included, ',') == c.expect, c.name .. ': includes ' .. table.concat(env.included, ','))
    check(env.ShouldHideFlag(Unit(7)) == true, c.name .. ': parked hero hidden')
    check(env.ShouldHideFlag(Unit(8)) == false, c.name .. ': body keeps its flag')
    local bHid = false
    env.UnitFlag.UpdateVisibility({ GetUnit = function() return Unit(7) end,
        m_Instance = { Anchor = { SetHide = function(_, b) bHid = b end } } })
    check(bHid == true, c.name .. ': visibility update keeps it hidden')
end

io.write(string.format('unit flag tests: %d passed, %d failed\n', passes, failures))
os.exit(failures == 0 and 0 or 1)
