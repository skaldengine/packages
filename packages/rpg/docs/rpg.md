# Quests, belongings and shops

This page builds something to carry, a chest, a merchant, a workshop and a quest, one after the other. You can stop after each step. It works in 2D and in 3D. The game needs a hero named `hero`, for example one from `skald new mygame --kind rpg2d`.

Put the folders of this package and of the package `story` into `packages/` of the game, then run in the folder of the game:

```sh
skald package add rpg
```

The finished example is the scene `demo` of the package. Its files are in `packages/rpg/example/`.

## 1. Things to carry

```toml
# items.toml
[coin]
name = "Coins"
icon = "coin"
stack = 999
[iron]
name = "Iron"
text = "Two of these make a blade."
icon = "weight"
stack = 20
value = 5
[wood]
name = "Ash wood"
icon = "flag"
stack = 20
value = 2
[blade]
name = "Watchman's blade"
icon = "sword"
slot = "hand"
stats = { power = 2 }
value = 20
```

| Key | |
|---|---|
| `stack` | How many one can carry, 1 without it |
| `value` | What it is worth. Shops work out their prices from it |
| `slot`, `stats` | It can be worn there, and what it is good for then |
| `use`, `used` | What happens when it is used, for example `use = "xp(5)"`, and whether it is gone afterwards |

What a new game begins with stands in `bag.toml`:

```toml
# bag.toml
money = "coin"
slots = ["hand"]
[items]
coin = 6
```

In scripts:

```lua
local rpg = require("@rpg")
rpg.bag.give("iron", 2)
print(rpg.bag.count("iron"), rpg.bag.has("blade"))
rpg.bag.wear("blade")
print(rpg.bag.stat("power"))    -- the sum of everything one wears
```

## 2. A chest

What is in it, below `bag.toml`, and where it stands, in the scene:

```toml
# bag.toml, at the end
[box.cart]
title = "Chest by the path"
items = { iron = 2, coin = 4 }
```

```toml
# scenes/start.toml, below the [[entity]] of the chest
parts.offer = { box = "cart" }
```

Whoever stands beside it sees *Open* with a key. The page shows the chest on one side and the bag on the other. No script is needed.

## 3. A merchant

```toml
# shops/stall.toml
title = "The stall"
buys = 0.5
[[stock]]
item = "wood"
count = 5
[[stock]]
item = "iron"
price = 8
```

```toml
# scenes/start.toml, below the [[entity]] of the merchant
parts.offer = { shop = "stall" }
```

`buys = 0.5` means that the merchant pays half of the value for what the player brings. Without `count` there is no end to it.

## 4. A workshop

```toml
# recipes.toml
[blade]
needs = { iron = 2, wood = 1 }
at = "forge"
```

```toml
# scenes/start.toml, below the [[entity]] of the anvil
parts.offer = { craft = "forge", text = "Forge" }
```

A recipe without `at` can be made everywhere and stands in the journal.

| Key of `parts.offer` | Default | |
|---|---|---|
| `box`, `shop`, `craft` | – | One of the three |
| `text` | `"Open"`, `"Trade"`, `"Craft"` | The word beside the key |
| `reach` | 1.9 | Metres |

## 5. A quest

```toml
# quests/blade.toml
title = "A blade by tonight"
text = "The watch waits for a blade."
start = "true"
reward = "xp(12) give('coin', 10)"
[[step]]
id = "iron"
text = "Find iron"
count = "count('iron')"
of = 2
mark = "chest"
[[step]]
id = "forge"
text = "Forge the blade"
done = "has('blade')"
mark = "anvil"
```

`start = "true"` begins it at once. Without this line a conversation begins it with `~ begin("blade")`, or a script with `rpg.quests.begin("blade")`. `mark` is the thing in the scene that the marker points to. A step is done when `done` is true or `count` has reached `of`.

The displays appear once the script of the scene asks for them:

```lua
-- scripts/start.luau
local rpg = require("@rpg")
require("@rpg/hud")         -- the quest, messages and the way to go
require("@rpg/level")       -- the bar of experience

function tick(dt)
    if input:pressed("journal") then rpg.journal.open("quests") end
end
```

The key for the journal belongs into `input.toml`:

```toml
# input.toml
[[action]]
name = "journal"
label = "Bag and quests"
keys = ["Tab", "KeyJ"]
```

## 6. Levels

```toml
# experience.toml
first = 10          # from level 1 to 2
grow = 1.5          # every further level costs this many times more
most = 5
[[gift]]
level = 2
text = "The smith greets you first"
```

`rpg.level.gain(5)` gives experience, `xp(5)` does it in a quest or conversation.

## Words for conditions

They work in quests, conversations, shops, recipes and items:

| | |
|---|---|
| `has("wood", 2)`, `count("wood")`, `give("wood")`, `take("wood")`, `worn("hand")` | The bag |
| `quest("blade")`, `step("blade", "iron")`, `done("blade")`, `begin("blade")`, `fail_quest("blade")` | Quests. `quest` is `"none"`, `"active"`, `"done"` or `"failed"` |
| `level()`, `xp(5)` | Experience |
| `recipe("blade")` | Teaches a recipe with `secret = true` |
| `skill("climbing")`, `points(1)` | Skills |
| `learn("runa")`, `knows("runa")` | Entries of the codex |
| `discover("mill")`, `discovered("mill")` | Places on the map |
| `hint("climb")`, `knows_hint("climb")` | Hints |
| `feat("friend")`, `has_feat("friend")` | Achievements |

## In scripts

`require("@rpg")` has everything, each part is loaded when it is first used: `rpg.bag`, `rpg.quests`, `rpg.shop`, `rpg.craft`, `rpg.level`, `rpg.skills`, `rpg.journal`, `rpg.map`, `rpg.hud`, `rpg.hints`, `rpg.feats`, `rpg.codex`, `rpg.quick`, `rpg.act`. `require("@rpg/bag")` is the same as `rpg.bag`.

| Event | When |
|---|---|
| `item` | The bag has changed: `id`, `count`, `change` |
| `quest`, `quest_step` | `id`, `state`, for a step also `step` |
| `traded` | Bought or sold: `shop`, `item`, `count`, `money` |
| `crafted` | `id`, `count`, `item` |
| `level` | `level`, `text` |

```lua
on("quest", function(e) print(e.id, e.state) end)
```

A saved game keeps all of it.

Every key and function is on the page [Story: facts, quests, belongings](https://skaldengine.github.io/skald/docs/quests.html) of Skald, also skills, codex, maps, hints and achievements. It writes `require("skald/bag")`. With this package in the game both names, the old one and `@rpg/bag`, lead to the same bag. How somebody talks is on the page of the package `story`.

## When something is wrong

| | |
|---|---|
| `items.toml has no item '…'. Available: …` | A typing mistake in a chest, a shop, a recipe or a condition |
| `the part "offer" needs box = "…", shop = "…" or craft = "…"` | `parts.offer` without one of the three |
| `there is no [box.…] in bag.toml` | The name in `box` and the one in `bag.toml` differ |
| `shops/…: say with money = "…" what one pays with` | `money` is missing in `bag.toml` |
| Nothing shows the quest | `require("@rpg/hud")` is missing in the script of the scene |
| A quest does not begin | It has no `start`, and nothing calls `begin` |
| `craft.make` returns `false, "at"` | The recipe needs its workshop, and the page of it is not open |
