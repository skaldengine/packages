# Effects for a fight

A script starts an effect with [`fx:play`](https://skaldengine.github.io/skald/docs/effects.html#use-one), a thing in a scene carries one with `effect = "aura"`. The wind-up, the moment of the strike and the end have fixed times, so an animation and the damage can rely on them.

## What there is

| | |
|---|---|
| Slashes | `slash_sword` `slash_heavy` `slash_dagger` `slash_spear` `slash_staff` `slash_claws` |
| Blows | `strike` and its variants `strike_flesh` `strike_metal` `strike_stone` `strike_wood`, `shockwave` |
| Spells | `fire` `ice` `lightning` `poison` `light`, each as `_cast`, `_bolt` and `_burst`. `acid_spot` is the mark that drops of poison leave |
| On a figure | `aura` `shield` `shield_hit` `shield_break` `power_up` `charge` `heal` `magic` `burn_away` `dissolve` |
| On the ground | `heal_circle` `summon` `portal` `blink_out` `blink_in` `teleport` |

## Which way they point

| | y points | Put it |
|---|---|---|
| `slash_…` | up from the plane of the cut, −z is its middle | on the figure at the height of the chest. The last number of `rot` rolls the cut |
| `strike…`, `shield_hit`, `…_burst` | away from what is hit | at the place of the hit, `normal` turns it |
| `…_cast` | along the way of the projectile | in the hand, with `follow` |
| `portal` | out of the portal, towards whoever steps through | 1.2 m above the ground |
| `aura`, `heal` | up | at the feet, with `follow` |
| `shield`, `shield_break` | up | at the middle of the figure, with `follow` |
| all others on the ground | up | on the ground |

`burn_away` and `dissolve` come off the surface of a thing and need `follow`.

## When something happens

| | Seconds after `fx:play` |
|---|---|
| `slash_heavy` | 0.04: the blade passes the middle |
| `slash_spear` | 0.07: the point is at its farthest, 2.6 m |
| `…_cast` | 0.5: the projectile leaves |
| `power_up` | 1: the weapon is charged |
| `heal_circle` | 0.4: the healing begins, it lasts for 2.5 s |
| `summon` | 1.5: what is called appears |
| `blink_out` | 0.12: hide the figure |
| `blink_in` | 0.1: show it |

`aura`, `shield`, `portal`, `charge`, `magic` and every `…_bolt` go on until `fx:stop`. The others end on their own.

## A blow that fits what it hits

With `on`, `strike` becomes the variant of the surface:

```lua
local hit = world:ray(from, dir, 3)
if hit then
    fx:play("strike", { pos = hit.pos, normal = hit.normal, on = hit.entity or true })
end
```

## A spell from hand to target

```lua
fx:play("fire_cast", { follow = hero, pos = v3(0.1, 1.25, -0.55), rot = { 0, -90, 0 } })
wait(0.5)
local ball = fx:play("fire_bolt", { pos = from })
while dist(from, to) > 0.3 do
    from += vector.normalize(to - from) * math.min(18 * time.dt, dist(from, to))
    fx:move(ball, from)
    wait(0)
end
fx:stop(ball)
fx:play("fire_burst", { pos = to })
```

`wait` only works in a function that was started with `go`.

## A shield that holds and breaks

```lua
local dome = fx:play("shield", { follow = hero, pos = v3(0, 0.95, 0) })
fx:play("shield_hit", { pos = hit.pos, normal = hit.normal })

fx:stop(dome)
fx:play("shield_break", { follow = hero, pos = v3(0, 0.95, 0) })
```

## Other colors, sizes and sounds

`color` multiplies the colors of the effect, always with four numbers. It suits the pale ones, such as `aura`, `heal`, `magic`, `charge`, `teleport` and `shield_hit`: `color = { 3, 0.4, 0.2, 1 }` makes an aura of rage. `scale` changes the size.

For more, copy the file from the package into `effects/` of the game. Under its old name the copy replaces the effect everywhere, under a new name it is one more. The effects have no sound, because sounds belong to a game: play one beside it with `audio:play`, or write [`[sound]`](https://skaldengine.github.io/skald/docs/effects.html) into the copy.

## Names that Skald knows too

Skald 0.2 brings effects with the same names. Those of the package count then, and they are the same. Later versions of Skald leave them to this package.
