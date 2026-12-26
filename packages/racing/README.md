# Racing

Races with the package [cars](https://github.com/skaldengine/packages/tree/main/packages/cars): a grid with lights, laps, places and times, opponents, pit stops, a ghost of the best lap, replays, rain during the race. Around it a workshop with parts and money, championships, liveries and points for drifting. Up to eight people race over the network.

```lua
local drive, race = require("@cars"), require("@racing")
local player = world:find("player")

function start() race.start({ cars = { player }, rivals = 3, laps = 3 }) end
function tick(dt)
    drive.input(player.car, dt)
    drive.camera(player.car, dt)
end
function draw()
    race.hud()
    drive.hud(player.car)
end
```

- [docs/race.md](docs/race.md): races, pit stops, replays, several people at one screen, over the network
- [docs/racing_game.md](docs/racing_game.md): workshop, championships, liveries, damage, weather, drifting
- [Tracks and opponents](https://skaldengine.github.io/skald/docs/racing.html) are part of Skald

The scene `demo` is a race over two laps against three karts. `skald new mygame --kind racing` makes a similar game of your own.

## Where it comes from

All of it was made for Skald: the scripts and the track by hand, the gantry, the flag and the tree with Skald's own generators. Everything is under the [Apache License 2.0](LICENSE).
