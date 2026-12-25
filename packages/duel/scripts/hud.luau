local H = {}
H.words = {
    round = "Round", final = "Final round", fight = "Fight", ko = "K.O.", time = "Time", draw = "Draw",
    perfect = "Perfect",
    wins = "wins", hits = "hits", counter = "Counter", punish = "Punish", part = "Throw escape", training = "Training",
}
H.look = {
    life = { 0.98, 0.80, 0.28, 1 }, low = { 0.95, 0.30, 0.20, 1 }, lost = { 0.92, 0.20, 0.14, 0.9 },
    back = { 0.03, 0.03, 0.04, 0.78 }, line = { 1, 1, 1, 0.85 }, text = { 1, 0.98, 0.93, 1 },
    meter = { 0.30, 0.72, 1, 1 },
    full = { 1, 0.45, 0.16, 1 }, size = 1,
}
local TOP, HIGH, MIDDLE = 58, 30, 62

local function alpha(c, a) return { c[1], c[2], c[3], (c[4] or 1) * a } end
local function word(x, y, t, size, align, color, a)
    local tone = alpha(color or H.look.text, a or 1)
    ui:text(x, y, t, { size = size, align = align, color = tone, shadow = 0.8, weight = 0.05 })
end

function H.new(fight) return { fight = fight, slow = { 1, 1 }, wait = { 0, 0 }, combo = {}, note = {}, call = nil } end

function H.hear(h)
    for _, ev in h.fight.events do
        local w = H.words
        if ev.kind == "ready" then
            local law, s = h.fight.law, h.fight.s
            local last = s[1].wins == law.rounds - 1 and s[2].wins == law.rounds - 1 and law.rounds > 1
            h.call = { text = if last then w.final else `{w.round} {ev.round}`, t = 0, len = 0.8 }
        elseif ev.kind == "fight" then
            h.call = { text = w.fight, t = 0, len = 0.7, big = true }
        elseif ev.kind == "round" then
            h.call = { text = if ev.why == "ko" then w.ko else w.time, t = 0, len = 1.4, big = true }
            h.after = if ev.by == 0 then w.draw elseif ev.perfect then w.perfect else nil
        elseif ev.kind == "over" then
            h.call = { text = `{h.fight.who[ev.by].title} {w.wins}`, t = 0, len = 1e9 }
        elseif (ev.kind == "hit" or ev.kind == "throw") and ev.combo then
            h.combo[ev.by] = { n = ev.combo, damage = ev.dealt, t = 0 }
            if ev.counter or ev.punish then
                h.note[ev.by] = { text = if ev.counter then w.counter else w.punish, t = 0 }
            end
        elseif ev.kind == "part" then
            h.note[ev.to] = { text = w.part, t = 0 }
        end
    end
end

local function life(h, i, dt)
    local fight, look = h.fight, H.look
    local f, who = fight.s[i], fight.who[i]
    local k = math.clamp(f.hp / who.health, 0, 1)
    if f.combo > 0 then
        h.wait[i] = 0.35
    else
        h.wait[i] = math.max(h.wait[i] - dt, 0)
        if h.wait[i] == 0 then h.slow[i] = math.max(h.slow[i] - dt * 0.7, k) end
    end
    h.slow[i] = math.max(h.slow[i], k)
    local mid = ui.width / 2
    local wide = math.min(mid - MIDDLE - 70, 760)
    local x = if i == 1 then mid - MIDDLE - wide else mid + MIDDLE
    ui:rect(x - 4, TOP - 4, wide + 8, HIGH + 8, look.back, 5)
    local function bar(part, color, high)
        local w = wide * part
        if w > 0.5 then ui:rect(if i == 1 then x + wide - w else x, TOP, w, high, color, 3) end
    end
    bar(h.slow[i], look.lost, HIGH)
    bar(k, if k < 0.25 then look.low else look.life, HIGH)
    bar(k, { 1, 1, 1, 0.22 }, HIGH * 0.36)
    ui:frame(x - 4, TOP - 4, wide + 8, HIGH + 8, 2, look.line, 5)
    local side = if i == 1 then x else x + wide
    word(side, TOP + HIGH + 34, h.name and h.name[i] or who.title, 25 * look.size, i - 1)
    for n = 1, fight.law.rounds do
        local px = if i == 1 then x + wide - 14 - (n - 1) * 30 else x + 14 + (n - 1) * 30
        ui:ring(px, TOP + HIGH + 25, 10, 2.5, 1, look.line)
        if f.wins >= n then ui:ring(px, TOP + HIGH + 25, 6, 6, 1, look.life) end
    end
end
local function meter(h, i)
    local fight, look = h.fight, H.look
    local m = fight.law.meter
    if m.most <= 0 then return end
    local f = fight.s[i]
    local bars = math.ceil(m.most / m.bar)
    local one, gap = 118, 8
    local wide = bars * one + (bars - 1) * gap
    local x, y = if i == 1 then 70 else ui.width - 70 - wide, 1080 - 78
    for n = 1, bars do
        local k = math.clamp((f.meter - (n - 1) * m.bar) / m.bar, 0, 1)
        local px = if i == 1 then x + (n - 1) * (one + gap) else x + wide - n * one - (n - 1) * gap
        ui:rect(px - 3, y - 3, one + 6, 20, look.back, 4)
        if k > 0 then
            local tone = if k >= 1 then look.full else look.meter
            ui:rect(if i == 1 then px else px + one * (1 - k), y, one * k, 14, tone, 3)
        end
        ui:frame(px - 3, y - 3, one + 6, 20, 1.5, alpha(look.line, 0.6), 4)
    end
    local full = math.floor(f.meter / m.bar)
    local tone = if full > 0 then look.full else look.line
    word(if i == 1 then x + wide + 22 else x - 22, y + 18, tostring(full), 34 * look.size, i - 1, tone)
end
local function clock(h)
    local fight = h.fight
    local mid = ui.width / 2
    ui:rect(mid - 48, TOP - 14, 96, 62, H.look.back, 8)
    if fight.law.time <= 0 then
        ui:ring(mid - 13, TOP + 17, 13, 4, 1, H.look.line)
        ui:ring(mid + 13, TOP + 17, 13, 4, 1, H.look.line)
        return
    end
    local n = math.ceil(fight.s.clock / 60)
    word(mid, TOP + 34, tostring(n), 46 * H.look.size, 0.5, if n <= 10 then H.look.low else H.look.text)
end
local function combo(h, i, dt)
    local c, n = h.combo[i], h.note[i]
    local x = if i == 1 then 74 else ui.width - 74
    if c then
        local foe = h.fight.s[3 - i]
        c.t += dt
        if foe.combo > 0 then c.stay = c.t + 1.1 end
        local a = math.clamp(((c.stay or 1.1) - c.t) * 4, 0, 1)
        if a <= 0 then
            h.combo[i] = nil
        elseif c.n >= 2 then
            local pop = 1 + 0.35 * math.max(1 - c.t * 8, 0)
            word(x, 330, `{c.n} {H.words.hits}`, 58 * pop * H.look.size, i - 1, H.look.life, a)
            word(x, 372, tostring(c.damage), 30 * H.look.size, i - 1, H.look.text, a)
        end
    end
    if n then
        n.t += dt
        local a = math.clamp((1.1 - n.t) * 4, 0, 1)
        if a <= 0 then h.note[i] = nil else word(x, 262, n.text, 32 * H.look.size, i - 1, H.look.full, a) end
    end
end
local function call(h, dt)
    local c = h.call
    if not c then return end
    c.t += dt
    if c.t > c.len then
        h.call = if h.after then { text = h.after, t = 0, len = 1.2 } else nil
        h.after = nil
        return
    end
    local inn = 1 - math.clamp(c.t / 0.14, 0, 1)
    local a = math.min(1 - inn, math.clamp((c.len - c.t) / 0.18, 0, 1))
    local size = (if c.big then 150 else 104) * (1 + inn * 0.9) * H.look.size
    local mid = ui.width / 2
    ui:gradient(0, 408, mid, 176, { 0, 0, 0, 0 }, { 0, 0, 0, 0.5 * a }, false)
    ui:gradient(mid, 408, mid, 176, { 0, 0, 0, 0.5 * a }, { 0, 0, 0, 0 }, false)
    word(mid, 496 + size * 0.36, c.text, size, 0.5, if c.big then H.look.life else H.look.text, a)
end
function H.draw(h, dt)
    for i = 1, 2 do
        life(h, i, dt)
        meter(h, i)
        combo(h, i, dt)
    end
    clock(h)
    call(h, dt)
end
return H
