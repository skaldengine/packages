# Platformer

A platformer on islands in the air, made with the engine Skald. Start it with `skald play` in this folder.

Reach the flag. Coins are extra, and the best time stays saved.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk | A D or arrows | Left stick or D-pad |
| Run | Shift | Left stick pressed, or LT |
| Jump, in the air once more | Space or W | A |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| how high and how far the figure jumps | `move` in `scripts/start.luau` |
| the islands | `scenes/start/islands.toml` |
| coins, springs, burrs, checkpoints | `scenes/start/things.toml`: they are parts and need no script |
| the look of the figure | `characters/wanderer.toml`, movements in `anims/wanderer.toml` |
| other keys | `input.toml`. Players change them in the settings too |

The jump is one line. `speed` and `jump` are in metres per second, `jumps` counts the one from the ground too:

```lua
move = { speed = 5.6, sprint = 1.25, jump = 8.4, jumps = 2, gravity = 21, air = 0.55 },
```

After that see whether the islands still fit: `skald test` lets a bot run to the end, and it fails when it gets stuck. A coin is one more line in the `rows` of the first `[[place]]` in `scenes/start/things.toml`.

Several players on one screen: `skald docs skald/players`. All parts: `skald docs building-blocks`.
