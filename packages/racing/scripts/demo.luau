local board = require("@skald/board")
local drive = require("@cars")
local menu = require("@skald/menu")
local race = require("@racing")
local score = require("@skald/score")

local LAPS = 2
local NAMES = { "Ada", "Bruno", "Cleo" }
local LEVELS = { { level = 0.6 }, { level = 0.35 }, { level = 0.2, pace = 16 } }
local PAINTS = { "cars_paint_blue", "cars_paint_yellow", "cars_paint_green" }
local player = world:find("player")
local since, lost = 0, 0

store.result = nil
drive.aids.default("normal", { traction = 1, steer_help = 1, guide = "off", frail = 0 })
drive.aids.apply(player.car)

local function again() world:load("demo") end
local function pause()
    local aids = { "Driving aids", function() drive.aids.menu({ car = player.car, back = pause }) end }
    menu.pause({ restart = again, more = { aids } })
end

function start()
    local paints = {}
    for _, paint in PAINTS do
        table.insert(paints, { cars_paint = paint, cars_helmet = paint })
    end
    race.start({
        cars = { player },
        laps = LAPS,
        rivals = #NAMES,
        names = NAMES,
        paints = paints,
        replay = true,
        on_finish = function()
            store.result = { place = race.place(player), best = player.car.best }
            player.car.driver = { level = 0.4, pace = 9 }
        end,
    })
    for i, name in NAMES do
        local rival = world:find(name).car
        local driver = rival.driver
        driver.level, driver.pace = LEVELS[i].level, LEVELS[i].pace
        rival.driver = driver
    end
    race.ghost.save("demo")
    race.ghost.show("demo")
    fade_to(1, 0.4)
end
function tick(dt)
    if input:pressed("pause") then pause() end
    drive.camera(player.car, dt)
    if store.result then
        since += dt
        if since > 1.5 and input:pressed("use") then again() end
        return
    end
    if input:pressed("use") then drive.next_view() end
    drive.input(player.car, dt)
    local car = player.car
    local bad = car.off_track or car.wrong_way or math.abs(car.speed) < 1
    lost = if race.state == "racing" and bad then lost + dt else 0
    if lost > 4 or race.state == "racing" and not car.across then
        car:reset()
        lost = 0
    end
end

local function results()
    local rows = {}
    for _, r in race.order() do
        local name = if r.car == player then "You" else r.car.name
        local time = if r.time then score.time(r.time) else "on the way"
        table.insert(rows, { `{r.place}  {name}`, time, mark = r.car == player })
    end
    board.list(rows, { title = `Place {store.result.place}` })
    if since > 1.5 then board.press("use", "Race again") end
end
function draw()
    race.hud({ names = { player = "You" }, delta = "demo" })
    drive.hud(player.car)
    if store.result then return results() end
    if race.state ~= "racing" or race.clock < 6 then
        board.keys({ { "move", "Drive" }, { "jump", "Handbrake" }, { "use", "Camera" } })
    end
end
