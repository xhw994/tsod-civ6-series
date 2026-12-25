-- Generic AutoplayManager controller. State: GameCore_Tuner.
-- Prepended with `local RT = { cmd='start', turns=N }` or `local RT = { cmd='status' }`.
-- At 10 fps SetActive(true) takes effect on the next frame; callers must wait before polling status.
local P = RT or {}
if P.cmd == "start" then
    local n = tonumber(P.turns) or 1
    AutoplayManager.SetTurns(n)
    AutoplayManager.SetReturnAsPlayer(P.player or 0)
    AutoplayManager.SetObserveAsPlayer(P.player or 0)
    AutoplayManager.SetActive(true)
    print("TSOD_HARNESS part=autoplay action=start turns=" .. n .. " turn=" .. Game.GetCurrentGameTurn())
else
    print("TSOD_HARNESS part=autoplay action=status turn=" .. Game.GetCurrentGameTurn()
        .. " active=" .. tostring(AutoplayManager.IsActive()))
end
