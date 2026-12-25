-- scene: demo
-- time: 60
local duel = require("@duel")
local keys = require("@duel/keys")
local tape, at, begun = {}, 0, false

local function put(steps: number, press)
    for _ = 1, steps do
        table.insert(tape, press or {})
    end
end
local function motion(directions: string, button: string)
    for d in string.gmatch(directions, "%d") do
        put(3, { x = keys.col(tonumber(d)), y = keys.row(tonumber(d)) })
    end
    local d = tonumber(string.sub(directions, -1))
    put(3, { x = keys.col(d), y = keys.row(d), [button] = true })
end
local function walk(steps: number) put(steps, { x = 1 }) end

walk(50)
put(4, { duel_light = true })
put(30)
put(4, { duel_medium = true })
put(40)
put(4, { y = -1, duel_medium = true })
put(40)
motion("236", "duel_light")
put(80)
walk(50)
put(4, { duel_throw = true })
put(170)
walk(90)
motion("623", "duel_heavy")
put(150)
put(4, { y = 1 })
put(12)
put(4, { duel_heavy = true })
put(60)

local EXPECTED = { "jab", "straight", "low_kick", "bolt", "throw", "rising", "air_kick" }

store.next = "training"
return function()
    local game = duel.now
    if store.wish ~= "training" or not game or game.s.phase ~= "fight" then return nil end
    if not begun then
        begun = true
        store.events, store.moves = {}, {}
    end
    at += 1
    if at <= #tape then return tape[at] end
    local seen = {}
    for name in store.moves do
        table.insert(seen, name)
    end
    table.sort(seen)
    for _, name in EXPECTED do
        if not store.moves[`1 {name}`] then
            fail(`the input for '{name}' did not bring it, only: {table.concat(seen, ", ")}`)
        end
    end
    if not store.events.throw then fail("the throw caught nobody") end
    if not store.events.shot then fail("the bolt did not fly") end
    if (store.events.hit or 0) < 4 then fail(`only {store.events.hit or 0} blows hit somebody who stands still`) end
    pass(`{#EXPECTED} moves by hand, {store.events.hit} hits and a throw`)
    return nil
end
