-- scene: demo
-- time: 30
local core = require("@duel/core")
local desc = require("@duel/desc")
local mind = require("@duel/mind")
local rules = require("@duel/rules")

local law = rules.define("again", data("demo/rules"))
local who = {
    desc.define("again_rook", data("demo/rook")),
    desc.define("again_vale", data("demo/vale")),
}
local function fresh(seed: number)
    local fight = core.new(law, who, seed)
    fight.s.mind_1, fight.s.mind_2 = mind.new("brutal"), mind.new("normal")
    return fight
end
local function run(fight, steps: number)
    for _ = 1, steps do
        local s = fight.s
        local one, two = mind.think(fight, 1, s.mind_1), mind.think(fight, 2, s.mind_2)
        core.step(fight, one, two)
    end
end

local first, second, kept = fresh(42), fresh(42), nil
local other = fresh(43)
local rounds, middle = 0, 0

return function()
    rounds += 1
    run(first, 60)
    run(second, 60)
    run(other, 60)
    if core.sum(first.s) ~= core.sum(second.s) then
        fail(`two duels with the same seed differ after {rounds * 60} steps`)
    end
    if rounds == 15 then
        kept, middle = core.copy(first.s), core.sum(first.s)
    elseif rounds == 30 then
        if core.sum(first.s) == core.sum(other.s) then fail("another seed makes no difference") end
        if core.sum(kept) ~= middle then fail("a copy changes when the duel goes on") end
        local after = core.sum(first.s)
        first.s = core.copy(kept)
        run(first, 900)
        if core.sum(first.s) ~= after then fail("going back 15 seconds and playing again ends differently") end
        pass("the same seed makes the same duel, also after going back")
    end
    return nil
end
