local D = require("@story/dialogue/core")

local Talk = component({
    talk = "",
    text = "Talk",
    reach = slider(2.2, 0, 10, "m"),
    offset = v3(0, 1.5, 0),
})
Talk.main = "talk"
Talk.help = {
    "Whoever walks up and presses the key begins a conversation",
    talk = "File in dialogue/ without .talk, mara/ask begins at a part",
    text = "What stands beside the key",
    reach = "How close a player has to be",
    offset = "Where the text stands, measured from the object",
}

function Talk:start()
    if self.talk == "" then error('story_talk needs talk = "…", the name of a file in dialogue/', 0) end
    local file, node = string.match(self.talk, "^(.-)/([^/]+)$")
    D.node_of(D.talk_of(file or self.talk), node or "start")
    local use = self.object:get("use")
        or self.object:add("use", { text = self.text, reach = self.reach, offset = self.offset })
    use.run = function(by) require("@story/dialogue").start(self.talk, { with = by }) end
end

return Talk
