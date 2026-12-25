# Fighting games

One against one, seen from the side. A fighter is a file with its moves: steps, boxes, damage, what follows what. Input with motions, blocks, throws, combos, projectiles, meter, rounds, camera, display and a computer in four strengths come with the package, so do a training room and play over the network with rollback.

```lua
local duel = require("@duel")
local game

function start() game = duel.new({ fighters = { "rook", "vale" } }) end
function tick(dt) game:tick(dt) end
function draw() game:draw() end
```

[docs/duel.md](docs/duel.md) explains the files and all options. The scene `demo` lets you fight Vale with Rook, both are in `demo/` and can be copied into `fighters/` of a game.

## Where it comes from

All of it was made for Skald: the scripts, the clips and the effect by hand, the figure, the things on the stage and the sounds with Skald's own generators. Everything is under the [Apache License 2.0](LICENSE).
