local board = require("@skald/board")
local drive = require("@cars")
local menu = require("@skald/menu")

local GATES = { 24, -21 }
local player = world:find("player")
local other = world:find("other")
local course, began, before = nil, nil, player.pos

store.runs, store.rounds = {}, 0
drive.aids.default("normal", { traction = 1, steer_help = 1, frail = 0 })
drive.aids.apply(player.car)

local function pause()
    local aids = { "Driving aids", function() drive.aids.menu({ car = player.car, back = pause }) end }
    menu.pause({ restart = function() world:load("demo") end, more = { aids } })
end
local function round()
    local way = {}
    for i = 1, 25 do
        local a = math.pi * 2 * i / 24
        table.insert(way, v3(22 * math.cos(a), 0.05, 4 - 36 * math.sin(a)))
    end
    return other.car:course(way, { level = 0.4, pace = 9, surface = "asphalt" })
end
local function clock()
    local z, was = player.pos.z, before.z
    before = player.pos
    if math.abs(player.pos.x) > 6 then return end
    if was > GATES[1] and z <= GATES[1] then began = time.now end
    if began and was > GATES[2] and z <= GATES[2] then
        table.insert(store.runs, time.now - began)
        began = nil
        board.banner(string.format("%.2f s", store.runs[#store.runs]), 2, { small = "Through all cones" })
    end
end

function start()
    fade_to(1, 0.4)
    board.banner("Slalom", 2.4, { small = "Left and right around the cones" })
end
function tick(dt)
    if input:pressed("pause") then pause() end
    if input:pressed("use") then drive.next_view() end
    drive.input(player.car, dt)
    drive.camera(player.car, dt)
    clock()
    if not course or course:drive(dt) < 3 then
        course = round()
        store.rounds += 1
    end
end
function draw()
    drive.hud(player.car)
    drive.dash(player.car)
    if time.now < 12 then board.keys({ { "move", "Drive" }, { "jump", "Handbrake" }, { "use", "Camera" } }) end
end
