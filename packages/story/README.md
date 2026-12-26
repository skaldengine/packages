# Conversations and cutscenes

A conversation is a text file. Skald turns it into subtitles, camera shots, looks and gestures, and it remembers what was said. A cutscene is a file with a list of shots.

```c
// dialogue/mara.talk
== start
Mara: You are late.
* I got lost.
    Mara: Everybody does.
* Am I?
    Mara: By a year.
```

```toml
# scenes/start.toml, below the [[entity]] of Mara
parts.story_talk = { talk = "mara" }
```

Whoever walks up to Mara and presses the key talks to her. [docs/story.md](docs/story.md) builds a first conversation and a first cutscene step by step. The scene `demo` has both: somebody waits under a lantern that has gone out. Its texts are in `example/` and can be copied into a game.

## Where it comes from

All of it was made for Skald: the scripts and movements by hand, the figure and the textures with Skald's own generators. Everything is under the [Apache License 2.0](LICENSE).
