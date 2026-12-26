-- scene: demo
-- time: 200
local race = require("@racing")
local player = world:find("player")
local far, since, laps, finished = 0, 0, {}, 0

on("lap", function(e)
    if e.lap > 0 then laps[e.who] = (laps[e.who] or 0) + 1 end
end)
on("race_finish", function() finished += 1 end)

local function bend(car, ahead)
    local a, b = world:track_at(car.along, 0), world:track_at(car.along + ahead * 0.5, 0)
    local c = world:track_at(car.along + ahead, 0)
    return math.abs(wrap(yaw_to(b, c) - yaw_to(a, b)))
end
local function side(car)
    for _, e in world:all("car") do
        local other = e.car
        local ahead = if e ~= player and other then other.total - car.total else 0
        if ahead > 0 and ahead < 14 and other.across and other.speed < car.speed + 1 then
            return if other.across > 0 then -2.4 else 2.4
        end
    end
    return 0
end
local function look_at_the_result()
    local order = race.order()
    if #order ~= 4 then fail(`{#order} cars in the race instead of 4`) end
    if store.result.place == 4 then fail(`last, best lap {store.result.best} s`) end
    if laps[player] ~= 2 then fail(`{laps[player]} laps were counted instead of 2`) end
    if not race.ghost.time("demo") then fail("the best lap was not kept as a ghost") end
    if finished < 1 then fail("nobody was reported at the finish") end
    pass(string.format("place %d, best lap %.1f s", store.result.place, store.result.best))
end

return function(dt)
    if store.result then return look_at_the_result() end
    local car = player.car
    since += dt
    if car.total > far + 2 then
        far, since = car.total, 0
    end
    if since > 15 then fail(`stuck at {player.pos}`) end
    local at = world:track_at(car.along + 4 + math.max(car.speed, 0) * 0.45, side(car))
    local off = wrap(yaw_to(player.pos, at) - player.yaw)
    local top = clamp(24 - bend(car, 10 + car.speed) * 0.22 - math.max(math.abs(off) - 15, 0) * 0.3, 6, 30)
    local y = if car.speed < top then 1 elseif car.speed > top + 2 then -1 else 0
    return { x = clamp(-off / 16, -1, 1), y = y }
end
