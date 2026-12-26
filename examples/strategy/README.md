# Strategy

A small strategy game made with the engine Skald. Start it with `skald play` in this folder.

Gather ore, build towers and keep the core alive through five raids.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Choose workers | Left mouse button, drag for several | A, the right stick points |
| Send them: onto ore they gather | Right mouse button | X |
| Move the view | W A S D, arrows or the edge of the screen | Left stick |
| Zoom | Wheel |  |
| Build a tower | 1 | D-pad up |
| Make a worker | 2 | D-pad down |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| costs, health, damage, the raids | `balance.toml` |
| ore, rocks, where raiders come from | `scenes/start.toml` |
| what towers do | `scripts/towers.luau` |
| what workers do | `scripts/workers.luau` |
| other keys | `input.toml`. Players change them in the settings too |

In `balance.toml`, `start = 90` is the ore at the beginning, and `count = [4, 7, 11, 16, 22]` under `[waves]` says how many raiders come. A sixth number is a sixth raid.

`skald test` lets a bot play with mouse and keys: it frames the workers, sends them to the ore and builds towers where the next raid comes from. The core has to stand after the last raid.

Thousands of units at once: `skald docs simulation`.
