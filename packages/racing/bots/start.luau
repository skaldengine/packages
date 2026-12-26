-- scene: demo
-- time: 120
local race = require("@racing")
local player = world:find("player")
local LEVELS = { Ada = { level = 0.6 }, Bruno = { level = 0.35 }, Cleo = { level = 0.2, pace = 16 } }
local STARTS = 6
local FROM, TO, LEAST = 2, 8, 10
local starts, drives, wrong = 1, false, {}

local function again()
    starts += 1
    drives = false
    race.start({ cars = { player }, laps = 2, rivals = 3, names = { "Ada", "Bruno", "Cleo" } })
    for name, want in LEVELS do
        local car = world:find(name).car
        local mood = car.driver
        mood.level, mood.pace = want.level, want.pace
        car.driver = mood
    end
end
local function field()
    local all = {}
    for _, r in race.order() do
        local car = r.car.car
        table.insert(all, string.format("%s %.0f km/h at %.1f m", r.car.name, car.speed * 3.6, car.total))
    end
    return table.concat(all, ", ")
end

return function()
    if race.state ~= "racing" then return nil end
    if not drives then
        drives = true
        player.car.driver = { level = 0.8 }
    end
    if race.clock > FROM and not wrong[starts] then
        for _, r in race.order() do
            if r.car.car.speed * 3.6 < LEAST then
                wrong[starts] = string.format("start %d, %.1f s after GO: %s", starts, race.clock, field())
                break
            end
        end
    end
    if race.clock < TO then return nil end
    if starts < STARTS then return again() end
    local told = {}
    for _, line in wrong do
        table.insert(told, line)
    end
    if #told > 0 then fail("somebody nearly stood still after the start\n" .. table.concat(told, "\n")) end
    pass(`{STARTS} starts, nobody below {LEAST} km/h`)
end
