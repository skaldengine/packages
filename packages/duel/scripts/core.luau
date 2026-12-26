local body = require("@duel/body")
local keys = require("@duel/keys")
local shots = require("@duel/shots")
local strike = require("@duel/strike")
local C = { STEP = 1 / 60 }

local F = {}
F.__index = F
function F:event(e) table.insert(self.events, e) end

function C.new(rules, who, seed)
    local fight = setmetatable({ law = rules, who = who, events = {} }, F)
    fight.s = {
        step = 0, round = 1, phase = "intro", left = rules.pause.intro, clock = rules.time * 60, freeze = 0, by = 0,
        seed = math.max((seed or rules.seed) % 2147483647 // 1, 1), shots = {}, shot_id = 0, won = 0, over = 0,
        lead = 0, lead_by = -1, open = false,
        body.new(who[1], 1, rules), body.new(who[2], 2, rules),
    }
    return fight
end
function C.random(s)
    s.seed = s.seed * 16807 % 2147483647
    return s.seed / 2147483647
end

local function reset(fight)
    local s = fight.s
    for i = 1, 2 do
        body.reset(s[i], fight.who[i], fight.law)
    end
    s.shots, s.freeze, s.by, s.open = {}, 0, 0, false
    s.phase, s.left, s.clock = "intro", fight.law.pause.intro, fight.law.time * 60
end
C.reset = reset

local function walls(fight, was)
    local s, law = fight.s, fight.law
    local a, b = s[1], s[2]
    local edge = law.width / 2
    if a.act ~= "hold" and b.act ~= "hold" then
        local ta, tb = body.tall(a, fight.who[1]), body.tall(b, fight.who[2])
        local need = (fight.who[1].body.width + fight.who[2].body.width) / 2 - math.abs(a.x - b.x)
        if need > 0 and a.y < b.y + tb and b.y < a.y + ta then
            local side = if a.x < b.x then -1 elseif a.x > b.x then 1 else -a.face
            a.x += side * need / 2
            b.x -= side * need / 2
        end
    end
    local far = math.abs(a.x - b.x) - law.apart
    if far > 0 then
        local side = if a.x < b.x then -1 else 1
        local ma, mb = math.max((a.x - was[1]) * side, 0), math.max((was[2] - b.x) * side, 0)
        local all = ma + mb
        if all > 0 then
            a.x -= side * far * ma / all
            b.x += side * far * mb / all
        end
    end
    for i = 1, 2 do
        local f, foe = s[i], s[3 - i]
        local half = edge - fight.who[i].body.width / 2
        local x = math.clamp(f.x, -half, half)
        local lost = f.x - x
        f.x = x
        if lost == 0 then continue end
        local pushed = f.act == "hurt" or f.act == "block"
        if pushed and foe.y <= 0 and f.slide ~= 0 and foe.act ~= "grab" then
            foe.x = math.clamp(foe.x - lost, -half, half)
        elseif f.act == "fall" and f.drop == 1 then
            f.drop, f.bounced = 0, true
            f.vx, f.vy = -f.vx * 0.35, math.max(f.vy, 4.6)
            fight:event({ kind = "wall", by = i, x = f.x, y = f.y + 0.9 })
        end
    end
    if a.act ~= "hold" and b.act ~= "hold" then
        local need = (fight.who[1].body.width + fight.who[2].body.width) / 2 - math.abs(a.x - b.x)
        local ta, tb = body.tall(a, fight.who[1]), body.tall(b, fight.who[2])
        if need > 0.0001 and a.y < b.y + tb and b.y < a.y + ta then
            local f, foe = a, b
            if math.abs(b.x) < math.abs(a.x) then
                f, foe = b, a
            end
            f.x += (if foe.x > 0 then -1 else 1) * need
        end
    end
end

local function meet(fight)
    local s = fight.s
    local a, b = s[1], s[2]
    local one, two = strike.find(fight, a, b), strike.find(fight, b, a)
    if one and two and one.how == "throw" and two.how == "throw" then
        return strike.part(fight, a, b)
    end
    if one and two then
        if one.how == "throw" then one = nil elseif two.how == "throw" then two = nil end
    end
    for i, c in { one or false, two or false } do
        if not c then continue end
        local f, foe = s[i], s[3 - i]
        if c.how == "throw" then
            strike.throw(fight, f, foe, c)
        else
            strike.land(fight, f, foe, c)
        end
        s.open = true
    end
end

local function lead(s)
    if not s.open or not (body.free(s[1]) and body.free(s[2])) then return end
    s.open = false
    s.lead = math.abs(s[1].free - s[2].free)
    s.lead_by = if s[1].free < s[2].free then 1 elseif s[2].free < s[1].free then 2 else 0
end

local function stop(fight, won, why)
    local s = fight.s
    s.phase, s.left, s.won = "end", fight.law.pause.over, won
    if won > 0 then s[won].wins += 1 end
    if why == "ko" then s[1].stop, s[2].stop = 24, 24 end
    fight:event({ kind = "round", by = won, why = why, perfect = won > 0 and s[won].hp >= fight.who[won].health })
end
local function judge(fight)
    local s, law = fight.s, fight.law
    if s.phase == "intro" then
        s.left -= 1
        if s.left == law.pause.fight then fight:event({ kind = "ready", round = s.round }) end
        if s.left <= 0 then
            s.phase = "fight"
            fight:event({ kind = "fight", round = s.round })
        end
    elseif s.phase == "fight" then
        local a, b = s[1], s[2]
        if a.hp <= 0 or b.hp <= 0 then
            stop(fight, if a.hp > 0 then 1 elseif b.hp > 0 then 2 else 0, "ko")
        elseif law.time > 0 then
            s.clock -= 1
            if s.clock <= 0 then
                local x, y = a.hp / fight.who[1].health, b.hp / fight.who[2].health
                stop(fight, if x > y then 1 elseif y > x then 2 else 0, "time")
            end
        end
    elseif s.phase == "end" then
        s.left -= 1
        local w = s[s.won]
        if w and body.free(w) and s.left < law.pause.over - 50 then body.enter(w, "win") end
        if s.left > 0 then return end
        if s[1].wins >= law.rounds or s[2].wins >= law.rounds then
            s.phase = "over"
            s.over = if s[1].wins >= law.rounds then 1 else 2
            fight:event({ kind = "over", by = s.over })
        else
            s.round += 1
            reset(fight)
        end
    end
end

local function refill(fight)
    local s = fight.s
    for i = 1, 2 do
        local f = s[i]
        if body.free(f) and s.step - f.free > 45 and body.free(s[3 - i]) then
            f.hp, f.meter = fight.who[i].health, fight.law.meter.most
        end
    end
end

function C.step(fight, c1, c2)
    local s, law, who = fight.s, fight.law, fight.who
    table.clear(fight.events)
    s.step += 1
    local codes = { c1, c2 }
    for i = 1, 2 do
        keys.feed(s[i].keys, codes[i], s[i].face, who[i].list, law)
    end
    if s.freeze > 0 then
        s.freeze -= 1
        return
    end
    local on = s.phase == "fight"
    local was = { s[1].x, s[2].x }
    for i = 1, 2 do
        local f = s[i]
        f.halted = f.stop > 0
        if f.halted then
            f.stop -= 1
        else
            body.step(f, who[i], s[3 - i], fight, on)
        end
    end
    strike.carry(fight, s[1], s[2])
    strike.carry(fight, s[2], s[1])
    walls(fight, was)
    shots.fire(fight, s[1])
    shots.fire(fight, s[2])
    shots.step(fight)
    meet(fight)
    shots.hits(fight)
    lead(s)
    if law.refill then refill(fight) end
    judge(fight)
end

function C.copy(v)
    if type(v) ~= "table" then return v end
    local out = {}
    for k, x in v do
        out[k] = C.copy(x)
    end
    return out
end
function C.sum(v)
    local sum = 7
    local function add(n) sum = (sum * 31 + n) % 2147483647 end
    local function word(t)
        for i = 1, #t do
            add(string.byte(t, i))
        end
    end
    local function walk(x)
        local names = {}
        for k in x do
            table.insert(names, k)
        end
        table.sort(names, function(a, b)
            if type(a) ~= type(b) then return type(a) == "number" end
            return a < b
        end)
        for _, k in names do
            word(tostring(k))
            local y = x[k]
            if type(y) == "table" then
                walk(y)
            else
                word(if type(y) == "number" then string.format("%.17g", y) else tostring(y))
            end
        end
    end
    walk(v)
    return sum
end
return C
