local NAMES = {
    "act", "bag", "codex", "craft", "feats", "hints", "hud", "journal", "level", "map", "quests", "quick", "shop",
    "skills",
}
return setmetatable({}, {
    __index = function(all, name)
        if not table.find(NAMES, name) then
            error(`@rpg has no '{name}'. There are: {table.concat(NAMES, ", ")}`, 2)
        end
        local module = require("@rpg/" .. name)
        rawset(all, name, module)
        return module
    end,
})
