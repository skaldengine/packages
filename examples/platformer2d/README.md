# Platformer 2D

A platformer in painted 2D pictures, made with the engine Skald. Start it with `skald play` in this folder.

Collect lights on the way through the forest. Eight of them open the gate at the end.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Run, swim | A D or arrows | Left stick or D-pad |
| Jump, in the air once more, off a wall | Space or W | A |
| Dash | Shift, K or X | B or RT |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| how the hero moves | `platformer.new` in `scripts/start.luau` |
| the forest | the map in `scenes/start.toml`, one character per tile |
| beetles, thorns, lights | `prefabs/` |
| how many lights the gate needs | `NEED` in `scripts/start.luau` |
| what stands around | `scenes/start/forest.toml` |
| the pictures | `sprites/` and `tiles/`: paint over them, the size stays. `_n` is the relief of a picture, `_g` what shines |
| other keys | `input.toml`. Players change them in the settings too |

The hero is one line. `height` is how high a jump goes in metres, `speed` is in metres per second, and `jumps = 1` takes the second one away:

```lua
local hero = platformer.new(who, { jumps = 2, dashes = 1, height = 2.7, speed = 7 })
```

`skald test` lets a bot run through the whole forest, collect lights and open the gate, so you notice when a new map cannot be won.

Figures from Aseprite and maps from Tiled or LDtk can take their place. `skald docs 2d` says how under *Your pictures and maps in a ready game*, and everything else about 2D.
