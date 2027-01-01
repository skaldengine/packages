# Driving

How somebody at the keys, a stick, triggers or a steering wheel drives a [car](https://skaldengine.github.io/skald/docs/cars.html): pedals and steering, cameras, instruments, a mirror, driving aids. What the car is and how it drives stands in `cars/<name>.toml` and belongs to Skald, and so do [tracks](https://skaldengine.github.io/skald/docs/racing.html) and [traffic](https://skaldengine.github.io/skald/docs/traffic.html); this package switches them on.

```lua
local drive = require("@cars")
local player = world:find("player")

function tick(dt)
    drive.input(player.car, dt)
    drive.camera(player.car, dt)
end
function draw() drive.hud(player.car) end
```

Without anything else the movement stick steers, accelerates and brakes, and `jump` is the handbrake. For triggers, more cameras and a way back on the road write the actions into `input.toml` of the game:

```toml
[[action]]
name = "throttle"
label = "Throttle"
keys = ["KeyW", "ArrowUp"]
pad = ["RightTrigger2"]
hold = true
[[action]]
name = "brake"
label = "Brake, reverse"
keys = ["KeyS", "ArrowDown"]
pad = ["LeftTrigger2"]
hold = true
[[action]]
name = "handbrake"
label = "Handbrake"
keys = ["Space"]
pad = ["South"]
hold = true
[[action]]
name = "camera"
label = "Camera"
keys = ["KeyC"]
pad = ["North"]
[[action]]
name = "reset"
label = "Back on the road"
keys = ["KeyR"]
pad = ["East"]
```

## Steering wheel

`drive.input` and `drive.pedals` pass the value of a [steering wheel](https://skaldengine.github.io/skald/docs/settings.html#steering-wheels) on as it is, without the smoothing and the curve of keys and sticks. The front wheels therefore follow the hands at once, and the wheel gets [the force of the car](https://skaldengine.github.io/skald/docs/cars.html#a-steering-wheel-that-pushes-back). Nobody has tried this on a real steering wheel yet, only a bot holds one.

The pedals belong to the actions `throttle`, `brake`, `clutch` and `handbrake` by their names. Without `throttle` and `brake` in `input.toml` they do nothing. Each needs `analog = true`, otherwise a pedal is only on or off:

```toml
[[action]]
name = "throttle"
label = "Throttle"
keys = ["KeyW", "ArrowUp"]
pad = ["RightTrigger2"]
analog = true
[[action]]
name = "clutch"
label = "Clutch"
analog = true
```

## Functions

| Function | |
|---|---|
| `drive.input(car, dt)` | Reads the actions `throttle`, `brake`, `steer_left`, `steer_right`, `handbrake`, `clutch`, `shift_up`, `shift_down`, `camera` and `reset` if `input.toml` has them, otherwise the movement stick and `jump`. Keys are smoothed, sticks get a curve, a [steering wheel](#steering-wheel) steers directly. |
| `drive.camera(car, dt)` | Moves the camera. `drive.view` is `chase`, `far`, `bonnet`, `cockpit`, `bumper` or `tv`; the action `camera` changes it. For [replays](https://github.com/skaldengine/packages/blob/main/packages/racing/docs/race.md#replays) and films there are also `heli`, `side`, `wheel`, `back` (from the roof to the rear) and `nose` (from the front onto the windscreen). |
| `drive.rumble(car)` | Motors of the gamepad: engine, kerbs, sliding, crashes. Part of `input`. |
| `drive.hud(car)` | Speed, gear, revs, tyres, in the font `race` of [`ui.toml`](https://skaldengine.github.io/skald/docs/texts.html#fonts) if there is one |
| `drive.dash(car)`, `drive.mirror`, `drive.aids` | [Instruments, a mirror](#cockpit) and [driving aids](#driving-aids) people choose |

`drive.seat(e, { … })` gives each of several people a device, a camera and a part of the screen of their own, see [Seats](#seats). A race for several people is on the page [Races](https://github.com/skaldengine/packages/blob/main/packages/racing/docs/race.md#several-people).

## Seats

`drive.seat` is one person: a device, a camera, a part of the screen.

| | |
|---|---|
| `drive.seat(e, { input, cam, pane, view, rumble, steer, mirror })` | `e` is an entity with a car. `view` as `drive.view`, each person changes their own. `rumble = false`: this gamepad does not shake. `steer = false`: something else sets the pedals |
| `s:drive(dt)` | `drive.input` for this device. While the car has a `driver` only the camera can be changed |
| `s:look(dt)`, `s:cut()`, `s:hud()`, `s:dash()` | `drive.camera`, `drive.cut`, `drive.hud`, [`drive.dash`](#cockpit) for its part of the screen |
| `s:place(n, cam)`, `s:remove()` | Another picture, or none. `skald/players` calls them |

## Driving aids

```lua
drive.aids.default("normal", { frail = 0 })        -- for whoever has not chosen yet
drive.aids.apply(player.car)
drive.aids.menu({ car = player.car })
```

`"easy"`, `"normal"` and `"expert"` set everything at once, and each aid can be set apart: `abs`, `traction`, `stability`, `steer_help`, `auto`, `guide` and `frail`. The choice is saved for all cars. `drive.aids.get(name)`, `set(name, value)` and `use(level)` do the same without the menu. In a pause menu they are one line: `menu.pause({ more = { { "Driving aids", function() drive.aids.menu({ car = player.car }) end } } })`.

`car:guide("full")` draws the ideal line on the road in front of the car: green where there is time, yellow at the right speed, red where the car is too fast for what comes. `"brake"` shows only the places to brake, `"off"` nothing. It is computed for this car, its tyres and the weather. On a split screen the second value is the picture it appears in.

## Cockpit

```lua
drive.mirror = true                                -- a mirror in the cockpit
function draw() drive.dash(player.car) end         -- instruments on the dashboard, in the cockpit only
```

`drive.dash(car, { at, tilt, size, view, always })` finds its place from `cabin.at` and `eyes` of the car; `at` in metres and `tilt` in degrees correct it. It shows revs, speed, gear, lap, times and damage. A [seat](#seats) has `s:dash()`.

`drive.mirror = { views = { "cockpit", "bonnet" }, x = 0.34, y = 0.02, w = 0.32, h = 0.12 }` chooses the cameras and the place, as shares of the screen; seats have the same option. The mirror is a real second picture and costs as much as one of its size. There is none on a split screen, in replays and in 2D. [`cam:mirror`](https://skaldengine.github.io/skald/docs/scripting.html) hangs one up without a car.

## Over the network

With `model = "server"` your own car answers at once as well, if [`net.move`](https://skaldengine.github.io/skald/docs/networking.html#moving-the-own-figure) sets its pedals. The server drives the same way and is right in the end. That is the model for a world in which people drive, walk and shoot, and for more than eight of them.

```lua
local net = require("@skald/net")
local drive = require("@cars")
local seat

net.on("join", function(p)
    p.figure = world:spawn({ car = "kestrel", pos = v3(p.id * 4, 0, 0), tags = { "car" } })
end)
net.move(function(e, input, dt) drive.pedals(e.car, input, dt) end)

function tick(dt)
    local e = net.me and net.me.figure
    if not e then return end
    if not seat or seat.e ~= e then seat = drive.seat(e, { input = net.me.input, steer = false }) end
    seat:drive(dt)
    seat:look(dt)
end
```

- `drive.pedals(car, input, dt)` turns keys, stick, triggers and steering wheel into pedals and shifts and resets the car. It remembers nothing outside of the car, so the same input always ends the same way.
- `steer = false`: the seat leaves the pedals alone and only cares for camera and rumble.
- `held`, `limiter`, `auto`, fuel, tyre wear, damage and the slipstream of your own car come from the server. Tyres, `help`, `frail` and a [rebuild](https://github.com/skaldengine/packages/blob/main/packages/racing/docs/racing_game.md#without-the-workshop) do not: change them on both sides.
- Without `net.move` the client only shows the car, and the pedals take the way there and back.
- Clients see the other cars roll, steer, brake and sound as they do on the server, about a tenth of a second late. Their damage and dirt are not sent. The state of your own car costs about 5 kB per second.
