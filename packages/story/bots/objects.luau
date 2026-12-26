-- scene: objects
-- time: 60
local dialogue = require("@story/dialogue")
local hero, keeper = world:find("hero"), world:find("keeper")
local taps, said, answered = 0, 0, false

local function to(place)
    local way, ahead = vector.normalize(flat(place - hero.pos)), vector.normalize(flat(cam.target - cam.pos))
    return { x = vector.dot(way, vector.cross(ahead, UP)), y = vector.dot(way, ahead) }
end
on("line", function() said += 1 end)

return function()
    if keeper:get("story_talk").talk ~= "keeper" then fail("the component story_talk has lost its key") end
    if dialogue.active then
        if #dialogue.choices() == 0 then
            dialogue.next()
        else
            answered = dialogue.choose("Good night") or answered
        end
        return {}
    end
    if answered then
        if said < 3 then fail(`only {said} lines were said`) end
        pass(`the component begins the conversation, {said} lines`)
    end
    if dist(hero.pos, keeper.pos) > 1.7 then return to(keeper.pos) end
    taps += 1
    return { use = taps % 15 == 0 }
end
