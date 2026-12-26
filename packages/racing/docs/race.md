# Races

Start, laps, results, opponents, pit stops, replays and races over the network, for [cars](https://skaldengine.github.io/skald/docs/cars.html) on a [track](https://skaldengine.github.io/skald/docs/racing.html). Parts and tuning, championships over several scenes, liveries, weather in the race and drifting are in [A racing game](racing_game.md).

```sh
skald package add racing cars
```

Everything here is `@racing`, `drive` is the package `@cars`.

## A race

```lua
local race = require("@racing")
race.start{ laps = 5, cars = { "player", "rival_1", "rival_2" } }
```

| | |
|---|---|
| `race.start{ … }` | See below. An option it does not know is reported in the log |
| `race.state` | `"none"` before the first race, `"grid"`, `"countdown"`, `"racing"`, `"finished"` |
| `race.clock` | Seconds since the start |
| `race.order()` | List of `{ car, place, lap, gap, behind, best, last, time, done }`. `time` is there after the finish |
| `race.place(e)` | Place of one car, 0 = it is not in the race |
| `race.results()` | The same after the finish |
| `race.hud{ player, pane, list, map, names, delta, strategy }` | Position, laps, times, map. `delta` = name of a [ghost](racing_game.md#the-best-lap) to compare with, `strategy = false` hides [fuel, tyres and forecast](racing_game.md#pit-strategy). `names = { player = "You" }` shows something else than the name of the entity. `pane` = picture of a split screen, there without the list of the cars unless `list = true`. Written in the font `race` of [`ui.toml`](https://skaldengine.github.io/skald/docs/texts.html#fonts) if there is one |
| `race.leave(e)`, `race.take()` | A person goes and a driver goes on for them, false = this car was nobody's in the race; a person comes and gets the best placed car that a driver still drives, or nil |
| `race.cup{ rounds, points, name }` | A [championship](#championship) over several races |

Keys of `race.start`:

| Key | Default | |
|---|---|---|
| `cars` | `{ "player" }` | Names or entities. They stand on the grid in this order |
| `player` | the first of `cars` | Whose finish ends the race. The car gets no driver, and loses the one it has |
| `players` | `{ player }` | The same for several people. The race ends when all of them are home. Whoever is there first is driven on by the computer until then |
| `rivals`, `makes`, `paints` | 0 | So many opponents are added, with these cars in turn (the player's without `makes`) and these tables of materials for [`paint`](https://skaldengine.github.io/skald/docs/scene-format.html#entity-a-thing) |
| `names` | `rival 1`, … | List of names for the opponents that are added |
| `last` | true | The players start behind the opponents that were added |
| `level` | 0.8 | Of the opponents, see below. Each gets a little more or less |
| `laps`, `grid`, `countdown` | 3, 1.5, 3 | Laps, seconds before the lights, seconds of the lights |
| `rolling` | false | The cars are free from the beginning |
| `watch` | false | The player's car drives itself too |
| `wear` | 1 | Tyres and fuel go this many times as fast, so that a short race has [stops](#pit-stops) too |
| `pits` | false | true or a table: stops at the [pit lane](#pit-stops) |
| `damage` | – | 0 to 1: how much of the [damage](racing_game.md#damage) all cars feel. Without it as each car has it |
| `weather` | false | true, a plan or a chance: [rain during the race](racing_game.md#weather-in-a-race) |
| `replay` | false | true or a number of seconds: record for a [replay](#replays) |
| `on_start`, `on_finish` | | Functions. `on_finish(results)` |

`race.start` during a race begins it again, also from the [pause menu](https://skaldengine.github.io/skald/docs/settings.html): `menu.pause({ restart = begin })` with the function that calls it. The cars that were added are replaced, everybody else is repaired and put on the grid with the tyres they began with, laps, stops and the recording start from nothing, and cameras of `drive` jump along. Drivers a script has given to a car stay, those `race` gave get the new `level`. The function behind an old `on_finish` is not called any more, but one that already runs and waits goes on: show results in `draw` while `race.state == "finished"` rather than after a `wait`.

A driver whose car lies on its roof or cannot get free is put back on the road. For the player that is `car:reset()`, on the action `reset` in `drive.input`.

Fields of a car on a track: `along` (m from the start), `across` (m from the middle, right is positive; nil out in the fields, more than about 30 m beside the road, where `along` stays what it was when the car left), `lap`, `sector`, `lap_time`, `best`, `last`, `total` (metres since the starting line, below 0 on the grid; without a grid since it was put there), `wrong_way`, `off_track`. `car:grid(n)` puts it on a slot of the grid, `car.held = true` keeps it there. `car:reset()` puts it back on the road.

`on("lap", …)`: `e.who`, `e.lap`, `e.time`, `e.best`. `on("sector", …)`: `e.who`, `e.sector`, `e.time`, `e.gap`. Laps count only if every sector was passed in order.

`on("race_finish", …)`: `e.who`, `e.place`, `e.time`, for everybody who crosses the line at the end, people and drivers.

Ghosts: `race.ghost.save("ring")` keeps the best lap, `race.ghost.show("ring")` lets it drive along, `race.ghost.time("ring")` is its time or nil. Call the first two once, in `start`. They follow the entity `player`, or the one given as the second value: for two people call both once for each, `race.ghost.save("ring", car_1)` and so on. The best lap is then the best of both, and both ghosts are seen in both pictures.

### Championship

`rounds` are the names of scenes, each with a race of its own. The points of everybody are kept in `store` under the name of their entity, so give opponents the same `names` in every race.

```lua
local cup = race.cup({ rounds = { "ring", "pass" }, points = { 10, 6, 4, 2, 1 } })
race.start({ rivals = 4, names = { "Ada", "Bruno", "Cleo", "Dario" }, on_finish = function(results)
    cup.add(results)
end })
```

| | |
|---|---|
| `cup.add(results)` | Gives the points of one race and goes one round further. Returns the standings |
| `cup.standings()` | List of `{ name, points }`, the best one first |
| `cup.round()`, `cup.done()` | Number of the round that comes next; are all of them over? |
| `cup.next()` | Changes to the scene of that round |
| `cup.reset()` | Starts again from nothing |

`points` are 25, 18, 15, 12, 10, 8, 6, 4, 2, 1 without an entry. With a `name` several championships exist side by side.

## Pit stops

The lane is a strip beside the road. The track needs ground there: a `[[patch]]` of asphalt or concrete, and no wall in between.

```toml
# tracks/ring.toml
[pit]
from = 40            # metres along the road between which the speed limit holds
to = 220
side = "right"
speed = 22           # m/s
```

| Key | Default | |
|---|---|---|
| `from`, `to`, `side` | required, required, `"right"` | `to` lies behind `from`, also on a track that starts elsewhere |
| `lane`, `stand` | 5, 9 | Metres from the edge of the road to the middle of the lane and of the stands |
| `stands` | 12 | Spread evenly between `from` and `to` |
| `speed` | 22 | m/s |
| `blend` | 70 | Metres before and after it on which drivers change over, on a short circuit no more than fit into the rest of the lap |

```lua
race.start{ laps = 8, rivals = 7, wear = 12, pits = { must = 1 } }
on("pit_stop", function(e) print(e.who.name, e.time, e.tyres, e.stops) end)
```

| Key of `pits` | Default | |
|---|---|---|
| `must` | 0 | Drivers come in at least this often. What happens to somebody who does not is up to the game |
| `rain` | `"rain"` | Tyres for a wet road, a [tyre](https://skaldengine.github.io/skald/docs/cars.html#tyres) of the game or a preset |
| `worn` | 0.7 | `wear` of a tyre at which drivers come in |
| `change`, `flow`, `mend` | 2.6, 12, 9 | Seconds for four tyres, litres per second, seconds for a wreck |

Drivers come in with a flat or worn tyre, with fuel for less than the next lap and a bit, with the wrong tyres for the weather, or badly damaged. A person drives into the lane, where the limiter holds the speed, and stops anywhere in it: the car stands until the work is done. They get the tyres for the weather and fuel to the end. `race.pit.order(player)` is a table in which a menu changes that before the stop: `tyres` (a name, or false to keep them), `fuel` (litres) and `mend` (true or false). `race.pit.see(player)` tells `why` it is time for one, `inside`, the seconds `left` and the `stops` so far; `race.hud` shows it.

Without `race`: `car.in_pit`, `car:pit(stand)` sends a driver in, `car.stopping` is `"in"`, `"there"` or `"out"`, and `car:leave_pit()` lets it go. `world:track().pit` has `from`, `length`, `speed` and `stands`.

## Replays

```lua
race.start{ laps = 3, rivals = 5, replay = true, on_finish = function()
    race.replay.play{ on_end = show_results }
end }
```

With `replay = true` the last ten minutes are recorded, 30 times a second and for all cars: place, steering, suspension, wheels, pedals, engine. That is about 60 bytes per car and picture, or 9 MB for eight cars and ten minutes. In a replay nobody drives. Smoke, dust, brake lights and engines come back from the tape, and a cubic curve between the pictures keeps slow motion smooth.

| | |
|---|---|
| `race.replay.play{ … }` | Shows it. The race stands still, and the camera and the displays of the game step back |
| `race.replay.stop()` | Puts every car back where it was |
| `race.replay.next()`, `skip(seconds)` | Next shot; forward or back |
| `race.replay.input(input)` | In `tick`: left and right wind the tape, `use` pauses, `camera` changes the shot |
| `on`, `t`, `speed`, `paused` | Is it running, where, how fast. The last two can be set |
| `moments` | `{ t, kind, who, with }`: every `"crash"` above 8 m/s, `"overtake"` and the `"finish"` |

| Key of `play` | Default | |
|---|---|---|
| `who` | | A car, or its name. Without it, the car with the closest pursuer, chosen anew for every shot |
| `from`, `to` | all | Seconds of `time.now` during the race |
| `speed` | 1 | 0.5 = slow motion |
| `moments` | false | Only the `moments`, crashes slowed down |
| `views` | a mix | Shots in turn: those of [`drive.view`](https://github.com/skaldengine/packages/blob/main/packages/cars/docs/drive.md#functions) |
| `loop`, `hud`, `on_end` | false, true | Again from the start; name and time bar; a function for the end |

A replay fills the first picture. On a [split screen](#several-people) call `cam:split(1)` before `play`, and `cam:split(2)` in `on_end`.

What broke stays broken: the tape knows where cars were, not the damage to them or to a fence. It does not run while others play along over the network. `world:record_cars(seconds)`, `world:replay_cars(t)` (nil = end) and `world:recorded_cars()` (from, to) do the same without `race`, for instance for a game with its own cameras. Nothing is recorded while a replay runs. `world:replay_cars(t)` jumps over such a hole and returns the second it really shows.

## Several people

`drive.seat` is one person: a device, a camera, a part of the screen. It fits into [`skald/players`](https://skaldengine.github.io/skald/docs/building-blocks.html#skaldplayers), which lets people in by a key press and divides the screen. The scene needs `preload = ["kestrel"]`, because only the script creates the cars:

```lua
local drive, race = require("@cars"), require("@racing")
local players, menu = require("@skald/players"), require("@skald/menu")
players.start({
    most = 4,
    split = true,
    make = function(p)
        local e = race.take()                          -- in the middle of a race: the car of a rival
        if not e then
            e = world:spawn({ name = "Player " .. p.n, car = "kestrel" })
            e.car:grid(p.n)
        end
        return drive.seat(e, { input = p.input, cam = p.cam })
    end,
    gone = function(p)                                 -- a driver goes on, without a race the car disappears
        if not race.leave(p.player.e) then p.player.e:remove() end
    end,
})
function begin()                                       -- when everybody is there, and to start again
    local all = {}
    for i, p in players.list do all[i] = p.player.e end
    race.start({ players = all, rivals = 4, laps = 3 })
end
function tick(dt)
    local who = players.pressed("pause")
    if who then menu.pause({ by = who, restart = begin }) end
    for _, p in players.list do
        p.player:drive(dt)
        p.player:look(dt)
    end
end
function draw()
    for i, p in players.list do
        race.hud({ player = p.player.e, pane = i })
        p.player:hud()
    end
end
```

What a seat can do: [Seats](https://github.com/skaldengine/packages/blob/main/packages/cars/docs/drive.md#seats).

- Start again with `race.start`, not with `world:load`: a new scene knows nobody, and everybody would have to press a button once more.
- Whoever comes when no rival is left to take over gets a car of their own. It has no place (`–`) until the next `race.start`.
- Whoever is home first is driven on by the computer until all are, and `begin` gives them the wheel back.
- Two people at one keyboard need keys of their own in [`input.toml`](https://skaldengine.github.io/skald/docs/settings.html#keys-inputtoml), also to get in and to accelerate:

```toml
[[action]]
name = "left"
keys2 = ["ArrowLeft"]
[[action]]
name = "right"
keys2 = ["ArrowRight"]
[[action]]
name = "use"                 # lets them in
keys2 = ["Enter"]
```

and the same line in `throttle` (`["ArrowUp"]`), `brake` (`["ArrowDown"]`), `handbrake`, `camera` and `reset`, if the game has these actions. A key in `keys2` no longer counts for the first person.

Every picture costs about what a whole one of its size costs. Physics, opponents, ruts and sounds are computed once.

## Over the network

With `model = "rollback"` in [`net.toml`](https://skaldengine.github.io/skald/docs/networking.html) every computer computes all cars and only the pedals travel. Your own car answers at once, wheel to wheel contact is the same for everybody, and opponents cost nothing on the line. That is the model for races of up to 8 people.

```toml
# net.toml
model = "rollback"
players = 8
[thing.car]
match = "tag:car"
```

```lua
-- scripts/ring.luau, for a scene with track = "ring" and preload = ["kestrel"]
require("@racing/online").start({ car = "kestrel", cars = 8, laps = 3 })
```

That is the whole game: whoever connects gets a car on the grid, the race starts when everybody pressed `use` or after `wait` seconds, drivers fill the field up to `cars`. Whoever comes during a race takes over the best placed car of a driver, and for whoever leaves a driver goes on. If no driver is left, they watch until a car becomes free or the next race begins.

| Key | Default | |
|---|---|---|
| `car` | required | Name in `cars/`, or `function(player)` that returns one |
| `cars` | 8 | So many cars race, people and drivers. The [grid](https://skaldengine.github.io/skald/docs/racing.html#tracksnametoml) needs as many slots |
| `least`, `wait`, `again` | 1, 20, 12 | People needed, seconds before the first race and between two |
| `ready` | `"use"` | Action with which somebody says that they are ready |
| `laps`, `level`, `makes`, `paints`, `wear`, `pits` | 3, 0.8 | As in `race.start` |
| `view`, `hud` | `"chase"`, true | Camera at the beginning. `hud = false`: draw your own |
| `on_finish` | | `function(results)` |

`online.state` is `waiting`, `race` or `results`, `online.left` the seconds until the next race, `online.mine()` the [seat](#several-people) at this screen.
