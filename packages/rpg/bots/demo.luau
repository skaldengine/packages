-- scene: demo
-- time: 180
local rpg = require("@rpg")
local dialogue = require("@story/dialogue")
local U = require("skald/ui")
local hero = world:find("hero")
local bag, quests = rpg.bag, rpg.quests
local stage, beat, since, happened = 1, 0, 0, {}
local still, was, aside, side = 0, hero.pos, 0, 1

for _, name in { "box", "traded", "crafted", "level" } do
    on(name, function() happened[name] = (happened[name] or 0) + 1 end)
end

local function expect(what, is, wanted)
    if is ~= wanted then fail(`{what} is {is} and not {wanted}`) end
end
local function to(at, near)
    local way = v2(at.x - hero.pos.x, at.y - hero.pos.y)
    if vector.magnitude(way) < near then return nil end
    way = vector.normalize(way)
    if aside > 0 then way = v2(-way.y, way.x) * side + way * 0.2 end
    return { x = way.x, y = way.y }
end
local function use(name, near) return to(world:find(name).pos, near) or { use = beat % 12 == 0 } end
local function talk(answer)
    if not dialogue.active then return use("smith", 1.5) end
    if #dialogue.choices() == 0 then dialogue.next() else dialogue.choose(answer) end
    return {}
end
local function open(name, page, run)
    if not U.shown(page) then return use(name, 1.45) end
    run()
    rpg.act.page("")
    if U.shown(page) then fail(`the page '{page}' does not close`) end
    return nil
end

local STAGES = {
    function()
        if quests.state("blade") == "active" and not dialogue.active then return nil end
        return talk("Let me forge it")
    end,
    function()
        expect("making a blade away from the anvil", select(2, rpg.craft.make("blade")), "at")
        return nil
    end,
    function()
        return open("chest", "chest", function()
            rpg.act.ask("move", "cart", "iron", -2)
            rpg.act.ask("move", "cart", "coin", -4)
            expect("iron from the chest", bag.count("iron"), 2)
        end)
    end,
    function()
        return open("stall", "shop", function()
            expect("buying more than there is", select(2, rpg.act.ask("buy", "stall", "wood", 6)), "gone")
            rpg.act.ask("buy", "stall", "wood", 1)
            expect("money after buying wood", bag.count("coin"), 8)
        end)
    end,
    function()
        return open("anvil", "craft", function()
            rpg.act.ask("craft", "blade", nil, 1)
            expect("blades", bag.count("blade"), 1)
            expect("iron after forging", bag.count("iron"), 0)
            bag.wear("blade")
            expect("power of the blade", bag.stat("power"), 2)
        end)
    end,
    function()
        if quests.state("blade") == "done" and not dialogue.active then return nil end
        return talk("")
    end,
    function()
        expect("money in the end", bag.count("coin"), 18)
        expect("the level", rpg.level.now(), 2)
        rpg.journal.open("quests")
        return nil
    end,
    function()
        if since < 0.5 then return {} end
        if not rpg.journal.shown() then fail("the journal does not open") end
        rpg.journal.close()
        for _, name in { "box", "traded", "crafted", "level" } do
            if happened[name] ~= 1 then fail(`the event '{name}' came {happened[name] or 0} times`) end
        end
        pass("talk, chest, shop, anvil, quest and level")
        return {}
    end,
}

return function()
    beat += 1
    since += 1 / 60
    aside -= 1 / 60
    if beat == 1 and require("skald/bag") ~= bag then fail("skald/bag and @rpg/bag are two bags") end
    if since > 40 then fail(`stuck at stage {stage} at {hero.pos}`) end
    local keys = STAGES[stage]()
    if not keys then
        stage, since = stage + 1, 0
        return {}
    end
    if keys.x then
        still += 1 / 60
        if vector.magnitude(v2(hero.pos.x - was.x, hero.pos.y - was.y)) > 0.5 then
            was, still = hero.pos, 0
        elseif still > 0.8 then
            aside, still, side = 0.35, 0, -side
        end
    end
    return keys
end
