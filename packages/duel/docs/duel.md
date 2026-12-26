# Fighting games

Two fighters on a line, seen from the side. A fighter is a file: its moves with their steps, boxes and damage. The package brings everything around it: input with motions, blocking high and low, throws, combos, knockdowns, projectiles, meter, rounds, camera, display, a computer that fights, a training room, and play over the network.

Time counts in steps of 1/60 s. Lengths are metres.

## The smallest game

```toml
# game.toml
[packages]
duel = "0.1"
```

```lua
-- scripts/start.luau
local duel = require("@duel")
local game

function start()
    game = duel.new({ fighters = { "rook", "vale" } })
    fade_to(1, 0.4)
end
function tick(dt) game:tick(dt) end
function draw() game:draw() end
```

`rook` and `vale` are `fighters/rook.toml` and `fighters/vale.toml` of the game. Two finished ones to copy are in `packages/duel/demo/`, with their character `duel_fighter` and the clips `duel_fists`.

## Options of `duel.new`

| | Without it | |
|---|---|---|
| `fighters` | – | Two names, `{ "rook", "vale" }`. The same twice is allowed |
| `seats` | you against the computer | Who plays, see below |
| `rules` | the defaults | A name from `duels/`, or a table |
| `level` | `"normal"` | How well the computer fights: `easy`, `normal`, `hard`, `brutal` |
| `training` | `false` | No clock, life comes back, all numbers on the screen |
| `origin`, `turn` | `v3(0, 0, 0)`, 9 | The middle of the stage. How many degrees the fighters turn towards the camera |
| `paint` | – | Other materials for each: `{ {}, { cloth = "cloth_red" } }` |
| `names` | the titles | What stands under the bars |
| `buttons` | the [keys](#keys) of the package | Other actions: `{ light = "attack", heavy = "heavy" }` |
| `hud`, `camera` | `true` | `false` if you make your own |
| `seed` | another one every time | The same number and the same input make the same duel |
| `on_over` | – | `function(winner, game)`, winner is 1 or 2 |

| A seat | |
|---|---|
| `{ input = input }` | A person. Two at one computer: `{ input = input:device("keys") }` and `{ input = input:device("pad1") }` |
| `{ level = "hard" }` | The computer |
| `{ dummy = true }` | The partner in the training room |
| `{ read = function(game, seat) … end }` | Your own: returns `duel.keys.pack(x, y, { light = true })` |
| `name = "Mia"` | Beside one of these: what stands under the bar |

## Keys

| Action | Keyboard | Gamepad | In a file |
|---|---|---|---|
| `duel_light` | U, J | X | `light` |
| `duel_medium` | I | Y | `medium` |
| `duel_heavy` | O | B | `heavy` |
| `duel_special` | K | right trigger | `special` |
| `duel_throw` | L | right bumper | `throw` |

Walking, jumping and crouching are the usual directions. Holding back blocks, back and down blocks low. Two taps forward or back are a dash. An `input.toml` of the game with an action of the same name replaces its keys.

## A fighter

```toml
# fighters/rook.toml
title = "Rook"
character = "duel_fighter"       # characters/duel_fighter.toml
health = 1000

[move.jab]
input = "light"
level = "high"                # goes over somebody who crouches
startup = 4                   # hits in the 5th step
active = 2
recovery = 7
damage = 28
on_hit = 5                    # free again 5 steps before the other one
on_block = 1
box = [0.15, 1.24, 0.88, 1.52]   # back, bottom, front, top
cancel = ["jab", "special"]
clip = "jab"                  # the event "hit" in the clip falls on the 5th step

[move.bolt]
input = "236+light"
kind = "special"
startup = 14
recovery = 26
damage = 60
clip = "cast"
[move.bolt.shot]
speed = 6.5
trail = "duel_bolt"
```

`like = "rook"` makes a variant: only what differs stands in the file. A move that differs is written in full.

### Input

A direction is a number as on a keypad, for a fighter who looks to the right: 6 is forward, 4 back, 2 down, 8 up.

| | |
|---|---|
| `light` | The button alone |
| `2+heavy` | Down and the button |
| `236+light` | Down, down-forward, forward, button |
| `[4]6+heavy` | Hold back for 40 steps, then forward and the button |
| `heavy+special` | Both together |
| `["236+light", "special"]` | One or the other |

If several moves fit, `priority` counts first, then the longer motion, then more buttons.

### Keys of a move

| Key | Default | |
|---|---|---|
| `kind` | `"normal"` | `normal`, `command`, `special`, `super`, `throw`: what `cancel` of other moves can name |
| `from` | from the input | `stand`, `crouch`, `ground` or `air` |
| `level` | `mid`, in the air `over` | `high`, `mid`, `low`, `over`, `throw`. Low has to be blocked crouching, over standing |
| `startup`, `active`, `recovery` | 5, 2, 8 | Steps before, during and after the hit |
| `hits`, `gap` | 1, 4 | Several hits with steps between them. `damage` is that of every hit |
| `damage`, `chip` | 30, 0 | On hit and on block |
| `on_hit`, `on_block` | 2, −2 | How many steps earlier it is free than the other one. Or `stun`, `block_stun` as a number of steps |
| `push`, `push_block` | 0.4, 0.5 | Metres the other one slides |
| `launch` | – | `[away, up]` in m/s, throws the other one down. `wall` bounces off the wall, `hard` allows no quick rise |
| `box`, `limb`, `body` | – | Where it hits, where it can be hit in addition, where instead of the usual box |
| `cancel`, `cancel_on`, `cancel_for` | –, `contact`, 12 | Which moves or kinds may follow at once, also `jump` and `dash` |
| `after` | – | Only after one of these moves |
| `cost`, `gain` | 0, its damage | Meter |
| `least` | 0 | Share of the damage that stays in a long combo |
| `step` | – | `[[1, 8, 1.2]]`: from step 1 to 8 with 1.2 m/s |
| `safe`, `safe_to` | –, `all` | Steps in which nothing hits it, or no `strike`, `throw`, `shot` |
| `armour` | 0 | So many hits it goes through |
| `clip`, `at` | –, the event `hit` | Its clip and the second in which it hits |
| `sound`, `hit_sound`, `effect`, `hit_effect`, `shake` | – | Beside those in the rules |

| `[move.….shot]` | Default | |
|---|---|---|
| `speed`, `life` | 6, 150 | m/s, steps |
| `from`, `box` | `[0.7, 1.15]`, 0.36 m wide | Where it begins, how large it is |
| `hits`, `most` | 1, 1 | How often it hits, how many can fly at once |
| `model`, `scale`, `glow`, `spin`, `trail` | – | What one sees. `trail` is an effect that follows it |

| `[move.….grab]` | Default | |
|---|---|---|
| `steps`, `at` | 40, 30 | Length of the throw, and when it lets go |
| `break` | 8 | Steps in which the other one can press throw and get out |
| `gap`, `up`, `swap` | 0.75, 0, `false` | Where the other one is held, and whether both change sides |
| `clip`, `victim` | that of the move, `hold` | Clips of both |
| `launch` | `[2.4, 3.4]` | As above |

`[move.….leap]` with `at`, `up`, `side`, `land` is a jump inside a move. Its recovery then follows from the flight.

`[body]`, `[dash]`, `[backdash]`, `[jump]` and `[clips]` change how a fighter stands, moves and looks. The editor shows all of their keys with an explanation, and `skald check` finds wrong ones.

### Clips

The clips are ordinary [animations](https://skaldengine.github.io/skald/docs/animation.html) of the character. They can have any length: the package stretches them, so that the event `hit` falls on the first step that hits. A fighter who looks to the left is the mirror image, so every clip is made once, for one who looks to the right.

## Rules

```toml
# duels/arcade.toml
rounds = 2                    # so many to win
time = 60                     # seconds, 0 for no end
width = 14                    # metres from wall to wall
[meter]
most = 300                    # 0 for no meter
bar = 100
[sounds]
hit = "duel_hit"
[effects]
heavy = "my_flash"
[level.normal]
block = 0.4                   # changes one number of a level
```

| `[level.<name>]` | |
|---|---|
| `react` | Steps until it sees what the other one does. 18 is a third of a second |
| `block`, `punish`, `combo`, `air` | How often it blocks, uses a gap, goes on after a hit, strikes at somebody who jumps. 0 to 1 |
| `attack`, `throw`, `jump`, `wait` | What it does by itself, and how long it waits in between |

## What a game can do with it

| | |
|---|---|
| `game:tick(dt)`, `game:draw()` | Every frame |
| `game:remove()` | Takes everything away |
| `game.s` | The state: `phase` is `intro`, `fight`, `end` or `over`, `s[1].hp`, `.meter`, `.wins`, `.x`, `.act` |
| `game:save()`, `game:load(state)` | The whole duel as a table |
| `game:reset("left")` | Both into the left corner, or `"right"`, or to the start |
| `game:stance(name)` | What the training partner does: `duel.stances`. Without a name the next one |
| `game:record()` | Begins and ends a recording, the partner repeats it |
| `game.show_boxes`, `show_data`, `show_inputs` | Boxes, steps, buttons on the screen |
| `duel.frames(name)` | All moves with their steps, for a list of moves |
| `duel.all()` | All fighters of the game, sorted by `order` |
| `duel.define(name, table)` | A fighter without a file |
| `duel.look`, `duel.words` | Colors and words of the display |

Every event is also a message to the scripts of the game:

```lua
on("duel", function(event)
    if event.kind == "hit" and event.counter then print("counter by", event.by) end
end)
```

`kind` is `ready`, `fight`, `move`, `hit`, `block`, `armour`, `throw`, `grab`, `part`, `shot`, `clash`, `super`, `jump`, `land`, `wall`, `round` or `over`.

## Choosing fighters

```lua
local pick = require("@duel/pick").new({
    seats = { { input = input:device("keys") }, { input = input:device("pad1") } },
    done = function(fighters) game = duel.new({ fighters = fighters }) end,
})
```

It has `tick(dt)`, `look()` for the camera, `draw()` and `remove()`. With one `input` for both seats, one person chooses both fighters, one after the other.

## Over the network

```toml
# net.toml
model = "rollback"
players = 2
with = ["duel"]
```

```lua
local online = require("@duel/online")
function start() online.start({ rules = "arcade" }) end
function tick(dt) online.tick(dt) end
function draw() online.draw() end
```

Whoever comes alone gets the training room. The second one starts the choice of fighters, everybody after that waits in a line, the winner stays. Both computers calculate the whole duel and only exchange buttons. If they ever differ, `net.state.duel_sum` shows it.

| Option | Without it | |
|---|---|---|
| `rules`, `origin`, `turn`, `paint`, `buttons` | – | As above |
| `fighters` | all of the game | Which can be chosen |
| `choose` | `true` | `false`: the first two of the list |
| `training` | `true` | Training while one waits |
| `pause` | 4 | Seconds after a duel |
| `on_over` | – | `function(winner, game)` |

## When something is wrong

| | |
|---|---|
| `these animations are not in anims/ of the character` | The clip has another name, or `[clips]` names one that is missing |
| `box is missing` | A move without `[move.….shot]` needs a box |
| `with leap the recovery ends … steps after the landing` | Take `recovery` out, `land` says it |
| A move does not come | `game.show_inputs = true` shows what arrives, `priority` decides between two that fit |
| A blow goes through | `game.show_boxes = true`: red hits, green can be hit |
