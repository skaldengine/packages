# Town

A town whose people live by themselves, made with the engine Skald. Start it with `skald play` in this folder.

Make the hamlet a town: a hundred people who like to live here. The hints on the left say what is missing. Click somebody to read what they do and why.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Build, choose | Left mouse button | A, the right stick points |
| Put the tool away | Right mouse button | B |
| Move the view | W A S D or arrows | Left stick |
| Turn the view | Q E, or drag with the middle button | LB RB |
| Zoom | Wheel, or Page up and Page down | RT LT |
| Turn the house | R | X |
| Stop the clock | Space | View |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| what can be built, when the game is won | `town.toml` |
| houses, work, goods, needs, prices | `sims/town.toml`: `skald docs simulation` |
| the land | `scenes/start.toml` |
| what stands on the screen | `scripts/desk.luau` |
| other keys | `input.toml`. Players change them in the settings too |

In `town.toml`, `goal = 100` and `mood = 0.5` say when the game is won, and `gift = 28` is what the king pays for everybody who comes on top. Change a price or a need in `sims/town.toml` and see without a window what follows:

```sh
skald sim run --days 10
skald sim balance --days 10 --try KEY=1,2,4
```

`skald test` lets a bot build the first house with the mouse and then do what the hints on the screen say.

`skald sim run --days 10` lets the town live without a window, `skald sim balance` tries values.
