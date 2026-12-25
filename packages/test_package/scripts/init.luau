local M = {}

function M.height(seconds)
    return math.clamp(seconds, 0, 1)
end

return M
