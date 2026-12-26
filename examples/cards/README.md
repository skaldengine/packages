# Card game

A game with a deck of cards made with the engine Skald. Start it with `skald play` in this folder.

Win four fights. After each of them you take one more card, and your wounds stay. Above the foe stands what will come next.

| | Keyboard and mouse | Gamepad |
|---|---|---|
| Play a card | Left mouse button | RT, the right stick points |
| The same without pointing | A D and Space | Left stick or D-pad, A |
| End the turn, take no card | E | Y |
| Pause, start again, settings | Esc | Start |

## What to change first

Keep `skald dev` running: every file you save appears at once.

| To | Change |
|---|---|
| the cards | `cards.toml` |
| the foes, your health and energy | `foes.toml` |
| what cards can do | `effects` in `scripts/fight.luau` |
| how a card looks | `M.card` in `scripts/face.luau`, icons in `ui.toml` |
| other keys | `input.toml`. Players change them in the settings too |

A new card needs no script. Its text is made from its numbers:

```toml
# cards.toml
[riposte]
name = "Riposte"
art = "blade"               # an icon from ui.toml
cost = 1
block = 4
damage = 7
start = 1                   # so many are in the first deck. A card with 2 or more is not offered after a fight
```

Something that no card can do yet is one more `if` in `effects` in `scripts/fight.luau`.

`skald test` lets a bot play the card that is worth most for its energy. It may try three times.

Piles and hands: `skald docs skald/deck`, `skald docs skald/hand`.
