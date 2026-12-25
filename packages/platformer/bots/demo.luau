-- scene: demo
-- time: 90
local hero = world:find("hero")
local stage, since, held, dash = 1, 0, 0, 0
local wall, last = 1, hero.pos.x

local WAY = {
    { 9.4, 6, jump = true },
    { 12.5, 8, hop = true },
    { 15.8, 6 },
    { 19.5, 6, hop = true },
    { 19.5, 8 },
    { 24, 6 },
    { 29, 3, swim = true },
    { 32.2, 5.2, swim = true, jump = true },
    { 34.5, 6 },
    { 36.6, 6, jump = true, dash = true },
    { 47, 6 },
    { 55.5, 6 },
    { 58, 14, climb = true },
    { 60, 14 },
}
local EXPECTED = { "jump", "air_jump", "wall_jump", "dash", "land", "slide" }

local function climb()
    if hero.grounded then wall = 1 end
    if held < -0.02 and (hero.grounded or hero.wall ~= 0 and hero.vel.y < 0.2) then
        held = 0.3
        if not hero.grounded then
            wall = -hero.wall
            return hero.wall
        end
    end
    return wall
end

return function(dt)
    if store.done then
        for _, name in EXPECTED do
            if not store.seen[name] then fail(`'{name}' never happened on the whole way`) end
        end
        if store.falls > 3 then fail(`it fell {store.falls} times`) end
        pass(`all {store.taken} sparks after {math.floor(time.now)} s, {store.falls} falls`)
        return nil
    end
    if math.abs(hero.pos.x - last) > 3 then
        stage = 1
        while stage < #WAY and WAY[stage][1] < hero.pos.x + 0.5 do
            stage += 1
        end
    end
    last = hero.pos.x
    since, held, dash = since + dt, held - dt, dash - dt
    if stage > #WAY then
        local left = {}
        for _, spark in world:all("spark") do
            table.insert(left, `{spark.pos.x}, {spark.pos.y}`)
        end
        fail(`at the end of the way sparks are left at {table.concat(left, " and ")}`)
    end
    local goal = WAY[math.min(stage, #WAY)]
    local dx, dy = goal[1] - hero.pos.x, goal[2] - hero.pos.y
    if since > 20 then fail(`stuck on the way to {goal[1]}, {goal[2]} at {hero.pos.x}, {hero.pos.y}`) end
    local near = math.abs(dx) < 0.45 and math.abs(dy) < (if goal.swim then 0.7 else 1.6)
    if near and (hero.grounded or goal.swim) and not (goal.climb and dy > 0.1) then
        stage, since = stage + 1, 0
        if goal.jump then held = if goal.dash then 0.3 else 0.4 end
        if goal.hop then held = 0.4 end
        if goal.dash then dash = 0.75 end
        return { x = if goal.hop then 0 else 1, y = 0, jump = goal.jump or goal.hop }
    end
    local x = if math.abs(dx) < 0.2 then 0 else math.sign(dx)
    if goal.climb then x = climb() end
    local again = dash > 0.2 and dash < 0.42
    local now = dash < 0.1 and dash + dt >= 0.1
    return { x = x, y = if goal.swim then clamp(dy * 2, -1, 1) else 0, jump = held > 0 or again, dodge = now }
end
