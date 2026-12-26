# A hero for 2D platform games

The hero is a thing of a [2D scene](https://skaldengine.github.io/skald/docs/2d.html) with a body that moves by itself:

```toml
[[entity]]
name = "hero"
sprite = "hero"
pos = [3, 2]
body = { kind = "mover", size = [0.7, 1.3] }
```

```lua
local platformer = require("@platformer")
local hero = platformer.new(world:find("hero"), { jumps = 2, dash_speed = 22 })
hero:on("land", function(speed) print("down with", speed) end)

function tick(dt) hero:step(dt) end
```

`hero:step(dt)` reads the actions `jump` and `dodge`, which is the dash, and the direction. `hero.set` holds all numbers and can be changed at any time.

## Numbers

| Key | Default | Meaning |
|---|---|---|
| `speed`, `accel`, `brake`, `turn` | 7, 70, 85, 130 | Running, m/s and m/s² |
| `air_accel`, `air_brake` | 48, 26 | |
| `height` | 2.7 | Height of a jump in metres while the key is held |
| `low` | 0.45 | Whoever lets go earlier keeps this share of the speed |
| `coyote`, `buffer` | 0.1, 0.12 | Seconds in which a jump still counts after an edge, and already counts before landing |
| `hang`, `hang_speed` | 0.55, 1.6 | Share of gravity at the top of a jump, and below which speed |
| `fall`, `fast_fall`, `max_fall` | 1.35, 1.9, 17 | Gravity while falling, with down held, and the highest speed |
| `jumps`, `air_height` | 1, 2.1 | 2 = one more jump in the air |
| `wall` | true | false switches off sliding and wall jumps |
| `slide`, `grip` | 2.4, 0.09 | Speed along a wall, seconds it still holds on |
| `kick`, `kick_height`, `kick_lock`, `wall_coyote` | 7.5, 2.4, 0.14, 0.08 | Wall jump |
| `dashes` | 1 | How many until it touches the ground again, 0 = none |
| `dash_speed`, `dash_time`, `dash_end`, `dash_wait`, `dash_ways` | 19, 0.15, 0.45, 0.12, 8 | `dash_ways = 2`: only sideways |
| `swim` | true | In a `[[pool]]` it swims in all directions, false = it walks on the ground |
| `swim_speed`, `swim_accel`, `stroke`, `sink` | 5, 22, 7.5, 2.2 | Swimming, one stroke upwards with the jump key, sinking by itself. Close to the surface the key jumps out. |
| `squash`, `hard`, `clips` | 1, 9, true | Deformation, landing speed from which `land` plays, choose clips by itself |

## What it tells

`hero.state` is `idle`, `run`, `rise`, `fall`, `slide`, `dash` or `swim`, `hero.face` is 1 or −1.

`hero:on(name, f)` calls `f` for each of these:

| | `f` gets |
|---|---|
| `jump`, `air_jump`, `wall_jump` | The speed upwards |
| `dash` | The direction |
| `land` | The speed it came down with |
| `slide` | The side of the wall, 1 or −1 |
| `stroke` | The speed upwards, in the water |

## Pictures

The sprite plays the clips `idle`, `run`, `jump`, `fall`, `land`, `wall`, `dash` and `swim`. Those that are missing are replaced by similar ones, `idle` and `run` are enough to begin with. `clips = false` leaves the choice to you.

## Enemies, several players, bots

`hero:step(dt, want)` takes the wishes from a table instead of the keys: `{ x = 1, y = 0, jump = true, hold = true, dash = false }`. `jump` is the moment of the press, `hold` as long as the key is down.

`platformer.input(device)` makes this table for one of several players, for example `platformer.input(input:device("pad1"))`.

Over the network the hero is calculated on the server and on the computer of the player. What it has to remember between two steps is known to `net.keep`:

```lua
local net = require("skald/net")
heroes[e] = net.keep(e, platformer.new(e, { speed = 6 }))
```

## When something is wrong

| | |
|---|---|
| `'…' does not exist. Known: …` | The number has another name, the message lists all of them |
| It gets stuck at corners | `corner` of the body moves it aside, 0.2 m without a number |
| It falls through a floor | The floor is `one_way`, and down and jump were pressed |
| It does not slide down a wall | Only solid tiles and solid bodies count, and it has to press towards the wall |
