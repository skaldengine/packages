# A hero for 2D platform games

Runs, jumps, slides down walls and off them again, dashes and swims. The jump forgives what a hand does a moment too late or too early: just after an edge it still counts, and just before the ground already.

```lua
local platformer = require("@platformer")
local hero = platformer.new(world:find("hero"), { speed = 7, jumps = 2 })

function tick(dt) hero:step(dt) end
```

[docs/platformer.md](docs/platformer.md) lists all numbers. The scene `demo` has a place for each thing it can do.

## Where it comes from

All of it was made for Skald. The pictures were drawn by code, see [scripts/flat_art](https://github.com/skaldengine/skald/tree/main/scripts/flat_art) in the repository of Skald. Everything is under the [Apache License 2.0](LICENSE).
