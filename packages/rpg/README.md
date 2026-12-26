# Quests, belongings and shops

What a role-playing game needs besides the fight: quests with steps, a bag, chests, merchants, workshops, experience and levels, skills, a journal, a map, hints and achievements. What there is stands in text files, the pages and displays are ready.

```toml
# items.toml
[wood]
name = "Wood"
stack = 20
value = 2
```

```toml
# quests/fire.toml
title = "Before it gets cold"
reward = "xp(5)"
[[step]]
id = "wood"
text = "Find wood"
count = "count('wood')"
of = 3
```

```lua
local rpg = require("@rpg")
rpg.quests.begin("fire")
rpg.bag.give("wood", 3)
```

[docs/rpg.md](docs/rpg.md) builds a chest, a merchant, a workshop and a quest step by step. The scene `demo` has all four: a smith whose hands shake, and a blade that has to be done by tonight. Its files are in `example/` and can be copied into a game.

The package needs [`story`](../story) for conversations.

## Where it comes from

All of it was made for Skald. The pictures were drawn by code, see [scripts/flat_art](https://github.com/skaldengine/skald/tree/main/scripts/flat_art) in the repository of Skald. Everything is under the [Apache License 2.0](LICENSE).
