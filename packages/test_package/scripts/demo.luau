local test = require("test_package/init")
local thing = world:find("thing")

function tick()
    thing.pos = v3(0, test.height(time.now), 0)
end
