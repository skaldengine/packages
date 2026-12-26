local P = require("skald/parts")
local D = require("@story/dialogue/core")
local Talk = { keys = { talk = P.need("string"), text = "Talk", reach = 2.2, offset = v3(0, 1.5, 0) } }

function Talk.new(e, o)
    local file, node = string.match(o.talk, "^(.-)/([^/]+)$")
    D.node_of(D.talk_of(file or o.talk), node or "start")
    local function run(by) require("@story/dialogue").start(o.talk, { with = by }) end
    P.add(e, "use", { text = o.text, reach = o.reach, offset = o.offset, run = run })
    return {}
end

return Talk
