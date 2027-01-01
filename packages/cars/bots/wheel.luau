-- scene: demo
-- time: 20
local car = world:find("player").car
local lock = car.lock_turn
local TURN = 54
local frame, before = 0, 0

local function near(what, is, want, room)
    if math.abs(is - want) > room then fail(`{what} is {is} instead of {want} in frame {frame}`) end
end

local function swing()
    if frame > 2 then
        if not car.direct then fail(`the steering wheel was smoothed in frame {frame}`) end
        near("car.steer", car.steer, before / lock, 0.01)
        near("car.throttle", car.throttle, 0.3, 0.01)
    end
    before = 60 * math.sin(frame / 15)
    return { y = 0.3, steering = { turn = before } }
end
local function hold()
    if frame > 150 then
        if not input.steer then fail("nobody steers with the steering wheel") end
        near("input.steer_degrees", input.steer_degrees or 0, TURN, 0.1)
        near("car.steer", car.steer, TURN / lock, 0.01)
        near("car.wheel_turn", car.wheel_turn, TURN, 1)
        near("car.brake", car.brake, 0.4, 0.01)
        near("car.clutch", car.clutch, input:value("clutch"), 0.001)
        if car.clutch < 0.6 then fail(`the clutch does not arrive: {car.clutch}`) end
        if not input.wheel_force then fail("the steering wheel gets no force") end
    end
    return { y = -0.4, steering = { turn = TURN, clutch = 0.7 } }
end
local function keys()
    if frame > 202 then
        if car.direct then fail("the keys steer like a steering wheel") end
        near("car.clutch", car.clutch, 0, 0.01)
    end
    if frame == 204 then
        if car.steer < -0.5 then fail(`the keys are not smoothed: {car.steer}`) end
        if car.throttle > 0.5 then fail(`the throttle of the keys is not smoothed: {car.throttle}`) end
    end
    if frame > 300 then
        near("car.steer", car.steer, -1, 0.01)
        near("car.throttle", car.throttle, 1, 0.01)
        pass("the steering wheel steers directly, the keys softly")
    end
    return { x = -1, y = 1, pad = false }
end

return function()
    frame += 1
    if frame <= 120 then return swing() end
    return if frame <= 200 then hold() else keys()
end
