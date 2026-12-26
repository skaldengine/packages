-- Belongs to scenes/demo.toml. Chest, stall and anvil open by themselves: the scene gives them parts.offer. The smith
-- talks because of parts.story_talk. What is left for this script is to walk and to show things.
local rpg = require("@rpg")
local dialogue = require("@story/dialogue")
local topdown = require("skald/topdown")
local board = require("skald/board")
local who = require("skald/who")
require("@rpg/hud") -- the quest and messages at the edge of the screen
require("@rpg/level") -- the bar of experience

local hero = topdown.new(world:find("hero"), { speed = 5 })
local STILL = { x = 0, y = 0 }

-- Comes when the page of a chest opens. The picture has a clip for it
on("box", function() world:find("chest"):play("open") end)

function tick(dt)
    local talking = dialogue.active
    hero:step(dt, if talking then STILL else nil)
    who.of(hero.who).still = talking
    if not talking and input:pressed("journal") then rpg.journal.open("quests") end
end

function draw()
    if dialogue.active or rpg.journal.shown() then return end
    board.count(rpg.bag.count("coin"), { icon = "coin", at = "top right" })
    board.keys({ { "move", "Walk" }, { "use", "Talk, open" }, { "journal", "Bag and quests" } }, { secs = 12 })
end
