local platformer = require("@platformer")
local who = world:find("hero")
local hero = platformer.new(who, { jumps = 2, dashes = 1 })
local total, safe = #world:all("spark"), who.pos
local HINTS = {
    { 10, "Run with the directions, jump with the jump key. Held, it goes higher" },
    { 24, "Up through a thin floor. Down and jump falls through it again" },
    { 35, "In the water it swims in every direction, the jump key is a stroke" },
    { 47, "Too wide for one jump: jump once more in the air, then dash" },
    { 57, "Press towards a wall to slide, and jump off it to the other one" },
    { 99, "Every number of it can be changed, see the page of the package" },
}

store.taken, store.falls, store.done, store.seen = 0, 0, false, {}

for _, name in { "jump", "air_jump", "wall_jump", "dash", "land", "slide", "stroke" } do
    hero:on(name, function() store.seen[name] = (store.seen[name] or 0) + 1 end)
end
hero:on("land", function(speed)
    fx:burst({
        kind = "staub", pos = who.pos, count = math.floor(speed), area = v3(0.3, 0.05, 0), vel = v2(0, 0.6),
        spread = 1.2, size = 0.08, life = 0.4, drag = 3, color = { 0.4, 0.5, 0.6, 0.5 },
    })
end)
on("touch", function(event)
    if event.by == who and table.find(event.who.tags, "spark") then
        fx:burst({
            kind = "funke", pos = event.who.pos, count = 24, spread = 3, size = 0.04, life = 0.6, gravity = 2,
            drag = 2, color = { 0.8, 2.4, 1.9, 1 },
        })
        event.who:remove()
        store.taken += 1
        store.done = store.taken == total
    end
end)

function start() fade_to(1, 0.4) end
function tick(dt)
    hero:step(dt)
    if who.grounded and not who.ground and who.pos.y >= 6 then
        local function floor(side) return world:ray(who.pos + v2(side, 0.3), v2(0, -1), 0.9) end
        if floor(-1) and floor(1) then safe = who.pos end
    end
    if who.pos.y < -2 then
        store.falls += 1
        who.vel = v2(0, 0)
        who:teleport(safe)
        canvas:jump()
    end
end
function draw()
    local look = { size = 30, align = 0.5, color = { 0.9, 0.96, 1, 0.9 }, shadow = 0.8 }
    ui:text(60, 90, `{store.taken} / {total}`, { size = 34, shadow = 0.8 })
    for _, hint in HINTS do
        if who.pos.x < hint[1] then
            return ui:text(ui.width / 2, 960, if store.done then "All of them" else hint[2], look)
        end
    end
end
