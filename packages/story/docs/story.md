# Conversations and cutscenes

This page builds a first conversation and a first cutscene. You need a game with a scene, a hero and somebody to talk to. `skald new mygame --kind story` has all of that. Put the folder of this package into `packages/story/` of the game and run this in the folder of the game:

```sh
skald package add story
```

To see first what comes out of it, open the example with `skald dev --scene story/demo`. `story/objects` is a smaller one, written with objects. Both need the files in `packages/story/example/`, so copy these into your game, or read on and write your own.

## 1. Who speaks

```toml
# dialogue/cast.toml
[Mara]
name = "Mara"
entity = "mara"             # the name of the thing in the scene
[Hero]
name = "You"
entity = "hero"
player = true               # speaks the answers
```

## 2. What is said

```c
// dialogue/mara.talk
== start
if seen("ask"): -> again
Mara: You are late.
-> ask

== again
Mara: Still here?
-> ask

== ask
* I got lost.
    Mara: Everybody does. There is only one path.
    -> ask
* What is this place?
    Mara: A bridge, before the water took it.
    -> ask
+ I have to go.
    -> end
```

| Line | |
|---|---|
| `== ask` | Begins a part of the conversation. It starts at `start` |
| `Mara: …` | Somebody from `cast.toml` speaks |
| `* …` | An answer that is gone once it was chosen |
| `+ …` | An answer that stays |
| `-> ask`, `-> end` | Goes on there, or ends |
| `if seen("ask"):` | Only if this part was reached before |

Indent what belongs to an answer with four spaces.

## 3. Somebody to talk to

One line in the scene, below the `[[entity]]` of Mara:

```toml
# scenes/start.toml
[[entity]]
name = "mara"
character = "wanderer"
pos = [1.9, 0, 3.2]
parts.story_talk = { talk = "mara" }
```

In a scene of [objects](https://skaldengine.github.io/skald/docs/objects.html) it is a component:

```toml
[[object]]
name = "mara"
character = "wanderer"
pos = [1.9, 0, 3.2]
story_talk = "mara"
```

Both have the same keys:

| Key | Default | |
|---|---|---|
| `talk` | required | The file in `dialogue/` without `.talk`. `"mara/ask"` begins at a part |
| `text` | `"Talk"` | What stands beside the key |
| `reach` | 2.2 | Metres |
| `offset` | `[0, 1.5, 0]` | Where the text stands, measured from the thing |

The script of the scene lets the hero stand still meanwhile:

```lua
-- scripts/start.luau
local story = require("@story")
local player = require("skald/player")
local me = player.new(world:find("hero"), { kind = "third" })

function tick(dt)
    story.update(time.real_dt)
    me.active = not (story.dialogue.active or story.active)
end
function draw()
    story.draw()
end
```

Walk up to Mara: the word *Talk* appears with its key. The camera cuts to whoever speaks, over the shoulder of the listener, and the looks and the subtitles come by themselves. `skald check` finds names that do not exist, in every line of the conversation.

## 4. Something that stays true

What a conversation changes is a fact. Declare it with its first value:

```toml
# facts.toml
[bridge]
known = false
```

```c
* What is this place?
    Mara: A bridge, before the water took it.
    ~ bridge.known = true
    -> ask
* {bridge.known} Can it be repaired?
    Mara: Bring wood, and ask again.
    -> ask
```

`~` changes a fact, `{…}` in front of an answer asks for it. In scripts it is `facts.bridge.known`. A saved game keeps all facts, and which answers were chosen.

## 5. A cutscene

A list of shots: how long, where the camera stands, what it looks at.

```toml
# cutscenes/bridge.toml
blend_in = 0.8

[[shot]]
time = 3
rig = { kind = "orbit", at = "mara", off = [0, 1.4, 0], dist = 3, height = 0.2, yaw = [150, 190] }

[[shot]]
time = 4
rig = { kind = "crane", at = "mara", dist = [4, 12], height = [1, 6], yaw = [200, 170] }
line = [{ who = "Mara", text = "It was a good bridge.", t = 0.8 }]
```

In a conversation the line `@ cutscene bridge` plays it and goes on afterwards. A script does the same with

```lua
go(function() story.play("bridge") end)
```

Black bars slide in, and the player can skip by holding the key. For something that has to happen at a certain moment, such as a door that opens, add a track. The event also comes when the player skips:

```toml
[[track]]
kind = "event"
key = [{ t = 1.2, name = "door_opens" }]
```

```lua
on("door_opens", function() print("now") end)
```

## In scripts

| | |
|---|---|
| `story.dialogue.start("mara")` | Begins a conversation, `"mara/ask"` at a part |
| `story.dialogue.start("mara", { blend = 1.1 })` | The camera glides to the first shot in 1.1 seconds instead of cutting to it |
| `story.dialogue.active` | One is running |
| `story.dialogue.bark("guard/greet")` | A line in passing, without camera and answers |
| `story.dialogue.next()`, `.choices()`, `.choose("I got")` | For a [bot](https://skaldengine.github.io/skald/docs/testing.html#bots) that plays the conversation |
| `story.play("bridge")`, `story.active` | A cutscene. Only inside `go()`, it waits for the end |
| `story.say("Mara", "Careful.")` | One subtitle, inside `go()` |
| `story.subtitles.set({ bottom = 120 })` | How subtitles look |
| `story.voice.volume = 0.8` | Recordings in `voice/<language>/` are found by the key of their line |
| `require("@story/dialogue/box")` | A window with a portrait instead of subtitles |

All lines, stage directions, shots and tracks are listed on two pages of Skald: [Dialogue](https://skaldengine.github.io/skald/docs/dialogue.html) and [Cutscenes](https://skaldengine.github.io/skald/docs/cutscenes.html). They write `require("skald/dialogue")` and `require("skald/story")`. With this package in the game both names, the old one and `@story/dialogue` or `@story`, lead to the same conversation.

With quests, belongings and shops as well, take the package `rpg`. It brings words such as `has("coin")` and `begin("quest")` for conversations.

## When something is wrong

| | |
|---|---|
| `there is no dialogue/….talk. Available: …` | The name in `talk` is not the name of the file |
| `'…' is not in dialogue/cast.toml` | A word before a colon is a speaker. Add it to the cast, or begin the line with `:` |
| `facts.toml does not declare '…'` | A typing mistake, or the fact is missing |
| *Talk* does not appear | The hero is further away than `reach`, or was not made with `skald/player` |
| The hero walks on while talking | `me.active` is not set in `tick` |
| No bars, the skip key does nothing | `story.update(time.real_dt)` or `story.draw()` is missing |
