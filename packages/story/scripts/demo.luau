-- Belongs to scenes/demo.toml. What is said stands in dialogue/keeper.talk, what is true in facts.toml, the shots in
-- cutscenes/lantern.toml. In the package these files lie below example/.
local story = require("@story")
local player = require("skald/player")
local board = require("skald/board")

local lantern = world:find("lantern")
local me = player.new(world:find("hero"), { kind = "third", move = { speed = 2.4, sprint = 4 } })

function start()
    -- After loading a saved game the lantern has to burn if it burned before
    if facts.lantern.lit then
        lantern.power, lantern.glow = 24, 1.6
    end
end

function tick(dt)
    -- Moves the black bars and listens to the key that skips a cutscene
    story.update(time.real_dt)
    -- The hero stands still while somebody talks or a cutscene runs
    me.active = not (story.dialogue.active or story.active)
end

function draw()
    story.draw()
    if me.active then
        board.keys({ { "move", "Walk" }, { "look", "Look around" }, { "use", "Talk" } }, { secs = 12 })
    end
end
