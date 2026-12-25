-- scene: demo
-- time: 120
local story = require("@story")
local dialogue = story.dialogue
local hero, keeper, lantern = world:find("hero"), world:find("keeper"), world:find("lantern")
local wanted = { "Who lit it before", "Where is she now", "I can reach it" }
local asked, said, shots, taps, since = 0, {}, 0, 0, 0

on("line", function(e) said[e.key] = e.who end)
on("lantern_lights", function() shots += 1 end)

local function to(place)
    local way, ahead = vector.normalize(flat(place - hero.pos)), vector.normalize(flat(cam.target - cam.pos))
    return { x = vector.dot(way, vector.cross(ahead, UP)), y = vector.dot(way, ahead) }
end
local function answer()
    local offered = dialogue.choices()
    if #offered == 0 then
        dialogue.next()
        return
    end
    if since < 0.3 then return end
    local next_one = wanted[asked + 1]
    if not next_one then fail("the keeper asks again although the lantern burns") end
    for _, text in offered do
        if text:sub(1, #next_one) == next_one then
            asked, since = asked + 1, 0
            dialogue.choose(text)
            return
        end
    end
    fail(`'{next_one}' is not among the answers: {table.concat(offered, ", ")}`)
end
local function talked()
    if asked < #wanted then fail(`the conversation ended after {asked} answers`) end
    if shots ~= 1 then fail(`the cutscene lit the lantern {shots} times`) end
    if not facts.lantern.lit or lantern.power < 20 then fail(`the lantern stays dark, its power is {lantern.power}`) end
    if dialogue.visits("keeper/after") > 0 then
        local lines = 0
        for _ in said do
            lines += 1
        end
        pass(`{lines} lines, {asked} answers and a cutscene, and the keeper remembers the lantern`)
    end
end

return function(dt)
    if require("skald/dialogue") ~= dialogue then fail("skald/dialogue and @story/dialogue are two conversations") end
    since += dt
    if since > 60 then fail(`nothing goes on at {hero.pos}, after {asked} answers`) end
    if story.active then
        if not dialogue.active then fail("the conversation ended when the cutscene began") end
        return {}
    end
    if dialogue.active then
        answer()
        return {}
    end
    if asked > 0 then talked() end
    if dist(hero.pos, keeper.pos) > 1.7 then return to(keeper.pos) end
    taps += 1
    return { use = taps % 15 == 0 }
end
