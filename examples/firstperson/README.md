# First person

A run through halls, seen through your own eyes, made with the engine Skald. Start it with `skald play` in this folder.

Find three cores and the way out. The clock starts with your first step and the best time stays saved.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk | W A S D or arrows | Left stick or D-pad |
| Look | Mouse | Right stick |
| Run | Shift | Left stick pressed, or LT |
| Jump, push off a wall | Space | A |
| Crouch, slide while running | Ctrl or C | B |
| Use | E | X |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| speed, slide, running along walls | `move` in `scripts/start.luau` |
| the halls | `scenes/start/walls.toml` |
| doors, plates, beams, checkpoints | `scenes/start/things.toml`: they are parts and need no script |
| the hints | `HINTS` in `scripts/start.luau` |
| other keys | `input.toml`. Players change them in the settings too |

How the figure moves is one line. `speed` is in metres per second, `slide` and `wall` switch the slide and the run along walls:

```lua
local me = player.new(hero, { kind = "first", move = { speed = 4.6, slide = true, wall = true, jump = 6.8 } })
```

`CORES = 3` in the same file is how many cores open the way out.

`skald test` lets a bot run the whole way. It fails when it gets stuck or arrives without the cores.

Weapons, matches between teams and games over a network: `skald docs weapons`, `skald docs matches`.
