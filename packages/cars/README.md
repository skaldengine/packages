# Cars

Drive a car, a kart, a truck or a motorcycle: pedals and steering from keys, stick, triggers or a steering wheel, six cameras, speed and revs on the screen or on the dashboard, a mirror, driving aids people choose in a menu, and a seat with a device and a picture of its own for each of several people.

```lua
local drive = require("@cars")
local player = world:find("player")

function tick(dt)
    drive.input(player.car, dt)
    drive.camera(player.car, dt)
end
function draw() drive.hud(player.car) end
```

The package switches on the cars of Skald: `car` in a scene, the files in `cars/` and `tracks/`, `[traffic]`. How a car drives is computed by Skald itself and explained on the page [Cars](https://skaldengine.github.io/skald/docs/cars.html). Everything a script calls is in [docs/drive.md](docs/drive.md).

A [steering wheel](docs/drive.md#steering-wheel) steers directly and pushes back. So far only a test has held one: nobody has tried it on a real device yet.

The scene `demo` is a slalom round cones with a kart, while a second one drives its rounds. The kart, `cars/cars_kart.toml` with its models, can be used in a game: `car = "cars_kart"`. For races there is the package [racing](https://github.com/skaldengine/packages/tree/main/packages/racing).

## Where it comes from

All of it was made for Skald: the scripts by hand, the kart, the cone and the textures with Skald's own generators. Everything is under the [Apache License 2.0](LICENSE).
