local body = require("@duel/body")
local keys = require("@duel/keys")
local S = {}

local function placed(b, x, y, face)
    if face > 0 then return x + b[1], y + b[2], x + b[3], y + b[4] end
    return x - b[3], y + b[2], x - b[1], y + b[4]
end
S.placed = placed
local function meet(list, x, y, face, others, ox, oy, oface)
    for _, a in list do
        local l, b, r, t = placed(a, x, y, face)
        for _, o in others do
            local ol, ob, oright, ot = placed(o, ox, oy, oface)
            if l < oright and ol < r and b < ot and ob < t then
                return true, (math.max(l, ol) + math.min(r, oright)) / 2, (math.max(b, ob) + math.min(t, ot)) / 2
            end
        end
    end
    return false, 0, 0
end

function S.window(f, m)
    for i, w in m.windows do
        if f.t >= w[1] and f.t <= w[2] then return if i > f.struck then i else nil end
    end
    return nil
end
local function gone(f, who, sort)
    if f.safe > 0 then return true end
    local m = body.move(f, who)
    if not m or not m.safe or f.t < m.safe[1] or f.t > m.safe[2] then return false end
    return m.safe_to == "all" or m.safe_to == sort
end
local function guards(d, m, x, on)
    if not on or m.level == "throw" or d.y > 0 then return false end
    if d.act == "block" then
        return if m.level == "low" then d.low elseif m.level == "over" then not d.low else true
    end
    if not body.free(d) then return false end
    local from = if x > d.x then 1 elseif x < d.x then -1 else d.face
    local dir = keys.dir(d.keys.now)
    if keys.col(dir) ~= -from then return false end
    local low = keys.row(dir) < 0
    return if m.level == "low" then low elseif m.level == "over" then not low else true
end

local THROWN = { stand = true, crouch = true, land = true, dash = true, backdash = true, move = true, rise = false }
local function holds(a, d, m, who)
    if d.wary > 0 or gone(d, who, "throw") or d.hp <= 0 then return false end
    if m.from == "air" then return d.y > 0 and (d.act == "air" or d.act == "move") end
    return d.y <= 0 and THROWN[d.act] == true
end

function S.find(fight, a, d)
    local m = if a.act == "move" then fight.who[a.side].list[a.move] else nil
    if not m or #m.box == 0 or a.halted then return nil end
    local w = S.window(a, m)
    if not w then return nil end
    local who = fight.who[d.side]
    local ok, x, y = meet(m.box, a.x, a.y, a.face, body.hurt(d, who), d.x, d.y, d.face)
    if not ok then return nil end
    if m.level == "throw" then
        return if holds(a, d, m, who) then { m = m, w = w, x = x, y = y, how = "throw", from = a.x } else nil
    end
    return S.meets(fight, d, m, w, x, y, a.x)
end
function S.meets(fight, d, m, w, x, y, from)
    local who = fight.who[d.side]
    if gone(d, who, if m.shot then "shot" else "strike") then return nil end
    if d.act == "fall" and d.juggle + m.juggle > fight.law.juggle then return nil end
    if m.level == "high" and d.low and d.y <= 0 and d.act ~= "hurt" then return nil end
    local how = if guards(d, m, from, fight.s.phase == "fight") then "block" else "hit"
    return { m = m, w = w, x = x, y = y, how = how, from = from }
end

local function gain(f, law, n) f.meter = math.clamp(f.meter + n, 0, law.meter.most) end
local function hurt(fight, a, d, m, extra)
    local law = fight.law
    local again = d.act == "hurt" or d.act == "fall" or d.act == "hold"
    if not again or d.combo == 0 then d.combo, d.dealt, d.scale, d.juggle, d.bounced = 0, 0, m.scale, 0, false end
    d.combo += 1
    local share = law.scaling[math.min(d.combo, #law.scaling)] * (if d.combo > 1 then d.scale else 1)
    share = math.max(share, law.least, m.least)
    local n = math.max(math.floor(m.damage * share * extra + 0.5), if m.damage > 0 then 1 else 0)
    d.hp -= n
    if law.refill then d.hp = math.max(d.hp, 1) end
    d.dealt += n
    gain(a, law, m.gain * law.meter.hit)
    gain(d, law, n * law.meter.hurt)
    return n
end
local function lift(d, away, up, side)
    d.y = math.max(d.y, 0.001)
    d.vx, d.vy, d.slide = away * side, up, 0
    d.low = false
    body.enter(d, "fall")
end

function S.land(fight, a, d, c, shot)
    local m, law = c.m, fight.law
    local who = fight.who[d.side]
    local away = if d.x > c.from then 1 elseif d.x < c.from then -1 else a.face
    if not shot then
        a.struck, a.since = c.w, 0
        a.contact = if c.how == "block" then "block" else "hit"
        a.stop = m.stop
    end
    local e = { kind = c.how, by = a.side, to = d.side, move = m.name, x = c.x, y = c.y, shot = shot, damage = 0 }
    if c.how == "block" then
        local down = keys.row(keys.dir(d.keys.now)) < 0
        local low = m.level == "low" or (m.level ~= "over" and down)
        d.low = low
        body.enter(d, "block", S.stun(m, c.w, m.block_stun))
        d.slide, d.stop, d.vx = away * m.push_block, m.stop, 0
        e.damage = math.min(m.chip, math.max(d.hp - 1, 0))
        d.hp -= e.damage
        gain(a, law, m.gain * law.meter.block)
        fight:event(e)
        return
    end
    local mine = body.move(d, who)
    if mine and d.armour > 0 and d.t <= mine.last then
        d.armour -= 1
        d.hp = math.max(d.hp - math.floor(m.damage * 0.5), 1)
        d.stop = m.stop
        e.kind, e.damage = "armour", math.floor(m.damage * 0.5)
        fight:event(e)
        return
    end
    local extra, more = 1, 0
    if mine and d.t <= mine.last then
        extra, more, e.counter = law.counter.damage, law.counter.stun, true
    elseif mine then
        e.punish = true
    end
    e.damage = hurt(fight, a, d, m, extra)
    e.combo, e.dealt, e.heavy = d.combo, d.dealt, m.damage >= 70 or m.kind == "super"
    local air = d.y > 0 or d.act == "fall"
    d.face = -away
    d.move, d.stop, d.hard = 0, m.stop, m.hard
    if air then d.juggle += m.juggle end
    if m.wall and not d.bounced then d.drop = 1 end
    if m.launch then
        lift(d, away, m.launch[2], m.launch[1])
    elseif air or d.hp <= 0 then
        lift(d, away, 3.4, 1.7)
    else
        d.low = d.low and m.level ~= "over"
        d.slide, d.vx = away * m.push, 0
        body.enter(d, "hurt", S.stun(m, c.w, m.stun) + more)
    end
    d.sore = m.level == "low" or c.y < 0.85
    e.level = m.level
    fight:event(e)
end
function S.stun(m, w, n)
    return if w < m.hits then math.max(n, m.active + m.gap + 2) else n
end

function S.throw(fight, a, d, c)
    local m = c.m
    a.struck, a.contact, a.since, a.vx, a.slide = c.w, "hit", 0, 0, 0
    body.enter(a, "grab", m.grab.steps)
    d.move, d.vx, d.vy, d.slide, d.stop, d.low = 0, 0, 0, 0, 0, false
    d.face = -a.face
    d.combo = 0
    body.enter(d, "hold", m.grab.steps + 60)
    fight:event({ kind = "grab", by = a.side, to = d.side, move = m.name, x = c.x, y = c.y })
end
function S.part(fight, a, d)
    local side = if d.x > a.x then 1 else -1
    for i, f in { a, d } do
        f.move, f.vx, f.vy, f.stop = 0, 0, 0, 0
        f.wary = fight.law.pause.part + fight.law.down.safe
        if a.y > 0 then
            f.y, f.vx, f.vy = math.max(f.y, 0.001), side * (i * 2 - 3) * 1.6, 2
            body.enter(f, "air")
        else
            f.y = 0
            body.enter(f, "part", fight.law.pause.part)
        end
    end
    a.slide, d.slide = -side * 0.6, side * 0.6
    keys.used(a.keys)
    keys.used(d.keys)
    fight:event({ kind = "part", by = a.side, to = d.side, x = (a.x + d.x) / 2, y = 1.2 })
end
function S.carry(fight, a, d)
    if a.act ~= "grab" or a.halted or d.act ~= "hold" then return end
    local m = fight.who[a.side].list[a.move]
    local g = m.grab
    if a.t <= g["break"] and fight.s.phase == "fight" and d.keys.age <= a.t then
        for _, n in d.keys.want do
            if fight.who[d.side].list[n].level == "throw" then return S.part(fight, a, d) end
        end
    end
    local side = a.face
    if g.swap and a.t > g.at // 2 then side = -side end
    local reach = g.gap
    if g.swap then reach = g.gap * math.abs(1 - 2 * math.clamp((a.t - g.at // 2 + 4) / 8, 0, 1)) end
    d.x, d.y, d.face = a.x + side * reach, a.y + g.up * math.min(a.t / g.at, 1), -a.face
    if a.t < g.at then return end
    local n = hurt(fight, a, d, m, 1)
    d.hard = m.hard
    lift(d, side, g.launch[2], g.launch[1])
    d.stop, a.stop = m.stop, m.stop
    fight:event({
        kind = "throw", by = a.side, to = d.side, move = m.name, x = d.x, y = d.y + 1, damage = n, combo = d.combo,
        dealt = d.dealt, heavy = true,
    })
end
return S
