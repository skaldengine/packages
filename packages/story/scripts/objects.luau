-- Belongs to scenes/objects.toml. The component story_talk of the keeper begins the conversation
local story = require("@story")
local player = require("skald/player")
local me = player.new(world:find("hero"), { kind = "third", move = { speed = 2.4 } })

function tick(dt)
    story.update(time.real_dt)
    me.active = not (story.dialogue.active or story.active)
end
function draw()
    story.draw()
end
