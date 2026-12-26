local keys = require("@duel/keys")
local B = {}

local FREE = { stand = true, crouch = true }
local TURNS = { stand = true, crouch = true, land = true, ready = true }
B.LAID = { down = true, rise = true, hold = true, ko = true }

function B.new(who, side, law)
    return {
        side = side, x = (side * 2 - 3) * law.start / 2, y = 0, vx = 0, vy = 0, face = 3 - side * 2, hp = who.health,
        meter = law.meter.start, wins = 0, act = "stand", t = 0, len = 0, move = 0, slide = 0, stop = 0, low = false,
        combo = 0, dealt = 0, scale = 1, juggle = 0, bounced = false, safe = 0, wary = 0, struck = 0, since = 99,
        contact = "", drop = 0, armour = 0, walk = 0, hard = false, free = 0, halted = false, sore = false,
        keys = keys.new(),
    }
end
function B.reset(f, who, law)
    local new = B.new(who, f.side, law)
    new.wins = f.wins
    new.keys = f.keys
    if law.meter.keep then new.meter = f.meter end
    for k in f do
        f[k] = nil
    end
    for k, v in new do
        f[k] = v
    end
end

function B.enter(f, act, len)
    f.act, f.t, f.len = act, 0, len or 0
end
function B.free(f) return FREE[f.act] == true end
function B.move(f, who) return if f.act == "move" or f.act == "grab" then who.list[f.move] else nil end
function B.standing(f) return f.y <= 0 and f.act ~= "air" and f.act ~= "fall" end

local function neutral(f, step)
    f.move, f.struck, f.contact, f.since = 0, 0, "", 99
    f.combo, f.dealt, f.scale, f.juggle, f.bounced, f.hard = 0, 0, 1, 0, false, false
    f.vx, f.vy, f.y, f.drop = 0, 0, 0, 0
    f.free = step
    B.enter(f, if f.low then "crouch" else "stand")
end
B.neutral = neutral

local function may(f, m, air, shots)
    if f.meter < m.cost then return false end
    if air then return m.from == "air" end
    if m.from == "air" then return false end
    if (m.from == "crouch" and not f.keys.low) or (m.from == "stand" and f.keys.low) then return false end
    if m.shot then
        local n = 0
        for _, s in shots do
            if s.by == f.side then n += 1 end
        end
        return n < m.shot.most
    end
    return true
end
function B.start(f, m, fight)
    f.meter -= m.cost
    f.move, f.struck, f.contact, f.since, f.armour = m.n, 0, "", 99, m.armour
    if f.y <= 0 then
        f.vx = 0
        f.low = m.from == "crouch" or m.low
    end
    f.slide = 0
    B.enter(f, "move", m.total)
    keys.used(f.keys)
    fight:event({ kind = "move", by = f.side, move = m.name, x = f.x, y = f.y })
    if m.freeze > 0 or (m.freeze < 0 and m.kind == "super") then
        local s = fight.s
        s.freeze, s.by = if m.freeze > 0 then m.freeze else fight.law.pause.super, f.side
        fight:event({ kind = "super", by = f.side, move = m.name, x = f.x, y = f.y + 1.2 })
    end
end

local function pick(f, who, fight, into)
    local k = f.keys
    if k.age > fight.law.buffer then return nil end
    local air = f.y > 0 or f.act == "air"
    for _, n in k.want do
        local m = who.list[n]
        local ok = may(f, m, air, fight.s.shots)
        if into then
            local chained = table.find(m.after, into.name) ~= nil
            local named = table.find(into.cancel, m.kind) or table.find(into.cancel, m.name)
            ok = ok and (chained or (#m.after == 0 and named ~= nil))
        else
            ok = ok and #m.after == 0
        end
        if ok then return m end
    end
    return nil
end
local function leap(f, who, fight, dir)
    f.walk = keys.col(dir)
    f.low = false
    keys.used(f.keys)
    f.vx = 0
    B.enter(f, "ready", who.jump.ready)
end
local function dash(f, who, dir)
    keys.used(f.keys)
    local d = if dir == f.face then who.dash else who.backdash
    f.low = false
    B.enter(f, if dir == f.face then "dash" else "backdash", d.steps)
    f.vx = d.speed * dir
    if dir ~= f.face then f.safe = math.max(f.safe, who.backdash.safe) end
end

local function cancel(f, who, fight, m)
    local k, law = f.keys, fight.law
    if f.t <= 3 and f.contact == "" and k.age <= f.t then
        for _, n in k.want do
            local other = who.list[n]
            local more = other.buttons > m.buttons and #other.after == 0
            if more and may(f, other, f.y > 0, fight.s.shots) then return other end
        end
    end
    local open = f.contact ~= "" and f.since <= m.cancel_for
    if m.cancel_on == "always" then
        open = f.t > m.startup
    elseif m.cancel_on == "hit" and f.contact ~= "hit" then
        open = false
    end
    if not open then return nil end
    local other = pick(f, who, fight, m)
    if other then return other end
    if f.y > 0 then return nil end
    local dir = keys.dir(k.now)
    if keys.row(dir) > 0 and table.find(m.cancel, "jump") then
        leap(f, who, fight, dir)
    elseif k.dash_age <= law.buffer and table.find(m.cancel, "dash") then
        dash(f, who, k.dash)
    end
    return nil
end

local function control(f, who, foe, fight, on)
    local k, law = f.keys, fight.law
    local dir = if on then keys.dir(k.now) else 5
    if f.act == "move" then
        if not on then return end
        local m = who.list[f.move]
        local other = cancel(f, who, fight, m)
        if other then
            if f.y <= 0 then B.look(f, foe) end
            B.start(f, other, fight)
        end
        return
    end
    if f.act == "air" then
        local m = on and pick(f, who, fight)
        if m then B.start(f, m, fight) end
        return
    end
    if f.act == "block" then
        f.low = keys.row(dir) < 0
        return
    end
    if not FREE[f.act] then return end
    if on then
        local m = pick(f, who, fight)
        if m then return B.start(f, m, fight) end
        if k.dash_age <= law.buffer then return dash(f, who, k.dash) end
        if keys.row(dir) > 0 then return leap(f, who, fight, dir) end
    end
    f.low = keys.row(dir) < 0
    local act = if f.low then "crouch" else "stand"
    if act ~= f.act then B.enter(f, act) end
    f.walk = if f.low then 0 else keys.col(dir)
    f.vx = if f.walk == 0 then 0 elseif f.walk == f.face then who.body.walk * f.walk else who.body.back * f.walk
end
function B.look(f, foe)
    if foe.x > f.x then f.face = 1 elseif foe.x < f.x then f.face = -1 end
end

local function finish(f, who, foe, fight)
    if f.len == 0 or f.t < f.len then return end
    local act, law = f.act, fight.law
    if act == "ready" then
        B.enter(f, "air")
        f.vy = who.jump.up
        f.vx = f.walk * (if f.walk == f.face then who.jump.side else who.jump.back)
        fight:event({ kind = "jump", by = f.side, x = f.x, y = 0 })
    elseif act == "move" and f.y > 0 then
        f.len = 0
    elseif act == "down" then
        B.enter(f, "rise", law.down.rise)
        f.safe, f.wary = law.down.rise, law.down.rise + law.down.safe
    elseif act ~= "ko" and act ~= "hold" then
        if act == "block" or act == "hurt" then f.wary = law.down.safe end
        if act == "backdash" or act == "dash" then f.vx = 0 end
        neutral(f, fight.s.step)
    end
end

local function touch(f, who, fight)
    local law, act = fight.law, f.act
    f.y, f.vy, f.vx = 0, 0, 0
    if act == "fall" then
        B.enter(f, if f.hp <= 0 then "ko" else "down", if f.hp <= 0 then 0 else law.down.steps)
        f.slide = f.face * -0.25
    elseif act == "move" then
        local m = who.list[f.move]
        B.enter(f, "land", if m.leap then m.leap.land else who.jump.land)
    else
        B.enter(f, "land", who.jump.land)
    end
    fight:event({ kind = "land", by = f.side, x = f.x, y = 0, act = act })
end

local function drive(f, m)
    if m.leap and f.t == m.leap.at then
        f.y, f.vy, f.vx = 0.001, m.leap.up, m.leap.side * f.face
    end
    if f.y > 0 then return end
    f.vx = 0
    for _, s in m.step do
        if f.t >= s[1] and f.t <= s[2] then f.vx = s[3] * f.face end
    end
end

function B.step(f, who, foe, fight, on)
    finish(f, who, foe, fight)
    if TURNS[f.act] then B.look(f, foe) end
    control(f, who, foe, fight, on)
    keys.grow(f.keys)
    f.t += 1
    f.since = math.min(f.since + 1, 99)
    if f.safe > 0 then f.safe -= 1 end
    if f.wary > 0 then f.wary -= 1 end
    if f.act == "move" then drive(f, who.list[f.move]) end
    if f.act == "down" and not f.hard and on and f.t <= fight.law.down.quick and keys.mask(f.keys.now) > 0 then
        f.len = math.min(f.len, fight.law.down.quick)
    end
    if f.act == "hold" then return end
    if f.act == "ready" or f.act == "hurt" or f.act == "block" or B.LAID[f.act] then f.vx = 0 end
    f.x += f.vx / 60
    if f.y > 0 or f.vy > 0 then
        f.vy -= (if f.act == "fall" then fight.law.fall * (1 + fight.law.weight * f.combo) else who.jump.gravity) / 60
        f.y += f.vy / 60
        if f.y <= 0 and f.vy < 0 then touch(f, who, fight) end
    end
    if f.slide ~= 0 then
        local d = f.slide * 0.2
        f.slide -= d
        if math.abs(f.slide) < 0.004 then f.slide = 0 end
        f.x += d
    end
end

function B.hurt(f, who)
    if B.LAID[f.act] then return {} end
    local m = B.move(f, who)
    if m then
        local base = if #m.body > 0 then m.body
            elseif f.y > 0 then who.body.air
            elseif f.low then who.body.crouch
            else who.body.stand
        if #m.limb == 0 or f.t < m.startup or f.t > m.last + m.recovery // 2 then return base end
        local all = table.clone(base)
        for _, b in m.limb do
            table.insert(all, b)
        end
        return all
    end
    if f.y > 0 or f.act == "fall" then return who.body.air end
    return if f.low then who.body.crouch else who.body.stand
end
function B.tall(f, who)
    if f.act == "down" or f.act == "ko" then return 0 end
    return if f.low then who.body.crouch[1][4] else who.body.stand[1][4]
end
return B
