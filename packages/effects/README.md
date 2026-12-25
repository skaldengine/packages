# Effects for a fight

Slashes, blows, spells, shields, portals and healing. 44 particle effects with all their layers: core, sparks, smoke, light, bent air, a mark on the ground. There is nothing to load, name one and it is there:

```lua
fx:play("slash_sword", { follow = hero, pos = v3(0, 1.15, 0), rot = { 0, 0, 30 } })
```

[docs/effects.md](docs/effects.md) lists all of them and says when each one strikes and how to change its color. The scene `effects/demo` shows them one after the other.

## Where they come from

All of it was made for Skald: the effects, the models and the textures of the demo come from its own files and generators. Everything is under the [Apache License 2.0](LICENSE).
