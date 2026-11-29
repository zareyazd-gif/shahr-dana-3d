-- Daily local play budget; independent of question progress.
local M = {}
M.limit = 40 * 60
function M.advance(state, day, elapsed)
    if state.day ~= day then state.day = day; state.used = 0 end
    state.used = math.min(M.limit, math.max(0, tonumber(state.used) or 0) + math.max(0, elapsed))
    return state.used >= M.limit
end
return M
