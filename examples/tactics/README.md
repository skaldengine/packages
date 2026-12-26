# Tactics

A battle on squares, turn by turn, made with the engine Skald. Start it with `skald play` in this folder.

Beat everybody in three battles. Each figure walks once and strikes once per turn. Nothing depends on luck.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Choose, walk, strike | Left mouse button | RT, the right stick points |
| The same with the ring | W A S D and Space | Left stick or D-pad, A |
| Next figure | Tab | RB |
| Take the way back | Z or Backspace | X |
| End the turn | E | Y |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| the battles | `battles.toml`: one character per square, explained at the top of the file |
| the figures | `units.toml` |
| what the others do | `scripts/foes.luau` |
| the rules | `scripts/field.luau` |
| other keys | `input.toml`. Players change them in the settings too |

For a start set `move = 4` or `reach = [1, 1]` of a figure in `units.toml`, both in squares. A new kind of figure is an entry there with a letter of its own as `sign`, which may then stand in the maps.

`skald test` lets a bot play every battle with the mouse. Because nothing depends on luck, one changed number may be what makes it lose. Then decide whether the number or the bot is wrong.

Squares, ways and sight: `skald docs skald/grid`.
