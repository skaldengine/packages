-- scene: demo
-- time: 60
local drive = require("@cars")
local player, other = world:find("player"), world:find("other")
local CONES = { 24, 15, 6, -3, -12, -21 }
local n, top, far, last, seen, steps = 1, 0, 0, other.pos, {}, 0
local slid = 0

local function aim()
    while CONES[n] and player.pos.z < CONES[n] do
        n += 1
    end
    if not CONES[n] then return v3(0, 0, player.pos.z - 10) end
    return v3(if n % 2 == 1 then 1.7 else -1.7, 0, CONES[n])
end
local home = {}
for _, cone in world:all("cone") do
    home[cone] = cone.pos
end
local function fallen()
    local count = 0
    for cone, at in home do
        if dist(cone.pos, at) > 0.4 then count += 1 end
    end
    return count
end

return function()
    local car = player.car
    steps += 1
    top = math.max(top, car.speed)
    far += dist(other.pos, last)
    last = other.pos
    seen[drive.view] = true
    if player.pos.y < -0.5 or other.pos.y < -0.5 then fail("a kart fell through the ground") end
    if car.up.y < 0.3 then fail(`the kart lies on its side at {player.pos}`) end
    if n <= #CONES or #store.runs == 0 then
        local off = wrap(yaw_to(player.pos, aim()) - player.yaw)
        return { x = clamp(-off / 14, -1, 1), y = if car.speed < 7 then 1 else 0, use = steps % 90 == 0 }
    end
    slid = math.max(slid, car.slip)
    if car.speed > 0.4 then return { y = -1, jump = true, use = steps % 20 == 0 } end
    local views = 0
    for _ in seen do
        views += 1
    end
    if views < 4 then return { jump = true, use = steps % 20 == 0 } end
    if top < 6 then fail(`the kart only drove {top} m/s`) end
    if far < 60 then fail(`the other kart only went {far} m`) end
    if fallen() > 2 then fail(`{fallen()} cones were hit`) end
    if slid < 0.3 then fail(`the brakes did nothing: {slid}`) end
    pass(string.format("%.1f s for the slalom, %.0f m by the other kart, %d views", store.runs[1], far, views))
end
