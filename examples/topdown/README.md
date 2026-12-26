# Seen from above

A shooter seen from above, made with the engine Skald. Start it with `skald play` in this folder.

Hold out for five waves. The barrels explode, and some of the fallen leave health behind.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Walk | W A S D or arrows | Left stick or D-pad |
| Aim | Mouse | Right stick |
| Shoot | Left mouse button | RT |
| Dash | Space | B or LT |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| the gun, the enemies, the waves | `balance.toml` |
| the yard | `scenes/start.toml` |
| the camera and the dash | `player.new` in `scripts/start.luau` |
| what enemies do | `hunt` in `scripts/start.luau`, or a mind from a file: `skald docs ai` |
| other keys | `input.toml`. Players change them in the settings too |

In `balance.toml`, `every = 0.13` under `[gun]` is the time between two shots in seconds. `count` and `together` under `[waves]` say how many come and how many at once. Both lists need the same length.

`skald test` lets a bot shoot the nearest it can see and keep away from it. It has to survive three waves.

Several players on one screen: `skald docs skald/players`.
